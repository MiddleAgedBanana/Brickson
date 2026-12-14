import SwiftUI
import Testing
@testable import Brickson

/// The stand-in that sizes a long Move question's rows
/// (`LibraryTallestPlaceRow`): a long list builds only the rows that show,
/// and every row takes the stand-in's height, so the stand-in must be
/// exactly as tall as the tallest row would be (docs/DECISIONS.md, "Large
/// libraries stay responsive").
struct LibraryTallestPlaceRowTests {
    /// Fails if the stand-in is ever shorter than a place's own row, which
    /// would leave that row's words no room, or taller than the tallest,
    /// which would make every row taller than any needs: at the narrowest
    /// width Settings has, a phone's and a tablet's, and at every text
    /// size, for places of every picture with the tallest words a place
    /// can show.
    @Test func theStandInIsExactlyAsTallAsTheTallestRow() throws {
        let library = LaunchOptions.largestBackup(from: try StarterLibrary.bundled())
        let basics = try #require(library.categories.first)
        let first = try #require(basics.phrases.first)
        let all = LibraryMovePlace.places(movingPhrase: first.id, in: library)
        // Its own place, Basics' other starter phrases, the phrases slowest
        // to draw that follow them, phrases as long as a phrase can be, and
        // the last: between them, every picture a place can take, since
        // each keeps room for its look before the item moving as well as
        // after it.
        let places = Array(all.prefix(16)) + all.suffix(1)
        #expect(
            Set(places.flatMap { $0.looks.map(\.systemImage) }).count == 3,
            "the places cannot take every picture"
        )

        for width in [288.0, 370, 700] {
            for size in DynamicTypeSize.allCases {
                let tallest = places.map { place in
                    Self.height(of: LibraryMovePlaceRow(place: place) {}, width: width, size: size)
                }.max() ?? 0
                let standIn = Self.height(of: LibraryTallestPlaceRow(places: places), width: width, size: size)
                #expect(tallest > SettingsMetrics.rowHeight, "\(width) wide at \(size): no place's words decide its height")
                #expect(
                    abs(standIn - tallest) <= 0.5,
                    "\(width) wide at \(size): the stand-in is \(standIn) tall, the tallest row \(tallest)"
                )
            }
        }
    }

    /// Fails if a place's row stops keeping room for its other look
    /// (`LibraryMovePlaceRow`): one item's place reads Before “…” above the
    /// item moving and After “…” below it, and a move that brings it from
    /// one side to the other changes only its words, so its height must
    /// not change, or every row below it would move. Also fails if the two
    /// looks never differ in height on their own at any width and text
    /// size it measures, since then it could not tell the room from no
    /// room.
    @Test func aPlaceIsAsTallOnEitherSideOfTheItemMoving() throws {
        let library = LaunchOptions.largestBackup(from: try StarterLibrary.bundled())
        let basics = try #require(library.categories.first)
        let first = try #require(basics.phrases.first)
        let last = try #require(basics.phrases.last)
        // The same 15 phrases, each after the first phrase while it moves
        // and before the last while that one moves.
        let after = Array(LibraryMovePlace.places(movingPhrase: first.id, in: library)[1...15])
        let before = Array(LibraryMovePlace.places(movingPhrase: last.id, in: library)[1...15])
        #expect(after.map(\.item) == before.map(\.item))
        #expect(after.allSatisfy { $0.systemImage == "arrow.down.to.line" })
        #expect(before.allSatisfy { $0.systemImage == "arrow.up.to.line" })

        var looksDiffer = false
        for width in [288.0, 370, 700] {
            for size in DynamicTypeSize.allCases {
                for (below, above) in zip(after, before) {
                    let rows = [below, above].map { place in
                        Self.height(of: LibraryMovePlaceRow(place: place) {}, width: width, size: size)
                    }
                    #expect(
                        abs(rows[0] - rows[1]) <= 0.5,
                        "\(width) wide at \(size): a place is \(rows[0]) tall after the item moving, \(rows[1]) before it"
                    )
                    if !looksDiffer {
                        // The row as it would be with no room for its
                        // other look.
                        let bare = [below, above].map { place in
                            Self.height(of: Button {} label: {
                                SettingsRowLabel(text: Text(verbatim: place.label), systemImage: place.systemImage)
                            }.settingsRowStyle(), width: width, size: size)
                        }
                        looksDiffer = abs(bare[0] - bare[1]) > 0.5
                    }
                }
            }
        }
        #expect(looksDiffer, "no place's two looks differ in height, so this test cannot fail")
    }

    /// The height SwiftUI lays `view` out at, `width` wide, at the text
    /// size `size`, with all the room it wants.
    private static func height(of view: some View, width: CGFloat, size: DynamicTypeSize) -> CGFloat {
        let sized = view
            .frame(width: width)
            .fixedSize(horizontal: false, vertical: true)
            .dynamicTypeSize(size)
        return UIHostingController(rootView: sized).sizeThatFits(in: CGSize(width: width, height: 100_000)).height
    }
}
