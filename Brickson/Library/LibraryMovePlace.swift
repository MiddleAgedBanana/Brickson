import Foundation

/// One place the Move question offers for a phrase or a category, in
/// Home's order: before each other item, the item's own place, then the
/// end. A phrase's row shows its preview (`PhrasePreview`) and answers to
/// the whole phrase, as its row in the category does, so two phrases that
/// start alike stay two places for VoiceOver and Voice Control
/// (docs/DECISIONS.md, "Large libraries stay responsive"). Pure, so the
/// unit tests and any platform can check it.
nonisolated struct LibraryMovePlace: Equatable, Sendable {
    /// The words the row shows.
    let label: String
    let systemImage: String
    /// The item the row names, the same in every order: the item it goes
    /// before, or for the item's own place the item itself; nil at the
    /// end. A long list measures its rows by this, so a move only
    /// reorders what was measured (`LibraryTallestPlaceRow`).
    let item: UUID?
    /// The item it goes before; nil goes to the end. The item's own place
    /// names the item stored after it (for a category that can be
    /// Emergency, which this list leaves out), so choosing it keeps the
    /// item where it was when the list was drawn.
    let before: UUID?
    /// The item's own place. Choosing it is a move like any other, to where
    /// the item is shown: it changes nothing, unless a move chosen just
    /// before it has not saved yet, which it then undoes, so the last
    /// choice stands (docs/DECISIONS.md, "Large libraries stay responsive").
    let isItself: Bool
    /// The phrase whose whole words the row answers to, beside the
    /// preview it shows; nil for a category or the end.
    private let phrase: Phrase?

    private struct Phrase: Equatable, Sendable {
        let text: String
        let preview: String
    }

    /// The words VoiceOver and Voice Control use: the label, with a phrase
    /// whole (`HomePhraseLabel.accessibleText`). Worked out when a row
    /// asks, since it reads the whole phrase: a long category's Move
    /// question builds only the rows that show (docs/DECISIONS.md, "Large
    /// libraries stay responsive").
    var accessibilityLabel: String {
        guard let phrase else { return label }
        let whole = HomePhraseLabel.accessibleText(phrase.text, visible: phrase.preview)
        return isItself ? String(localized: "Leave “\(whole)” Here") : String(localized: "Before “\(whole)”")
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
        guard siblings.contains(where: { $0.id == id }) else { return [] }
        var places = siblings.map { sibling in
            let phrase = sibling.isPhrase ? Phrase(text: sibling.text, preview: sibling.shown) : nil
            return sibling.id == id
                ? LibraryMovePlace(
                    label: String(localized: "Leave “\(sibling.shown)” Here"),
                    systemImage: "pin.fill", item: sibling.id, before: follower, isItself: true, phrase: phrase
                )
                : LibraryMovePlace(
                    label: String(localized: "Before “\(sibling.shown)”"),
                    systemImage: "arrow.up.to.line", item: sibling.id, before: sibling.id, isItself: false, phrase: phrase
                )
        }
        places.append(LibraryMovePlace(
            label: String(localized: "At the End"),
            systemImage: "arrow.down.to.line", item: nil, before: nil, isItself: false, phrase: nil
        ))
        return places
    }
}
