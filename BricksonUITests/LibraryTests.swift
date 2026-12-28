import UIKit
import XCTest

/// The Library in Settings, driven in the running app (docs/DECISIONS.md,
/// "The Library in Settings", "The Library's question screens",
/// "Exporting and restoring a backup"): phrases and categories changed and
/// seen on Home, the everyday categories kept between three and four, a
/// backup restored, Apple's audit on each screen, and the chain engine
/// scoring every screen's frames (`LibraryChains`).
///
/// The system's file picker cannot be driven by a UI test, so the restore
/// test launches with `--restore-sample-backup`, which opens a sample
/// backup in its place (`LaunchOptions.sampleBackup(from:)`). The share
/// sheet is left to the device checks (docs/HANDOFF.md, *Checks that need
/// a real device*).
final class LibraryTests: XCTestCase {
    /// Home's controls that keep their place in every state, as in
    /// `SettingsOnHomeTests`. The category names are copied from
    /// Brickson/Resources/StarterPhrases.json.
    private static let fixedOnHome = [
        "Yes", "No", "Emergency", "Again", "getAttention", "phrases", "type", "settings",
        "Basics", "Needs", "Conversation", "Feelings",
    ]
    private static let everydayCategories = ["Basics", "Needs", "Conversation", "Feelings"]
    /// How many phrases each category of the largest backup holds: the most
    /// a category can (`LibraryRules.mostPhrasesInACategory`, copied, since
    /// a test target cannot read the app's code).
    private static let fullCategory = 500

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: Phrases

    /// Fails if a phrase added in the Library is not saved with its words,
    /// if the phrase, its change or its move does not reach Home while the
    /// app stays open, if Keep Phrase does not take Delete Phrase's place,
    /// if Delete for Good, Edit Phrase's last row's question, is not above
    /// it, if Delete for Good does not dim in place once it has deleted, if
    /// the deleted phrase is still on Home, or if the phrase added, or its
    /// change, is lost when the app closes. It opens the app again after
    /// each Back with the keyboard up (`goBackWithTheKeyboardUp`), so each
    /// edit is looked for on Home before that: a new launch reads Home's
    /// phrases afresh, and would hide an edit that never reached it.
    @MainActor
    func testAPhraseIsAddedChangedMovedAndDeleted() throws {
        // The long idle limits: typing and saving take longer than the
        // 3-second test limit, and a reset part way would lose the screen.
        var app = launchedApp(idleLimits: .long)
        openBasics(in: app)

        // Add. Save leaves the keyboard up, ready for the next phrase, and
        // a person goes back with it up.
        open("libraryAddPhrase", leaving: "libraryAddPhrase", in: app)
        waitToAppear(app.keyboards.firstMatch, "New Phrase did not open the keyboard")
        app.typeText("Please open the door.")
        app.buttons["librarySave"].tap()
        waitForLine("libraryEditorResult", saying: "Added “Please open the door.” to Basics.", in: app)
        goBackWithTheKeyboardUp(to: "Basics", in: app) {
            waitToAppear(phraseRow("Please open the door.", in: app), "the added phrase has no row in Basics")
            closeSettings(in: app)
            waitToAppear(homeTile("Please open the door.", in: app), "Home does not show the added phrase")
        }

        // Change.
        app = launchedApp(storage: .kept, idleLimits: .long)
        openBasics(in: app)
        let added = phraseRow("Please open the door.", in: app)
        waitToAppear(added, "the added phrase was lost when the app closed")
        added.tap()
        waitToAppear(app.navigationBars["Edit Phrase"], "the phrase's row did not open its editor")
        replaceWords(in: field("libraryPhraseField", in: app), with: "Please close the door.", deleting: 21, in: app)
        app.buttons["librarySave"].tap()
        waitForLine("libraryEditorResult", saying: "Saved.", in: app)
        goBackWithTheKeyboardUp(to: "Basics", in: app) {
            waitToAppear(phraseRow("Please close the door.", in: app), "Basics does not show the changed words")
            closeSettings(in: app)
            waitToAppear(homeTile("Please close the door.", in: app), "Home does not show the changed words")
            XCTAssertFalse(homeTile("Please open the door.", in: app).exists, "Home still has the words before the change")
        }

        // Move it first, from its editor opened again. With the keyboard up
        // after Save, Move Phrase lay under the keyboard on CI's phone, and
        // XCUITest scrolled it into view as it tapped, so its frame read
        // before the tap was not where it was chosen (2026-11-05).
        app = launchedApp(storage: .kept, idleLimits: .long)
        openBasics(in: app)
        let changed = phraseRow("Please close the door.", in: app)
        waitToAppear(changed, "the changed words were lost when the app closed")
        changed.tap()
        waitToAppear(app.navigationBars["Edit Phrase"], "the changed phrase's row did not open its editor")
        let moveRow = app.buttons["libraryMovePhrase"]
        waitToAppear(moveRow, "Move Phrase does not show as Edit Phrase opens")
        XCTAssertTrue(moveRow.isHittable, "Move Phrase does not show as Edit Phrase opens")
        let moveFrame = moveRow.frame
        moveRow.tap()
        let wayBack = app.buttons["libraryWayBack"]
        waitToAppear(wayBack, "Move Phrase did not ask")
        expectInRowsPlace(wayBack, row: moveFrame, "Leave It Here is not in Move Phrase's place", in: app)
        app.buttons["libraryMovePlace0"].tap()
        waitForLine("libraryQuestionResult", saying: "Moved.", in: app)
        // The place chosen now reads as the phrase's own, where it was
        // chosen.
        XCTAssertEqual(
            app.buttons["libraryMovePlace0"].label, "Leave “Please close the door.” Here",
            "the place chosen does not show where the phrase went"
        )
        wayBack.tap()
        waitToAppear(app.buttons["libraryDeletePhrase"], "Leave It Here did not go back")

        // Delete asks, with Keep Phrase in Delete Phrase's place.
        let deleteRow = app.buttons["libraryDeletePhrase"]
        XCTAssertTrue(deleteRow.isHittable, "Delete Phrase does not show under Move Phrase")
        let deleteFrame = deleteRow.frame
        deleteRow.tap()
        waitToAppear(wayBack, "Delete Phrase did not ask")
        expectInRowsPlace(wayBack, row: deleteFrame, "Keep Phrase is not in Delete Phrase's place", in: app)
        let deleteForGood = app.buttons["libraryDeleteForGood"]
        XCTAssertLessThanOrEqual(
            deleteForGood.frame.maxY, wayBack.frame.minY - 64,
            "Delete for Good at \(deleteForGood.frame) is not a row clear above Keep Phrase at \(wayBack.frame)"
        )
        wayBack.tap()
        waitToAppear(app.navigationBars["Edit Phrase"], "Keep Phrase did not go back")

        // Home shows the change, first.
        closeSettings(in: app)
        app.buttons["Basics"].tap()
        waitToAppear(homeTile("Please close the door.", in: app), "Home does not show the changed phrase")
        XCTAssertEqual(firstTile(in: app), "Please close the door.", "the moved phrase is not Home's first in Basics")

        // Delete for Good.
        openLibrary(in: app)
        open("libraryCategory0", leaving: "libraryAddCategory", in: app)
        phraseRow("Please close the door.", in: app).tap()
        waitToAppear(app.navigationBars["Edit Phrase"], "the phrase's row did not open its editor")
        app.buttons["libraryDeletePhrase"].tap()
        waitToAppear(deleteForGood, "Delete Phrase did not ask")
        let place = deleteForGood.frame
        deleteForGood.tap()
        waitForLine("libraryQuestionResult", saying: "Deleted the phrase.", in: app)
        waitUntil(deleteForGood, "isEnabled == false", "Delete for Good did not dim once it had deleted")
        expectSameFrame(deleteForGood.frame, place, "Delete for Good moved after deleting")
        waitUntil(wayBack, "label == 'Done'", "Keep Phrase did not read Done after the delete")
        wayBack.tap()
        waitToAppear(app.navigationBars["Basics"], "Done did not return to Basics")
        waitForLine("libraryResult", saying: "Deleted the phrase.", in: app)
        XCTAssertFalse(phraseRow("Please close the door.", in: app).exists, "Basics still has the deleted phrase")

        closeSettings(in: app)
        app.buttons["Basics"].tap()
        waitToAppear(app.buttons["Yes"], "Home did not come back")
        XCTAssertFalse(homeTile("Please close the door.", in: app).exists, "Home still shows the deleted phrase")
    }

    /// Fails if a phrase with the name of a control one activation away is
    /// saved, if another that a control answers to is refused or
    /// changed, if nothing says so as it is saved, if the keyboard stays
    /// up while a line carries a note, a wide word's or a renamed
    /// category's included (it covers the line at the largest text on a
    /// phone), if the keyboard going moves Move Phrase, or if Apple's audit
    /// finds anything with the note showing or with the field focused,
    /// where it reported no description before the field carried its label
    /// (docs/DECISIONS.md, "Phrases named like Home's controls"). The room
    /// the line keeps is checked by
    /// `LibraryNameCollisionTests.editPhrasesLineKeepsRoomForBothNotes`.
    /// The audit with the field focused waits for the keyboard's suggestion
    /// bar to show its words, opening New Phrase again once if the first
    /// showing has none, and the test fails if it still has none
    /// (docs/DECISIONS.md, "Tests", 2026-11-17).
    @MainActor
    func testAPhraseNamedLikeAControlIsSavedWithANote() throws {
        let note = "Another button on Home answers to these words too, so Voice Control may ask which one is meant."
        let app = launchedApp(idleLimits: .long)
        openLibrary(in: app)
        open("libraryCategory0", leaving: "libraryAddCategory", in: app)
        waitToAppear(app.navigationBars["Basics"], "Basics did not open")

        open("libraryAddPhrase", leaving: "libraryAddPhrase", in: app)
        waitToAppear(app.keyboards.firstMatch, "New Phrase did not open the keyboard")

        // The audit below meets Apple's suggestion bar with its words: on a
        // simulator whose keyboard has never shown, the bar can stay empty
        // for the whole first showing, and only showing it again fills it.
        // A name that is refused puts the keyboard away before Back.
        waitForKeyboardSuggestions(in: app, context: "New Phrase") {
            app.typeText("Help")
            app.buttons["librarySave"].tap()
            waitForLine("libraryEditorResult", saying: "already answers to this", in: app)
            waitUntil(app.keyboards.firstMatch, "exists == false", "the keyboard stayed up with the reason on New Phrase")
            back(to: "Basics", in: app)
            open("libraryAddPhrase", leaving: "libraryAddPhrase", in: app)
            waitToAppear(app.keyboards.firstMatch, "New Phrase did not open the keyboard again")
        }

        // Get Attention's name stays its own; the keyboard goes so the
        // reason can be read.
        app.typeText("Help")
        try audit(app, "New Phrase, its field focused")
        app.buttons["librarySave"].tap()
        waitForLine("libraryEditorResult", saying: "already answers to this", in: app)
        waitUntil(app.keyboards.firstMatch, "exists == false", "the keyboard stayed up with the reason on New Phrase")
        replaceWords(in: field("libraryPhraseField", in: app), with: "Stop.", deleting: 4, in: app)
        app.buttons["librarySave"].tap()
        waitForLine("libraryEditorResult", saying: "Added “Stop.” to Basics. \(note)", in: app)
        waitUntil(app.keyboards.firstMatch, "exists == false", "the keyboard stayed up with the note on New Phrase")
        try audit(app, "New Phrase, with the note")
        back(to: "Basics", in: app)

        let added = phraseRow("Stop.", in: app)
        waitToAppear(added, "the phrase has no row in Basics, as it was typed")
        added.tap()
        waitToAppear(app.navigationBars["Edit Phrase"], "the phrase's row did not open its editor")
        replaceWords(in: field("libraryPhraseField", in: app), with: "Again!", deleting: 5, in: app)
        let moveRow = app.buttons["libraryMovePhrase"]
        waitToAppear(moveRow, "Edit Phrase has no Move Phrase")
        let place = moveRow.frame
        app.buttons["librarySave"].tap()
        waitForLine("libraryEditorResult", saying: "Saved. \(note)", in: app)
        waitUntil(app.keyboards.firstMatch, "exists == false", "the keyboard stayed up with the note on Edit Phrase")
        expectSameFrame(moveRow.frame, place, "the keyboard going moved Move Phrase")
        back(to: "Basics", in: app)

        // A wide word's note puts the keyboard away too.
        open("libraryAddPhrase", leaving: "libraryAddPhrase", in: app)
        waitToAppear(app.keyboards.firstMatch, "New Phrase did not open the keyboard")
        app.typeText("I'm uncomfortable.")
        app.buttons["librarySave"].tap()
        waitForLine("libraryEditorResult", saying: "A word in it is wider", in: app)
        waitUntil(app.keyboards.firstMatch, "exists == false", "the keyboard stayed up with the wide word's note")
        back(to: "Basics", in: app)

        // So does Rename's, here to a name the phrase "Maybe." also has.
        let rename = app.buttons["libraryRename"]
        for _ in 0..<4 where !rename.isHittable {
            app.swipeUp()
        }
        open("libraryRename", leaving: "libraryRename", in: app)
        waitToAppear(app.navigationBars["Rename Category"], "Rename did not open")
        replaceWords(in: field("libraryNameField", in: app), with: "Yes", deleting: 6, in: app)
        app.buttons["librarySave"].tap()
        waitForLine("libraryEditorResult", saying: "A button on Home already has this name", in: app)
        waitUntil(app.keyboards.firstMatch, "exists == false", "the keyboard stayed up with the reason on Rename")
        replaceWords(in: field("libraryNameField", in: app), with: "Maybe", deleting: 3, in: app)
        app.buttons["librarySave"].tap()
        waitForLine("libraryEditorResult", saying: "Saved. \(note)", in: app)
        waitUntil(app.keyboards.firstMatch, "exists == false", "the keyboard stayed up with the note on Rename")
    }

    // MARK: Categories

    /// Fails if Home's room for three or four everyday categories is not
    /// kept (docs/DECISIONS.md, "Three or four everyday categories"), if a
    /// name with a word too wide for Home's category buttons is saved, if
    /// a category added, given a picture and renamed does not reach Home,
    /// or if, with no phrases yet, it is not dimmed there and its screen
    /// does not say how many it needs (docs/DECISIONS.md, "Four phrases in
    /// every category").
    @MainActor
    func testCategoriesStayBetweenThreeAndFour() throws {
        let app = launchedApp(idleLimits: .long)
        openLibrary(in: app)
        XCTAssertFalse(app.buttons["libraryAddCategory"].isEnabled, "Add a Category is on with four categories")

        // Delete Feelings.
        open("libraryCategory3", leaving: "libraryAddCategory", in: app)
        waitToAppear(app.navigationBars["Feelings"], "Feelings did not open")
        app.buttons["libraryDeleteCategory"].tap()
        let deleteForGood = app.buttons["libraryDeleteForGood"]
        waitToAppear(deleteForGood, "Delete Category did not ask")
        deleteForGood.tap()
        waitForLine("libraryQuestionResult", saying: "Deleted “Feelings” and every phrase in it.", in: app)
        let wayBack = app.buttons["libraryWayBack"]
        waitUntil(wayBack, "label == 'Done'", "Keep Category did not read Done after the delete")
        wayBack.tap()
        waitToAppear(app.navigationBars["Phrases and Categories"], "Done did not return to the Library")
        waitForLine("libraryResult", saying: "Deleted “Feelings” and every phrase in it.", in: app)
        XCTAssertTrue(app.buttons["libraryAddCategory"].isEnabled, "Add a Category is off with three categories")

        // Three is the floor.
        open("libraryCategory0", leaving: "libraryAddCategory", in: app)
        let deleteBasics = app.buttons["libraryDeleteCategory"]
        waitToAppear(deleteBasics, "Basics has no Delete Category")
        XCTAssertFalse(deleteBasics.isEnabled, "Delete Category is on with three categories")
        waitForLine("libraryDeleteReason", saying: "Home needs at least three categories besides Emergency", in: app)
        back(to: "Phrases and Categories", in: app)

        // A word too wide for Home's category buttons is refused; a short
        // name opens its new category.
        open("libraryAddCategory", leaving: "libraryAddCategory", in: app)
        waitToAppear(app.keyboards.firstMatch, "New Category did not open the keyboard")
        app.typeText("Entertainment")
        app.buttons["librarySave"].tap()
        waitForLine("libraryEditorResult", saying: "“Entertainment” is too wide for Home's category buttons.", in: app)
        waitUntil(app.keyboards.firstMatch, "exists == false", "the keyboard stayed up with the reason on New Category")
        replaceWords(in: field("libraryNameField", in: app), with: "Outings", deleting: 13, in: app)
        app.buttons["librarySave"].tap()
        waitToAppear(app.navigationBars["Outings"], "a saved category did not open its screen")
        waitForLine("libraryResult", saying: "Added “Outings”.", in: app)
        waitForLine("libraryShortNote", saying: "Home shows “Outings” once it has four phrases.", in: app)
        waitForLine("libraryShortNote", saying: "Add 4 more.", in: app)

        // A picture.
        app.buttons["libraryChangePicture"].tap()
        let heart = app.buttons["libraryPicture-heart.fill"]
        waitToAppear(heart, "Change Picture did not ask")
        heart.tap()
        waitUntil(heart, "isSelected == true", "the chosen picture is not marked")
        app.buttons["libraryWayBack"].tap()
        waitToAppear(app.navigationBars["Outings"], "Keep Picture did not go back")

        // A new name.
        open("libraryRename", leaving: "libraryRename", in: app)
        waitToAppear(app.navigationBars["Rename Category"], "Rename did not open")
        replaceWords(in: field("libraryNameField", in: app), with: "Trips", deleting: 7, in: app)
        app.buttons["librarySave"].tap()
        waitForLine("libraryEditorResult", saying: "Saved.", in: app)
        goBackWithTheKeyboardUp(to: "Trips", in: app) {
            closeSettings(in: app)
            waitToAppear(app.buttons["Trips"], "Home has no button for the new category")
            XCTAssertFalse(app.buttons["Trips"].isEnabled, "Home offers a category with no phrases")
            XCTAssertFalse(app.buttons["Feelings"].exists, "Home still has the deleted category")
        }
    }

    // MARK: Restore

    /// Fails if Cancel does not take Restore from a Backup's place, if the
    /// Library's last row's question does not put its choices above it, if
    /// Add to My Phrases does not bring in exactly the backup's one new
    /// phrase, if what it did is not said just above Restore without
    /// moving it, or if Home does not show the phrase.
    @MainActor
    func testASampleBackupIsAdded() throws {
        let app = launchedApp(arguments: ["--restore-sample-backup"], idleLimits: .long)
        openLibrary(in: app)
        let restore = app.buttons["libraryRestore"]
        waitToAppear(restore, "the Library has no Restore from a Backup")
        for _ in 0..<4 where !restore.isHittable {
            app.swipeUp()
        }
        let restoreFrame = restore.frame
        let gap = restoreGap(in: app)
        restore.tap()
        let wayBack = app.buttons["libraryWayBack"]
        waitToAppear(wayBack, "Restore from a Backup did not ask")
        expectSameFrame(wayBack.frame, restoreFrame, "Cancel is not in Restore from a Backup's place")
        let add = app.buttons["libraryRestoreAdd"]
        XCTAssertLessThanOrEqual(add.frame.maxY, wayBack.frame.minY - 64, "Add to My Phrases at \(add.frame) is not a row clear above Cancel at \(wayBack.frame)")
        attachCapture(app, name: "restore-question")

        add.tap()
        let line = "Added. New categories: 0. New phrases: 1. Nothing was removed or moved."
        waitForLine("libraryQuestionResult", saying: line, in: app)
        waitUntil(add, "isEnabled == false", "Add to My Phrases did not dim once it had added")
        waitUntil(add, "label == 'Added to My Phrases'", "Add to My Phrases did not say it had added")
        let replace = app.buttons["libraryRestoreReplace"]
        XCTAssertEqual(replace.label, "Replace My Phrases", "Replace My Phrases changed its words when Add saved")
        XCTAssertFalse(replace.isEnabled, "Replace My Phrases did not dim once Add had saved")
        waitUntil(wayBack, "label == 'Done'", "Cancel did not read Done after the restore")
        wayBack.tap()
        waitToAppear(app.navigationBars["Phrases and Categories"], "Done did not return to the Library")
        expectLineAboveRestore(saying: line, gap: gap, in: app)

        closeSettings(in: app)
        app.buttons["Basics"].tap()
        waitToAppear(
            app.buttons.matching(NSPredicate(format: "label == %@", "Please open the window.")).firstMatch,
            "Home does not show the restored phrase"
        )
    }

    /// Fails if the Restore question's choices do not say what came of
    /// them, or move as they do: Replace My Phrases must read Phrases
    /// Replaced once it saves, with Add to My Phrases dimmed in its own
    /// words; opened again on the same backup, Add must read Already in
    /// Your Phrases and Replace Phrases Already Match, both dimmed. In
    /// every state each choice reads only the words it shows, draws them
    /// whole, keeps one height (its row holds its longest label), and
    /// every control keeps its place, and the screen passes Apple's audit
    /// (docs/DECISIONS.md, "Exporting and restoring a backup").
    @MainActor
    func testRestoreChoicesSayWhatCameOfThem() async throws {
        try await checkRestoreChoiceLabels(textSize: .large, appearance: .light)
    }

    @MainActor
    func testRestoreChoicesSayWhatCameOfThemAtTheLargestTextInDark() async throws {
        try await checkRestoreChoiceLabels(textSize: .ax5, appearance: .dark)
    }

    @MainActor
    private func checkRestoreChoiceLabels(textSize: UITestTextSize, appearance: UITestAppearance) async throws {
        continueAfterFailure = true
        let app = launchedApp(
            textSize: textSize, appearance: appearance, arguments: ["--restore-sample-backup"], idleLimits: .long
        )
        let setting = "\(textSize.name), \(appearance.rawValue)"
        let add = app.buttons["libraryRestoreAdd"]
        let replace = app.buttons["libraryRestoreReplace"]
        let wayBack = app.buttons[LibraryChains.wayBack]
        let words = app.descendants(matching: .any).matching(identifier: LibraryChains.words).firstMatch
        let controls = [add, replace, wayBack]
        // Relative to the question's words, so a scroll cannot mask a move.
        func positions() -> [CGRect] {
            let top = words.frame.minY
            return controls.map { $0.frame.offsetBy(dx: 0, dy: -top) }
        }

        // First visit: both choices can run.
        openLibrary(in: app)
        openRestore(in: app)
        waitUntil(add, "isEnabled == true", "Add to My Phrases is off for the sample backup (\(setting))")
        var context = "the Restore question, \(setting)"
        expectRestoreChoice(add, reads: "Add to My Phrases", enabled: true, context, in: app)
        expectRestoreChoice(replace, reads: "Replace My Phrases", enabled: true, context, in: app)
        let original = positions()
        let heights = (add: add.frame.height, replace: replace.frame.height)
        try await expectDrawnWhole([add, replace], context, in: app)

        // Replace saves: it says so, Add dims in its own words, Cancel
        // reads Done, and nothing moves.
        replace.tap()
        waitUntil(replace, "label == 'Phrases Replaced'", "Replace My Phrases did not say it had replaced (\(setting))")
        waitUntil(wayBack, "label == 'Done'", "Cancel did not read Done after Replace (\(setting))")
        context = "the Restore question after Replace, \(setting)"
        expectRestoreChoice(replace, reads: "Phrases Replaced", enabled: false, context, in: app)
        expectRestoreChoice(add, reads: "Add to My Phrases", enabled: false, context, in: app)
        for (control, (now, then)) in zip(controls, zip(positions(), original)) {
            expectSameFrame(now, then, "\(control.identifier) moved when Replace saved (\(setting))")
        }
        try await expectDrawnWhole([add, replace], context, in: app)
        try auditTheQuestion(app, context, showing: replace, keeping: controls)
        wayBack.tap()
        waitToAppear(app.navigationBars["Phrases and Categories"], "Done did not return to the Library (\(setting))")

        // Opened again on the same backup: nothing to add, and the phrases
        // already match. Each row as tall as it was: it keeps room for its
        // longest label.
        openRestore(in: app)
        waitUntil(add, "label == 'Already in Your Phrases'", "Add to My Phrases did not say the phrases were there (\(setting))")
        context = "the Restore question opened again, \(setting)"
        expectRestoreChoice(add, reads: "Already in Your Phrases", enabled: false, context, in: app)
        expectRestoreChoice(replace, reads: "Phrases Already Match", enabled: false, context, in: app)
        XCTAssertEqual(wayBack.label, "Cancel", "Opening the question again read Done (\(setting))")
        XCTAssertEqual(add.frame.height, heights.add, accuracy: 0.5, "Add's row changed height with its label (\(setting))")
        XCTAssertEqual(replace.frame.height, heights.replace, accuracy: 0.5, "Replace's row changed height with its label (\(setting))")
        print("RESTORE-ROWS \(setting): Add \(heights.add) points, Replace \(heights.replace) points, in every state")
        try await expectDrawnWhole([add, replace], context, in: app)
        try auditTheQuestion(app, context, showing: replace, keeping: controls)
    }

    /// Fails if adding the largest backup a family can restore in one step
    /// (every category full, every added phrase as long as a phrase can be)
    /// leaves Home slow to answer or a tile out of its place: after it,
    /// Home must show a full category, speak a phrase from it on the first
    /// tap, put every tile it has built, each time the category comes to
    /// rest as it scrolls, where the whole grid would, and switch to
    /// Emergency's full set within the waits of an ordinary library. Before
    /// "Large libraries stay responsive" (docs/DECISIONS.md), Home took
    /// about half a minute to lay out one such category.
    @MainActor
    func testTheLargestBackupLeavesHomeResponsive() throws {
        let app = launchedApp(arguments: ["--restore-largest-backup"], idleLimits: .long)
        addTheBackup(in: app)
        closeSettings(in: app)

        // A full category's first tile, in its starter place, speaks on
        // the first tap.
        app.buttons["Basics"].tap()
        let first = app.buttons.matching(NSPredicate(format: "label == %@", "Maybe.")).firstMatch
        waitToAppear(first, within: .quickResponse, "Home did not show Basics' first phrase")
        let again = app.buttons["Again"]
        XCTAssertFalse(again.isEnabled, "something was spoken before the tap")
        first.tap()
        waitUntil(within: .quickResponse, "Again stayed off after “Maybe.” was tapped") { again.isEnabled }

        // Past 64 phrases Home builds a category's rows as they scroll into
        // view, so each must still sit where the whole grid puts it
        // (invariants 8 and 11): every tile one size and in its lane, rows
        // one pitch apart, each phrase in its own place counted from the
        // first and the short last row in the first lanes, each time the
        // grid comes to rest on its way to the end and back; then the first
        // rows back in their frames, and again after the iPad turns and
        // turns back.
        let top = try settledHomeTiles(in: app, "with Basics' first rows showing")
        XCTAssertLessThan(top.count, Self.fullCategory, "Home built every tile of a full category at once")
        let grid = expectOneGrid(top, "with Basics' first rows showing")
        let gridFrame = app.scrollViews.containing(.button, identifier: "phraseTile").firstMatch.frame
        let shown = top.filter { gridFrame.contains($0.frame) }
        let firstShown = try XCTUnwrap(shown.first, "no tile shows whole in Home's grid \(gridFrame): \(top)")
        let end = try swipeHomeGrid(onward: true, like: grid, in: app, "on the way to the end of Basics") { tiles in
            tiles.contains { $0.number?.place == Self.fullCategory }
        }
        XCTAssertEqual(end.last?.number?.place, Self.fullCategory, "Basics' last phrase is not its last tile: \(end)")
        let back = try swipeHomeGrid(onward: false, like: grid, in: app, "on the way back to the top of Basics") { tiles in
            tiles.contains { $0.words == firstShown.words && $0.frame.minY >= firstShown.frame.minY - 0.5 }
        }
        expectSameTiles(shown, in: back, "after Basics scrolled to its end and back")
        // The iPhone is portrait-only for now (AppBundleTests,
        // theIPhoneIsPortraitOnly), so it has no landscape to check.
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCUIDevice.shared.orientation = .landscapeLeft
            waitUntil("the iPad did not turn to landscape") {
                let window = app.windows.firstMatch.frame
                return window.width > window.height
            }
            expectOneGrid(try settledHomeTiles(in: app, "in landscape"), "with Basics' first rows showing in landscape")
            XCUIDevice.shared.orientation = .portrait
            waitUntil("the iPad did not turn back to portrait") {
                let window = app.windows.firstMatch.frame
                return window.height > window.width
            }
            expectSameTiles(shown, in: try settledHomeTiles(in: app, "back in portrait"), "after the iPad turned and turned back")
        }

        // Emergency switches straight to its full set.
        app.buttons["Emergency"].tap()
        waitToAppear(
            app.buttons.matching(NSPredicate(format: "label == %@", "I need help now.")).firstMatch,
            within: .quickResponse, "Emergency did not show its phrases"
        )
        XCTAssertEqual(firstTile(in: app), "I need help now.", "Emergency's first phrase left its place")
    }

    /// Fails if a full category's screen or the Move question of a phrase
    /// in it shows other than a page of rows at a time, or lets a row
    /// change height or place (docs/DECISIONS.md, "Long lists show a page
    /// at a time"). After the largest backup, Basics' screen must name the
    /// page it shows and build exactly that page's 64 rows, turn through all
    /// eight pages and back with Add a Phrase, Previous Phrases, Next
    /// Phrases and the page's first row in their frames and each end dimmed
    /// (`turnThePhrases`), cross a full page to Rename at its foot and back
    /// with its rows moving only with the finger (`crossThePage`), and keep
    /// its place far down the page while Apple's Dynamic Type check changes
    /// the text size (`keepThePagesPlaceAsTheTextSizeChanges`). Move Phrase
    /// must open on the page holding the phrase, its places one height,
    /// short words or as long as a phrase can be; a move on that page and
    /// one from it onto another page must leave every row where it was,
    /// with the place chosen reading as the phrase's own place, so the
    /// person sees what happened without scrolling; the places of flags
    /// and of family emoji must pass Apple's audit, whose contrast check
    /// excuses only a place whose words hold colour emoji or start under
    /// the navigation bar (docs/DECISIONS.md, "Colour emoji in a person's
    /// words" and "Words under the navigation bar"); and coming back to
    /// Basics must show the page it left. Before pages, the screens built
    /// a long list's rows as they scrolled into view, and a row of the
    /// category lost its place when the text size changed
    /// (docs/log/2026-12-09-backup-resource-budget.md).
    @MainActor
    func testLongListsShowAPageAtATime() throws {
        let app = launchedApp(arguments: ["--restore-largest-backup"], idleLimits: .long)
        addTheBackup(in: app)
        open("libraryCategory0", leaving: "libraryAddCategory", in: app)
        waitToAppear(app.navigationBars["Basics"], "Basics did not open")
        let window = app.windows.firstMatch.frame
        try turnThePhrases(in: app, window: window)
        try crossThePage(1, in: app, window: window)
        try keepThePagesPlaceAsTheTextSizeChanges(in: app, window: window)

        // Move Phrase opens on the page holding the phrase: the second.
        open("libraryPhrase64", leaving: "libraryAddPhrase", in: app)
        waitToAppear(app.navigationBars["Edit Phrase"], "the second page's first phrase did not open its editor")
        let moveRow = app.buttons["libraryMovePhrase"]
        waitToAppear(moveRow, "Move Phrase does not show as Edit Phrase opens")
        moveRow.tap()
        let wayBack = app.buttons["libraryWayBack"]
        waitToAppear(wayBack, "Move Phrase did not ask")
        let secondPage = try expectPlacePage(1, height: nil, in: app, window: window, "as Move Phrase opens")
        let ownPlace = app.buttons["\(LibraryChains.movePlacePrefix)64"]
        XCTAssertTrue(ownPlace.label.hasPrefix("Leave “"), "\(ownPlace.identifier) reads \(ownPlace.label), not the phrase's own place")
        let top = try questionTop(in: app, window: window)
        let wayBackTop = wayBack.frame.minY

        // A move on the page redraws its places in their new order in the
        // same rows, the place chosen now reading as the phrase's own.
        try moveThePhrase(to: 70, in: app, window: window, "on the page it opened on")
        _ = try expectPlacePage(1, height: secondPage, in: app, window: window, "after a move on the page")

        // The page before: the starter phrases and the phrases slowest to
        // draw (`LaunchOptions.largestBackup`), whose lines of emoji make
        // some of the tallest rows. It is turned to where a person turns
        // it, with Previous Places in view: on a phone it starts below
        // what shows (`LibraryQuestionPlace`), so the test brings it in
        // with its own held drags and reads the controls there. A tap on
        // a control out of view makes XCTest scroll it in first, and
        // frames read before that tap would then compare that scroll,
        // not the turn: on the Mac's iPhone 17 simulator the first run
        // of this test failed on 506 points XCTest had scrolled
        // (docs/log/2026-12-09-backup-resource-budget.md, *The Mac's run
        // of the pages*).
        let question = app.scrollViews.containing(.button, identifier: LibraryChains.wayBack).firstMatch
        backToTheTop(of: question, until: wayBack, isAt: wayBackTop, "the Move question")
        try expectQuestionTop(top, in: app, window: window, "after a move and the way back to the top")
        try showWhole(LibraryChains.previousPlaces, in: app, window: window)
        let reached = try questionTop(in: app, window: window)
        app.buttons[LibraryChains.previousPlaces].tap()
        let firstPage = try expectPlacePage(0, height: nil, in: app, window: window, "turned to the first page")
        try expectQuestionTop(reached, in: app, window: window, "turning to the first page")

        try showWhole("\(LibraryChains.movePlacePrefix)8", in: app, window: window)
        _ = try expectBuiltPlacesOfOneHeight(firstPage, in: app, window: window, "with its tallest places showing")
        try expectIconsClearTheirCorner(in: app, corner: wayBack.frame.height / 2)
        // The place of flag emoji is on screen, and no fill gives a flag's
        // red 3:1 (docs/DECISIONS.md, "Colour emoji in a person's words");
        // a place may be under the navigation bar, which fades it
        // (docs/DECISIONS.md, "Words under the navigation bar"). Apple's
        // check reports each on some runs and not others, so the audit
        // passes whether it reports either, both or neither; the
        // question's own colours pass with no exception in
        // `auditTheScreens`, where its places are plain words.
        try auditWhereItStands(
            app, window: window, height: firstPage, "the Move question of a full category", colourEmojiShowing: true,
            listUnderTheBar: true
        )

        // Then the places of family emoji, which the screen with the
        // flags left out on the Mac's iPhone: every kind again, with the
        // same narrow exception, so a person's words of colour emoji are
        // audited on every device.
        let family = "\(LibraryChains.movePlacePrefix)10"
        try showWhole(family, in: app, window: window)
        XCTAssertTrue(
            app.buttons[family].label.contains(where: ColourEmojiContrast.drawsInColour),
            "\(family) shows no colour emoji to audit"
        )
        try auditWhereItStands(
            app, window: window, height: firstPage, "the Move question's places of family emoji", colourEmojiShowing: true,
            listUnderTheBar: true
        )

        // A move from the page after brings the phrase onto this page and
        // pushes its last phrase onto the next, and still moves no row.
        try moveThePhrase(to: 12, in: app, window: window, "from another page")
        _ = try expectPlacePage(0, height: firstPage, in: app, window: window, "after a move from another page")

        // Basics shows the page it left, its rows in the new order.
        backToTheTop(of: question, until: wayBack, isAt: wayBackTop, "the Move question")
        try expectQuestionTop(top, in: app, window: window, "after a move from another page and the way back to the top")
        wayBack.tap()
        waitToAppear(app.navigationBars["Edit Phrase"], "Leave It Here did not return to Edit Phrase")
        back(to: "Basics", in: app)
        try expectPhrasePage(1, in: app, window: window, "back from Move Phrase")
    }

    /// A turn to a page of one row, from Next chosen with only a strip of
    /// its foot showing under the navigation bar: as far down the page as
    /// a person can scroll with Next still in reach, on Basics' screen and
    /// on its Move question. Fails if Add a Phrase, Previous Phrases or
    /// Next Phrases moves on Basics' screen, or Leave It Here, Previous
    /// Places or Next Places on the Move question, or if the point chosen
    /// then lies anywhere but on Next, dimmed, where a repeated activation
    /// does nothing. Before each page kept room under its turns
    /// (`LibraryPages.roomUnderTheTurns`), the screen pulled its list down
    /// to the short page's end, by up to 701 points on the Mac's
    /// simulators, and the point chosen met Add a Phrase or empty space
    /// (docs/log/2026-12-09-backup-resource-budget.md, *A turn to a short
    /// last page*; docs/DECISIONS.md, "Long lists show a page at a time").
    @MainActor
    func testATurnToAOneRowPageMovesNothing() throws {
        let app = launchedApp(arguments: ["--restore-one-past-a-page"], idleLimits: .long)
        addTheBackup(in: app)
        open("libraryCategory0", leaving: "libraryAddCategory", in: app)
        waitToAppear(app.navigationBars["Basics"], "Basics did not open")
        let window = app.windows.firstMatch.frame
        let total = Self.pageSize + 1
        waitToAppear(
            shownText("Phrases 1 through \(Self.pageSize) of \(total).", in: app),
            "Basics does not show the first page of \(total) phrases"
        )
        try turnWithOnlyTheFootShowing(
            of: app.buttons[LibraryChains.nextPhrases], to: "Phrase \(total) of \(total).",
            in: app.scrollViews.containing(.button, identifier: "libraryRename").firstMatch, app: app,
            keeping: ["libraryAddPhrase", LibraryChains.previousPhrases, LibraryChains.nextPhrases], "Basics' screen"
        ) {
            try categoryRows(in: app, window: window)
        }

        // The last page's one phrase opens its Move question on that page.
        // Previous Places, brought into view first, turns to the first page
        // and moves nothing, since the page grows under it; Next Places
        // then turns back as Next Phrases did.
        open("libraryPhrase\(Self.pageSize)", leaving: "libraryAddPhrase", in: app)
        waitToAppear(app.navigationBars["Edit Phrase"], "the last page's phrase did not open its editor")
        let moveRow = app.buttons["libraryMovePhrase"]
        waitToAppear(moveRow, "Move Phrase does not show as Edit Phrase opens")
        moveRow.tap()
        waitToAppear(app.buttons[LibraryChains.wayBack], "Move Phrase did not ask")
        waitToAppear(
            shownText("Place \(total) of \(total).", in: app), "the Move question did not open on the page holding the phrase"
        )
        try showWhole(LibraryChains.previousPlaces, in: app, window: window)
        let reached = try questionTop(in: app, window: window)
        app.buttons[LibraryChains.previousPlaces].tap()
        waitToAppear(
            shownText("Places 1 through \(Self.pageSize) of \(total).", in: app), "Previous Places did not turn to the first page"
        )
        try expectQuestionTop(reached, in: app, window: window, "turning to the first page")
        let kept: Set = [LibraryChains.wayBack, LibraryChains.previousPlaces, LibraryChains.nextPlaces]
        try turnWithOnlyTheFootShowing(
            of: app.buttons[LibraryChains.nextPlaces], to: "Place \(total) of \(total).",
            in: app.scrollViews.containing(.button, identifier: LibraryChains.wayBack).firstMatch, app: app,
            keeping: kept, "the Move question"
        ) {
            try screenControls(in: app, window: window).filter {
                $0.name.hasPrefix(LibraryChains.movePlacePrefix) || kept.contains($0.name)
            }
        }
    }

    /// Fails if a held look can add a part, paging moves Add, or the
    /// Library cannot reopen with a phrase at the editor's limit.
    @MainActor
    func testRecoveryAddsAMaximumLengthPhrase() throws {
        try checkTheChains(textSize: .large, recovery: true)
    }

    @MainActor
    func testRecoveryAtTheLargestTextInDark() throws {
        try checkTheChains(textSize: .ax5, recovery: true)
    }

    /// Read the actual controls and passive words before activating a
    /// choice. The whole tree includes rows that require scrolling at AX5.
    @MainActor
    private func checkRecovery(in app: XCUIApplication, window: CGRect) throws -> LibraryChains.Screens {
        let restore = app.buttons[LibraryChains.restore]
        waitToAppear(restore, "Restore is missing")
        let list = app.scrollViews.containing(.button, identifier: LibraryChains.restore).firstMatch
        // To the Library's end: Restore is its last content, so it rests a
        // gutter above the screen's foot, with the line it keeps for what
        // it did above it, not a reserve of empty room below it.
        var settled = restore.frame
        var scrolled = false
        for _ in 0..<16 {
            list.swipeUp()
            let now = restore.frame
            if abs(now.minY - settled.minY) < 1 { break }
            scrolled = true
            settled = now
        }
        XCTAssertTrue(restore.isHittable)
        if scrolled {
            XCTAssertEqual(
                restore.frame.maxY, list.frame.maxY - Self.gutter, accuracy: 1,
                "At the Library's end, Restore at \(restore.frame) is not a gutter above the screen's foot at \(list.frame.maxY)"
            )
        } else {
            // The whole Library shows without scrolling (an iPad at the
            // default text size, on the owner's Mac), so it has no end to
            // scroll to, and the screen below Restore is not a reserve: the
            // Library ends where its content does. Restore must still show
            // whole, a gutter or more above the screen's foot. Where the
            // Library scrolls, at the largest text size on every device and
            // at the default one on a phone, the check above holds Restore
            // to the gutter exactly.
            XCTAssertLessThanOrEqual(
                restore.frame.maxY, list.frame.maxY - Self.gutter + 1,
                "The Library shows whole without scrolling, but Restore at \(restore.frame) is not a gutter or more above the screen's foot at \(list.frame.maxY)"
            )
        }
        let row = restore.frame
        let gap = restoreGap(in: app)
        let library = try read(app, window: window)
        restore.tap()
        let wayBack = app.buttons[LibraryChains.wayBack]
        let previous = app.buttons[LibraryChains.previousPart]
        let addPart = app.buttons[LibraryChains.addPart]
        let next = app.buttons[LibraryChains.nextPart]
        waitToAppear(addPart, "The recovery backup did not open in parts")
        waitToDisappear(restore, "The recovery question did not settle")
        expectInRowsPlace(wayBack, row: row, "Cancel must replace Restore", in: app)
        let question = try screenControls(in: app, window: window).filter {
            !Self.fixedOnHome.contains($0.name) && $0.name != "phraseTile"
        }
        let words = app.descendants(matching: .any).matching(identifier: LibraryChains.words).firstMatch
        waitToAppear(words, "Recovery has no passive words to score")
        let screens = LibraryChains.Screens(
            library: Self.named(library), categoryRow: "libraryCategory1", category: nil,
            recovery: Self.named(question), words: [LibraryChains.recovery: words.frame]
        )
        attachCapture(app, name: "recovery-question")

        // Every control relative to the question's words, so scrolling
        // the rows into view cannot mask one moving as the part, the
        // result or a part's outcome changes (AGENTS.md, "Controls keep
        // their frames across every state of a screen").
        let controls = [wayBack, previous, addPart, next]
        func positions() -> [CGRect] {
            let top = words.frame.minY
            return controls.map { $0.frame.offsetBy(dx: 0, dy: -top) }
        }
        let original = positions()
        func expectKept(_ message: String, file: StaticString = #filePath, line: UInt = #line) {
            for (control, (now, then)) in zip(controls, zip(positions(), original)) {
                expectSameFrame(now, then, "\(message): \(control.identifier)", file: file, line: line)
            }
        }
        expectRestoreChoice(addPart, reads: "Add This Part", enabled: true, "at the first part", in: app)
        XCTAssertFalse(previous.isEnabled)
        next.tap()
        waitUntil(previous, "isEnabled == true", "Next did not reach the middle part")
        expectKept("Paging moved a control")
        next.tap()
        waitUntil(next, "isEnabled == false", "Next did not stop at the last part")
        expectKept("The last part moved a control")
        previous.tap()
        waitUntil(next, "isEnabled == true", "Previous did not return to the middle part")
        expectKept("Paging back moved a control")
        next.tap()
        waitUntil(next, "isEnabled == false", "Next did not return to the last part")
        addPart.tap()
        let reason = "A phrase in this part is too long."
        waitForLine("libraryQuestionResult", saying: reason, in: app)
        XCTAssertEqual(wayBack.label, "Cancel", "The oversized phrase changed the library")
        // The part it refused dims in place and says why. What the file
        // holds is refused in every library, so it stays refused for the
        // visit (`RecoveryPartOutcomes`).
        waitUntil(addPart, "label == 'Part Not Added'", "Add This Part did not say its part was not added")
        expectRestoreChoice(addPart, reads: "Part Not Added", enabled: false, "after its part was refused", in: app)
        expectKept("Refusing a part moved a control")
        try auditTheQuestion(app, "recovery, its last part refused", showing: next, keeping: controls)
        // The audit leaves the question near its top at the largest text on
        // the iPhone. Down all of it once with held drags, so that every
        // control is seen to move only with the finger the whole way.
        let names = Set(controls.map(\.identifier))
        try showWhole(
            next, in: app.scrollViews.containing(.button, identifier: LibraryChains.wayBack).firstMatch, app: app,
            "down the whole recovery question"
        ) {
            try screenControls(in: app).filter { names.contains($0.name) }
        }
        // Paging away shows the other part's own state, with no reason,
        // and paging back the refused part's again, with its reason, each
        // in the same frames.
        previous.tap()
        waitUntil(addPart, "label == 'Add This Part'", "Paging away from the refused part kept its outcome")
        let result = app.descendants(matching: .any).matching(identifier: "libraryQuestionResult").firstMatch
        waitUntil("The middle part still said why the last part was refused") {
            !(result.exists && result.label.contains(reason))
        }
        expectRestoreChoice(addPart, reads: "Add This Part", enabled: true, "at the middle part, the last refused", in: app)
        expectKept("Paging away from a refused part moved a control")
        try auditTheQuestion(app, "recovery, paged away from its refused part", showing: next, keeping: controls)
        next.tap()
        waitUntil(addPart, "label == 'Part Not Added'", "Paging back did not show the part's refusal")
        waitForLine("libraryQuestionResult", saying: reason, in: app)
        expectRestoreChoice(addPart, reads: "Part Not Added", enabled: false, "paged back to the refused part", in: app)
        expectKept("Paging back to a refused part moved a control")

        // Why the part was refused is said on the question; the Library's
        // line says only the outcome, in the room it keeps above Restore.
        wayBack.tap()
        waitToAppear(app.navigationBars["Phrases and Categories"], "Cancel did not return to the Library")
        expectLineAboveRestore(saying: "This part wasn't added. Nothing was changed.", gap: gap, in: app)

        restore.tap()
        waitToAppear(addPart, "The recovery backup did not open in parts again")
        waitToDisappear(restore, "The recovery question did not settle again")
        XCTAssertFalse(previous.isEnabled, "The recovery question did not open at its first part again")
        next.tap()
        waitUntil(previous, "isEnabled == true", "Next did not reach the middle part again")
        expectKept("Opening the question again moved a control")
        // A new visit starts every part afresh.
        expectRestoreChoice(addPart, reads: "Add This Part", enabled: true, "at the middle part, opened again", in: app)
        addPart.tap()
        let line = "Added. New categories: 0. New phrases: 1. Nothing was removed or moved."
        waitForLine("libraryQuestionResult", saying: line, in: app)
        waitUntil(wayBack, "label == 'Done'", "Cancel did not read Done after adding the part")
        waitUntil(addPart, "label == 'Part Added'", "Add This Part did not say its part was added")
        expectRestoreChoice(addPart, reads: "Part Added", enabled: false, "after its part was added", in: app)
        expectKept("Adding a part moved a control")
        try auditTheQuestion(app, "recovery, its middle part added", showing: next, keeping: controls)
        wayBack.tap()
        waitToAppear(app.navigationBars["Phrases and Categories"], "Done did not return to the Library")
        expectLineAboveRestore(saying: line, gap: gap, in: app)

        // Added again, the same part has nothing to add: it dims and says
        // its words are already there, and nothing changes.
        restore.tap()
        waitToAppear(addPart, "The recovery backup did not open in parts a third time")
        waitToDisappear(restore, "The recovery question did not settle a third time")
        next.tap()
        waitUntil(previous, "isEnabled == true", "Next did not reach the middle part a third time")
        addPart.tap()
        waitForLine("libraryQuestionResult", saying: "Everything in this part is already in your phrases.", in: app)
        waitUntil(addPart, "label == 'Already in Your Phrases'", "Add This Part did not say its words were already there")
        expectRestoreChoice(addPart, reads: "Already in Your Phrases", enabled: false, "after the added part was tried again", in: app)
        XCTAssertEqual(wayBack.label, "Cancel", "Trying the added part again changed the library")
        expectKept("Trying the added part again moved a control")
        wayBack.tap()
        waitToAppear(app.navigationBars["Phrases and Categories"], "Cancel did not return to the Library")
        expectLineAboveRestore(saying: "This part wasn't added. Nothing was changed.", gap: gap, in: app)
        closeSettings(in: app)
        openLibrary(in: app)
        open("libraryCategory1", leaving: "libraryAddCategory", in: app)
        waitToAppear(app.navigationBars["Needs"], "Needs did not open with a maximum-length phrase")
        let phrase = phraseRow(String(repeating: "Read ", count: 399) + "Read.", in: app)
        waitToAppear(phrase, "Needs did not keep all 2,000 characters")
        return screens
    }

    // MARK: Audits

    /// Apple's audit on the Library's screens in light: the Library, a
    /// category, the phrase editor, Move Phrase's and Delete Phrase's
    /// questions, Change Picture and the Restore question. Fails on any
    /// issue it reports.
    @MainActor
    func testTheLibrarysScreensPassTheAuditInLight() throws {
        continueAfterFailure = true
        let app = launchedApp(arguments: ["--restore-sample-backup"], idleLimits: .long)
        try auditTheScreens(in: app, appearance: "light", all: true)
    }

    /// The Library, the phrase editor and Move Phrase's and Delete Phrase's
    /// questions in dark.
    @MainActor
    func testTheLibrarysScreensPassTheAuditInDark() throws {
        continueAfterFailure = true
        let app = launchedApp(appearance: .dark, idleLimits: .long)
        try auditTheScreens(in: app, appearance: "dark", all: false)
    }

    @MainActor
    private func auditTheScreens(in app: XCUIApplication, appearance: String, all: Bool) throws {
        openLibrary(in: app)
        try audit(app, "the Library, \(appearance)")
        open("libraryCategory0", leaving: "libraryAddCategory", in: app)
        if all {
            try audit(app, "Basics, \(appearance)")
            app.buttons["libraryChangePicture"].tap()
            waitToAppear(app.buttons["libraryWayBack"], "Change Picture did not ask")
            try audit(app, "Change Picture, \(appearance)", oneKindAtATime: true)
            app.buttons["libraryWayBack"].tap()
            waitToAppear(app.navigationBars["Basics"], "Keep Picture did not go back")
        }
        open("libraryPhrase0", leaving: "libraryAddPhrase", in: app)
        waitToAppear(app.navigationBars["Edit Phrase"], "the phrase's row did not open its editor")
        try audit(app, "Edit Phrase, \(appearance)")
        app.buttons["libraryMovePhrase"].tap()
        waitToAppear(app.buttons["libraryWayBack"], "Move Phrase did not ask")
        try audit(app, "Move Phrase, \(appearance)")
        app.buttons["libraryWayBack"].tap()
        waitToAppear(app.navigationBars["Edit Phrase"], "Leave It Here did not go back")
        app.buttons["libraryDeletePhrase"].tap()
        waitToAppear(app.buttons["libraryDeleteForGood"], "Delete Phrase did not ask")
        try audit(app, "Delete Phrase, \(appearance)")
        if all {
            app.buttons["libraryWayBack"].tap()
            back(to: "Basics", in: app)
            back(to: "Phrases and Categories", in: app)
            app.buttons["libraryRestore"].tap()
            waitToAppear(app.buttons["libraryRestoreAdd"], "Restore from a Backup did not ask")
            try audit(app, "the Restore question, \(appearance)")
        }
    }

    /// Audits the screen as it is. `oneKindAtATime` audits each kind of
    /// issue on its own, every kind, for a screen the audit service cannot
    /// finish in time at once: Change Picture's 32 rows timed out twice in
    /// a row on CI's phone (2026-11-05), where the iPad finished in 7
    /// seconds.
    @MainActor
    private func audit(_ app: XCUIApplication, _ context: String, oneKindAtATime: Bool = false) throws {
        attachCapture(app, name: "library-\(context)".replacingOccurrences(of: ", ", with: "-"))
        guard oneKindAtATime else {
            try assertPassesAccessibilityAudit(app, context: context)
            return
        }
        for kind in Self.auditKinds {
            try assertPassesAccessibilityAudit(app, context: "\(context), audit kind \(kind.rawValue)", types: kind)
        }
    }

    /// Apple's audit of the Move question as it stands, one kind at a
    /// time, so that no kind judges a list another kind has moved. Every
    /// kind is named with the places showing whole as it starts, and
    /// fails if any of them has moved or gone by its end. That includes
    /// the two that change the text size while they run, Dynamic Type's
    /// and text clipping's: the rows regrow with the words and come back
    /// with them, and the result line above them keeps no height from
    /// another text size (`SettingsKeptHeight`), so every place comes
    /// back where it was. After the last kind every row built is one
    /// height again, `height`. Each kind runs even after another fails
    /// (the audit turns `continueAfterFailure` on and puts it back), so
    /// one run reports them all; every finding stays a failure.
    /// `colourEmojiShowing` and `listUnderTheBar` declare colour emoji in
    /// a person's words and the list scrolled under the navigation bar
    /// (`assertPassesAccessibilityAudit`).
    @MainActor
    private func auditWhereItStands(
        _ app: XCUIApplication, window: CGRect, height: CGFloat, _ context: String, colourEmojiShowing: Bool = false,
        listUnderTheBar: Bool = false, file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let continued = continueAfterFailure
        continueAfterFailure = true
        defer { continueAfterFailure = continued }
        let held = try placesShowingWhole(in: app, window: window)
        XCTAssertFalse(held.isEmpty, "no place shows whole for the audit (\(context))", file: file, line: line)
        let named = "\(context), with \(held.map(\.name).joined(separator: ", ")) showing"
        attachCapture(app, name: "library-\(context)".replacingOccurrences(of: ", ", with: "-"))
        for kind in Self.auditKinds {
            let kindContext = "\(named), audit kind \(kind.rawValue)"
            do {
                try assertPassesAccessibilityAudit(
                    app, context: kindContext, types: kind, colourEmojiShowing: colourEmojiShowing,
                    listUnderTheBar: listUnderTheBar, file: file, line: line
                )
            } catch {
                XCTFail("Apple's audit stopped (\(kindContext)): \(error)", file: file, line: line)
            }
            let now = try builtPlaces(in: app, window: window)
            for place in held {
                guard let still = now.first(where: { $0.name == place.name }) else {
                    XCTFail("\(place.name) was gone after audit kind \(kind.rawValue) (\(context))", file: file, line: line)
                    continue
                }
                expectSameFrame(
                    still.frame, place.frame, "\(place.name) moved during audit kind \(kind.rawValue) (\(context))",
                    file: file, line: line
                )
            }
        }
        _ = try expectBuiltPlacesOfOneHeight(
            height, in: app, window: window, "after Apple's audit (\(context))", file: file, line: line
        )
    }

    /// Apple's audit of the Restore or the recovery question, one kind at
    /// a time, each on the question resting with `last`, its last choice,
    /// whole: at its end, wherever it scrolls, brought there by held
    /// drags (`showWhole`). At the largest text size a question is
    /// thousands of points long, and Apple's whole audit moved it: on
    /// CI's iPhone on 2026-12-19 the recovery question's choices rested
    /// about 5,000 points lower when its contrast check reported than
    /// just before the audit began, the question's own words under the
    /// navigation bar, so that check judged a screen the audit had moved
    /// itself, not the one the test had left. The two kinds that change
    /// the text size while they run shorten the question for a moment,
    /// which can leave the list nearer its top once the text comes back
    /// (docs/log/2026-12-09-backup-resource-budget.md, *The audit's own
    /// moves*). Every kind fails if any of `controls` moved or went while
    /// it ran, except those two, which run last (`auditKinds`): their
    /// moves are printed (`AUDIT-MOVED`), and before the next kind the test
    /// swipes back to the end (`swipeToTheEnd`). After the last kind the
    /// question stays where the audit left it, so a test may not count on
    /// where it rests. Each kind runs even after another fails, so one run
    /// reports them all; every finding stays a failure.
    @MainActor
    private func auditTheQuestion(
        _ app: XCUIApplication, _ context: String, showing last: XCUIElement, keeping controls: [XCUIElement],
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let continued = continueAfterFailure
        continueAfterFailure = true
        defer { continueAfterFailure = continued }
        let question = app.scrollViews.containing(.button, identifier: LibraryChains.wayBack).firstMatch
        let names = Set(controls.map(\.identifier))
        func read() throws -> [ScreenControl] {
            try screenControls(in: app).filter { names.contains($0.name) }
        }
        var moved = false
        for (index, kind) in Self.auditKinds.enumerated() {
            let kindContext = "\(context), audit kind \(kind.rawValue)"
            if moved {
                swipeToTheEnd(of: question, until: last, "before \(kindContext)", file: file, line: line)
                moved = false
            }
            try showWhole(last, in: question, app: app, "before \(kindContext)", file: file, line: line, reading: read)
            if index == 0 {
                attachCapture(app, name: "library-\(context)".replacingOccurrences(of: ", ", with: "-"))
            }
            let before = try read()
            XCTAssertEqual(
                Set(before.map(\.name)), names, "not every control is built for the audit (\(kindContext))",
                file: file, line: line
            )
            do {
                try assertPassesAccessibilityAudit(app, context: kindContext, types: kind, file: file, line: line)
            } catch {
                XCTFail("Apple's audit stopped (\(kindContext)): \(error)", file: file, line: line)
            }
            let after = try read()
            for control in before {
                guard let now = after.first(where: { $0.name == control.name }) else {
                    XCTFail("\(control.name) was gone after audit kind \(kind.rawValue) (\(context))", file: file, line: line)
                    continue
                }
                if Self.kindsThatChangeTheTextSize.contains(kind) {
                    if abs(now.frame.minY - control.frame.minY) > 1 {
                        moved = true
                        print("AUDIT-MOVED \(control.name) from \(control.frame) to \(now.frame) (\(kindContext))")
                    }
                } else {
                    expectSameFrame(
                        now.frame, control.frame, "\(control.name) moved during audit kind \(kind.rawValue) (\(context))",
                        file: file, line: line
                    )
                }
            }
        }
    }

    /// Swipes `question` up until `last`, its last choice, rests a gutter
    /// above its foot, as it does at the question's end. Only a way back
    /// after the audit moved the question: that a question moves only with
    /// the finger is checked by held drags, which cross each one whole at
    /// the largest text (`expectDrawnWhole`, `checkRecovery`). A held drag
    /// moves the list 249 points on CI's iPhone there, so each way back
    /// took 21 to 24 of them, over a minute and a half
    /// (docs/log/2026-12-24-ci-headroom.md). Does nothing where `last`
    /// already shows above the foot.
    @MainActor
    private func swipeToTheEnd(
        of question: XCUIElement, until last: XCUIElement, _ context: String,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        let foot = question.frame.maxY - Self.gutter
        var swipes = 0
        while last.frame.maxY > foot + 0.5 {
            guard swipes < Self.mostSwipesAcrossAPage else {
                XCTFail("\(swipes) swipes did not bring \(last.identifier) to the question's end: at \(last.frame), the foot at \(foot) (\(context))", file: file, line: line)
                return
            }
            question.swipeUp(velocity: Self.crossingSwipe)
            swipes += 1
        }
        guard swipes > 0 else { return }
        waitUntil("the question did not come to rest at its end: \(last.identifier) at \(last.frame), the foot at \(foot) (\(context))", file: file, line: line) {
            abs(last.frame.maxY - foot) <= 0.5
        }
        print("QUESTION-END \(context): \(swipes) swipes")
    }

    /// The Move question's places that show whole between the navigation
    /// bar and the foot of the list, from one snapshot.
    @MainActor
    private func placesShowingWhole(in app: XCUIApplication, window: CGRect) throws -> [ScreenControl] {
        let top = app.navigationBars.firstMatch.frame.maxY
        let bottom = app.scrollViews.containing(.button, identifier: "libraryWayBack").firstMatch.frame.maxY
        return try builtPlaces(in: app, window: window).filter { $0.frame.minY >= top && $0.frame.maxY <= bottom }
    }

    /// Every kind of issue Apple's audit checks on iOS
    /// (`XCUIAccessibilityAuditType`'s documentation, read 2026-11-05;
    /// `action` and `parentChild` are macOS only), with the two that
    /// change the text size while they run last
    /// (`kindsThatChangeTheTextSize`), so that every other kind judges a
    /// screen no change of text size has been through
    /// (`auditTheQuestion`).
    private static let auditKinds: [XCUIAccessibilityAuditType] = [
        .contrast, .elementDetection, .hitRegion, .sufficientElementDescription, .trait, .dynamicType, .textClipped,
    ]

    /// The kinds of Apple's audit that grow and shrink the text while
    /// they run: Dynamic Type's and text clipping's (the Mac's screen
    /// recording, docs/log/2026-12-09-backup-resource-budget.md, *A text
    /// size that comes back leaves no gap*).
    private static let kindsThatChangeTheTextSize: [XCUIAccessibilityAuditType] = [.dynamicType, .textClipped]

    // MARK: Chains

    /// Scores every chain of held activations from every control of the
    /// Library's screens, and from a look resting on each question's words,
    /// on the frames the app draws (invariant 10; `LibraryChains`). Fails on
    /// any hazard, and on a control the chains do not know.
    @MainActor
    func testNoHeldLookChangesTheLibraryAtDefaultText() throws {
        try checkTheChains(textSize: .large)
    }

    @MainActor
    func testNoHeldLookChangesTheLibraryAtTheLargestText() throws {
        try checkTheChains(textSize: .ax5)
    }

    @MainActor
    private func checkTheChains(textSize: UITestTextSize, recovery: Bool = false) throws {
        continueAfterFailure = true
        let app = launchedApp(
            textSize: textSize, appearance: recovery && textSize == .ax5 ? .dark : .light,
            arguments: recovery ? ["--restore-recovery-backup"] : [], idleLimits: .long
        )
        let window = app.windows.firstMatch.frame
        let context = "\(textSize.name), \(UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"), window \(window.size)"
        let home = try Self.onScreen(screenControls(in: app, window: window), in: window)

        app.buttons["settings"].tap()
        waitToAppear(app.buttons["familySetup"], "Settings did not open (\(context))")
        let root = try read(app, window: window)
        open("familySetup", leaving: "familySetup", in: app)
        waitToAppear(app.buttons["library"], "Family Setup has no Phrases and Categories (\(context))")
        let familySetup = try read(app, window: window)
        open("library", leaving: "library", in: app)
        waitToAppear(app.navigationBars["Phrases and Categories"], "the Library did not open (\(context))")
        // Where a row shows, from the navigation bar's foot to the scroll
        // view's: every screen read here keeps the Library's bar and foot.
        let band = app.navigationBars.firstMatch.frame.maxY...screenFrame(holding: LibraryChains.addCategory, in: app).maxY
        let libraryScreens = recovery
            ? try checkRecovery(in: app, window: window)
            : try readEditingScreens(in: app, window: window, context: context)

        guard let frames = HomeChains.frames(from: Self.named(home), categories: Self.everydayCategories) else {
            XCTFail("Home is missing a control the chains need (\(context)): \(home)")
            return
        }
        // Launched fresh: nothing spoken, the alarm quiet, and the category
        // showing the one Home shows selected (none while Emergency shows).
        let showing = home.first { $0.isSelected && Self.everydayCategories.contains($0.name) }
        let state = HomeChains.State(
            hasSpoken: false, showing: showing.flatMap { Self.everydayCategories.firstIndex(of: $0.name) }, sounding: false
        )
        let atRest = HomeChains.name(of: state, categories: Self.everydayCategories)
        let settings = SettingsChains.map(
            SettingsChains.Screens(root: Self.named(root), familySetup: Self.named(familySetup), firstStep: nil),
            closingOnto: atRest
        )
        let screens = LibraryChains.map(libraryScreens, closingOnto: atRest)
        XCTAssertEqual(settings.unknown, [], "the chains do not know what these controls in Settings do (\(context))")
        XCTAssertEqual(screens.unknown, [], "the chains do not know what these controls in the Library do (\(context))")
        let map = HomeChains.map(frames).merging(settings.map).merging(screens.map)
        // Looks on a row's hidden part are reported, not failed, until the
        // device check answers whether a dwell can rest there
        // (docs/DEVICE-CHECKS.md, B4).
        let starts = LibraryChains.starts(in: map, showing: band, in: window)
        let hazards = map.hazards(from: starts.scored)
        func findings(_ kind: LibraryChains.Kind) -> [String] {
            ChainFinding.findings(in: hazards.filter { LibraryChains.kind(of: $0) == kind }).map(\.description)
        }
        let unproven = ["unproven: looks on a row's part the navigation bar covers or past the foot, band \(band)"]
            + ChainFinding.findings(in: map.hazards(from: starts.unproven)).map(\.description)
        let report = XCTAttachment(string: (LibraryChains.Kind.allCases.map { kind in
            ([kind.rawValue] + findings(kind)).joined(separator: "\n")
        } + [unproven.joined(separator: "\n")]).joined(separator: "\n\n"))
        report.name = "library-chains-\(context)".replacingOccurrences(of: ", ", with: "-")
        report.lifetime = .keepAlways
        add(report)

        XCTAssertEqual(findings(.changesTheLibrary), [], "a held look changes the library (\(context))")
        XCTAssertEqual(findings(.closesUnderTheLook), [], "a held look closes Settings under the look (\(context))")
        XCTAssertEqual(findings(.unexpected), [], "a chain through the Library meets a new hazard (\(context))")
    }

    @MainActor
    private func readEditingScreens(
        in app: XCUIApplication, window: CGRect, context: String
    ) throws -> LibraryChains.Screens {
        let library = try read(app, window: window)
        attachCapture(app, name: "library-chains-library-\(context)".replacingOccurrences(of: ", ", with: "-"))

        // The last everyday category, the one with fewest phrases.
        open("libraryCategory3", leaving: "libraryAddCategory", in: app)
        waitToAppear(app.navigationBars["Feelings"], "Feelings did not open (\(context))")

        // Every phrase opens the same editor: the first one's, opened
        // before the screen scrolls. Its field is not a button, so it is
        // read on its own.
        var words: [String: CGRect] = [:]
        open("libraryPhrase0", leaving: "libraryAddPhrase", in: app)
        waitToAppear(app.navigationBars["Edit Phrase"], "a phrase's row did not open its editor (\(context))")
        let field = app.descendants(matching: .any).matching(identifier: LibraryChains.phraseField).firstMatch
        XCTAssertTrue(field.exists, "Edit Phrase has no field (\(context))")
        let editor = try read(app, window: window)
            + (field.exists ? [ScreenControl(name: LibraryChains.phraseField, frame: field.frame, isSelected: false)] : [])
        attachCapture(app, name: "library-chains-editor-\(context)".replacingOccurrences(of: ", ", with: "-"))
        let movePhrase = try ask(
            "libraryMovePhrase", from: editor, returningTo: "librarySave", state: LibraryChains.movePhrase, placesOfOneHeight: true,
            words: &words, in: app, window: window, context: context
        )
        let deletePhrase = try ask("libraryDeletePhrase", from: editor, returningTo: "librarySave", state: LibraryChains.deletePhrase, words: &words, in: app, window: window, context: context)
        back(to: "Feelings", in: app)

        // Feelings read as the family leaves it once they have scrolled to
        // its rows that ask. A row the navigation bar covers wholly is left
        // out, since a tap on it meets the bar (whether a dwell can reach it
        // is unproven: docs/DEVICE-CHECKS.md, B4), and so is a row wholly
        // past the screen's foot, which does not show.
        let shown = showTheRowsThatAsk(in: app, window: window, context: context)
        let category = try read(app, window: window).filter { control in
            [LibraryChains.backToTalking, LibraryChains.back].contains(control.name)
                || (control.frame.maxY > shown.bar.maxY && control.frame.minY < shown.foot)
        }
        attachCapture(app, name: "library-chains-category-\(context)".replacingOccurrences(of: ", ", with: "-"))
        let picture = try ask("libraryChangePicture", from: category, returningTo: "libraryRename", state: LibraryChains.picture, words: &words, in: app, window: window, context: context)
        let moveCategory = try ask(
            "libraryMoveCategory", from: category, returningTo: "libraryRename", state: LibraryChains.moveCategory, placesOfOneHeight: true,
            words: &words, in: app, window: window, context: context
        )
        let deleteCategory = try ask("libraryDeleteCategory", from: category, returningTo: "libraryRename", state: LibraryChains.deleteCategory, words: &words, in: app, window: window, context: context)

        return LibraryChains.Screens(
            library: Self.named(library), categoryRow: "libraryCategory3", category: Self.named(category),
            editor: Self.named(editor), deletePhrase: deletePhrase, movePhrase: movePhrase,
            picture: picture, moveCategory: moveCategory, deleteCategory: deleteCategory, words: words
        )
    }

    /// Scrolls a category to its foot, then back toward its top by held
    /// drags until Change Picture shows whole under the navigation bar, so
    /// the rows that ask a question can be chosen where they show: at the
    /// largest text on the phone, the foot left Change Picture under the
    /// bar, where a tap met the bar and nothing asked. There the screen
    /// shows about three of these rows at once (2026-11-05: content from
    /// 241 to 705 points in an 874-point window), so Rename can lie past
    /// the foot, and Delete Category across it. A held drag leaves no
    /// momentum on a machine that keeps up; on a busy one iOS can take its
    /// end for a flick, and the screen then coasted 130 points past its
    /// place and took Delete Category's middle past the foot
    /// (docs/log/2026-12-25-order-test-waits.md). So a drag goes back the
    /// other way when that happens and prints `ROWS-DRAGGED-BACK`,
    /// `mostDragsToTheRows` drags in all; a row that still cannot be
    /// chosen fails. Returns the bar's frame and the screen's foot.
    @MainActor
    private func showTheRowsThatAsk(in app: XCUIApplication, window: CGRect, context: String) -> (bar: CGRect, foot: CGFloat) {
        // An app-wide swipe can miss a narrow iPad window. Keep both
        // gestures inside the category's scroll view.
        let list = app.scrollViews.containing(.button, identifier: "libraryRename").firstMatch
        let rename = app.buttons["libraryRename"]
        for _ in 0..<8 {
            if rename.isHittable && window.contains(rename.frame) { break }
            list.swipeUp()
        }
        let bar = app.navigationBars.firstMatch.frame
        let changePicture = app.buttons["libraryChangePicture"]
        let deleteCategory = app.buttons["libraryDeleteCategory"]
        let foot = screenFrame(holding: "libraryChangePicture", in: app).maxY
        let middle = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        for _ in 0..<Self.mostDragsToTheRows {
            let distance: CGFloat
            if changePicture.frame.minY < bar.maxY + Self.gutter {
                distance = 40
            } else if deleteCategory.frame.midY >= foot {
                distance = -40
                print("ROWS-DRAGGED-BACK \(context): a drag took the screen too far, Delete Category at \(deleteCategory.frame), foot \(foot)")
            } else {
                break
            }
            middle.press(forDuration: 0.2, thenDragTo: middle.withOffset(CGVector(dx: 0, dy: distance)), withVelocity: .slow, thenHoldForDuration: 0.5)
        }
        for row in ["libraryChangePicture", "libraryMoveCategory", "libraryDeleteCategory"] {
            let element = app.buttons[row]
            XCTAssertTrue(
                element.isHittable && element.frame.minY >= bar.maxY && element.frame.midY < foot,
                "\(row) cannot be chosen where it shows (\(context)): \(element.frame), navigation bar \(bar), foot \(foot)"
            )
        }
        XCTAssertGreaterThanOrEqual(
            changePicture.frame.minY, bar.maxY + Self.gutter,
            "Change Picture does not show whole under the navigation bar (\(context)): \(changePicture.frame), navigation bar \(bar)"
        )
        return (bar, foot)
    }

    /// Opens a question with `row`, read on `screen`; checks that its way
    /// back takes the row's place where the row showed whole, and, for a
    /// move (`placesOfOneHeight`), that its places are one height; reads its
    /// controls and its words; and goes back with the way back, waiting for
    /// `returningTo`, a control of the screen that asked.
    @MainActor
    private func ask(
        _ row: String, from screen: [ScreenControl], returningTo: String, state: String, placesOfOneHeight: Bool = false,
        words: inout [String: CGRect], in app: XCUIApplication, window: CGRect, context: String
    ) throws -> [(name: String, frame: CGRect)] {
        // XCUITest scrolls a row it cannot hit into view before tapping it,
        // and the row is then not where it was read.
        let asked = app.buttons[row].isHittable ? screen.first(where: { $0.name == row }) : nil
        app.buttons[row].tap()
        let wayBack = app.buttons["libraryWayBack"]
        waitToAppear(wayBack, "\(row) did not ask (\(context))")
        waitToDisappear(app.buttons[returningTo], "\(row)'s question did not settle (\(context))")
        if let asked {
            expectInRowsPlace(wayBack, row: asked.frame, "\(state)'s way back is not in \(row)'s place (\(context))", in: app)
        }
        let tree = try screenControls(in: app, window: window)
        if placesOfOneHeight {
            expectPlacesOfOneHeight(tree, in: state, context: context)
        }
        let controls = Self.cover(tree, in: window)
        let text = app.descendants(matching: .any).matching(identifier: LibraryChains.words).firstMatch
        if text.exists {
            words[state] = text.frame
        } else {
            XCTFail("\(state) shows no words (\(context))")
        }
        attachCapture(app, name: "library-chains-\(state)-\(context)".replacingOccurrences(of: ", ", with: "-"))
        wayBack.tap()
        waitToAppear(app.buttons[returningTo], "\(state)'s way back did not go back (\(context))")
        return Self.named(controls)
    }

    /// The Settings cover's controls in the window: Home stays in the
    /// accessibility tree beneath it.
    @MainActor
    private func read(_ app: XCUIApplication, window: CGRect) throws -> [ScreenControl] {
        Self.cover(try screenControls(in: app, window: window), in: window)
    }

    /// Of every control in the accessibility tree, the Settings cover's in
    /// the window.
    private static func cover(_ controls: [ScreenControl], in window: CGRect) -> [ScreenControl] {
        onScreen(controls, in: window).filter { !fixedOnHome.contains($0.name) && $0.name != "phraseTile" }
    }

    private static func onScreen(_ controls: [ScreenControl], in window: CGRect) -> [ScreenControl] {
        controls.filter { $0.frame.intersects(window) }
    }

    private static func named(_ controls: [ScreenControl]) -> [(name: String, frame: CGRect)] {
        controls.map { ($0.name, $0.frame) }
    }

    // MARK: Getting around

    /// Opens Settings from Home, then Family Setup, then Phrases and
    /// Categories.
    @MainActor
    private func openLibrary(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        app.buttons["settings"].tap()
        waitToAppear(app.buttons["familySetup"], "Settings did not open", file: file, line: line)
        open("familySetup", leaving: "familySetup", in: app, file: file, line: line)
        waitToAppear(app.buttons["library"], "Family Setup has no Phrases and Categories", file: file, line: line)
        open("library", leaving: "library", in: app, file: file, line: line)
        waitToAppear(
            app.navigationBars["Phrases and Categories"], "the Library did not open", file: file, line: line
        )
    }

    /// Opens Basics in the Library, from Home.
    @MainActor
    private func openBasics(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        openLibrary(in: app, file: file, line: line)
        open("libraryCategory0", leaving: "libraryAddCategory", in: app, file: file, line: line)
        waitToAppear(app.navigationBars["Basics"], "Basics did not open", file: file, line: line)
    }

    /// Adds the backup the app was launched to restore, from the Library,
    /// and comes back to it: the largest a family can restore in one step
    /// (`--restore-largest-backup`) or one category a row past a page
    /// (`--restore-one-past-a-page`). Both fill the starter's own
    /// categories and add none.
    @MainActor
    private func addTheBackup(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        openLibrary(in: app, file: file, line: line)
        let restore = app.buttons["libraryRestore"]
        waitToAppear(restore, "the Library has no Restore from a Backup", file: file, line: line)
        for _ in 0..<4 where !restore.isHittable {
            app.swipeUp()
        }
        restore.tap()
        let add = app.buttons["libraryRestoreAdd"]
        waitToAppear(add, "Restore from a Backup did not ask", file: file, line: line)
        waitUntil(add, "isEnabled == true", "Add to My Phrases is off for the backup", file: file, line: line)
        add.tap()
        waitForLine("libraryQuestionResult", saying: "Added. New categories: 0.", in: app, file: file, line: line)
        let wayBack = app.buttons["libraryWayBack"]
        waitUntil(wayBack, "label == 'Done'", "Cancel did not read Done after the restore", file: file, line: line)
        wayBack.tap()
        waitToAppear(app.navigationBars["Phrases and Categories"], "Done did not return to the Library", file: file, line: line)
    }

    /// Scrolls the Move question until the place or control `name`, on
    /// the page showing, shows whole
    /// (`showWhole(_:in:app:_:file:line:reading:)`), reading its places,
    /// Leave It Here, Previous Places and Next Places at each drag. Every
    /// place of the page is built at once, so a place that is not there
    /// is on another page, and fails at once.
    @MainActor
    private func showWhole(_ name: String, in app: XCUIApplication, window: CGRect, file: StaticString = #filePath, line: UInt = #line) throws {
        let place = app.buttons[name]
        guard place.exists else {
            XCTFail("\(name) is not on the Move question's page showing", file: file, line: line)
            return
        }
        try showWhole(
            place, in: app.scrollViews.containing(.button, identifier: LibraryChains.wayBack).firstMatch, app: app,
            "the Move question", file: file, line: line
        ) {
            try moveQuestionControls(in: app, window: window)
        }
    }

    /// The Move question's places, Leave It Here, Previous Places and
    /// Next Places, as they stand in `window`.
    @MainActor
    private func moveQuestionControls(in app: XCUIApplication, window: CGRect) throws -> [ScreenControl] {
        let kept: Set = [LibraryChains.wayBack, LibraryChains.previousPlaces, LibraryChains.nextPlaces]
        return try screenControls(in: app, window: window).filter {
            $0.name.hasPrefix(LibraryChains.movePlacePrefix) || kept.contains($0.name)
        }
    }

    /// One slow drag down the middle of `list`'s width, `distance` points
    /// long (positive: the finger moves up, toward the list's foot), held
    /// at its end so the list cannot coast. The finger starts a fifth of
    /// the band from `top` to `bottom` in from the end it leaves and stays
    /// inside the band: as far as it can be from the screen's edges, where
    /// the system's own gestures can take a touch first (the scroll
    /// indicator along the trailing edge took hold of one in this test,
    /// docs/log/2026-12-09-backup-resource-budget.md). It starts on
    /// whatever row lies there, as any drag on these screens must, since
    /// every row answers out to the window's edge; a drag that moves the
    /// list chooses nothing. Every control `read` finds both before and
    /// after the drag must have moved by the same distance, at least a
    /// point in the finger's direction and no further than the finger
    /// went, and kept its height: a list that does not follow the finger,
    /// one that jumps, or a row that changes height as it is built or
    /// while it shows, fails here, named. How close to the finger's
    /// distance the list comes is not checked, since a drag's first few
    /// points go to the system deciding it is a drag, and how many on a
    /// busy machine is not measured; each drag prints `HELD-DRAG` with
    /// both distances for the log (docs/log/).
    @MainActor
    private func heldDrag(
        in list: XCUIElement, between top: CGFloat, and bottom: CGFloat, by distance: CGFloat, _ context: String,
        file: StaticString = #filePath, line: UInt = #line, reading read: () throws -> [ScreenControl]
    ) throws {
        let longest = Self.longestHeldDrag(between: top, and: bottom)
        guard abs(distance) >= Self.leastHeldDrag && abs(distance) <= longest else {
            XCTFail(
                "a held drag of \(distance) points is not between \(Self.leastHeldDrag) and \(longest) points long (\(context))",
                file: file, line: line
            )
            return
        }
        let inset = (bottom - top) * Self.heldDragInset
        let y = distance > 0 ? bottom - inset : top + inset
        let frame = list.frame
        let start = list.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: frame.width / 2, dy: y - frame.minY)
        )
        let before = try read()
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -distance)), withVelocity: .slow,
            thenHoldForDuration: 0.3
        )
        let after = try read()
        let pairs = before.compactMap { old in after.first { $0.name == old.name }.map { (old: old, new: $0) } }
        guard let reference = pairs.first else {
            XCTFail("no control stayed built across a held drag of \(distance) points (\(context)): \(before), then \(after)", file: file, line: line)
            return
        }
        let moved = reference.new.frame.minY - reference.old.frame.minY
        print("HELD-DRAG \(context): the finger \(abs(distance)), the list \(abs(moved)) points")
        // A finger moving up (a positive distance) moves the rows up, to a
        // smaller y, so `moved` and `distance` have opposite signs.
        XCTAssertTrue(
            moved * distance < 0 && abs(moved) >= 1 && abs(moved) <= abs(distance) + 1,
            "a held drag of \(distance) points moved \(reference.old.name) by \(moved), not between 1 and \(abs(distance) + 1) points in the finger's direction (\(context)): \(reference.old.frame), then \(reference.new.frame)",
            file: file, line: line
        )
        for pair in pairs {
            XCTAssertEqual(
                pair.new.frame.minY - pair.old.frame.minY, moved, accuracy: 0.5,
                "\(pair.old.name) did not move with \(reference.old.name) in a held drag of \(distance) points (\(context)): \(pair.old.frame), then \(pair.new.frame)",
                file: file, line: line
            )
            XCTAssertEqual(
                pair.new.frame.height, pair.old.frame.height, accuracy: 0.5,
                "\(pair.old.name) changed height in a held drag of \(distance) points (\(context)): \(pair.old.frame), then \(pair.new.frame)",
                file: file, line: line
            )
        }
    }

    /// Turns Basics' screen, at its top, from its first page to its last
    /// and back to its second, one Next Phrases or Previous Phrases at a
    /// time. Fails unless each page shows whole (`expectPhrasePage`), and
    /// Add a Phrase, Previous Phrases, Next Phrases and the page's first
    /// row keep their place as the pages turn, so a look resting on Next
    /// or Previous meets the same control on the new page (AGENTS.md,
    /// "Controls keep their frames across every state of a screen").
    @MainActor
    private func turnThePhrases(in app: XCUIApplication, window: CGRect, file: StaticString = #filePath, line: UInt = #line) throws {
        try expectPhrasePage(0, in: app, window: window, "as Basics opens", file: file, line: line)
        let previous = app.buttons[LibraryChains.previousPhrases]
        let next = app.buttons[LibraryChains.nextPhrases]
        let fixed = [app.buttons["libraryAddPhrase"], previous, next]
        let frames = fixed.map { $0.frame }
        let firstRow = app.buttons["libraryPhrase0"].frame.minY
        func expectKept(_ page: Int, _ context: String) {
            for (control, frame) in zip(fixed, frames) {
                expectSameFrame(control.frame, frame, "\(control.identifier) moved \(context)", file: file, line: line)
            }
            let first = app.buttons["libraryPhrase\(Self.rows(ofPage: page).lowerBound)"]
            XCTAssertEqual(
                first.frame.minY, firstRow, accuracy: 1,
                "page \(page + 1)'s first row does not start where the first page's did (\(context)): \(first.frame)",
                file: file, line: line
            )
        }
        for page in 1..<Self.fullCategoryPages {
            next.tap()
            try expectPhrasePage(page, in: app, window: window, "turned to with Next Phrases", file: file, line: line)
            expectKept(page, "turning to page \(page + 1)")
        }
        for page in stride(from: Self.fullCategoryPages - 2, through: 1, by: -1) {
            previous.tap()
            try expectPhrasePage(page, in: app, window: window, "turned back to with Previous Phrases", file: file, line: line)
            expectKept(page, "turning back to page \(page + 1)")
        }
    }

    /// Fails unless Basics' screen shows page `page` of its phrases,
    /// counted from zero: the line naming them, exactly that page's rows,
    /// each named by its place in the whole category, and Previous Phrases
    /// and Next Phrases dimmed only at the ends.
    @MainActor
    private func expectPhrasePage(
        _ page: Int, in app: XCUIApplication, window: CGRect, _ context: String,
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let words = Self.pageLine("Phrases", page: page)
        waitToAppear(shownText(words, in: app), "Basics' screen does not read “\(words)” (\(context))", file: file, line: line)
        let rows = try settledCategoryRows(in: app, window: window, "on page \(page + 1) (\(context))", file: file, line: line)
        XCTAssertEqual(
            rows.compactMap { Self.phraseNumber($0.name) }.sorted(), Array(Self.rows(ofPage: page)),
            "Basics' screen shows other rows than its page \(page + 1)'s (\(context))", file: file, line: line
        )
        XCTAssertEqual(
            app.buttons[LibraryChains.previousPhrases].isEnabled, page > 0,
            "Previous Phrases is not dimmed only on the first page, on page \(page + 1) (\(context))", file: file, line: line
        )
        XCTAssertEqual(
            app.buttons[LibraryChains.nextPhrases].isEnabled, page < Self.fullCategoryPages - 1,
            "Next Phrases is not dimmed only on the last page, on page \(page + 1) (\(context))", file: file, line: line
        )
    }

    /// Crosses page `page` of Basics' screen, at its top, to its foot and
    /// back, as a family looking for a phrase or for Rename might. Fails if
    /// Rename cannot be reached at the foot, if a held drag back from the
    /// foot moves the rows other than with the finger (`heldDrag`), or if
    /// the rows that showed whole at the top are not back in their frames
    /// once the screen is back at its top.
    @MainActor
    private func crossThePage(_ page: Int, in app: XCUIApplication, window: CGRect, file: StaticString = #filePath, line: UInt = #line) throws {
        let list = app.scrollViews.containing(.button, identifier: "libraryRename").firstMatch
        let top = try settledCategoryRows(in: app, window: window, "at page \(page + 1)'s top", file: file, line: line)
        // The list runs on under the navigation bar; only what lies below
        // the bar shows, and a drag started there could pull down the
        // system's own screens.
        let barBottom = app.navigationBars.firstMatch.frame.maxY
        let showing = CGRect(x: list.frame.minX, y: barBottom, width: list.frame.width, height: list.frame.maxY - barBottom)
        let shown = top.filter { showing.contains($0.frame) }
        XCTAssertTrue(
            shown.contains { Self.isPhraseRow($0.name) }, "no phrase row shows whole in Basics' screen \(showing): \(top)",
            file: file, line: line
        )
        let addPhrase = app.buttons["libraryAddPhrase"]
        let addPhraseTop = addPhrase.frame.minY

        let rename = app.buttons["libraryRename"]
        var swipes = 0
        while !(rename.isHittable && showing.contains(rename.frame)) {
            guard swipes < Self.mostSwipesAcrossAPage else {
                XCTFail("\(swipes) swipes did not bring Rename into view at the foot of Basics' page \(page + 1): \(rename.frame) in \(showing)", file: file, line: line)
                return
            }
            list.swipeUp(velocity: Self.crossingSwipe)
            swipes += 1
        }
        _ = try settledCategoryRows(in: app, window: window, "at the foot of page \(page + 1)", file: file, line: line)
        let distance = showing.height * 0.4
        for drag in 1...2 {
            try heldDrag(
                in: list, between: barBottom + Self.gutter, and: list.frame.maxY - Self.gutter, by: -distance,
                "drag \(drag) back from the foot of Basics' page \(page + 1)", file: file, line: line
            ) {
                try categoryRows(in: app, window: window)
            }
        }
        let back = backToTheTop(of: list, until: addPhrase, isAt: addPhraseTop, "Basics' screen", file: file, line: line)
        // What the crossing costs, for the log (docs/log/).
        print("CATEGORY-CROSSING page \(page + 1): swipes to the foot \(swipes), back to the top \(back)")
        let again = try settledCategoryRows(in: app, window: window, "back at page \(page + 1)'s top", file: file, line: line)
        for row in shown {
            guard let same = again.first(where: { $0.name == row.name }) else {
                XCTFail("\(row.name) is not back at the top of Basics' page \(page + 1): \(again)", file: file, line: line)
                continue
            }
            expectSameFrame(same.frame, row.frame, "\(row.name) is not back in its frame after crossing page \(page + 1) to its foot and back", file: file, line: line)
        }
    }

    /// Turns a long list's page with `next`, chosen with only a strip of
    /// its foot showing under the navigation bar (`footShowing`): as far
    /// down the page as a person can scroll with Next still in reach.
    /// Held drags, which choose nothing, bring the list there, and the
    /// strip is tapped where it lies, so XCTest scrolls nothing first.
    /// Fails unless the page turns to the one `words` names, every control
    /// `kept` names is in its frame from before the turn once the list
    /// comes to rest, and the point chosen then lies on `next`, dimmed at
    /// the list's last page, so a repeated activation there does nothing.
    /// `read` finds the controls each held drag compares. Prints
    /// `SHORT-PAGE-TURN` with the drags taken, the strip and the point, for
    /// the log (docs/log/).
    @MainActor
    private func turnWithOnlyTheFootShowing(
        of next: XCUIElement, to words: String, in list: XCUIElement, app: XCUIApplication,
        keeping kept: Set<String>, _ context: String, file: StaticString = #filePath, line: UInt = #line,
        reading read: () throws -> [ScreenControl]
    ) throws {
        let bar = app.navigationBars.firstMatch.frame.maxY
        let top = bar + Self.gutter
        let bottom = list.frame.maxY - Self.gutter
        let longest = Self.longestHeldDrag(between: top, and: bottom)
        let aim = (Self.footShowing.lowerBound + Self.footShowing.upperBound) / 2
        // How much less than the finger the list moved in the last drag: a
        // drag's first points go to the system deciding it is a drag.
        var lag: CGFloat = 0
        var drags = 0
        while !Self.footShowing.contains(next.frame.maxY - bar) {
            guard drags < Self.mostDragsToAFoot else {
                XCTFail(
                    "\(drags) held drags did not bring \(next.identifier)'s foot to between \(Self.footShowing.lowerBound) and \(Self.footShowing.upperBound) points under the navigation bar's foot at \(bar): at \(next.frame) (\(context))",
                    file: file, line: line
                )
                return
            }
            // Positive while Next's foot lies too low: the finger moves up.
            let needed = next.frame.maxY - bar - aim
            let length = abs(needed) + lag
            // A drag too short to hold goes the other way first, and the
            // next one comes back the whole way.
            let distance: CGFloat = length < Self.leastHeldDrag
                ? (needed > 0 ? -Self.leastHeldDrag : Self.leastHeldDrag)
                : (needed > 0 ? min(length, longest) : -min(length, longest))
            let foot = next.frame.maxY
            try heldDrag(
                in: list, between: top, and: bottom, by: distance, "bringing up \(next.identifier)'s foot, \(context)",
                file: file, line: line, reading: read
            )
            lag = min(max(abs(distance) - abs(next.frame.maxY - foot), 0), Self.leastHeldDrag / 2)
            drags += 1
        }
        let showing = next.frame.maxY - bar
        let before = try settled(context, "before \(next.identifier) is chosen", file: file, line: line, reading: read)
            .filter { kept.contains($0.name) }
        XCTAssertEqual(
            Set(before.map(\.name)), kept, "the controls kept in place were not all read before the turn (\(context)): \(before)",
            file: file, line: line
        )
        // The middle of the strip showing, below the bar's foot.
        let point = CGPoint(x: next.frame.midX, y: bar + showing / 2)
        print("SHORT-PAGE-TURN \(context): \(drags) held drags, \(showing) points of \(next.identifier) showing, chosen at \(point)")
        list.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: point.x - list.frame.minX, dy: point.y - list.frame.minY)
        ).tap()
        waitToAppear(
            shownText(words, in: app),
            "\(next.identifier), chosen at \(point) with \(showing) points of it showing, did not turn to “\(words)” (\(context))",
            file: file, line: line
        )
        waitUntil(next, "isEnabled == false", "\(next.identifier) is not dimmed on the last page (\(context))", file: file, line: line)
        let after = try settled(context, "after \(next.identifier) turned to the last page", file: file, line: line, reading: read)
        for control in before {
            guard let same = after.first(where: { $0.name == control.name }) else {
                XCTFail("\(control.name) was gone after the turn to the last page (\(context)): \(after)", file: file, line: line)
                continue
            }
            expectSameFrame(
                same.frame, control.frame,
                "\(control.name) moved as \(next.identifier), chosen with \(showing) points of it showing, turned to the last page (\(context))",
                file: file, line: line
            )
        }
        XCTAssertTrue(
            next.frame.contains(point),
            "the point chosen, \(point), is not on \(next.identifier) at \(next.frame) after the turn, so a repeated activation there meets something else (\(context))",
            file: file, line: line
        )
    }

    /// How much of Next shows under the navigation bar, in points, when
    /// `turnWithOnlyTheFootShowing` chooses it: a strip of its foot, less
    /// than a row, so the list is scrolled nearly as far as it can be with
    /// Next still in reach, where a turn to a short page pulled the list
    /// down furthest.
    private static let footShowing: ClosedRange<CGFloat> = 36...60

    /// The most held drags `turnWithOnlyTheFootShowing` takes to bring
    /// Next's foot into `footShowing`. Each comes within a few points of
    /// it, or goes back a short way to come at it with a drag long enough
    /// to hold (`leastHeldDrag`).
    private static let mostDragsToAFoot = 8

    /// Fails unless Basics' screen keeps its place while Apple's Dynamic
    /// Type check takes the text through other sizes and back, as a person
    /// who cannot read the list changes the text size: scrolled down to
    /// `deepPhraseRow` on the second page, every phrase row that showed
    /// whole below the navigation bar must be back in its frame. With rows
    /// built only as they scrolled into view, a round trip to the largest
    /// text and back ended 271 points higher on the Mac's iPhone simulator,
    /// and one to the smallest 476 points lower
    /// (docs/log/2026-12-09-backup-resource-budget.md). Leaves the screen
    /// back at its top.
    @MainActor
    private func keepThePagesPlaceAsTheTextSizeChanges(
        in app: XCUIApplication, window: CGRect, file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let list = app.scrollViews.containing(.button, identifier: "libraryRename").firstMatch
        let addPhrase = app.buttons["libraryAddPhrase"]
        let addPhraseTop = addPhrase.frame.minY
        try showWhole(app.buttons[Self.deepPhraseRow], in: list, app: app, "Basics' screen", file: file, line: line) {
            try categoryRows(in: app, window: window)
        }
        // Each frame read from XCTest is a look at the app, a second or
        // more on a busy machine, so the list's foot is read once, not
        // once a row.
        let barBottom = app.navigationBars.firstMatch.frame.maxY
        let listBottom = list.frame.maxY
        let rows = try settledCategoryRows(in: app, window: window, "with \(Self.deepPhraseRow) showing", file: file, line: line)
        let shown = rows.filter { Self.isPhraseRow($0.name) && $0.frame.minY >= barBottom && $0.frame.maxY <= listBottom }
        XCTAssertFalse(shown.isEmpty, "no phrase row shows whole in Basics' screen with \(Self.deepPhraseRow) showing: \(rows)", file: file, line: line)
        let context = "Basics' screen with \(shown.map(\.name).joined(separator: ", ")) showing"
        attachCapture(app, name: "library-\(context)".replacingOccurrences(of: ", ", with: "-"))
        let continued = continueAfterFailure
        continueAfterFailure = true
        defer { continueAfterFailure = continued }
        do {
            try assertPassesAccessibilityAudit(app, context: context, types: .dynamicType, file: file, line: line)
        } catch {
            XCTFail("Apple's audit stopped (\(context), Dynamic Type): \(error)", file: file, line: line)
        }
        let after = try settledCategoryRows(in: app, window: window, "after Apple's Dynamic Type check (\(context))", file: file, line: line)
        for row in shown {
            guard let again = after.first(where: { $0.name == row.name }) else {
                XCTFail("\(row.name) was gone after Apple's Dynamic Type check (\(context)): \(after)", file: file, line: line)
                continue
            }
            expectSameFrame(again.frame, row.frame, "\(row.name) moved during Apple's Dynamic Type check (\(context))", file: file, line: line)
        }
        backToTheTop(of: list, until: addPhrase, isAt: addPhraseTop, "Basics' screen", file: file, line: line)
    }

    /// A phrase row half way down the second page of a full category: deep
    /// enough that the rows above it were only estimated before pages (the
    /// Mac's iPhone lost its place with the sixteenth showing), and as far
    /// from the page's foot, so no text size can leave the list too short
    /// to keep it there.
    private static let deepPhraseRow = "libraryPhrase94"

    /// Swipes `list` down until `element`, which sat at `top` with the
    /// screen at its top, is back there and at rest. Returns the swipes it
    /// took.
    @MainActor
    @discardableResult
    private func backToTheTop(
        of list: XCUIElement, until element: XCUIElement, isAt top: CGFloat, _ context: String,
        file: StaticString = #filePath, line: UInt = #line
    ) -> Int {
        var swipes = 0
        while element.frame.minY < top - 0.5 {
            guard swipes < Self.mostSwipesAcrossAPage else {
                XCTFail("\(swipes) swipes did not bring \(context) back to its top: \(element.identifier) at \(element.frame), first at \(top)", file: file, line: line)
                return swipes
            }
            list.swipeDown(velocity: Self.crossingSwipe)
            swipes += 1
        }
        waitUntil("\(context) did not come to rest at its top: \(element.identifier) at \(element.frame), first at \(top)", file: file, line: line) {
            abs(element.frame.minY - top) <= 0.5
        }
        return swipes
    }

    /// The rows a long list shows at a time (`LibraryRules.mostEagerRows`,
    /// copied, since a test target cannot read the app's code).
    private static let pageSize = 64

    /// The pages a full category takes: eight, the last of 52 rows.
    private static let fullCategoryPages = (fullCategory + pageSize - 1) / pageSize

    /// The rows of a full category's page `page`, counted from zero.
    private static func rows(ofPage page: Int) -> Range<Int> {
        page * pageSize..<min((page + 1) * pageSize, fullCategory)
    }

    /// What the line over a full category's page `page` says, naming its
    /// rows as `kind` ("Phrases" or "Places").
    private static func pageLine(_ kind: String, page: Int) -> String {
        let shown = Self.rows(ofPage: page)
        return "\(kind) \(shown.lowerBound + 1) through \(shown.upperBound) of \(fullCategory)."
    }

    /// The words on screen reading exactly `words`.
    @MainActor
    private func shownText(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label == %@", words)).firstMatch
    }

    /// The most swipes a crossing of one page, or a way back to a screen's
    /// top or a question's end, takes before it fails. A full category's
    /// 500 rows took 87 fast swipes each way on CI's iPhone when they were
    /// one list (docs/log/2026-12-09-backup-resource-budget.md), so a page
    /// of 64 should take about 11; the limit only ends a list that never
    /// gets there, and the log says how many each crossing took
    /// (`CATEGORY-CROSSING`, `QUESTION-END`).
    private static let mostSwipesAcrossAPage = 30

    /// How fast a crossing swipes: XCUITest's fast swipe, the speed CI
    /// measured (docs/log/2026-12-09-backup-resource-budget.md, "The
    /// crossing's speed"). XCUITest's named speeds are markers, not speeds
    /// (`.fast` reads -30), so a multiple of one is a negative speed XCTest
    /// refuses.
    private static let crossingSwipe = XCUIGestureVelocity.fast

    /// The controls of a category's screen that scroll with it, from one
    /// snapshot: the page's phrase rows and the rows above and below them.
    @MainActor
    private func categoryRows(in app: XCUIApplication, window: CGRect) throws -> [ScreenControl] {
        let fixed: Set = [
            "libraryAddPhrase", LibraryChains.previousPhrases, LibraryChains.nextPhrases, "libraryChangePicture",
            "libraryMoveCategory", "libraryDeleteCategory", "libraryRename",
        ]
        return try screenControls(in: app, window: window).filter { fixed.contains($0.name) || Self.isPhraseRow($0.name) }
    }

    /// A category's screen's rows once two looks in a row find the same
    /// rows in the same frames: a scroll or a page turn has come to rest.
    @MainActor
    private func settledCategoryRows(
        in app: XCUIApplication, window: CGRect, _ context: String, file: StaticString = #filePath, line: UInt = #line
    ) throws -> [ScreenControl] {
        try settled("Basics' rows", context, file: file, line: line) {
            try categoryRows(in: app, window: window)
        }
    }

    /// What `read` finds once two looks in a row find the same controls in
    /// the same frames: a scroll or a page turn has come to rest. Fails,
    /// naming `what`, if they never do.
    @MainActor
    private func settled(
        _ what: String, _ context: String, file: StaticString = #filePath, line: UInt = #line,
        reading read: () throws -> [ScreenControl]
    ) throws -> [ScreenControl] {
        var previous = try read()
        var latest = previous
        let report = look(.response) {
            guard let controls = try? read() else { return false }
            (previous, latest) = (latest, controls)
            return !latest.isEmpty && latest.map(\.description) == previous.map(\.description)
        }
        if !report.held {
            XCTFail("\(what) did not come to rest (\(context)): \(latest); \(report.description)", file: file, line: line)
        }
        return latest
    }

    /// The place in its category of the phrase row `name`,
    /// `libraryPhrase` and its place counted from zero; nil for any other
    /// control.
    private static func phraseNumber(_ name: String) -> Int? {
        name.hasPrefix("libraryPhrase") ? Int(name.dropFirst("libraryPhrase".count)) : nil
    }

    /// Whether `name` is a category's phrase row.
    private static func isPhraseRow(_ name: String) -> Bool {
        phraseNumber(name) != nil
    }

    /// The Move question's places the accessibility tree holds, from one
    /// snapshot: the rows built so far.
    @MainActor
    private func builtPlaces(in app: XCUIApplication, window: CGRect) throws -> [ScreenControl] {
        try screenControls(in: app, window: window).filter { $0.name.hasPrefix(LibraryChains.movePlacePrefix) }
    }

    /// Fails unless the Move question shows at most a page of places
    /// (`pageSize`), every one of them one height, `height` when given.
    /// Returns that height.
    @MainActor
    private func expectBuiltPlacesOfOneHeight(
        _ height: CGFloat?, in app: XCUIApplication, window: CGRect, _ context: String,
        file: StaticString = #filePath, line: UInt = #line
    ) throws -> CGFloat {
        let places = try builtPlaces(in: app, window: window)
        XCTAssertFalse(places.isEmpty, "the Move question has built no places (\(context))", file: file, line: line)
        XCTAssertLessThanOrEqual(places.count, Self.pageSize, "the Move question shows \(places.count) places at once (\(context))", file: file, line: line)
        let expected = height ?? places.first?.frame.height ?? 0
        for place in places {
            XCTAssertEqual(
                place.frame.height, expected, accuracy: 0.5,
                "\(place.name) is not as tall as the other places (\(context)): \(places)", file: file, line: line
            )
        }
        return expected
    }

    /// Fails unless the Move question shows page `page` of Basics' places,
    /// counted from zero: the line naming them, exactly that page's places,
    /// each named by its place in the whole category, all one height
    /// (`height`, when given), and Previous Places and Next Places dimmed
    /// only at the ends. Returns that height.
    @MainActor
    private func expectPlacePage(
        _ page: Int, height: CGFloat?, in app: XCUIApplication, window: CGRect, _ context: String,
        file: StaticString = #filePath, line: UInt = #line
    ) throws -> CGFloat {
        let words = Self.pageLine("Places", page: page)
        waitToAppear(shownText(words, in: app), "the Move question does not read “\(words)” (\(context))", file: file, line: line)
        let prefix = LibraryChains.movePlacePrefix
        XCTAssertEqual(
            try builtPlaces(in: app, window: window).compactMap { Int($0.name.dropFirst(prefix.count)) }.sorted(),
            Array(Self.rows(ofPage: page)), "the Move question shows other places than its page \(page + 1)'s (\(context))",
            file: file, line: line
        )
        XCTAssertEqual(
            app.buttons[LibraryChains.previousPlaces].isEnabled, page > 0,
            "Previous Places is not dimmed only on the first page, on page \(page + 1) (\(context))", file: file, line: line
        )
        XCTAssertEqual(
            app.buttons[LibraryChains.nextPlaces].isEnabled, page < Self.fullCategoryPages - 1,
            "Next Places is not dimmed only on the last page, on page \(page + 1) (\(context))", file: file, line: line
        )
        return try expectBuiltPlacesOfOneHeight(height, in: app, window: window, context, file: file, line: line)
    }

    /// The Move question's controls above its places, Leave It Here,
    /// Previous Places and Next Places, from one snapshot.
    @MainActor
    private func questionTop(in app: XCUIApplication, window: CGRect) throws -> [ScreenControl] {
        let names: Set = [LibraryChains.wayBack, LibraryChains.previousPlaces, LibraryChains.nextPlaces]
        return try screenControls(in: app, window: window).filter { names.contains($0.name) }
    }

    /// Fails unless the Move question's controls above its places are all
    /// in the frames `top` read them in.
    @MainActor
    private func expectQuestionTop(
        _ top: [ScreenControl], in app: XCUIApplication, window: CGRect, _ context: String,
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        XCTAssertEqual(top.count, 3, "the Move question's top was read without all three of its controls: \(top)", file: file, line: line)
        let now = try questionTop(in: app, window: window)
        for control in top {
            guard let same = now.first(where: { $0.name == control.name }) else {
                XCTFail("\(control.name) was gone after \(context): \(now)", file: file, line: line)
                continue
            }
            expectSameFrame(same.frame, control.frame, "\(control.name) moved \(context)", file: file, line: line)
        }
    }

    /// Chooses the place numbered `place` on the Move question's page
    /// showing, once it shows whole (`showWhole`). Fails unless the place
    /// chosen then reads as the phrase's own place, where the person sees
    /// what happened without scrolling, the line at the question's top says
    /// it moved, and every place, Leave It Here, Previous Places and Next
    /// Places is where it was.
    @MainActor
    private func moveThePhrase(
        to place: Int, in app: XCUIApplication, window: CGRect, _ context: String,
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        let name = "\(LibraryChains.movePlacePrefix)\(place)"
        try showWhole(name, in: app, window: window, file: file, line: line)
        let kept: Set = [LibraryChains.wayBack, LibraryChains.previousPlaces, LibraryChains.nextPlaces]
        let read = {
            try self.screenControls(in: app, window: window).filter {
                $0.name.hasPrefix(LibraryChains.movePlacePrefix) || kept.contains($0.name)
            }
        }
        let before = try read()
        let chosen = app.buttons[name]
        chosen.tap()
        waitUntil("\(name) does not read as the phrase's own place once chosen (\(context)): \(chosen.label)", file: file, line: line) {
            chosen.label.hasPrefix("Leave “")
        }
        waitForLine("libraryQuestionResult", saying: "Moved.", in: app, file: file, line: line)
        let after = try read()
        XCTAssertEqual(
            after.map(\.name).sorted(), before.map(\.name).sorted(), "a move changed what the page shows (\(context))",
            file: file, line: line
        )
        for control in before {
            guard let same = after.first(where: { $0.name == control.name }) else { continue }
            expectSameFrame(same.frame, control.frame, "\(control.name) moved when a place was chosen (\(context))", file: file, line: line)
        }
    }

    /// Fails unless every built place's icon clears its row's corner by
    /// 2 points. Every Settings row takes the corner of a row of one line
    /// (`SettingsRowButtonStyle.shape`), here Leave It Here's half height,
    /// `corner`; a place whose words fill its row puts its icon, beside the
    /// first line, nearest that corner's curve, which the system's capsule
    /// cut on CI and the corner alone left the icon touching
    /// (`SettingsMetrics.wordsRoom(at:)`; docs/DECISIONS.md, "Concentric
    /// corners").
    ///
    /// Every place and its icon come from one snapshot: three live queries
    /// a row took 86 seconds on CI's iPad, past Settings' 90-second idle
    /// reset, which then took the question away mid-test.
    @MainActor
    private func expectIconsClearTheirCorner(
        in app: XCUIApplication, corner: CGFloat, file: StaticString = #filePath, line: UInt = #line
    ) throws {
        var places: [(name: String, frame: CGRect, icon: CGRect?)] = []
        var pending: [any XCUIElementSnapshot] = [try app.snapshot()]
        while let element = pending.popLast() {
            if element.elementType == .button, element.identifier.hasPrefix(LibraryChains.movePlacePrefix) {
                places.append((name: element.identifier, frame: element.frame, icon: firstImage(in: element)?.frame))
                continue
            }
            pending.append(contentsOf: element.children)
        }
        XCTAssertFalse(places.isEmpty, "the Move question has built no places", file: file, line: line)
        for place in places {
            guard let icon = place.icon else {
                XCTFail("\(place.name) shows no icon", file: file, line: line)
                continue
            }
            // Both frames come from one snapshot, so a window's offset
            // cancels out.
            let inset = CGPoint(x: icon.minX - place.frame.minX, y: icon.minY - place.frame.minY)
            // How far the icon's top leading point is from the centre of the
            // corner's curve, measured only where it is inside that corner.
            let reach = hypot(max(corner - inset.x, 0), max(corner - inset.y, 0))
            XCTAssertLessThanOrEqual(
                reach, corner - 2,
                "\(place.name)'s icon starts \(inset) into its row, within 2 points of the row's \(corner)-point corner",
                file: file, line: line
            )
        }
    }

    /// The first image inside `element`, in the order a query's
    /// `firstMatch` takes.
    @MainActor
    private func firstImage(in element: any XCUIElementSnapshot) -> (any XCUIElementSnapshot)? {
        for child in element.children {
            if child.elementType == .image { return child }
            if let image = firstImage(in: child) { return image }
        }
        return nil
    }

    /// Opens a screen with the control named `name`, and waits until
    /// `leaving`, a control of the screen it leaves, has gone.
    @MainActor
    private func open(_ name: String, leaving: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        app.buttons[name].tap()
        waitToDisappear(app.buttons[leaving], "\(name) did not open its screen", file: file, line: line)
    }

    /// Goes back with the standard Back button to the screen titled `title`,
    /// from a screen with no keyboard up. Fails if one is: that is
    /// `goBackWithTheKeyboardUp`'s to do.
    @MainActor
    private func back(to title: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(
            app.keyboards.firstMatch.exists,
            "the keyboard is up, so going back to \(title) could stall every later step of this launch: "
                + "use goBackWithTheKeyboardUp",
            file: file, line: line
        )
        app.buttons["BackButton"].tap()
        waitToAppear(app.navigationBars[title], "Back did not return to \(title)", file: file, line: line)
    }

    /// Goes back to the screen titled `title` with the keyboard still up,
    /// as a person does after Save, runs `check` there, and closes the app.
    /// UIKit animates a keyboard that leaves with its screen even with
    /// animations off, and XCTest's count of running animations can then
    /// stay above zero for the rest of the launch, so that it waits a
    /// minute before and after every later tap (docs/DECISIONS.md, "Tests",
    /// 2026-12-22). The count goes with the app. Keep `check` to one tap;
    /// looking at what is on screen waits for nothing. A test that goes on
    /// launches again with `storage: .kept`, so `check` holds whatever must
    /// be seen before the app reads its storage again.
    @MainActor
    private func goBackWithTheKeyboardUp(
        to title: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line, check: () -> Void
    ) {
        XCTAssertTrue(app.keyboards.firstMatch.exists, "no keyboard is up as it goes back to \(title)", file: file, line: line)
        // A failure below ends the test before the last line. This runs
        // then, ahead of `launchedApp`'s own, which turns the device back.
        addTeardownBlock {
            await MainActor.run {
                XCUIApplication().terminate()
            }
        }
        app.buttons["BackButton"].tap()
        waitToAppear(app.navigationBars[title], "Back did not return to \(title)", file: file, line: line)
        check()
        // Here, not in the next launch: `launchedApp` turns the device
        // first, and that waits for an app still open.
        app.terminate()
    }

    @MainActor
    private func closeSettings(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let backToTalking = app.buttons["backToTalking"]
        backToTalking.tap()
        waitToDisappear(backToTalking, "Settings did not close", file: file, line: line)
    }

    /// A phrase's row in a category, by its words: Home's tile under the
    /// cover can have the same words.
    @MainActor
    private func phraseRow(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label == %@", LibraryChains.phraseRowPrefix, words)).firstMatch
    }

    /// Home's tile for a phrase, by its words. Only with Settings closed:
    /// the Library's row can have the same words.
    @MainActor
    private func homeTile(_ words: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@", words)).firstMatch
    }

    @MainActor
    private func field(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// Puts the cursor after the field's words, deletes `deleting`
    /// characters, and types `words`.
    @MainActor
    private func replaceWords(in field: XCUIElement, with words: String, deleting: Int, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        waitToAppear(field, "the field is missing", file: file, line: line)
        // Below the words, so the cursor goes after them.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.9)).tap()
        waitToAppear(app.keyboards.firstMatch, "the field did not open the keyboard", file: file, line: line)
        app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: deleting) + words)
    }

    /// The label of Home's first phrase, top leading.
    @MainActor
    private func firstTile(in app: XCUIApplication) -> String? {
        app.buttons.matching(identifier: "phraseTile").allElementsBoundByIndex
            .map { ($0.label, $0.frame) }
            .min { ($0.1.minY, $0.1.minX) < ($1.1.minY, $1.1.minX) }?.0
    }

    /// One of Home's phrase tiles, from an accessibility snapshot.
    private struct HomeTile: Equatable, CustomStringConvertible {
        /// The start of its label, enough to tell the largest backup's
        /// phrases apart.
        let words: String
        let frame: CGRect

        /// An added phrase's category and place in it, counted from 1: the
        /// largest backup starts each phrase it adds with both, joined by a
        /// full stop (`LaunchOptions.largestBackup`). Nil for a starter
        /// phrase.
        var number: (category: Int, place: Int)? {
            let head = words.prefix { $0.isASCII && ($0.isNumber || $0 == ".") }
            let parts = head.split(separator: ".", omittingEmptySubsequences: false)
            guard parts.count == 2, let category = Int(parts[0]), let place = Int(parts[1]) else { return nil }
            return (category, place)
        }

        var description: String { "\(words) \(frame)" }
    }

    /// Where one grid puts its tiles: their height, each lane's leading
    /// edge and width, and the distance from a row's top to the next row's,
    /// when more than one row is built.
    private struct HomeGrid: CustomStringConvertible {
        let height: CGFloat
        let lanes: [(x: CGFloat, width: CGFloat)]
        let pitch: CGFloat?

        var description: String {
            "tiles \(height) points tall in lanes \(lanes), rows \(pitch.map { "\($0)" } ?? "unknown") points apart"
        }
    }

    /// Home's phrase tiles the accessibility tree holds, from one snapshot,
    /// in reading order: the rows built so far. Their frames are in the
    /// live window's space, as `screenControls` gives its controls, so they
    /// compare with frames from live queries, such as the grid's, on a
    /// windowed iPad too.
    @MainActor
    private func homeTiles(in app: XCUIApplication) throws -> [HomeTile] {
        let window = app.windows.firstMatch.frame
        var pending: [(any XCUIElementSnapshot, CGPoint)] = [(try app.snapshot(), .zero)]
        var tiles: [HomeTile] = []
        while let (element, inheritedOffset) = pending.popLast() {
            // On a windowed iPad, snapshot frames can be window-local
            // (`screenControls`).
            var offset = inheritedOffset
            if element.elementType == .window {
                offset = CGPoint(x: window.minX - element.frame.minX, y: window.minY - element.frame.minY)
            }
            if element.elementType == .button && element.identifier == "phraseTile" {
                let frame = element.frame.offsetBy(dx: offset.x, dy: offset.y)
                tiles.append(HomeTile(words: String(element.label.prefix(16)), frame: frame))
                continue
            }
            for child in element.children { pending.append((child, offset)) }
        }
        return tiles.sorted { ($0.frame.minY.rounded(), $0.frame.minX) < ($1.frame.minY.rounded(), $1.frame.minX) }
    }

    /// Home's phrase tiles once two looks in a row find the same tiles in
    /// the same frames: a scroll or a turn has come to rest.
    @MainActor
    private func settledHomeTiles(
        in app: XCUIApplication, _ context: String, file: StaticString = #filePath, line: UInt = #line
    ) throws -> [HomeTile] {
        var previous = try homeTiles(in: app)
        var latest = previous
        let report = look(.response) {
            guard let tiles = try? homeTiles(in: app) else { return false }
            (previous, latest) = (latest, tiles)
            return !latest.isEmpty && latest == previous
        }
        if !report.held {
            XCTFail("Home's phrase tiles did not come to rest (\(context)): \(latest); \(report.description)", file: file, line: line)
        }
        return latest
    }

    /// Swipes Home's phrase grid onward, toward its end, or back, until
    /// `reached` holds for the tiles built, and returns them. Each time the
    /// grid comes to rest, before `reached` is asked and before the next
    /// swipe, every tile built must sit as `grid` lays them out
    /// (`expectOneGrid`), so the rows built on the way, gone again by the
    /// end, are checked too.
    @MainActor
    private func swipeHomeGrid(
        onward: Bool, like grid: HomeGrid?, in app: XCUIApplication, _ context: String,
        file: StaticString = #filePath, line: UInt = #line, until reached: ([HomeTile]) -> Bool
    ) throws -> [HomeTile] {
        let scroller = app.scrollViews.containing(.button, identifier: "phraseTile").firstMatch
        var swipes = 0
        while true {
            let place = swipes == 0 ? context : "\(context), after \(swipes) swipes"
            let tiles = try settledHomeTiles(in: app, place, file: file, line: line)
            expectOneGrid(tiles, like: grid, place, file: file, line: line)
            if reached(tiles) {
                return tiles
            }
            if swipes == 60 {
                XCTFail("60 swipes did not reach the grid's place (\(context)): \(tiles)", file: file, line: line)
                return tiles
            }
            if onward { scroller.swipeUp(velocity: .fast) } else { scroller.swipeDown(velocity: .fast) }
            swipes += 1
        }
    }

    /// Fails unless `tiles` sit as one grid lays them out (invariants 8
    /// and 11): every tile one height; in every row, the first tile in the
    /// first lane, the second in the second and so on, each at its lane's
    /// leading edge and width; every row full but the one with the
    /// category's last phrase; rows a whole number of pitches apart; and
    /// each added phrase in its own lane and row, counted from the
    /// category's first place, so none is missing or out of order. The
    /// grid is `grid` when given, or else the topmost row's lanes and
    /// height, with the least distance between two rows' tops. Returns the
    /// grid.
    @MainActor
    @discardableResult
    private func expectOneGrid(
        _ tiles: [HomeTile], like grid: HomeGrid? = nil, _ context: String, file: StaticString = #filePath, line: UInt = #line
    ) -> HomeGrid? {
        let rows = Dictionary(grouping: tiles) { $0.frame.minY.rounded() }
            .sorted { $0.key < $1.key }
            .map { $0.value.sorted { $0.frame.minX < $1.frame.minX } }
        guard let firstRow = rows.first, let firstTile = firstRow.first else {
            XCTFail("Home shows no phrase tiles (\(context))", file: file, line: line)
            return nil
        }
        let tops = rows.map { $0[0].frame.minY }
        let shape = HomeGrid(
            height: grid?.height ?? firstTile.frame.height,
            lanes: grid?.lanes ?? firstRow.map { (x: $0.frame.minX, width: $0.frame.width) },
            pitch: grid?.pitch ?? zip(tops.dropFirst(), tops).map { $0 - $1 }.min()
        )
        let columns = shape.lanes.count
        for row in rows {
            let ends = row.contains { $0.number?.place == Self.fullCategory }
            XCTAssertTrue(
                ends ? row.count <= columns : row.count == columns,
                "a row of \(row.count) tiles in a grid of \(columns) lanes (\(context)): \(row)", file: file, line: line
            )
            for (tile, lane) in zip(row, shape.lanes) {
                let inLane = abs(tile.frame.minX - lane.x) <= 0.5 && abs(tile.frame.width - lane.width) <= 0.5
                    && abs(tile.frame.height - shape.height) <= 0.5
                XCTAssertTrue(inLane, "\(tile) is not in its lane of a grid of \(shape) (\(context))", file: file, line: line)
            }
        }
        guard let pitch = shape.pitch else { return shape }
        for top in tops {
            let rowsDown = ((top - tops[0]) / pitch).rounded()
            XCTAssertEqual(
                top, tops[0] + rowsDown * pitch, accuracy: 0.5,
                "a row starts between two of a grid of \(shape) (\(context)): \(tops)", file: file, line: line
            )
        }
        let numbered = rows.joined().compactMap { tile in tile.number.map { (tile: tile, number: $0) } }
        guard let reference = numbered.first else { return shape }
        for (tile, number) in numbered {
            XCTAssertEqual(number.category, reference.number.category, "\(tile) is from another category (\(context))", file: file, line: line)
            let lane = shape.lanes.firstIndex { abs($0.x - tile.frame.minX) <= 0.5 }
            XCTAssertEqual(lane, (number.place - 1) % columns, "\(tile) is not in its place's lane (\(context))", file: file, line: line)
            let rowsDown = CGFloat((number.place - 1) / columns - (reference.number.place - 1) / columns)
            XCTAssertEqual(
                tile.frame.minY, reference.tile.frame.minY + rowsDown * pitch, accuracy: 0.5,
                "\(tile) is not in its place's row, counted from \(reference.tile) (\(context))", file: file, line: line
            )
        }
        return shape
    }

    /// Fails unless each of `tiles` is among `now`, in its frame.
    @MainActor
    private func expectSameTiles(_ tiles: [HomeTile], in now: [HomeTile], _ context: String, file: StaticString = #filePath, line: UInt = #line) {
        for tile in tiles {
            guard let same = now.first(where: { $0.words == tile.words }) else {
                XCTFail("\(tile) is missing (\(context)): \(now)", file: file, line: line)
                continue
            }
            expectSameFrame(same.frame, tile.frame, "\(tile.words) left its place (\(context))", file: file, line: line)
        }
    }

    /// Waits up to `UIWait.response` for the line `identifier` to hold
    /// `words`.
    @MainActor
    private func waitForLine(_ identifier: String, saying words: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let element = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        waitUntil(
            "\(identifier) does not say “\(words)”: \(element.exists ? element.label : "missing")", file: file, line: line
        ) { element.exists && element.label.contains(words) }
    }

    /// The room from Export a Backup's foot to Restore from a Backup's top:
    /// Export's own line and the line Restore keeps above itself. Taken
    /// between the two rows, so it holds however the Library is scrolled.
    @MainActor
    private func restoreGap(in app: XCUIApplication) -> CGFloat {
        app.buttons[LibraryChains.restore].frame.minY - app.buttons[LibraryChains.export].frame.maxY
    }

    /// Fails unless the Library's line above Restore from a Backup says
    /// `words`, with them at its foot, a row's gap above Restore, and
    /// unless Restore keeps the room above it it had when it was chosen
    /// (`gap`, from `restoreGap`), so the words moved nothing.
    @MainActor
    private func expectLineAboveRestore(
        saying words: String, gap: CGFloat, in app: XCUIApplication,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        waitForLine("libraryBackupResult", saying: words, in: app, file: file, line: line)
        let restore = app.buttons[LibraryChains.restore]
        XCTAssertEqual(restoreGap(in: app), gap, accuracy: 1, "Saying “\(words)” moved Restore", file: file, line: line)
        let shown = app.descendants(matching: .any).matching(identifier: "libraryBackupResult").firstMatch.staticTexts.firstMatch
        XCTAssertEqual(
            shown.frame.maxY, restore.frame.minY - Self.rowSpacing, accuracy: 1,
            "“\(words)” at \(shown.frame) is not at the foot of its line, a row's gap above Restore at \(restore.frame)",
            file: file, line: line
        )
    }

    /// Every label each restore choice can show (`RestoreChoiceRow.labels`).
    private static let restoreChoiceLabels: [String: [String]] = [
        "libraryRestoreAdd": ["Add to My Phrases", "Added to My Phrases", "Already in Your Phrases"],
        "libraryRestoreReplace": ["Replace My Phrases", "Phrases Replaced", "Phrases Already Match"],
        LibraryChains.addPart: ["Add This Part", "Part Added", "Already in Your Phrases", "Part Not Added"],
    ]

    /// Fails unless the restore choice `choice` reads `label` and is on or
    /// dimmed as `enabled` says, unless no element outside it reads
    /// `label`, and unless none of its other labels is anywhere in the
    /// tree: so VoiceOver reads the words the row shows, once, and whether
    /// it is dimmed, and never the labels it keeps room for
    /// (`RestoreChoiceRowLabel`).
    ///
    /// XCUITest's tree also lists elements inside a button, which
    /// VoiceOver reads as one element, the button: on the owner's Mac, a
    /// choice's words were found twice when it was on and three times
    /// dimmed, where Settings' dimmed look draws them again over the
    /// system's (`SettingsRowButtonStyle`). So the words are counted
    /// outside the choice, and what is inside it is printed
    /// (`RESTORE-TREE`) for the record.
    @MainActor
    private func expectRestoreChoice(
        _ choice: XCUIElement, reads label: String, enabled: Bool, _ context: String, in app: XCUIApplication,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        let name = choice.identifier
        XCTAssertEqual(choice.label, label, "\(name) does not read \(label) (\(context))", file: file, line: line)
        XCTAssertEqual(choice.isEnabled, enabled, "\(name) is \(choice.isEnabled ? "on" : "dimmed") (\(context))", file: file, line: line)
        func reading(_ words: String, in element: XCUIElement) -> Int {
            element.descendants(matching: .any).matching(NSPredicate(format: "label == %@", words)).count
        }
        // The choice itself, then what is inside it: neither is a
        // descendant of itself.
        let inside = reading(label, in: choice)
        XCTAssertEqual(
            reading(label, in: app) - 1 - inside, 0,
            "\(label) is read outside \(name), or \(name) is not in the tree (\(context))", file: file, line: line
        )
        print("RESTORE-TREE \(name) \(enabled ? "on" : "dimmed") reading \(label) (\(context)): \(inside) inside it")
        print(choice.debugDescription)
        for other in Self.restoreChoiceLabels[name, default: []] where other != label {
            XCTAssertEqual(reading(other, in: app), 0, "\(name)'s hidden label \(other) is in the accessibility tree (\(context))", file: file, line: line)
        }
    }

    /// Fails unless each of `choices` draws every word of its label whole
    /// (`RenderedWords`): a row's frame can be right while its words are
    /// clipped (AGENTS.md, *Gotchas*). Each is first brought to show
    /// whole, clear of the navigation bar and the screen's foot.
    @MainActor
    private func expectDrawnWhole(
        _ choices: [XCUIElement], _ context: String, in app: XCUIApplication,
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        let question = app.scrollViews.containing(.button, identifier: LibraryChains.wayBack).firstMatch
        let moving = Set(choices.map(\.identifier) + [LibraryChains.wayBack])
        for choice in choices {
            try showWhole(choice, in: question, app: app, context, file: file, line: line) {
                try screenControls(in: app).filter { moving.contains($0.name) }
            }
            let label = choice.label
            let screenshot = choice.screenshot()
            let attachment = XCTAttachment(screenshot: screenshot)
            attachment.name = "\(context), \(label)"
            attachment.lifetime = .keepAlways
            add(attachment)
            let image = try XCTUnwrap(screenshot.image.cgImage, file: file, line: line)
            let words = try await RenderedWords.read(image)
            XCTAssertTrue(
                label.split(separator: " ").allSatisfy { RenderedWords.show(String($0), in: words) },
                "\(label) is not drawn whole (\(context)); read \(words)", file: file, line: line
            )
        }
    }

    /// Scrolls `scroll` until `control` lies wholly between a gutter under
    /// the navigation bar and one above `scroll`'s foot: held
    /// drags down the middle of its width, each aimed at bringing the
    /// control to the middle of that band, and each must move the
    /// controls `read` finds only with the finger (`heldDrag`). A
    /// question's choices can start far below what first shows
    /// (`LibraryQuestionPlace`): at the largest text size on a phone, the
    /// Restore question's choices started about 2,000 points below the
    /// screen's foot. Drags pressed 6 points from the trailing edge, so
    /// as to touch no row, left them there through 40 drags on the
    /// owner's Mac; a press there can take hold of the system's scroll
    /// indicator (docs/log/2026-12-09-backup-resource-budget.md, *Lists
    /// that move only with the finger*), and a drag that moves the list
    /// chooses nothing, wherever it starts. The last choice ends a gutter
    /// above the content's foot, so at the list's end it lies exactly at
    /// the band's foot: half a point is allowed for frames read a hair
    /// off.
    @MainActor
    private func showWhole(
        _ control: XCUIElement, in scroll: XCUIElement, app: XCUIApplication, _ context: String,
        file: StaticString = #filePath, line: UInt = #line, reading read: () throws -> [ScreenControl]
    ) throws {
        // Read once: only what is inside `scroll` moves, and each frame
        // read from XCTest is a look at the app, a second or more on a busy
        // machine.
        let top = app.navigationBars.firstMatch.frame.maxY + Self.gutter
        let bottom = scroll.frame.maxY - Self.gutter
        for _ in 0..<40 {
            let frame = control.frame
            if frame.minY >= top - 0.5 && frame.maxY <= bottom + 0.5 { return }
            // Positive while the control lies below the middle: the
            // finger moves up and takes the control with it.
            let towardTheMiddle = frame.midY - (top + bottom) / 2
            let length = min(max(abs(towardTheMiddle), Self.leastHeldDrag), Self.longestHeldDrag(between: top, and: bottom))
            try heldDrag(
                in: scroll, between: top, and: bottom, by: towardTheMiddle < 0 ? -length : length,
                "showing \(control.identifier), \(context)", file: file, line: line, reading: read
            )
        }
        XCTFail(
            "\(control.identifier) never showed whole between \(top) and \(bottom): at \(control.frame) (\(context))",
            file: file, line: line
        )
    }

    /// Scrolls the Library to Restore from a Backup and opens its question.
    @MainActor
    private func openRestore(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let restore = app.buttons[LibraryChains.restore]
        waitToAppear(restore, "the Library has no Restore from a Backup", file: file, line: line)
        for _ in 0..<16 where !restore.isHittable {
            app.swipeUp()
        }
        restore.tap()
        waitToAppear(app.buttons["libraryRestoreAdd"], "Restore from a Backup did not ask", file: file, line: line)
        waitToDisappear(restore, "the Restore question did not settle", file: file, line: line)
    }

    /// Waits up to `UIWait.response` for `element` to match `format`,
    /// after a tap.
    @MainActor
    private func waitUntil(_ element: XCUIElement, _ format: String, _ message: String, file: StaticString = #filePath, line: UInt = #line) {
        let predicate = NSPredicate(format: format)
        waitUntil(message, file: file, line: line) { predicate.evaluate(with: element) }
    }

    /// Settings' gutter round each screen's content
    /// (`SettingsMetrics.gutter`, in the app).
    private static let gutter: CGFloat = 16

    /// The most held drags `showTheRowsThatAsk` makes. Six bring the rows
    /// into place at the largest text on the phone, and each moves the
    /// screen 30 points there, so ten more bring back one that coasted up
    /// to 300 points past its place.
    private static let mostDragsToTheRows = 16

    /// Settings' gap between rows (`SettingsMetrics.rowSpacing`, in the
    /// app).
    private static let rowSpacing: CGFloat = 16

    /// The shortest drag `heldDrag` makes. On CI's busy iPad simulator a
    /// drag's touches reached the app late and bunched together: drags of
    /// 29 points moved the list not at all eleven times and then flicked
    /// it 124 points, while drags of 77 points and more moved it with the
    /// finger (docs/log/2026-12-09-backup-resource-budget.md).
    private static let leastHeldDrag: CGFloat = 100

    /// How far in from the end it leaves a held drag starts, as a share of
    /// the band it moves in.
    private static let heldDragInset: CGFloat = 0.2

    /// The longest held drag between `top` and `bottom`: one that starts
    /// `heldDragInset` in from one end and stops as far from the other.
    private static func longestHeldDrag(between top: CGFloat, and bottom: CGFloat) -> CGFloat {
        (bottom - top) * (1 - 2 * heldDragInset)
    }

    /// The frame of the scrolling screen that holds the control `name`:
    /// the Settings screen showing, from its top under the safety bar to
    /// its foot.
    @MainActor
    private func screenFrame(holding name: String, in app: XCUIApplication) -> CGRect {
        app.scrollViews.containing(.button, identifier: name).firstMatch.frame
    }

    /// A move redraws its places in the new order, so their words trade
    /// rows; were the rows of different heights, every row under one that
    /// grew would move, and a held look could rest nearest a place the
    /// person did not choose. Fails if a move question's places are not all
    /// one height (`LibraryEqualRowsLayout`). `controls` is the whole
    /// accessibility tree, not only what the window shows: at the largest
    /// text on the phone every place starts below the window (CI,
    /// 2026-11-05: Move Phrase's first place at 2,192 points in an
    /// 874-point window), and the tree still holds them.
    private func expectPlacesOfOneHeight(_ controls: [ScreenControl], in state: String, context: String) {
        let heights = controls.filter { $0.name.hasPrefix(LibraryChains.movePlacePrefix) }.map { $0.frame.height }
        XCTAssertGreaterThan(heights.count, 1, "\(state) has fewer than two places (\(context))")
        XCTAssertLessThan(
            (heights.max() ?? 0) - (heights.min() ?? 0), 0.5,
            "\(state)'s places are not all one height: \(heights) (\(context))"
        )
    }

    /// Fails unless a question's way back takes the place of the row that
    /// asked, read at `row` as it was chosen: the row's frame, moved the
    /// least that keeps it whole in what the question's content shows,
    /// from a gutter under the navigation bar to a gutter above the
    /// screen's foot (`LibraryQuestionPlace`; `SettingsScreenFrames`). A row
    /// that showed whole there gives exactly its frame; one partly under
    /// the bar or past the foot, a way back a little lower or higher.
    @MainActor
    private func expectInRowsPlace(
        _ wayBack: XCUIElement, row: CGRect, _ message: String, in app: XCUIApplication,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        let top = app.navigationBars.firstMatch.frame.maxY + Self.gutter
        let bottom = screenFrame(holding: "libraryWayBack", in: app).maxY - Self.gutter
        let place = CGRect(x: row.minX, y: min(max(row.minY, top), bottom - row.height), width: row.width, height: row.height)
        expectSameFrame(wayBack.frame, place, "\(message), from the row at \(row) with content showing from \(top) to \(bottom)", file: file, line: line)
    }

    @MainActor
    private func expectSameFrame(_ frame: CGRect, _ original: CGRect, _ message: String, file: StaticString = #filePath, line: UInt = #line) {
        let same = abs(frame.minX - original.minX) <= 1 && abs(frame.minY - original.minY) <= 1
            && abs(frame.maxX - original.maxX) <= 1 && abs(frame.maxY - original.maxY) <= 1
        XCTAssertTrue(same, "\(message): \(frame), not \(original)", file: file, line: line)
    }
}
