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
        #expect(phrases.map(\.before) == [F.id(101), F.id(103), F.id(103), nil])
        #expect(phrases.map(\.isItself) == [false, true, false, false])

        // Emergency is never a place for an everyday category.
        let categories = LibraryMovePlace.places(movingCategory: F.needsID, in: F.library)
        #expect(categories.map(\.before) == [F.basicsID, nil, nil])
        #expect(categories.map(\.isItself) == [false, true, false])
    }

    /// The item's own place names the item stored after it, so choosing
    /// it keeps the item where the list showed it: it changes nothing on
    /// its own, and puts the item back after a move chosen just before it
    /// that has not saved yet, so the last choice stands (docs/DECISIONS.md,
    /// "Large libraries stay responsive"). Fails if it names nothing (the
    /// earlier move would stand) or the next item in the list, which for a
    /// category skips Emergency and so would move the category past it.
    @Test func theItemsOwnPlaceKeepsItWhereTheListShowedIt() throws {
        for category in F.library.categories {
            for phrase in category.phrases {
                let own = try #require(LibraryMovePlace.places(movingPhrase: phrase.id, in: F.library).first { $0.isItself })
                let stay = LibraryEdit.movePhrase(phrase.id, category: category.id, before: own.before)
                #expect(try stay.plan(in: F.library).after == F.library)
            }
            guard !category.isEmergency else { continue }
            let own = try #require(LibraryMovePlace.places(movingCategory: category.id, in: F.library).first { $0.isItself })
            #expect(try LibraryEdit.moveCategory(category.id, before: own.before).plan(in: F.library).after == F.library)
        }

        let phrase = try #require(LibraryMovePlace.places(movingPhrase: F.id(102), in: F.library).first { $0.isItself })
        let phraseAtTheEnd = try LibraryEdit.movePhrase(F.id(102), category: F.basicsID, before: nil).plan(in: F.library).after
        let phraseBack = LibraryEdit.movePhrase(F.id(102), category: F.basicsID, before: phrase.before)
        #expect(try phraseBack.plan(in: phraseAtTheEnd).after == F.library)

        // Basics is stored before Emergency, which the list leaves out.
        let basics = try #require(LibraryMovePlace.places(movingCategory: F.basicsID, in: F.library).first { $0.isItself })
        #expect(basics.before == F.emergencyID)
        let basicsAtTheEnd = try LibraryEdit.moveCategory(F.basicsID, before: nil).plan(in: F.library).after
        #expect(try LibraryEdit.moveCategory(F.basicsID, before: basics.before).plan(in: basicsAtTheEnd).after == F.library)
    }

    /// A long Move question measures every place's words once, by the
    /// item each names, and keeps that height through every move
    /// (`LibraryTallestPlaceRow`). Fails if a move changes the words a
    /// place shows for its item, its picture or which items are named, or
    /// if two places name the same item, which would measure one place's
    /// words in place of another's.
    @Test func aMoveOnlyReordersThePlaces() throws {
        func named(_ places: [LibraryMovePlace]) -> [String] {
            places.map { "\($0.item?.uuidString ?? "end") \($0.systemImage) \($0.label)" }.sorted()
        }
        for moving in F.basics.phrases.map(\.id) {
            let places = LibraryMovePlace.places(movingPhrase: moving, in: F.library)
            #expect(Set(places.map(\.item)).count == places.count)
            for place in places {
                let moved = try LibraryEdit.movePhrase(moving, category: F.basicsID, before: place.before)
                    .plan(in: F.library).after
                #expect(named(LibraryMovePlace.places(movingPhrase: moving, in: moved)) == named(places))
            }
        }
        for moving in [F.basicsID, F.needsID, F.friendsID] {
            let places = LibraryMovePlace.places(movingCategory: moving, in: F.libraryOfFour)
            #expect(Set(places.map(\.item)).count == places.count)
            for place in places {
                let moved = try LibraryEdit.moveCategory(moving, before: place.before).plan(in: F.libraryOfFour).after
                #expect(named(LibraryMovePlace.places(movingCategory: moving, in: moved)) == named(places))
            }
        }
    }

    /// Fails if an item that is no longer in the library is offered
    /// places, which would move something else.
    @Test func aMissingItemHasNoPlaces() {
        #expect(LibraryMovePlace.places(movingPhrase: F.id(999), in: F.library).isEmpty)
        #expect(LibraryMovePlace.places(movingCategory: F.id(999), in: F.library).isEmpty)
    }
}
