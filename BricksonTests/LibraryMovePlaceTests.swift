import Foundation
import Testing
@testable import Brickson

/// The places the Move question offers (`LibraryMovePlace`): one for each
/// item, the place chosen becoming the item's own (docs/DECISIONS.md, "The
/// Library's question screens"); a row shows a phrase's preview and
/// answers to the whole phrase (docs/DECISIONS.md, "Large libraries stay
/// responsive").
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
        // Above the phrase moving, then below it.
        for moving in [F.id(111), F.id(101)] {
            let places = LibraryMovePlace.places(movingPhrase: moving, in: Self.alike)
            let alike = places.filter { [F.id(110), F.id(111)].contains($0.item) && !$0.isItself }
            let other = try #require(places.first { $0.item == F.id(102) })
            for place in alike + [other] {
                #expect(place.accessibilityLabel.hasPrefix(moving == F.id(111) ? "Before “" : "After “"))
            }
            guard alike.count == 2 else { continue }
            let (morning, dinner) = (alike[0], alike[1])
            // The rows show the same start, so only the labels tell them apart.
            #expect(morning.label == dinner.label)
            #expect(morning.label.hasSuffix("…”"))
            #expect(morning.accessibilityLabel != dinner.accessibilityLabel)
            #expect(morning.accessibilityLabel.contains(Self.start + "in the morning."))
            #expect(dinner.accessibilityLabel.contains(Self.start + "after dinner."))
        }
        // The item's own place reads it whole too.
        let own = try #require(LibraryMovePlace.places(movingPhrase: F.id(110), in: Self.alike).first { $0.isItself })
        #expect(own.accessibilityLabel == "Leave “\(Self.start)in the morning.” Here")
    }

    /// Fails if a phrase that fits its preview reads differently to
    /// VoiceOver than on screen, or if a category's name is changed.
    @Test func shortWordsReadTheSameToEveryone() {
        for place in LibraryMovePlace.places(movingPhrase: F.id(102), in: F.library)
            + LibraryMovePlace.places(movingCategory: F.needsID, in: F.library) {
            #expect(place.label == place.accessibilityLabel)
        }
    }

    /// One place for each item, in Home's order: before each item above
    /// the one moving, the item's own place, then after each item below
    /// it (docs/DECISIONS.md, "The Library's question screens"). Fails if
    /// the places stop following Home's order or lose the item's own
    /// place; if a place below the item goes before the item it names, or
    /// one more place is offered at the end, as when every place went
    /// before its item; or if a place after a category goes before
    /// Emergency instead of the next everyday category.
    @Test func placesFollowHomesOrder() {
        let phrases = LibraryMovePlace.places(movingPhrase: F.id(102), in: F.library)
        #expect(phrases.map(\.label) == ["Before “Hello.”", "Leave “Thank you.” Here", "After “Goodbye.”"])
        #expect(phrases.map(\.systemImage) == ["arrow.up.to.line", "pin.fill", "arrow.down.to.line"])
        #expect(phrases.map(\.item) == [F.id(101), F.id(102), F.id(103)])
        #expect(phrases.map(\.before) == [F.id(101), F.id(103), nil])
        #expect(phrases.map(\.isItself) == [false, true, false])

        // Emergency is never a place for an everyday category. Basics is
        // stored before it, so Basics' own place names it, and a place
        // after Needs goes before Friends, the next everyday category.
        let categories = LibraryMovePlace.places(movingCategory: F.basicsID, in: F.libraryOfFour)
        #expect(categories.map(\.label) == ["Leave “Basics” Here", "After “Needs”", "After “Friends”", "After “Trips”"])
        #expect(categories.map(\.before) == [F.emergencyID, F.friendsID, F.tripsID, nil])
        let needs = LibraryMovePlace.places(movingCategory: F.needsID, in: F.library)
        #expect(needs.map(\.label) == ["Before “Basics”", "Leave “Needs” Here"])
        #expect(needs.map(\.before) == [F.basicsID, nil])
    }

    /// The place a person chooses becomes the item's own place, whichever
    /// way the item moves: the row they chose then reads "Leave … Here",
    /// so what the move did shows where they chose it at every text size,
    /// where one place can fill the screen, and the control under a held
    /// look changes nothing if it repeats (docs/DECISIONS.md, "The
    /// Library's question screens"). Fails if a place below the item goes
    /// before the item it names, as every place did: a move down then put
    /// the item a row above the one chosen, which read as before, so at
    /// the largest text nothing on screen changed. Fails too if a place
    /// is offered at the end apart from the last item's, or if a move
    /// changes how many places there are.
    @Test func thePlaceChosenBecomesTheItemsOwnPlace() throws {
        for moving in F.basics.phrases.map(\.id) {
            let places = LibraryMovePlace.places(movingPhrase: moving, in: F.library)
            #expect(places.count == F.basics.phrases.count)
            for (row, place) in places.enumerated() {
                let moved = try LibraryEdit.movePhrase(moving, category: F.basicsID, before: place.before)
                    .plan(in: F.library).after
                let now = LibraryMovePlace.places(movingPhrase: moving, in: moved)
                #expect(now.count == places.count)
                #expect(now.firstIndex { $0.isItself } == row, "\(place.label) put the phrase in another row: \(now.map(\.label))")
            }
        }
        // Emergency is stored between Basics and Needs, and the list
        // leaves it out.
        for moving in [F.basicsID, F.needsID, F.friendsID, F.tripsID] {
            let places = LibraryMovePlace.places(movingCategory: moving, in: F.libraryOfFour)
            #expect(places.count == 4)
            for (row, place) in places.enumerated() {
                let moved = try LibraryEdit.moveCategory(moving, before: place.before).plan(in: F.libraryOfFour).after
                let now = LibraryMovePlace.places(movingCategory: moving, in: moved)
                #expect(now.count == places.count)
                #expect(now.firstIndex { $0.isItself } == row, "\(place.label) put the category in another row: \(now.map(\.label))")
            }
        }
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

    /// Every place keeps room for each way its row can read: for another
    /// item, before it and after it, since a move can bring that item to
    /// either side of the one moving; for the item's own place, "Leave …
    /// Here". A move changes which of them each place shows, never what
    /// its row keeps room for, so every row keeps its height through every
    /// move (`LibraryMovePlaceRow`). Fails if a place's looks follow which
    /// side of the item it is on, if a place shows a look it keeps no room
    /// for, or if two places name the same item, which a long list's page
    /// would take for one (`LibraryMovePlace.room`).
    @Test func aMoveKeepsRoomForEveryLook() throws {
        func rooms(_ places: [LibraryMovePlace]) -> [String] {
            places.map { place in
                "\(place.item.uuidString) " + place.looks.map { "\($0.systemImage) \($0.label)" }.joined(separator: " | ")
            }.sorted()
        }
        func check(_ places: [LibraryMovePlace]) {
            #expect(Set(places.map(\.item)).count == places.count)
            for place in places {
                #expect(place.looks.contains(place.look), "\(place.label) shows a look it keeps no room for")
                #expect(place.looks.count == (place.isItself ? 1 : 2))
            }
        }
        for moving in F.basics.phrases.map(\.id) {
            let places = LibraryMovePlace.places(movingPhrase: moving, in: F.library)
            check(places)
            for place in places {
                let moved = try LibraryEdit.movePhrase(moving, category: F.basicsID, before: place.before)
                    .plan(in: F.library).after
                #expect(rooms(LibraryMovePlace.places(movingPhrase: moving, in: moved)) == rooms(places))
            }
        }
        for moving in [F.basicsID, F.needsID, F.friendsID] {
            let places = LibraryMovePlace.places(movingCategory: moving, in: F.libraryOfFour)
            check(places)
            for place in places {
                let moved = try LibraryEdit.moveCategory(moving, before: place.before).plan(in: F.libraryOfFour).after
                #expect(rooms(LibraryMovePlace.places(movingCategory: moving, in: moved)) == rooms(places))
            }
        }
    }

    /// Fails if an item that is no longer in the library is offered
    /// places, which would move something else.
    @Test func aMissingItemHasNoPlaces() {
        #expect(LibraryMovePlace.places(movingPhrase: F.id(999), in: F.library).isEmpty)
        #expect(LibraryMovePlace.places(movingCategory: F.id(999), in: F.library).isEmpty)
    }

    /// A long category's Move question shows a page of places, every row
    /// as tall as the page's tallest, and a move from another page brings
    /// the item in and pushes one item off (docs/DECISIONS.md, "Long lists
    /// show a page at a time"). For every short category, page size,
    /// phrase, page and chain of two moves on the page: the looks the page
    /// shows or keeps room for (`LibraryMovePlace.room`) are the same
    /// after each move as when the page was turned to, so no row changes
    /// height under the look; the page the question opens on keeps no
    /// extra room; and no page keeps more than two looks. Fails if the
    /// room leaves out the item's own look while it is on another page,
    /// or the looks of an item a move pushed off the page; or if it keeps
    /// room for places the page never showed, whose cost would grow with
    /// the category.
    @Test func aMoveFromAnotherPageKeepsThePagesHeight() throws {
        func looks(_ shown: Range<Int>, _ places: [LibraryMovePlace], _ room: [LibraryMovePlace.Look]) -> Set<LibraryMovePlace.Look> {
            Set(shown.flatMap { places[$0].looks } + room)
        }
        for count in 1...7 {
            let phrases = (0..<count).map { LibrarySnapshot.Phrase(id: F.id(1000 + $0), text: "Phrase \($0 + 1).") }
            var category = F.basics
            category.phrases = phrases
            let library = LibrarySnapshot(categories: [category, F.emergency])
            for rowsPerPage in 1...3 {
                let pages = LibraryPages(rows: count, rowsPerPage: rowsPerPage)
                for moving in phrases.map(\.id) {
                    let places = LibraryMovePlace.places(movingPhrase: moving, in: library)
                    let own = try #require(places.firstIndex { $0.isItself })
                    for page in 0..<pages.count {
                        let shown = pages.rows(of: page)
                        let turnedTo = Set(shown.map { places[$0].item })
                        let room = LibraryMovePlace.room(onPage: shown, of: places, turnedTo: turnedTo)
                        #expect(room.isEmpty == (page == pages.page(holding: own)))
                        let start = looks(shown, places, room)
                        for first in shown {
                            let moved = try LibraryEdit.movePhrase(moving, category: F.basicsID, before: places[first].before)
                                .plan(in: library).after
                            let then = LibraryMovePlace.places(movingPhrase: moving, in: moved)
                            let thenRoom = LibraryMovePlace.room(onPage: shown, of: then, turnedTo: turnedTo)
                            #expect(looks(shown, then, thenRoom) == start, "\(count) phrases, \(rowsPerPage) a page, to row \(first)")
                            #expect(thenRoom.count <= 2)
                            for second in shown {
                                let again = try LibraryEdit.movePhrase(moving, category: F.basicsID, before: then[second].before)
                                    .plan(in: moved).after
                                let now = LibraryMovePlace.places(movingPhrase: moving, in: again)
                                let nowRoom = LibraryMovePlace.room(onPage: shown, of: now, turnedTo: turnedTo)
                                #expect(looks(shown, now, nowRoom) == start, "\(count) phrases, \(rowsPerPage) a page, to rows \(first), \(second)")
                                #expect(nowRoom.count <= 2)
                            }
                        }
                    }
                }
            }
        }
    }

    /// A page notes the items it shows when it is turned to, and keeps
    /// room for those a move pushes off it (`LibraryMovePlace.room`). A
    /// turn while a change waits to save, such as a move just chosen on
    /// another page, would note them from the places before it: when it
    /// lands, an item the page never noted comes onto it, and its look can
    /// make every row taller under the look just activated. So Previous
    /// and Next Places wait until nothing is saving (docs/DECISIONS.md,
    /// "Long lists show a page at a time"). Fails if a turn can be made
    /// while a change is saving, or if a turn to a page the list has is
    /// refused once none is, or one to a page it does not have is allowed.
    @Test func aTurnWaitsUntilNothingIsSaving() {
        for rows in [0, 1, 3, 4, 7] {
            let pages = LibraryPages(rows: rows, rowsPerPage: 3)
            for page in -1...pages.count {
                let onTheList = (0..<pages.count).contains(page)
                #expect(LibraryMovePlace.canTurn(to: page, of: pages, saving: false) == onTheList, "\(rows) rows, page \(page)")
                #expect(!LibraryMovePlace.canTurn(to: page, of: pages, saving: true), "\(rows) rows, page \(page), saving")
            }
        }
    }
}
