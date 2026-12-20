import UIKit
import XCTest

/// Settings opened with Home's own button, and what a look that stays where
/// it was meets on each side (invariant 10; docs/DECISIONS.md, "Settings on
/// Home"). Under AssistiveTouch Dwell, head tracking or Eye Tracking the
/// pointer is still resting on the control just used when the next screen
/// appears, so a held look can activate whatever is now nearest.
///
/// - Opening: the spot where Home's Settings was is nearest Family Setup,
///   which only opens the next screen.
/// - Closing: Back to Talking lies over Home's Phrases, and the spot where
///   it was is nearest Phrases, which does nothing while the phrases show
///   (docs/DECISIONS.md, "Typing on Home"). Before typing came to Home, it
///   was nearest Emergency, and before that Again, which speaks.
/// - Chains: on the way in, it also reads Family Setup and, where its row
///   shows, Set Up Step by Step's first step, the guide that step's Learn
///   About Each Way opens, the second step, which the first step's Next
///   opens, and the later steps (the voice, turning on what was chosen,
///   keeping Brickson open and the summary), each opened by Next on the
///   step before it, with Done on the summary going back to Family Setup,
///   and has the chain engine follow every chain of held activations from
///   Home's Settings and from each control of those screens, out to Home
///   and back (`SettingsChains`, `ChainEngine`). No
///   chain closes Settings under the look: the first screen's Family Setup
///   row sits where Home's frames say it is safe, Set Up Step by Step takes
///   its place on Family Setup, Learn About Each Way takes that place on
///   the first step, and the guide's one control, Done, lies in Back to
///   Talking's frame (docs/DECISIONS.md, "Settings' first row, placed from
///   Home's frames", "The first step's own rows"). No chain saves an
///   answer: the first step's answers start below every place a look can
///   be resting on the way in, Next only moves on, and the second step's
///   choices lie where a look resting on Next meets Next again
///   (`SetupChoicesPlace`; docs/DECISIONS.md, "The late-stage profile").
///   Three hazards on the later steps are open, not accepted, until a
///   placement removes them or the owner accepts them, and reported
///   rather than failed on: a look
///   held on the second step's Next meets a speed or a voice on the voice
///   step, one held on the voice step's Next meets Open Dwell Control
///   Settings, and one held on the summary's Done meets the check-in
///   card's rows (`SettingsChains.OpenHazard`; docs/DECISIONS.md, "The
///   later setup steps, reached with a held look"). The same controls met
///   any other way still fail.
///   With a check-in due (`--check-in-due`), it also reads the first step
///   the card's Go Through Setup Again opens, with Learn About Each Way in
///   that button's place, and the one Set Up Step by Step opens once the
///   card is answered, with the answers clear of where the card's rows
///   were, and follows chains through the card's rows into both. Any
///   other hazard fails, a check-in answered unasked among them. Where Family
///   Setup's Voice Settings row shows, it also reads Voice Settings, with
///   Back to Family Setup in the row's place and the speeds and voices
///   below it, and goes back with it to check that the row is back under
///   it; no chain acts on the voice there (docs/DECISIONS.md, "Voice
///   Settings, reached with a held look").
/// - Voice Settings from a scrolled Family Setup, at the largest text size,
///   where Family Setup scrolls on CI's iPhone and iPad: the way back takes
///   the place the row showed in, and no chain acts on the voice.
///
/// "Nearest" is scored two ways, because how Snap to Item picks a target is
/// a device check (docs/HANDOFF.md, *Checks that need a real device*): by
/// the nearest centre and by the nearest edge, with ties counted. Both must
/// name the same harmless control. This reads the frames the app hands to
/// assistive technologies on the simulator CI runs; it is not evidence of
/// what a person's gaze does on a device.
final class SettingsOnHomeTests: XCTestCase {
    /// Home's controls that keep their place in every state, by the name
    /// `screenControls(in:)` gives them. The category names are copied from
    /// Brickson/Resources/StarterPhrases.json, as in `HomeLayoutTests`.
    private static let fixedOnHome = [
        "Yes", "No", "Emergency", "Again", "getAttention", "phrases", "type", "settings",
        "Basics", "Needs", "Conversation", "Feelings",
    ]
    private static let everydayCategories = ["Basics", "Needs", "Conversation", "Feelings"]
    /// The room between a Settings screen's scroll view and its content
    /// (`SettingsMetrics.gutter`).
    private static let gutter: CGFloat = 16
    private static let firstRunHint = "Family: help with setting up is in Settings."

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    @MainActor
    func testOpeningSettingsFromHomeAtDefaultText() throws {
        try checkTheWayInAndOut(textSize: .large, orientation: .portrait)
    }

    @MainActor
    func testOpeningSettingsFromHomeAtTheLargestText() throws {
        try checkTheWayInAndOut(textSize: .ax5, orientation: .portrait)
    }

    /// With a check-in due, where its card shows without scrolling: on
    /// CI's iPhone and iPad at the default size and on the iPad at the
    /// largest. On the phone at the largest size the card lies below the
    /// first screenful, which the chains do not read (docs/HANDOFF.md,
    /// *Known gaps*).
    @MainActor
    func testOpeningSettingsWithACheckInDueAtDefaultText() throws {
        try checkTheWayInAndOut(textSize: .large, orientation: .portrait, checkInDue: true)
    }

    @MainActor
    func testOpeningSettingsWithACheckInDueAtTheLargestText() throws {
        try checkTheWayInAndOut(textSize: .ax5, orientation: .portrait, checkInDue: true)
    }

    /// Voice Settings opened from Family Setup scrolled, at the largest
    /// text size, where Family Setup scrolls on CI's iPhone and iPad: first,
    /// where the row starts below the first screenful (the iPhone), with
    /// only its top part showing at the foot of the screen, then with the
    /// row whole and higher than it lies in Family Setup's content. Fails
    /// if Back to Family Setup is not where the row showed, as when its
    /// place ignored the scroll (`SetupAnswersPlace.shown`), or reaches
    /// past the foot of what shows, as when the screen's frames never
    /// reached its placement (`LibraryQuestionPlace`); if going back does
    /// not put the row under it again, as when Family Setup did not keep
    /// its scroll; or if any chain from the row, from Family Setup's other
    /// controls or from Voice Settings' meets a hazard. Settings' first
    /// screen is left out: Family Setup always opens from it unscrolled,
    /// which the other tests read.
    @MainActor
    func testVoiceSettingsFromAScrolledFamilySetup() throws {
        let app = launchedApp(textSize: .ax5, shortTimeouts: false)
        let window = app.windows.firstMatch.frame
        let context = "AX5 text, portrait, \(UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"), "
            + "Family Setup scrolled, window \(window.size)"
        assertReachable("Settings", in: app, context: context)
        let home = try screenControls(in: app)
        app.buttons["settings"].tap()
        waitToAppear(app.buttons["familySetup"], "Settings did not open from Home (\(context))")
        open("familySetup", leaving: "familySetup", in: app, context: context)

        let row = app.buttons[SettingsChains.voiceSettingsRow]
        waitToAppear(row, "Family Setup has no Voice Settings row (\(context))")
        let unscrolled = row.frame
        let top = app.navigationBars[SettingsChains.familySetup].frame.maxY
        let list = app.scrollViews.containing(.button, identifier: SettingsChains.voiceSettingsRow).firstMatch
        let bottom = list.frame.maxY
        let foot = bottom - Self.gutter
        // Held drags, which leave nothing to coast, aiming the row's top at
        // `target`, until `placed` holds.
        func drag(toTop target: CGFloat, until placed: () -> Bool) -> Int {
            var drags = 0
            while !placed(), drags < 10 {
                let distance = max(-(foot - top) * 0.6, min((foot - top) * 0.6, row.frame.minY - target))
                let start = app.coordinate(withNormalizedOffset: .zero).withOffset(
                    CGVector(dx: window.midX, dy: distance > 0 ? foot - 8 : top + Self.gutter + 8)
                )
                start.press(
                    forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -distance)), withVelocity: .slow,
                    thenHoldForDuration: 0.3
                )
                drags += 1
            }
            return drags
        }
        // Rows hidden under the navigation bar or past the scroll view's
        // foot are left out; whether a dwell can reach them is unproven
        // until the device check answers (docs/DEVICE-CHECKS.md, B4). The
        // bar's own controls stay.
        let shows = { (control: ScreenControl) in
            [SettingsChains.back, SettingsChains.backToTalking].contains(control.name)
                || (control.frame.maxY > top && control.frame.minY < bottom)
        }
        // Reads Family Setup as it rests, then Voice Settings from its row,
        // and scores the chains through both.
        func readAndScore(_ place: String) throws {
            let familySetup = try Self.onCover(screenControls(in: app)).filter(shows)
            attachCapture(app, name: "family-setup-\(place)-\(context)".replacingOccurrences(of: ", ", with: "-"))
            let shown = try XCTUnwrap(familySetup.first { $0.name == SettingsChains.voiceSettingsRow }?.frame, "\(context)")
            let voiceSettings = try readVoiceSettings(from: shown, foot: foot, in: app, window: window, context: "\(context), \(place)")
            checkChains(
                home: home,
                screens: SettingsChains.Screens(
                    root: [],
                    familySetup: Self.named(familySetup),
                    firstStep: nil,
                    voiceSettings: Self.named(Self.onScreen(voiceSettings, in: window))
                ),
                window: window, context: "\(context), \(place)"
            )
        }

        // Only the row's top part showing, its middle above the foot so a
        // tap meets it where it shows: possible only where the row starts
        // below the first screenful.
        if unscrolled.maxY > foot + 4 {
            func inPart() -> Bool {
                let frame = row.frame
                return frame.maxY > foot + 4 && frame.midY < foot - 4
            }
            let drags = drag(toTop: foot - unscrolled.height * 0.75, until: inPart)
            XCTAssertTrue(inPart(), "the Voice Settings row at \(row.frame) was not brought into view in part, in \(drags) drags (\(context))")
            try readAndScore("row-in-part")
        }

        // The row whole, at least a third of its height higher than
        // unscrolled.
        func whole() -> Bool {
            let frame = row.frame
            return frame.minY >= top + Self.gutter && frame.maxY <= foot && frame.minY < unscrolled.minY - frame.height / 3
        }
        let drags = drag(toTop: top + Self.gutter + (foot - top - Self.gutter - unscrolled.height) / 2, until: whole)
        XCTAssertTrue(whole(), "the Voice Settings row at \(row.frame) was not brought whole into view, scrolled, in \(drags) drags (\(context))")
        try readAndScore("row-whole")
    }

    /// The step that turns on what was chosen shows only the ways chosen on
    /// the first step, so where its Open Dwell Control Settings sits, which
    /// leaves Brickson for the Settings app, depends on the answers: with
    /// Eye Tracking alone, or Head Tracking alone, it comes soon after the
    /// step's first words, which a look held on Next walks into. Chooses
    /// each alone in turn, at the default text size, reads the second step
    /// and the later steps, and fails on any hazard a held look meets
    /// there but those recorded as open (`SettingsChains.OpenHazard`),
    /// which it reports. Home is left out: an answer changes Home's sizes as Settings
    /// closes, which `ProfileChoiceTests` scores.
    @MainActor
    func testTheLaterStepsWithEyeOrHeadTrackingChosen() throws {
        let app = launchedApp(shortTimeouts: false)
        let window = app.windows.firstMatch.frame
        let device = UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"
        app.buttons["settings"].tap()
        waitToAppear(app.buttons["familySetup"], "Settings did not open from Home (\(device))")
        let cover = try Self.onCover(screenControls(in: app))
        open("familySetup", leaving: "familySetup", in: app, context: device)
        let familySetup = try Self.onCover(screenControls(in: app))
        open("guidedSetup", leaving: "guidedSetup", in: app, context: device)
        var chosen: String?
        for way in ["Eye Tracking", "Head Tracking"] {
            let context = "default text, portrait, \(device), \(way) chosen, window \(window.size)"
            // One way alone. A choice only ever adds, so the way chosen
            // before goes with Clear My Choices.
            if let before = chosen {
                let cleared = app.buttons[before]
                app.buttons["Clear My Choices"].tap()
                waitUntil("Clear My Choices did not clear \(before) on the first step (\(context))") { !cleared.isSelected }
            }
            let answer = app.buttons[way]
            waitToAppear(answer, "the first step has no \(way) (\(context))")
            answer.tap()
            waitUntil("\(way) is not chosen on the first step (\(context))") { answer.isSelected }
            chosen = way
            open(SettingsChains.firstStepNext, leaving: SettingsChains.learnAboutEachWay, in: app, context: context)
            waitToAppear(app.navigationBars[SettingsChains.secondStep], "Next did not open the second step (\(context))")
            let secondStep = try Self.onCover(screenControls(in: app))
            let later = try readTheLaterSteps(in: app, context: context)
            open(SettingsChains.back, leaving: "restBoardEveryCategory", in: app, context: context)
            waitToAppear(app.navigationBars[SettingsChains.firstStep], "Back did not return to the first step (\(context))")

            let shown = { (controls: [ScreenControl]) in Self.named(Self.onScreen(controls, in: window)) }
            let screens = SettingsChains.Screens(
                root: shown(cover), familySetup: shown(familySetup), firstStep: nil, secondStep: shown(secondStep),
                voiceStep: later.first.map(shown), turnOnStep: later.dropFirst().first.map(shown),
                keepOpenStep: later.dropFirst(2).first.map(shown), readyStep: later.dropFirst(3).first.map(shown)
            )
            XCTAssertEqual(later.count, 4, "the later steps were not all read (\(context))")
            XCTAssertTrue(
                later.dropFirst().first?.contains { $0.name == SettingsChains.openDwellControlSettings } ?? false,
                "the step that turns on what was chosen has no Open Dwell Control Settings (\(context))"
            )
            // Back to Talking closes onto a Home this map does not hold, so
            // chains end there.
            let settings = SettingsChains.map(screens, closingOnto: "Home, not scored here")
            XCTAssertEqual(settings.unknown, [], "the chains do not know what these controls do (\(context))")
            let hazards = settings.map.hazards(from: SettingsChains.starts(in: settings.map, home: "Home, not scored here"))
            let (open, rest) = Self.recordedAsOpen(hazards)
            let found = ChainFinding.findings(in: rest).map { finding in
                "\(SettingsChains.kind(of: finding.example)?.rawValue ?? "none"): \(finding)"
            }
            let report = XCTAttachment(string: (found + open).joined(separator: "\n"))
            report.name = "later-steps-chains-\(context)".replacingOccurrences(of: ", ", with: "-")
            report.lifetime = .keepAlways
            add(report)
            XCTAssertEqual(found, [], "a held look meets a hazard on the steps (\(context))")
        }
    }

    /// The iPhone keeps portrait (docs/DECISIONS.md, "Orientations"), so
    /// this checks the iPad's other arrangement only.
    @MainActor
    func testOpeningSettingsFromHomeInLandscape() throws {
        try XCTSkipIf(UIDevice.current.userInterfaceIdiom == .phone, "the iPhone is portrait only")
        try checkTheWayInAndOut(textSize: .large, orientation: .landscapeLeft)
    }

    /// Fails if a first launch does not tell the family where setup is, or
    /// if the line stays once Family Setup has been opened.
    @MainActor
    func testTheFirstRunHintShowsUntilFamilySetupOpens() {
        let app = launchedApp()
        waitToAppear(app.staticTexts[Self.firstRunHint], "a first launch shows no setup hint")

        app.buttons["settings"].tap()
        let familySetup = app.buttons["familySetup"]
        waitToAppear(familySetup, "Settings did not open from Home")
        familySetup.tap()
        waitToAppear(app.navigationBars["Family Setup"], "Family Setup did not open")
        app.buttons["backToTalking"].tap()

        let placeholder = app.staticTexts["Choose a phrase to speak it."]
        waitToAppear(placeholder, "Home did not show its placeholder after Family Setup was opened")
        XCTAssertFalse(app.staticTexts[Self.firstRunHint].exists, "the setup hint is still showing after Family Setup was opened")
    }

    @MainActor
    private func checkTheWayInAndOut(textSize: UITestTextSize, orientation: UIDeviceOrientation, checkInDue: Bool = false) throws {
        // Settings' full idle limit: reading and capturing three screens can
        // take longer than the 3-second test limit, and a reset part way
        // would put Settings back on its first screen (as in `SettingsTests`).
        let app = launchedApp(
            textSize: textSize, orientation: orientation, arguments: checkInDue ? ["--check-in-due"] : [], shortTimeouts: false
        )
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        // A query straight after a rotation can read the frames from before
        // the turn, so wait for the window to turn first.
        waitUntil("the window did not turn to \(orientation.isLandscape ? "landscape" : "portrait")") {
            let frame = app.windows.firstMatch.frame
            return (frame.width > frame.height) == orientation.isLandscape
        }
        let window = app.windows.firstMatch.frame
        let context = "\(textSize.name), \(orientation.isLandscape ? "landscape" : "portrait"), \(isPad ? "iPad" : "iPhone"), window \(window.size)"
            + (checkInDue ? ", check-in due" : "")

        assertReachable("Settings", in: app, context: context)
        let home = try screenControls(in: app)
        let before = Self.fixedFrames(home)
        let settings = try XCTUnwrap(before["settings"], "Home has no Settings button (\(context))")
        let phrases = try XCTUnwrap(before["phrases"], "Home has no Phrases (\(context))")

        // In: where Home's Settings was, Settings' first screen.
        app.buttons["settings"].tap()
        let back = app.buttons["backToTalking"]
        waitToAppear(back, "Settings did not open from Home (\(context))")
        waitToAppear(app.buttons["familySetup"], "Settings opened without Family Setup (\(context))")
        let cover = try Self.onCover(screenControls(in: app))
        attachCapture(app, name: "settings-opened-\(context)".replacingOccurrences(of: ", ", with: "-"))
        // Back to Talking over Phrases, centred and as tall: Phrases' frame
        // on a phone, a column of it on wider windows (`HomeLayout.backToTalking`).
        let way = back.frame
        XCTAssertTrue(
            phrases.insetBy(dx: -1, dy: -1).contains(way) && abs(way.midX - phrases.midX) <= 1 && abs(way.height - phrases.height) <= 1,
            "Back to Talking at \(way) is not over Phrases at \(phrases) (\(context))"
        )
        let landing = nearestControls(to: settings.center, among: cover)
        XCTAssertEqual(landing.byCentre, ["familySetup"], "Home's Settings at \(settings) is nearest \(landing.byCentre) by centre in Settings (\(context)): \(cover)")
        XCTAssertEqual(landing.byEdge, ["familySetup"], "Home's Settings at \(settings) is nearest \(landing.byEdge) by edge in Settings (\(context)): \(cover)")

        // Further in, for the chains: Family Setup, then the first step of
        // Set Up Step by Step where its row shows without scrolling. Each
        // is read once the screen before it has gone.
        open("familySetup", leaving: "familySetup", in: app, context: context)
        let familySetup = try Self.onCover(screenControls(in: app))
        attachCapture(app, name: "family-setup-opened-\(context)".replacingOccurrences(of: ", ", with: "-"))
        // Voice Settings where its row shows whole without scrolling, read
        // and left with its way back, which returns to Family Setup as it
        // was.
        var voiceSettings: [ScreenControl]?
        let foot = app.scrollViews.containing(.button, identifier: SettingsChains.voiceSettingsRow).firstMatch.frame.maxY - Self.gutter
        if let row = familySetup.first(where: { $0.name == SettingsChains.voiceSettingsRow }), row.frame.maxY <= foot {
            voiceSettings = try readVoiceSettings(from: row.frame, foot: foot, in: app, window: window, context: context)
        }
        var firstStep: [ScreenControl]?
        var eachWay: [ScreenControl]?
        var secondStep: [ScreenControl]?
        var laterSteps: [[ScreenControl]] = []
        if Self.onScreen(familySetup, in: window).contains(where: { $0.name == SettingsChains.guidedSetupRow }) {
            open("guidedSetup", leaving: "guidedSetup", in: app, context: context)
            let step = try Self.onCover(screenControls(in: app))
            firstStep = step
            attachCapture(app, name: "first-step-opened-\(context)".replacingOccurrences(of: ", ", with: "-"))
            if Self.onScreen(step, in: window).contains(where: { $0.name == SettingsChains.learnAboutEachWay }) {
                eachWay = try readTheGuide(over: step, in: app, backToTalking: way, window: window, context: context)
            }
            // The second step, through Next, in the bar at the foot of
            // every step, read once the first step has gone.
            open(SettingsChains.firstStepNext, leaving: SettingsChains.learnAboutEachWay, in: app, context: context)
            waitToAppear(
                app.navigationBars[SettingsChains.secondStep],
                "Next did not open the second step (\(context))"
            )
            secondStep = try Self.onCover(screenControls(in: app))
            attachCapture(app, name: "second-step-opened-\(context)".replacingOccurrences(of: ", ", with: "-"))
            laterSteps = try readTheLaterSteps(in: app, context: context)
        }
        var fromCheckIn: [ScreenControl]?
        var afterCheckIn: [ScreenControl]?
        var secondAfterCheckIn: [ScreenControl]?
        if checkInDue {
            XCTAssertTrue(
                familySetup.contains { $0.name == SettingsChains.checkInGoThrough }, "Family Setup shows no check-in card (\(context))"
            )
            if let goThrough = Self.onScreen(familySetup, in: window).first(where: { $0.name == SettingsChains.checkInGoThrough }),
               secondStep != nil {
                (fromCheckIn, afterCheckIn, secondAfterCheckIn) = try readTheCheckIn(
                    goThrough: goThrough.frame, familySetup: familySetup, in: app, window: window, context: context
                )
            }
            // The card shows without scrolling on every window CI runs this
            // on but the phone at the largest size, as the chain model has
            // it (`SettingsChainsTests`), so both steps are read there.
            if isPad || textSize != .ax5 {
                XCTAssertNotNil(fromCheckIn, "the first step from the check-in was not read (\(context))")
                XCTAssertNotNil(afterCheckIn, "the first step after the check-in was not read (\(context))")
            }
        }
        checkChains(
            home: home, screens: SettingsChains.Screens(
                root: Self.named(Self.onScreen(cover, in: window)),
                familySetup: Self.named(Self.onScreen(familySetup, in: window)),
                firstStep: firstStep.map { Self.named(Self.onScreen($0, in: window)) },
                eachWay: eachWay.map { Self.named(Self.onScreen($0, in: window)) },
                secondStep: secondStep.map { Self.named(Self.onScreen($0, in: window)) },
                firstStepFromCheckIn: fromCheckIn.map { Self.named(Self.onScreen($0, in: window)) },
                firstStepAfterCheckIn: afterCheckIn.map { Self.named(Self.onScreen($0, in: window)) },
                secondStepAfterCheckIn: secondAfterCheckIn.map { Self.named(Self.onScreen($0, in: window)) },
                voiceSettings: voiceSettings.map { Self.named(Self.onScreen($0, in: window)) },
                voiceStep: laterSteps.first.map { Self.named(Self.onScreen($0, in: window)) },
                turnOnStep: laterSteps.dropFirst().first.map { Self.named(Self.onScreen($0, in: window)) },
                keepOpenStep: laterSteps.dropFirst(2).first.map { Self.named(Self.onScreen($0, in: window)) },
                readyStep: laterSteps.dropFirst(3).first.map { Self.named(Self.onScreen($0, in: window)) }
            ),
            window: window, context: context
        )

        // Out: where Back to Talking was, Home.
        back.tap()
        waitToAppear(app.buttons["Yes"], "Home did not come back (\(context))")
        waitToDisappear(back, "Settings did not close (\(context))")
        let after = try screenControls(in: app)
        attachCapture(app, name: "settings-closed-\(context)".replacingOccurrences(of: ", ", with: "-"))
        let returning = nearestControls(to: way.center, among: after)
        XCTAssertEqual(returning.byCentre, ["phrases"], "Back to Talking at \(way) is nearest \(returning.byCentre) by centre on Home (\(context))")
        XCTAssertEqual(returning.byEdge, ["phrases"], "Back to Talking at \(way) is nearest \(returning.byEdge) by edge on Home (\(context))")

        // Opening and closing Settings moves nothing on Home.
        for (name, frame) in Self.fixedFrames(after) {
            guard let original = before[name] else {
                XCTFail("\(name) appeared on Home after Settings closed (\(context))")
                continue
            }
            for (edge, actual, expected) in [
                ("left", frame.minX, original.minX),
                ("top", frame.minY, original.minY),
                ("right", frame.maxX, original.maxX),
                ("bottom", frame.maxY, original.maxY),
            ] {
                XCTAssertEqual(actual, expected, accuracy: 1, "\(name)'s \(edge) edge moved after Settings (\(context))")
            }
        }
        XCTAssertEqual(Set(Self.fixedFrames(after).keys), Set(before.keys), "Home's fixed controls changed after Settings (\(context))")
    }

    // MARK: Chains

    /// Opens a Settings screen with the control named `name`, and waits
    /// until `leaving`, a control of the screen it leaves, has gone, so the
    /// next screen is read where it rests rather than as it slides in.
    /// `whereItShows` taps the middle of the control where it rests, for a
    /// control that shows only in part: an element's own tap may first
    /// scroll it whole into view, which a held look never does.
    @MainActor
    private func open(
        _ name: String, leaving: String, whereItShows: Bool = false, in app: XCUIApplication, context: String
    ) {
        if whereItShows {
            app.buttons[name].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        } else {
            app.buttons[name].tap()
        }
        waitToDisappear(app.buttons[leaving], "\(name) did not open its screen (\(context))")
    }

    /// From the second step, walks Next through the later steps (the voice,
    /// turning on what was chosen, keeping Brickson open, and the summary),
    /// reading each where it rests once the step before it has gone, then
    /// comes back with Back, step by step, to the second step, where the
    /// check-in's reads start. Their frames do not depend on what opened
    /// the steps, so they are read on this way in alone.
    @MainActor
    private func readTheLaterSteps(in app: XCUIApplication, context: String) throws -> [[ScreenControl]] {
        let titles = [SettingsChains.secondStep] + SettingsChains.laterSteps
        var read: [[ScreenControl]] = []
        for (from, to) in zip(titles, titles.dropFirst()) {
            app.buttons[SettingsChains.firstStepNext].tap()
            waitToAppear(app.navigationBars[to], "Next on \(from) did not open \(to) (\(context))")
            waitToDisappear(app.navigationBars[from], "\(from) did not go once Next opened \(to) (\(context))")
            let controls = try Self.onCover(screenControls(in: app))
            read.append(controls)
            let name = to.lowercased().replacingOccurrences(of: " ", with: "-")
            attachCapture(app, name: "\(name)-opened-\(context)".replacingOccurrences(of: ", ", with: "-"))
        }
        for (from, to) in zip(titles.reversed(), titles.reversed().dropFirst()) {
            app.buttons[SettingsChains.back].tap()
            waitToAppear(app.navigationBars[to], "Back on \(from) did not return to \(to) (\(context))")
            waitToDisappear(app.navigationBars[from], "\(from) did not go once Back returned to \(to) (\(context))")
        }
        return read
    }

    /// Opens the guide with the first step's Learn About Each Way, reads its
    /// controls, checks that Done lies in Back to Talking's frame, and
    /// closes it with Done. The step stays in the accessibility tree beneath
    /// the guide, as Home does beneath Settings, so the step's controls are
    /// left out.
    @MainActor
    private func readTheGuide(
        over step: [ScreenControl], in app: XCUIApplication, backToTalking: CGRect, window: CGRect, context: String
    ) throws -> [ScreenControl] {
        app.buttons[SettingsChains.learnAboutEachWay].tap()
        let done = app.buttons[SettingsChains.eachWayDone]
        waitToAppear(done, "Learn About Each Way did not open the guide (\(context))")
        let stepNames = Set(step.map(\.name))
        let guide = try Self.onCover(screenControls(in: app)).filter { !stepNames.contains($0.name) }
        attachCapture(app, name: "each-way-opened-\(context)".replacingOccurrences(of: ", ", with: "-"))
        let frame = done.frame
        for (edge, actual, expected) in [
            ("left", frame.minX, backToTalking.minX),
            ("top", frame.minY, backToTalking.minY),
            ("right", frame.maxX, backToTalking.maxX),
            ("bottom", frame.maxY, backToTalking.maxY),
        ] {
            XCTAssertEqual(actual, expected, accuracy: 1, "Done's \(edge) edge is not Back to Talking's (\(context))")
        }
        done.tap()
        waitToDisappear(done, "Done did not close the guide (\(context))")
        waitToAppear(
            app.buttons[SettingsChains.learnAboutEachWay], "Done did not return to the first step (\(context))"
        )
        return guide
    }

    /// Opens Voice Settings with Family Setup's Voice Settings row, which
    /// showed at `row`, and reads it where it rests. Checks that Back to
    /// Family Setup takes the row's place, as wide and at least as tall, kept
    /// above `foot`, the foot of what shows of the content (only a row that
    /// reaches past it moves up, so the way back's foot is there), with
    /// nothing of the screen's own above it;
    /// then goes back with it and checks that Family Setup kept its place,
    /// so the row is back under the way back and a repeated activation only
    /// goes back and forth (docs/DECISIONS.md, "Voice Settings, reached
    /// with a held look"). Returns Voice Settings' controls.
    @MainActor
    private func readVoiceSettings(
        from row: CGRect, foot: CGFloat, in app: XCUIApplication, window: CGRect, context: String
    ) throws -> [ScreenControl] {
        open(
            SettingsChains.voiceSettingsRow, leaving: SettingsChains.voiceSettingsRow, whereItShows: row.maxY > foot,
            in: app, context: context
        )
        let wayBack = app.buttons[SettingsChains.voiceWayBack]
        waitToAppear(wayBack, "Voice Settings opened without Back to Family Setup (\(context))")
        let voice = try Self.onCover(screenControls(in: app))
        attachCapture(app, name: "voice-settings-opened-\(context)".replacingOccurrences(of: ", ", with: "-"))
        if let back = voice.first(where: { $0.name == SettingsChains.voiceWayBack })?.frame {
            XCTAssertEqual(back.minX, row.minX, accuracy: 1, "Back to Family Setup's leading edge is not the row's (\(context))")
            XCTAssertEqual(
                back.minY, min(row.minY, foot - back.height), accuracy: 1,
                "Back to Family Setup's top is not the row's, kept within what shows (\(context))"
            )
            XCTAssertLessThanOrEqual(back.maxY, foot + 1, "Back to Family Setup reaches past what shows (\(context))")
            XCTAssertEqual(back.width, row.width, accuracy: 1, "Back to Family Setup is not the row's width (\(context))")
            XCTAssertGreaterThanOrEqual(back.height, row.height - 1, "Back to Family Setup is shorter than the row (\(context))")
            let above = voice.filter {
                $0.frame.minY < back.minY && ![SettingsChains.back, SettingsChains.backToTalking].contains($0.name)
            }
            XCTAssertEqual(above.map(\.name), [], "Voice Settings shows controls above Back to Family Setup (\(context))")
        } else {
            XCTFail("Voice Settings has no Back to Family Setup (\(context)): \(voice)")
        }

        wayBack.tap()
        let voiceRow = app.buttons[SettingsChains.voiceSettingsRow]
        waitToAppear(voiceRow, "Back to Family Setup did not return to Family Setup (\(context))")
        waitUntil(
            "Family Setup's Voice Settings row at \(voiceRow.frame) is not back where it showed, at \(row) (\(context))"
        ) {
            let frame = voiceRow.frame
            return abs(frame.minX - row.minX) < 1 && abs(frame.minY - row.minY) < 1
        }
        return voice
    }

    /// From the second step, back to Family Setup with the check-in still
    /// due; then the first step its card's Go Through Setup Again opens,
    /// read where it rests, with Learn About Each Way in the button's place;
    /// then back to Family Setup, now with the card answered, read again to
    /// check that only the card's rows went and nothing else moved; then
    /// the first step Set Up Step by Step opens from there, read where it
    /// rests, with its answers clear of where the card's rows were; then
    /// the second step its Next opens, with its choices clear of that
    /// place too. Returns the two first steps and that second step.
    @MainActor
    private func readTheCheckIn(
        goThrough: CGRect, familySetup: [ScreenControl], in app: XCUIApplication, window: CGRect, context: String
    ) throws -> ([ScreenControl], [ScreenControl], [ScreenControl]) {
        open(SettingsChains.back, leaving: "restBoardEveryCategory", in: app, context: context)
        open(SettingsChains.back, leaving: SettingsChains.learnAboutEachWay, in: app, context: context)
        waitToAppear(
            app.buttons[SettingsChains.checkInGoThrough], "Back did not return to Family Setup (\(context))"
        )

        // The card's rows go as soon as Go Through answers the check-in,
        // before the step has slid in, so wait for Set Up Step by Step.
        open(SettingsChains.checkInGoThrough, leaving: SettingsChains.guidedSetupRow, in: app, context: context)
        let fromCheckIn = try Self.onCover(screenControls(in: app))
        attachCapture(app, name: "first-step-from-the-check-in-\(context)".replacingOccurrences(of: ", ", with: "-"))
        let link = fromCheckIn.first { $0.name == SettingsChains.learnAboutEachWay }?.frame
        XCTAssertNotNil(link, "the first step from the check-in has no Learn About Each Way (\(context))")
        if let link {
            XCTAssertEqual(link.minX, goThrough.minX, accuracy: 1, "Learn About Each Way's leading edge is not Go Through's (\(context))")
            XCTAssertEqual(link.minY, goThrough.minY, accuracy: 1, "Learn About Each Way's top is not Go Through's (\(context))")
            XCTAssertEqual(link.width, goThrough.width, accuracy: 1, "Learn About Each Way is not Go Through's width (\(context))")
            XCTAssertGreaterThanOrEqual(link.height, goThrough.height - 1, "Learn About Each Way is shorter than Go Through (\(context))")
        }

        open(SettingsChains.back, leaving: SettingsChains.learnAboutEachWay, in: app, context: context)
        waitToAppear(
            app.staticTexts["Family Setup will ask again in about three months."],
            "Family Setup does not say the check-in was answered (\(context))"
        )
        // Read where it rests: Set Up Step by Step back in its place, not
        // part way through sliding in.
        if let guided = familySetup.first(where: { $0.name == SettingsChains.guidedSetupRow })?.frame {
            waitUntil("Set Up Step by Step is not back where it was (\(context))") {
                let frame = app.buttons[SettingsChains.guidedSetupRow].frame
                return abs(frame.minX - guided.minX) < 1 && abs(frame.minY - guided.minY) < 1
            }
        }
        let answered = try Self.onCover(screenControls(in: app))
        attachCapture(app, name: "family-setup-after-the-check-in-\(context)".replacingOccurrences(of: ", ", with: "-"))
        let kept = familySetup.filter { !SettingsChains.checkInRows.contains($0.name) }
        XCTAssertEqual(answered.map(\.name).sorted(), kept.map(\.name).sorted(), "Family Setup's rows changed after the check-in (\(context))")
        for control in answered {
            guard let before = kept.first(where: { $0.name == control.name })?.frame else { continue }
            XCTAssertEqual(control.frame.minY, before.minY, accuracy: 1, "\(control.name) moved after the check-in (\(context))")
            XCTAssertEqual(control.frame.minX, before.minX, accuracy: 1, "\(control.name) moved after the check-in (\(context))")
        }

        open(SettingsChains.guidedSetupRow, leaving: SettingsChains.guidedSetupRow, in: app, context: context)
        let afterCheckIn = try Self.onCover(screenControls(in: app))
        attachCapture(app, name: "first-step-after-the-check-in-\(context)".replacingOccurrences(of: ", ", with: "-"))
        let rows = familySetup.filter { SettingsChains.checkInRows.contains($0.name) }.map(\.frame).reduce(CGRect.null) { $0.union($1) }
        if let touch = afterCheckIn.first(where: { $0.name == "Touch" }) {
            XCTAssertGreaterThan(touch.frame.minY, rows.maxY, "the first answer starts where the card's rows were (\(context))")
        }

        // The second step from there: a look still over where the card's
        // rows were met Next, so no choice lies across that place.
        open(SettingsChains.firstStepNext, leaving: SettingsChains.learnAboutEachWay, in: app, context: context)
        waitToAppear(
            app.navigationBars[SettingsChains.secondStep],
            "Next did not open the second step after the check-in (\(context))"
        )
        let secondAfterCheckIn = try Self.onCover(screenControls(in: app))
        attachCapture(app, name: "second-step-after-the-check-in-\(context)".replacingOccurrences(of: ", ", with: "-"))
        for choice in secondAfterCheckIn where choice.name.hasPrefix("restBoard") {
            XCTAssertFalse(choice.frame.intersects(rows), "\(choice.name) at \(choice.frame) lies where the card's rows were (\(context))")
        }
        return (fromCheckIn, afterCheckIn, secondAfterCheckIn)
    }

    /// Follows every chain from Home's Settings and from each control of
    /// Settings' first screens, the guide's cover, the steps of Set Up Step
    /// by Step and Voice Settings (`SettingsChains`), and attaches what it
    /// finds. Fails on any hazard, of the kinds the chains sort or any
    /// other, but those recorded as open (`SettingsChains.OpenHazard`),
    /// which it reports, and on a control the chains do not know.
    @MainActor
    private func checkChains(
        home: [ScreenControl], screens: SettingsChains.Screens, window: CGRect, context: String
    ) {
        let homeControls = Self.onScreen(home, in: window)
        guard let frames = HomeChains.frames(from: Self.named(homeControls), categories: Self.everydayCategories) else {
            XCTFail("Home is missing a control the chains need (\(context)): \(homeControls)")
            return
        }
        // Launched fresh: nothing spoken, the alarm quiet, and the category
        // showing the one Home shows selected (none while Emergency shows).
        let showing = homeControls.first { $0.isSelected && Self.everydayCategories.contains($0.name) }
        let state = HomeChains.State(
            hasSpoken: false, showing: showing.flatMap { Self.everydayCategories.firstIndex(of: $0.name) }, sounding: false
        )
        let atRest = HomeChains.name(of: state, categories: Self.everydayCategories)
        let settings = SettingsChains.map(screens, closingOnto: atRest)
        XCTAssertEqual(settings.unknown, [], "the chains do not know what these controls do (\(context))")
        let map = HomeChains.map(frames).merging(settings.map)
        let hazards = map.hazards(from: SettingsChains.starts(in: map, home: atRest))
        let (open, rest) = Self.recordedAsOpen(hazards)
        func findings(_ kind: SettingsChains.Kind) -> [String] {
            ChainFinding.findings(in: rest.filter { SettingsChains.kind(of: $0) == kind }).map(\.description)
        }
        let report = XCTAttachment(string: (SettingsChains.Kind.allCases.map { kind in
            ([kind.rawValue] + findings(kind)).joined(separator: "\n")
        } + [(["recordedAsOpen"] + open).joined(separator: "\n")]).joined(separator: "\n\n"))
        report.name = "settings-chains-\(context)".replacingOccurrences(of: ", ", with: "-")
        report.lifetime = .keepAlways
        add(report)

        XCTAssertEqual(findings(.unexpected), [], "a chain through Settings meets a new hazard (\(context))")
        XCTAssertEqual(findings(.closesUnderTheLook), [], "a held look closes Settings under the look (\(context))")
        XCTAssertEqual(findings(.savesAnAnswer), [], "a held look saves an answer in Set Up Step by Step (\(context))")
        XCTAssertEqual(findings(.actsOnTheVoice), [], "a held look acts on the voice in Voice Settings (\(context))")
        XCTAssertEqual(findings(.actsOnALaterStep), [], "a held look acts on a later step of Set Up Step by Step (\(context))")
    }

    /// `hazards` parted into the findings open on the later steps, not
    /// accepted, until a placement removes them or the owner accepts them
    /// (docs/DECISIONS.md, "The later setup steps, reached with a held
    /// look"), each named, which are reported, and the rest, which fail.
    private static func recordedAsOpen(_ hazards: [Chain]) -> (open: [String], rest: [Chain]) {
        let open = SettingsChains.OpenHazard.allCases.flatMap { name in
            ChainFinding.findings(in: hazards.filter { SettingsChains.openHazard(of: $0) == name }).map { "open, \(name.rawValue): \($0)" }
        }
        return (open, hazards.filter { SettingsChains.openHazard(of: $0) == nil })
    }

    // MARK: Reading the screen

    private static func fixedFrames(_ controls: [ScreenControl]) -> [String: CGRect] {
        Dictionary(
            controls.filter { fixedOnHome.contains($0.name) }.map { ($0.name, $0.frame) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    /// The Settings cover's controls: Home stays in the accessibility tree
    /// beneath it.
    private static func onCover(_ controls: [ScreenControl]) -> [ScreenControl] {
        controls.filter { !fixedOnHome.contains($0.name) && $0.name != "phraseTile" }
    }

    /// The controls in the window: a screen as it first shows, before
    /// anything scrolls.
    private static func onScreen(_ controls: [ScreenControl], in window: CGRect) -> [ScreenControl] {
        controls.filter { $0.frame.intersects(window) }
    }

    private static func named(_ controls: [ScreenControl]) -> [(name: String, frame: CGRect)] {
        controls.map { ($0.name, $0.frame) }
    }
}

private extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
}
