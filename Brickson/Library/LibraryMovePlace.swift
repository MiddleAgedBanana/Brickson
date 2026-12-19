import Foundation

/// One place the Move question offers for a phrase or a category, in
/// Home's order: before each item above the one moving, the item's own
/// place, then after each item below it, one place for each item. Choosing
/// a place puts the item in that place's row, so the row chosen becomes
/// the item's own place, "Leave … Here": what a move did shows where it
/// was chosen, at every text size, and a repeat there changes nothing
/// (docs/DECISIONS.md, "The Library's question screens"). A phrase's row
/// shows its preview (`PhrasePreview`) and answers to the whole phrase, as
/// its row in the category does, so two phrases that start alike stay two
/// places for VoiceOver and Voice Control (docs/DECISIONS.md, "Large
/// libraries stay responsive"). Pure, so the unit tests and any platform
/// can check it.
nonisolated struct LibraryMovePlace: Equatable, Sendable {
    /// Which side of the item moving a place is on.
    enum Side: Equatable, Sendable {
        /// Above it: the item goes before the one the place names.
        case before
        /// The item's own place.
        case itself
        /// Below it: the item goes after the one the place names.
        case after
    }

    /// One way a place's row can read: its words and picture.
    struct Look: Hashable, Sendable {
        let label: String
        let systemImage: String
    }

    /// How the row reads now.
    let look: Look
    /// Every way the row can read in some order: before and after another
    /// item, since a move can bring that item to either side of the one
    /// moving, or "Leave … Here" for the item's own place. A row keeps
    /// room for all of them, so a move, which changes only which look each
    /// place shows, changes no row's height (`LibraryMovePlaceRow`).
    let looks: [Look]
    /// The item the row names, the same in every order. A long list's page
    /// notes the items it shows by this (`room(onPage:of:turnedTo:)`).
    let item: UUID
    /// The item it goes before; nil goes to the end. The item's own place
    /// names the item stored after it (for a category that can be
    /// Emergency, which this list leaves out), so choosing it keeps the
    /// item where it was when the list was drawn. A place after an item
    /// names the next item in the list.
    let before: UUID?
    let side: Side
    /// The phrase whose whole words the row answers to, beside the
    /// preview it shows; nil for a category.
    private let phrase: Phrase?

    private struct Phrase: Equatable, Sendable {
        let text: String
        let preview: String
    }

    /// The words the row shows.
    var label: String { look.label }
    var systemImage: String { look.systemImage }

    /// The item's own place. Choosing it is a move like any other, to where
    /// the item is shown: it changes nothing, unless a move chosen just
    /// before it has not saved yet, which it then undoes, so the last
    /// choice stands (docs/DECISIONS.md, "Large libraries stay responsive").
    var isItself: Bool { side == .itself }

    /// The words VoiceOver and Voice Control use: the label, with a phrase
    /// whole (`HomePhraseLabel.accessibleText`). Worked out when a row
    /// asks, since it reads the whole phrase: a long category's Move
    /// question builds only the page of rows that shows (docs/DECISIONS.md,
    /// "Long lists show a page at a time").
    var accessibilityLabel: String {
        guard let phrase else { return label }
        return Self.words(side, HomePhraseLabel.accessibleText(phrase.text, visible: phrase.preview))
    }

    /// The places a phrase can go in its own category, or none if it is
    /// no longer in the library.
    static func places(movingPhrase id: UUID, in library: LibrarySnapshot) -> [LibraryMovePlace] {
        guard let location = library.location(ofPhrase: id) else { return [] }
        let phrases = library.categories[location.category].phrases
        return places(moving: id, among: phrases.map { phrase in
            Sibling(id: phrase.id, shown: PhrasePreview.text(phrase.text), text: phrase.text, isPhrase: true)
        }, storedAfter: follower(of: id, in: phrases.map(\.id)))
    }

    /// The places an everyday category can go among the others, or none
    /// if it is no longer in the library. Emergency has its own control.
    static func places(movingCategory id: UUID, in library: LibrarySnapshot) -> [LibraryMovePlace] {
        let everyday = library.categories.filter { !$0.isEmergency }
        return places(
            moving: id, among: everyday.map { Sibling(id: $0.id, shown: $0.name, text: $0.name, isPhrase: false) },
            storedAfter: follower(of: id, in: library.categories.map(\.id))
        )
    }

    /// The looks a page of a long Move question keeps hidden room for
    /// beyond the places it shows (docs/DECISIONS.md, "Long lists show a
    /// page at a time"). The rows on a page are all as tall as its
    /// tallest (`LibraryEqualRowsLayout`). A move within the page keeps
    /// the same items on it, but a move from another page brings the item
    /// in and pushes one item to the next page, which could change the
    /// tallest and move every row under the look just activated. So the
    /// page keeps room for the item's own look while the item is on
    /// another page, and for both looks of every item it showed when it
    /// was turned to that a move has since pushed off it: the looks a page
    /// shows or keeps room for are the same before and after every move.
    /// The page the question opens on, which holds the item, keeps none,
    /// and no page keeps more than two looks, so the room costs the same
    /// at any length.
    /// - Parameters:
    ///   - shown: the places the page shows, numbered in `places`.
    ///   - turnedTo: the items the page showed when it was turned to, or
    ///     when the question opened on it.
    static func room(onPage shown: Range<Int>, of places: [LibraryMovePlace], turnedTo: Set<UUID>) -> [Look] {
        places.indices.filter { !shown.contains($0) }.flatMap { index in
            let place = places[index]
            return place.isItself || turnedTo.contains(place.item) ? place.looks : []
        }
    }

    /// Whether Previous or Next Places can turn to `page` now: the list
    /// has it, and no change of the library is waiting to save
    /// (`LibraryModel.isSaving`). A page notes its items when it is turned
    /// to (`room`), and the places stay as they were until a change saves,
    /// so a turn before then would note the items from before it, such as
    /// a move just chosen on another page; when that lands, an item the
    /// page never noted could come onto it with no room kept, and its look
    /// could make every row taller under the look just activated. Both
    /// turns dim until it has saved, as the Library's asking rows do
    /// (docs/DECISIONS.md, "Long lists show a page at a time").
    static func canTurn(to page: Int, of pages: LibraryPages, saving: Bool) -> Bool {
        !saving && page == pages.clamped(page)
    }

    /// The item stored right after `id`, or nil if it is last.
    private static func follower(of id: UUID, in order: [UUID]) -> UUID? {
        guard let index = order.firstIndex(of: id), order.indices.contains(index + 1) else { return nil }
        return order[index + 1]
    }

    private struct Sibling {
        let id: UUID
        let shown: String
        let text: String
        let isPhrase: Bool
    }

    private static func places(moving id: UUID, among siblings: [Sibling], storedAfter follower: UUID?) -> [LibraryMovePlace] {
        guard let moving = siblings.firstIndex(where: { $0.id == id }) else { return [] }
        return siblings.indices.map { index in
            let sibling = siblings[index]
            let side: Side = index < moving ? .before : index == moving ? .itself : .after
            let before: UUID? = switch side {
            case .before: sibling.id
            case .itself: follower
            // The next item in the list, never the one moving, which is
            // above; nil after the last.
            case .after: siblings.indices.contains(index + 1) ? siblings[index + 1].id : nil
            }
            let looks = side == .itself
                ? [look(.itself, sibling.shown)]
                : [look(.before, sibling.shown), look(.after, sibling.shown)]
            return LibraryMovePlace(
                look: look(side, sibling.shown), looks: looks, item: sibling.id, before: before, side: side,
                phrase: sibling.isPhrase ? Phrase(text: sibling.text, preview: sibling.shown) : nil
            )
        }
    }

    private static func look(_ side: Side, _ shown: String) -> Look {
        let picture = switch side {
        case .before: "arrow.up.to.line"
        case .itself: "pin.fill"
        case .after: "arrow.down.to.line"
        }
        return Look(label: words(side, shown), systemImage: picture)
    }

    /// A place's words, naming the item as `name`.
    private static func words(_ side: Side, _ name: String) -> String {
        switch side {
        case .before: String(localized: "Before “\(name)”")
        case .itself: String(localized: "Leave “\(name)” Here")
        case .after: String(localized: "After “\(name)”")
        }
    }
}
