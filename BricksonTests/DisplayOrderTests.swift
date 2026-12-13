import Foundation
import Testing
@testable import Brickson

/// The fixed on-screen order (`DisplayOrder`), which every category and
/// phrase list on Home and in the Library follows (invariant 8).
struct DisplayOrderTests {
    /// One item to order: its key, and a tag that tells equal keys apart.
    private struct Item {
        let tag: Int
        let key: DisplayOrder.Key
    }

    /// The order before `DisplayOrder` existed, read straight from the
    /// items inside every comparison.
    private static func plainlyOrdered(_ items: [Item]) -> [Item] {
        items.sorted { lhs, rhs in
            if lhs.key.place != rhs.key.place { return lhs.key.place < rhs.key.place }
            if lhs.key.words != rhs.key.words { return lhs.key.words < rhs.key.words }
            return lhs.key.id.uuidString < rhs.key.id.uuidString
        }
    }

    /// Items with tied places, tied words, words that differ only in how
    /// an accent is written (Swift's `<` and `!=` treat them as the same
    /// words, so the identity decides), and identities used twice, as a
    /// damaged or hand-edited backup can hold, in a fixed shuffled order.
    private static let items: [Item] = {
        let words = ["Water.", "Help.", "Caf\u{E9}.", "Cafe\u{301}.", "", "Yes."]
        let ids = (0..<7).map { LibraryFixtures.id(900 - $0 * 37) }
        var generator = SplitMix(seed: 2026_12_13)
        return (0..<240).map { tag in
            Item(tag: tag, key: DisplayOrder.Key(
                place: Int(generator.next() % 5) - 1,
                words: words[Int(generator.next() % UInt64(words.count))],
                id: ids[Int(generator.next() % UInt64(ids.count))]
            ))
        }
    }()

    /// Fails if `DisplayOrder` orders anything differently from the
    /// comparison it replaced, ties and repeated identities included: a
    /// different order would move a tile someone reaches for.
    @Test func theOrderIsTheOneBeforeIt() {
        let ordered = DisplayOrder.sorted(Self.items) { $0.key }
        #expect(ordered.map { $0.item.tag } == Self.plainlyOrdered(Self.items).map(\.tag))
        #expect(ordered.map { $0.key.id } == ordered.map { $0.item.key.id })
    }

    /// Fails if a key is read inside the comparisons instead of once for
    /// each item. A key read from a stored phrase costs far more than
    /// comparing two values, and a sort compares each item many times:
    /// Home re-sorting a 500-phrase category that way held the screen
    /// (docs/DECISIONS.md, "Large libraries stay responsive").
    @Test func eachKeyIsReadOnce() {
        var reads = 0
        _ = DisplayOrder.sorted(Self.items) { item in
            reads += 1
            return item.key
        }
        #expect(reads == Self.items.count)
    }
}

/// A small, fixed generator, so the test's order is the same on every run.
private struct SplitMix {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
