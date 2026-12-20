import Foundation

/// The fixed on-screen order of categories and phrases (invariant 8): by
/// stored place, then by words, then by the stable `uuid`, so tied places
/// from a restored or hand-edited backup still give one order that never
/// changes between launches.
///
/// Each item's key is read once, before sorting, never inside a
/// comparison: reading a stored category's or phrase's property costs far
/// more than comparing two values, and a sort compares each item many
/// times (docs/DECISIONS.md, "Large libraries stay responsive").
nonisolated enum DisplayOrder {
    /// What places one item.
    nonisolated struct Key {
        var place: Int
        /// A category's name or a phrase's words.
        var words: String
        var id: UUID
    }

    /// `items` in display order, each beside the key it was placed by.
    static func sorted<Item>(_ items: [Item], key: (Item) -> Key) -> [(item: Item, key: Key)] {
        items.map { (item: $0, key: key($0)) }.sorted { comesFirst($0.key, $1.key) }
    }

    private static func comesFirst(_ lhs: Key, _ rhs: Key) -> Bool {
        if lhs.place != rhs.place { return lhs.place < rhs.place }
        if lhs.words != rhs.words { return lhs.words < rhs.words }
        return lhs.id.uuidString < rhs.id.uuidString
    }
}
