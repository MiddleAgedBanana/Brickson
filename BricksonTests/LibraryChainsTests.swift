import Foundation
import Testing
@testable import Brickson

/// The Library's screens as the chain engine scores them (`LibraryChains`),
/// on modelled frames: a phone's content, rows 64 points tall and 16 apart,
/// and the question screens placed by `LibraryQuestionPlace` from the row
/// that asked. The UI tests score the frames the running app draws.
struct LibraryChainsTests {
    /// The content's top leading corner, in the window, under the safety
    /// bar and the navigation bar.
    private static let content = CGPoint(x: 16, y: 180)
    private static let width: CGFloat = 358
    private static let visibleHeight: CGFloat = 640
    private static let backToTalking = CGRect(x: 16, y: 50, width: 358, height: 60)
    private static let back = CGRect(x: 16, y: 120, width: 44, height: 44)

    /// A row of a screen, in the window, after the line kept for results.
    private static func row(_ index: Int) -> CGRect {
        CGRect(x: content.x, y: content.y + 38 + 80 * CGFloat(index), width: width, height: 64)
    }

    private static let bar: [(name: String, frame: CGRect)] = [
        (LibraryChains.backToTalking, backToTalking), (LibraryChains.back, back),
    ]

    private static let library: [(name: String, frame: CGRect)] = bar + [
        (LibraryChains.emergencyRow, row(0)),
        ("libraryCategory0", row(1)), ("libraryCategory1", row(2)), ("libraryCategory2", row(3)), ("libraryCategory3", row(4)),
        (LibraryChains.addCategory, row(5)),
    ]

    /// A category whose lower phrase rows lie under Edit Phrase's last
    /// row, Delete Phrase, with Change Picture and Rename after them.
    private static func category(phrases: Int) -> [(name: String, frame: CGRect)] {
        bar + [(LibraryChains.addPhrase, row(0))]
            + (0..<phrases).map { ("libraryPhrase\($0)", row($0 + 1)) }
            + [(LibraryChains.changePicture, row(phrases + 1)), (LibraryChains.rename, row(phrases + 2))]
    }

    /// Edit Phrase: the field keeps four lines at the top, and Delete
    /// Phrase is the last control. The field is not a button; the UI test
    /// reads it on its own.
    private static let field = CGRect(x: 28, y: 192, width: 334, height: 112)
    private static let save = CGRect(x: 16, y: 336, width: 358, height: 64)
    private static let movePhraseRow = CGRect(x: 16, y: 454, width: 358, height: 64)
    private static let deletePhraseRow = CGRect(x: 16, y: 534, width: 358, height: 64)
    private static let editor: [(name: String, frame: CGRect)] = bar + [
        (LibraryChains.phraseField, field), (LibraryChains.save, save),
        (LibraryChains.movePhraseRow, movePhraseRow), (LibraryChains.deletePhraseRow, deletePhraseRow),
    ]

    /// A question opened from `row`, in the window: the way back and the
    /// choices where `LibraryQuestionPlace` puts them, full rows unless
    /// `columns` makes them a grid of 64-point squares, and the words.
    private static func question(
        from row: CGRect, isLast: Bool = false, choices: [String], columns: Int = 1
    ) -> (controls: [(name: String, frame: CGRect)], words: CGRect) {
        let inContent = row.offsetBy(dx: -content.x, dy: -content.y)
        let lines = CGFloat((choices.count + columns - 1) / columns)
        let place = LibraryQuestionPlace(
            row: inContent, rowIsLast: isLast, width: width, visibleHeight: visibleHeight,
            backHeight: { _ in 64 }, wordsHeight: { _ in 66 }, choicesHeight: { _ in 80 * lines - 16 },
            spacing: 16, rowHeight: 64
        )
        let toWindow = { (frame: CGRect) in frame.offsetBy(dx: content.x, dy: content.y) }
        let choices = choices.enumerated().map { index, name in
            let frame = columns == 1
                ? CGRect(x: 0, y: place.choicesTop + 80 * CGFloat(index), width: width, height: 64)
                : CGRect(x: 80 * CGFloat(index % columns), y: place.choicesTop + 80 * CGFloat(index / columns), width: 64, height: 64)
            return (name, toWindow(frame))
        }
        return (bar + [(LibraryChains.wayBack, toWindow(place.back))] + choices, toWindow(place.words))
    }

    private static let pictures = ["libraryPicture-heart.fill", "libraryPicture-star.fill", "libraryPicture-house.fill", "libraryPicture-bed.double.fill"]

    private static func map(
        deletePhrase: [(name: String, frame: CGRect)], pictureColumns: Int = 1, phrases: Int = 5
    ) -> (map: ChainMap, unknown: [String]) {
        let delete = question(from: deletePhraseRow, isLast: true, choices: [LibraryChains.deleteForGood])
        let move = question(from: movePhraseRow, choices: (0..<7).map { "libraryMovePlace\($0)" })
        let picture = question(from: row(phrases + 1), choices: pictures, columns: pictureColumns)
        return LibraryChains.map(
            LibraryChains.Screens(
                library: library, categoryRow: "libraryCategory0", category: category(phrases: phrases),
                editor: editor,
                deletePhrase: deletePhrase,
                movePhrase: move.controls,
                picture: picture.controls,
                words: [LibraryChains.deletePhrase: delete.words, LibraryChains.movePhrase: move.words, LibraryChains.picture: picture.words]
            ),
            closingOnto: "Home"
        )
    }

    /// Fails if a held look, after any choice on the Library's screens or
    /// resting on a question's words, deletes, moves or changes something
    /// it did not choose: the way back takes the asking row's place, the
    /// words sit beside it, the choices start well below both, and Delete
    /// for Good dims in place once it has deleted.
    @Test func noHeldLookChangesTheLibrary() {
        let modelled = Self.map(
            deletePhrase: Self.question(from: Self.deletePhraseRow, isLast: true, choices: [LibraryChains.deleteForGood]).controls
        )
        #expect(modelled.unknown == [])
        let hazards = modelled.map.hazards(from: LibraryChains.starts(in: modelled.map))
        #expect(ChainFinding.findings(in: hazards).map(\.description) == [])
        #expect(LibraryChains.starts(in: modelled.map).contains { $0.chosen == nil }, "no start rests on a question's words")
    }

    /// The last Library row leads to recovery after selecting a file.
    /// Fails if a held look can Add while reading or paging, if a part
    /// whose Add has answered is not scored with Add dimmed in place, or if
    /// moving Add under Restore would go undetected.
    @Test func recoveryScoresTheAskingRowWordsAndEveryPart() {
        let restore = Self.row(7)
        let question = Self.question(
            from: restore, isLast: true,
            choices: [LibraryChains.previousPart, LibraryChains.addPart, LibraryChains.nextPart]
        )
        var screens = LibraryChains.Screens(
            library: Self.library + [(LibraryChains.export, Self.row(6)), (LibraryChains.restore, restore)],
            categoryRow: "libraryCategory0", category: nil,
            recovery: question.controls, words: [LibraryChains.recovery: question.words]
        )
        let model = LibraryChains.map(screens, closingOnto: "Home")
        #expect(model.unknown.isEmpty)
        let starts = LibraryChains.starts(in: model.map)
        for (state, answered) in zip(LibraryChains.recoveryStates, LibraryChains.recoveryAnswered) {
            #expect(starts.contains { $0.state == state && $0.restingOn == LibraryChains.words })
            #expect(starts.contains { $0.state == state && $0.chosen?.name == LibraryChains.addPart })
            #expect(starts.contains { $0.state == answered && $0.restingOn == LibraryChains.words })
            let add = { (state: String) in model.map.states[state]?.first { $0.name == LibraryChains.addPart } }
            #expect(add(state)?.effect == .changesData)
            #expect(add(state)?.leadsTo == answered)
            #expect(add(answered)?.effect == ChainEffect.nothing)
        }
        #expect(model.map.hazards(from: starts).isEmpty)

        screens.recovery = Self.bar + [
            (LibraryChains.wayBack, Self.row(0)), (LibraryChains.addPart, restore),
        ]
        let unsafe = LibraryChains.map(screens, closingOnto: "Home").map
        #expect(unsafe.hazards(from: LibraryChains.starts(in: unsafe)).contains {
            $0.start.chosen?.name == LibraryChains.restore && $0.hazard?.control.name == LibraryChains.addPart
        })
    }

    /// A long category's second page and its Move question's, each under
    /// its line with Previous and Next above the rows (docs/DECISIONS.md,
    /// "Long lists show a page at a time"). Fails if the chains do not
    /// know the paging rows, which the UI tests would report as unknown on
    /// a long category, or if turning a page is scored as anything but
    /// staying on the screen with every control where it was; or if a
    /// held look after any choice, Previous and Next included, moves a
    /// phrase nobody chose.
    @Test func turningAPageChangesNothing() throws {
        let category = Self.bar + [
            (LibraryChains.addPhrase, Self.row(0)),
            (LibraryChains.previousPhrases, Self.row(1)), (LibraryChains.nextPhrases, Self.row(2)),
        ] + (64..<69).map { ("libraryPhrase\($0)", Self.row($0 - 61)) }
        let move = Self.question(
            from: Self.movePhraseRow,
            choices: [LibraryChains.previousPlaces, LibraryChains.nextPlaces] + (64..<69).map { "libraryMovePlace\($0)" }
        )
        let modelled = LibraryChains.map(
            LibraryChains.Screens(
                library: Self.library, categoryRow: "libraryCategory0", category: category, editor: Self.editor,
                movePhrase: move.controls, words: [LibraryChains.movePhrase: move.words]
            ),
            closingOnto: "Home"
        )
        #expect(modelled.unknown == [])
        for (state, names) in [
            (LibraryChains.category, [LibraryChains.previousPhrases, LibraryChains.nextPhrases]),
            (LibraryChains.movePhrase, [LibraryChains.previousPlaces, LibraryChains.nextPlaces]),
        ] {
            for name in names {
                let control = try #require(modelled.map.states[state]?.first { $0.name == name })
                #expect(control.effect == .navigates)
                #expect(control.leadsTo == nil)
            }
        }
        let starts = LibraryChains.starts(in: modelled.map)
        #expect(starts.contains { $0.chosen?.name == LibraryChains.nextPlaces })
        #expect(modelled.map.hazards(from: starts).isEmpty)
    }

    /// The same screens with Delete for Good where Delete Phrase was, and
    /// the way back at the top. Fails if the surface could not see the
    /// hazard the placement prevents: a look still resting where Delete
    /// Phrase was deletes the phrase.
    @Test func deleteForGoodUnderTheAskingRowIsFound() {
        let top = CGRect(x: Self.content.x, y: Self.content.y, width: Self.width, height: 64)
        let modelled = Self.map(deletePhrase: Self.bar + [
            (LibraryChains.wayBack, top), (LibraryChains.deleteForGood, Self.deletePhraseRow),
        ])
        let hazards = modelled.map.hazards(from: LibraryChains.starts(in: modelled.map))
        #expect(hazards.contains { LibraryChains.kind(of: $0) == .changesTheLibrary && $0.hazard?.control.name == LibraryChains.deleteForGood })
    }

    /// Delete for Good under the way back and its words, though Delete
    /// Phrase is Edit Phrase's last control, with a category long enough
    /// to have phrase rows level with it. Fails if the surface could not
    /// see why its choice goes above: a phrase row lower than Delete Phrase
    /// opens the editor, the look under Delete Phrase meets it, and then
    /// meets Delete for Good, deleting a phrase nobody chose.
    @Test func deleteForGoodUnderALastRowIsFound() {
        let modelled = Self.map(
            deletePhrase: Self.question(from: Self.deletePhraseRow, choices: [LibraryChains.deleteForGood]).controls, phrases: 7
        )
        let hazards = modelled.map.hazards(from: LibraryChains.starts(in: modelled.map))
        #expect(hazards.contains { LibraryChains.kind(of: $0) == .changesTheLibrary && $0.hazard?.control.name == LibraryChains.deleteForGood })
    }

    /// Change Picture's pictures as a grid of 64-point squares under the way
    /// back and its words. Fails if the surface could not see why they are
    /// rows as wide as it: by the nearest centre, a look resting on the
    /// words' lower leading corner meets the first picture, not the way
    /// back.
    @Test func picturesNarrowerThanTheWayBackAreFound() {
        let modelled = Self.map(
            deletePhrase: Self.question(from: Self.deletePhraseRow, isLast: true, choices: [LibraryChains.deleteForGood]).controls,
            pictureColumns: 4
        )
        let hazards = modelled.map.hazards(from: LibraryChains.starts(in: modelled.map))
        #expect(hazards.contains { LibraryChains.kind(of: $0) == .changesTheLibrary && $0.hazard?.state == LibraryChains.picture })
    }

    /// A look over Edit Phrase's field meets the field, which only puts the
    /// cursor in its words. Fails if the field is reported as a control the
    /// surface does not know, or scored as anything but changing nothing.
    @Test func thePhraseFieldChangesNothing() {
        let modelled = Self.map(
            deletePhrase: Self.question(from: Self.deletePhraseRow, isLast: true, choices: [LibraryChains.deleteForGood]).controls
        )
        #expect(modelled.unknown == [])
        let field = modelled.map.states[LibraryChains.editor]?.first { $0.name == LibraryChains.phraseField }
        #expect(field?.effect == .nothing)
        #expect(field?.leadsTo == nil)
    }

    /// Fails if a control the surface does not know is scored as harmless
    /// instead of reported.
    @Test func anUnknownControlIsReported() {
        let screens = LibraryChains.Screens(
            library: Self.library + [("somethingNew", Self.row(6))], categoryRow: "libraryCategory0", category: nil
        )
        #expect(LibraryChains.map(screens, closingOnto: "Home").unknown == ["somethingNew on \(LibraryChains.library)"])
    }

    // MARK: - Looks where a row shows

    /// A look is scored only where a control shows, from the navigation
    /// bar's foot to the scroll view's (docs/DECISIONS.md, "The Library's
    /// question screens"), on a Library scrolled so that one row lies
    /// wholly under the bar, one shows only its lower part with its centre
    /// under the bar, one shows whole, and the last reaches past the foot
    /// and the window. Fails if a look on a covered part or past the foot
    /// is scored or goes unreported, if the half-covered row loses the
    /// looks across the part that shows, if the row that shows whole or a
    /// control in the bar loses any look, or if a look outside the window
    /// is kept.
    @Test func aLookIsScoredOnlyWhereARowShows() {
        let band = (Self.content.y - 16)...(Self.content.y + Self.visibleHeight + 16)
        let window = CGRect(x: 0, y: 0, width: 390, height: 844)
        let covered = CGRect(x: 16, y: 20, width: 358, height: 64)
        let half = CGRect(x: 16, y: 90, width: 358, height: 128)
        let whole = Self.row(1)
        let last = CGRect(x: 16, y: 800, width: 358, height: 80)
        let map = LibraryChains.map(
            LibraryChains.Screens(
                library: Self.bar + [
                    ("libraryCategory0", covered), ("libraryCategory1", half), (LibraryChains.addCategory, whole),
                    (LibraryChains.restore, last),
                ],
                categoryRow: "libraryCategory0", category: nil
            ),
            closingOnto: "Home"
        ).map
        let every = LibraryChains.starts(in: map)
        let (scored, unproven) = LibraryChains.starts(in: map, showing: band, in: window)
        func looks(_ starts: [ChainStart], choosing name: String) -> [CGPoint] {
            starts.filter { $0.chosen?.name == name }.map(\.look)
        }

        for name in [LibraryChains.back, LibraryChains.backToTalking, LibraryChains.addCategory] {
            #expect(looks(scored, choosing: name) == looks(every, choosing: name), "\(name)")
            #expect(looks(unproven, choosing: name) == [], "\(name)")
        }
        #expect(looks(scored, choosing: "libraryCategory0") == [])
        #expect(looks(unproven, choosing: "libraryCategory0") == looks(every, choosing: "libraryCategory0"))

        let shownHalf = CGRect(x: 16, y: band.lowerBound, width: 358, height: half.maxY - band.lowerBound)
        #expect(looks(scored, choosing: "libraryCategory1") == ChainEngine.looks(across: shownHalf))
        #expect(looks(unproven, choosing: "libraryCategory1") == looks(every, choosing: "libraryCategory1").filter { $0.y < band.lowerBound })
        #expect(looks(unproven, choosing: "libraryCategory1").contains(CGPoint(x: half.midX, y: half.midY)))

        let shownLast = CGRect(x: 16, y: last.minY, width: 358, height: band.upperBound - last.minY)
        #expect(looks(scored, choosing: LibraryChains.restore) == ChainEngine.looks(across: shownLast))
        #expect(looks(unproven, choosing: LibraryChains.restore) == looks(every, choosing: LibraryChains.restore).filter {
            $0.y > band.upperBound && $0.y < window.maxY
        })
        #expect(looks(unproven, choosing: LibraryChains.restore).contains(CGPoint(x: last.midX, y: last.midY)))
        #expect(!looks(unproven, choosing: LibraryChains.restore).contains { $0.y == last.maxY - 0.5 })

        #expect(scored.allSatisfy { band.contains($0.look.y) || [LibraryChains.back, LibraryChains.backToTalking].contains($0.chosen?.name) })
        #expect(unproven.allSatisfy { !band.contains($0.look.y) && window.contains($0.look) })
    }

    // MARK: - Restore at every scroll, on CI's frames

    /// Home on the iPhone 17 in portrait at the largest text size, as CI
    /// drew it with Basics showing (run 49168677474, at `ef94888`).
    private static let homeLargestText: [(name: String, frame: CGRect)] = [
        ("Yes", CGRect(x: 16, y: 286, width: 110, height: 79)), ("No", CGRect(x: 134, y: 286, width: 110, height: 79)),
        ("Emergency", CGRect(x: 252, y: 286, width: 134, height: 79)),
        ("getAttention", CGRect(x: 252, y: 373, width: 134, height: 79)), ("Again", CGRect(x: 16, y: 373, width: 228, height: 79)),
        ("phrases", CGRect(x: 252, y: 70, width: 134, height: 99)), ("type", CGRect(x: 252, y: 177, width: 134, height: 99)),
        ("Basics", CGRect(x: 134, y: 462, width: 122, height: 77)), ("Needs", CGRect(x: 264, y: 462, width: 122, height: 77)),
        ("Conversation", CGRect(x: 16, y: 547, width: 122, height: 77)), ("Feelings", CGRect(x: 146, y: 547, width: 122, height: 77)),
        ("settings", CGRect(x: 276, y: 547, width: 110, height: 77)),
    ] + [634, 720, 806].flatMap { y in
        [16, 142, 268].map { x in ("phraseTile", CGRect(x: x, y: y, width: 118, height: 78)) }
    }.dropLast()

    /// Settings in the same run: the content under the navigation bar, a
    /// gutter below the bar's foot and above the scroll view's, Back and
    /// Back to Talking, Restore from a Backup's height, and the Recover
    /// question's three choices.
    private static let largestTextContent = CGRect(x: 16, y: 257, width: 370, height: 432)
    private static let largestTextBar: [(name: String, frame: CGRect)] = [
        (LibraryChains.backToTalking, CGRect(x: 252, y: 70, width: 134, height: 99)),
        (LibraryChains.back, CGRect(x: 16, y: 187, width: 44, height: 44)),
    ]
    private static let restoreHeight: CGFloat = 209.66666666666663
    private static let recoveryChoices: [(name: String, height: CGFloat)] = [
        (LibraryChains.previousPart, 144.66666666666697), (LibraryChains.addPart, 144.66666666666697),
        (LibraryChains.nextPart, 79.66666666666697),
    ]

    /// The Library with Restore's top at `top` in the window, the Recover
    /// question placed from Restore where it showed, and Home. The rows
    /// above Restore are left out: where one of them would be nearer a look
    /// than Restore, that look chose it and nothing more, so leaving them
    /// out only adds chains. The part's words run on far past the foot of
    /// what shows (CI drew the first choice 6,053 points down).
    private static func restore(at top: CGFloat, home: ChainMap, atRest: String) -> ChainMap {
        let content = Self.largestTextContent
        let restore = CGRect(x: content.minX, y: top, width: content.width, height: Self.restoreHeight)
        let place = LibraryQuestionPlace(
            row: restore.offsetBy(dx: -content.minX, dy: -content.minY), rowIsLast: true,
            width: content.width, visibleHeight: content.height,
            backHeight: { _ in Self.restoreHeight }, wordsHeight: { _ in 5_000 },
            choicesHeight: { _ in Self.recoveryChoices.map(\.height).reduce(0, +) + 32 },
            spacing: 16, rowHeight: 64
        )
        let toWindow = { (frame: CGRect) in frame.offsetBy(dx: content.minX, dy: content.minY) }
        var choiceTop = place.choicesTop
        var choices: [(name: String, frame: CGRect)] = []
        for (name, height) in Self.recoveryChoices {
            choices.append((name, toWindow(CGRect(x: 0, y: choiceTop, width: content.width, height: height))))
            choiceTop += height + 16
        }
        let screens = LibraryChains.Screens(
            library: Self.largestTextBar + [(LibraryChains.restore, restore)], categoryRow: "libraryCategory0", category: nil,
            recovery: Self.largestTextBar + [(LibraryChains.wayBack, toWindow(place.back))] + choices,
            words: [LibraryChains.recovery: toWindow(place.words)]
        )
        return home.merging(LibraryChains.map(screens, closingOnto: atRest).map)
    }

    /// Restore from a Backup on the iPhone 17 at the largest text size, at
    /// every half point of the Library's scroll that shows at least a point
    /// of it, with a backup that opens in parts. Restore is the Library's
    /// last content, so the furthest it scrolls is to a gutter above the
    /// screen's foot. Fails if Restore can then reach under the navigation
    /// bar, if any look on it, scored or not, ends in speech, or if a
    /// scored one ends in any hazard. With the line Restore keeps for what
    /// it did under it, as before, the Library scrolled on until Restore's
    /// centre lay under the bar, and a look there reached Home's No
    /// through the Recover question's Back to Talking (docs/DECISIONS.md,
    /// "Exporting and restoring a backup"): this fails on that layout.
    @Test func noLookOnRestoreEndsInSpeechAtAnyScroll() {
        let categories = ["Basics", "Needs", "Conversation", "Feelings"]
        guard let frames = HomeChains.frames(from: Self.homeLargestText, categories: categories) else {
            Issue.record("Home is missing a control")
            return
        }
        let home = HomeChains.map(frames)
        let atRest = HomeChains.name(of: HomeChains.atRest(categoryCount: categories.count), categories: categories)
        let content = Self.largestTextContent
        let band = (content.minY - 16)...(content.maxY + 16)
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let atTheEnd = content.maxY - Self.restoreHeight
        #expect(atTheEnd >= band.lowerBound, "Restore reaches under the bar at the Library's end: \(atTheEnd)")
        var positions = 0
        var findings: [String] = []
        for top in stride(from: atTheEnd, through: band.upperBound - 1, by: 0.5) {
            let map = Self.restore(at: top, home: home, atRest: atRest)
            let (scored, unproven) = LibraryChains.starts(in: map, showing: band, in: window)
            findings += ChainFinding.findings(in: map.hazards(from: scored)).map { "Restore at \(top): \($0)" }
            let onRestore = (scored + unproven).filter { $0.chosen?.name == LibraryChains.restore }
            if map.chains(from: onRestore).contains(where: { LibraryChains.kind(of: $0) == .closesUnderTheLook }) {
                findings.append("Restore at \(top): a look on it ends in speech")
            }
            positions += 1
        }
        #expect(positions > 400)
        #expect(findings == [])
    }
}
