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
    /// The words VoiceOver and Voice Control use: the same, with each
    /// phrase whole (`HomePhraseLabel.accessibleText`).
    let accessibilityLabel: String
    let systemImage: String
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

    /// The places a phrase can go in its own category, or none if it is
    /// no longer in the library.
    static func places(movingPhrase id: UUID, in library: LibrarySnapshot) -> [LibraryMovePlace] {
        guard let location = library.location(ofPhrase: id) else { return [] }
        let phrases = library.categories[location.category].phrases
        return places(moving: id, among: phrases.map { phrase in
            let preview = PhrasePreview.text(phrase.text)
            return Sibling(id: phrase.id, shown: preview, spoken: HomePhraseLabel.accessibleText(phrase.text, visible: preview))
        }, storedAfter: follower(of: id, in: phrases.map(\.id)))
    }

    /// The places an everyday category can go among the others, or none
    /// if it is no longer in the library. Emergency has its own control.
    static func places(movingCategory id: UUID, in library: LibrarySnapshot) -> [LibraryMovePlace] {
        let everyday = library.categories.filter { !$0.isEmergency }
        return places(
            moving: id, among: everyday.map { Sibling(id: $0.id, shown: $0.name, spoken: $0.name) },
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
        let spoken: String
    }

    private static func places(moving id: UUID, among siblings: [Sibling], storedAfter follower: UUID?) -> [LibraryMovePlace] {
        guard siblings.contains(where: { $0.id == id }) else { return [] }
        var places = siblings.map { sibling in
            sibling.id == id
                ? LibraryMovePlace(
                    label: String(localized: "Leave “\(sibling.shown)” Here"),
                    accessibilityLabel: String(localized: "Leave “\(sibling.spoken)” Here"),
                    systemImage: "pin.fill", before: follower, isItself: true
                )
                : LibraryMovePlace(
                    label: String(localized: "Before “\(sibling.shown)”"),
                    accessibilityLabel: String(localized: "Before “\(sibling.spoken)”"),
                    systemImage: "arrow.up.to.line", before: sibling.id, isItself: false
                )
        }
        let end = String(localized: "At the End")
        places.append(LibraryMovePlace(label: end, accessibilityLabel: end, systemImage: "arrow.down.to.line", before: nil, isItself: false))
        return places
    }
}
