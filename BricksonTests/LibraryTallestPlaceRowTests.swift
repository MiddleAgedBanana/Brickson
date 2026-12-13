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
        // At the End: every picture a place has.
        let places = Array(all.prefix(16)) + all.suffix(1)
        #expect(Set(places.map(\.systemImage)).count == 3, "the places do not show every picture")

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
