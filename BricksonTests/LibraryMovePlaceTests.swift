import Foundation
import Testing
@testable import Brickson

/// The places the Move question offers (`LibraryMovePlace`): a row shows
/// a phrase's preview and answers to the whole phrase (docs/DECISIONS.md,
/// "Large libraries stay responsive").
struct LibraryMovePlaceTests {
    private typealias F = LibraryFixtures

    private static let start = String(repeating: "Please open the window a little ", count: 5)

    /// Basics with two phrases whose first 120 characters match.
    private static var alike: LibrarySnapshot {
        var library = F.library
        library.categories[0].phrases += [
            .init(id: F.id(110), text: start + "in the morning."),
            .init(id: F.id(111), text: start + "after dinner."),
        ]
        return library
    }

    /// Fails if a destination's accessibility label is cut like its
    /// preview: VoiceOver and Voice Control would offer two places with
    /// the same name.
    @Test func phrasesThatStartAlikeStayDistinctForVoiceOver() throws {
        let places = LibraryMovePlace.places(movingPhrase: F.id(101), in: Self.alike)
        let morning = try #require(places.first { $0.before == F.id(110) })
        let dinner = try #require(places.first { $0.before == F.id(111) })
        // The rows show the same start, so only the labels tell them apart.
        #expect(morning.label == dinner.label)
        #expect(morning.label.hasSuffix("…”"))
        #expect(morning.accessibilityLabel != dinner.accessibilityLabel)
        #expect(morning.accessibilityLabel.contains(Self.start + "in the morning."))
        #expect(dinner.accessibilityLabel.contains(Self.start + "after dinner."))
    }

    /// Fails if a phrase that fits its preview reads differently to
    /// VoiceOver than on screen, or if a category's name is changed.
    @Test func shortWordsReadTheSameToEveryone() {
        for place in LibraryMovePlace.places(movingPhrase: F.id(102), in: F.library)
            + LibraryMovePlace.places(movingCategory: F.needsID, in: F.library) {
            #expect(place.label == place.accessibilityLabel)
        }
    }

    /// Fails if the places stop following Home's order, lose the item's
    /// own place, or leave out the end.
    @Test func placesFollowHomesOrder() {
        let phrases = LibraryMovePlace.places(movingPhrase: F.id(102), in: F.library)
        #expect(phrases.map(\.before) == [F.id(101), nil, F.id(103), nil])
        #expect(phrases.map(\.isItself) == [false, true, false, false])

        // Emergency is never a place for an everyday category.
        let categories = LibraryMovePlace.places(movingCategory: F.needsID, in: F.library)
        #expect(categories.map(\.before) == [F.basicsID, nil, nil])
        #expect(categories.map(\.isItself) == [false, true, false])
    }

    /// Fails if an item that is no longer in the library is offered
    /// places, which would move something else.
    @Test func aMissingItemHasNoPlaces() {
        #expect(LibraryMovePlace.places(movingPhrase: F.id(999), in: F.library).isEmpty)
        #expect(LibraryMovePlace.places(movingCategory: F.id(999), in: F.library).isEmpty)
    }
}
