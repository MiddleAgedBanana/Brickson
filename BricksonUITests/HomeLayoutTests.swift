import UIKit
import XCTest

/// Home's layout in the running app: the starter library needs no
/// scrolling, every tile keeps its place whichever category shows, the
/// safety row, Phrases, Type and Settings are wholly on screen, and the gaps
/// between the phrase tiles and between the safety row's controls all
/// measure the same, at the default text size and the
/// largest accessibility size, in each orientation the device turns to. The
/// one recorded exception is a narrow window at the largest size, where the
/// grid scrolls; its other checks still run.
///
/// What it measures is the simulator CI runs on, named in each failure and
/// in the attached screenshots. It says nothing about gaze comfort or Snap to
/// Item; those need a device (docs/HANDOFF.md).
final class HomeLayoutTests: XCTestCase {
    /// The starter library's everyday categories, in order, and the size of
    /// the largest. A test target cannot read the app's bundle, so these are
    /// copied from Brickson/Resources/StarterPhrases.json; a change there that
    /// misses this list fails `testTheStarterLibraryFitsWithoutScrolling`.
    private static let everydayCategories = ["Basics", "Needs", "Conversation", "Feelings"]
    private static let largestCategoryCount = 8

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    /// Read every tile from one accessibility snapshot. Asking each live
    /// element for its frame repeats the remote hierarchy query for every
    /// tile; walking a snapshot keeps the same checks with one query.
    @MainActor
    private func tileFrames(in app: XCUIApplication) throws -> [CGRect] {
        var pending: [any XCUIElementSnapshot] = [try app.snapshot()]
        var frames: [CGRect] = []
        while let element = pending.popLast() {
            if element.elementType == .button && element.identifier == "phraseTile" {
                frames.append(element.frame)
            }
            pending.append(contentsOf: element.children)
        }
        return frames.sorted { ($0.minY.rounded(), $0.minX) < ($1.minY.rounded(), $1.minX) }
    }

    /// The safety row's controls, Yes, No, Emergency, Again and Get
    /// Attention, from one accessibility snapshot: the buttons inside
    /// Home's safety region (`HomeRegion.safety`).
    @MainActor
    private func safetyRowFrames(in app: XCUIApplication) throws -> [CGRect] {
        var pending: [any XCUIElementSnapshot] = [try app.snapshot()]
        while let element = pending.popLast() {
            if element.identifier == "homeRegion.safety" {
                var frames: [CGRect] = []
                var inside: [any XCUIElementSnapshot] = element.children
                while let control = inside.popLast() {
                    if control.elementType == .button { frames.append(control.frame) }
                    inside.append(contentsOf: control.children)
                }
                return frames
            }
            pending.append(contentsOf: element.children)
        }
        return []
    }

    /// Whether every tile must lie inside the window. A compact window at
    /// the largest text size is the recorded exception: its controls grow
    /// to hold their words, and on most phones the grid scrolls there
    /// (docs/DECISIONS.md, "The layout engine", *Where the starter library
    /// fits*; `HomeLayoutEngineTests` pins exactly which windows). 674pt is
    /// the narrowest window the layout engine gives five columns: five
    /// columns of 122pt, four gaps of 8 and Home's margins.
    private static func gridMustFit(_ textSize: UITestTextSize, in window: CGRect) -> Bool {
        !(textSize == .ax5 && window.width < 674)
    }

    /// Waits up to 10 s for Home to lay itself out in the orientation asked
    /// for: until the window has turned and, where the grid must fit, its
    /// first and last tiles lie inside it. A query straight after a rotation
    /// can read the frames from before the turn. Where the grid may scroll,
    /// only the turn is waited for, so the wait ends as soon as it can. If the
    /// endpoints never fit, the wait fails. This only waits for layout;
    /// the snapshot checks below still verify every tile, including any
    /// middle tile that could extend beyond the window or change its slot.
    @MainActor
    private func waitForLayout(in app: XCUIApplication, landscape: Bool, textSize: UITestTextSize) {
        let tiles = app.buttons.matching(identifier: "phraseTile")
        let count = tiles.count
        guard count > 0 else {
            XCTFail("Home shows no phrase tiles (\(textSize.name))")
            return
        }
        let first = tiles.element(boundBy: 0)
        let last = tiles.element(boundBy: count - 1)
        waitUntil("Home did not finish laying out (\(textSize.name), landscape: \(landscape))") {
            let window = app.windows.firstMatch.frame
            guard (window.width > window.height) == landscape else { return false }
            guard Self.gridMustFit(textSize, in: window) else { return true }
            return window.contains(first.frame) && window.contains(last.frame)
        }
    }

    @MainActor
    private func expectWhollyOnScreen(
        _ element: XCUIElement, _ name: String, in window: CGRect, _ context: String
    ) {
        XCTAssertTrue(element.exists, "\(name) is missing (\(context))")
        XCTAssertTrue(element.isHittable, "\(name) cannot be reached (\(context))")
        XCTAssertTrue(
            window.contains(element.frame),
            "\(name) at \(element.frame) is not wholly inside the window \(window) (\(context))"
        )
    }

    /// Fails if Home scrolls or cuts off a tile for the starter library
    /// (invariant 11 for the windows CI runs), or if a tile's place depends
    /// on which category shows (invariant 8).
    @MainActor
    func testTheStarterLibraryFitsWithoutScrolling() throws {
        for textSize in [UITestTextSize.large, .ax5] {
            for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
                // The iPhone is portrait-only for now (AppBundleTests,
                // theIPhoneIsPortraitOnly), so it has no landscape to check.
                if orientation.isLandscape && UIDevice.current.userInterfaceIdiom == .phone {
                    continue
                }
                let app = launchedApp(textSize: textSize, orientation: orientation)
                waitForLayout(in: app, landscape: orientation.isLandscape, textSize: textSize)
                let window = app.windows.firstMatch.frame
                let isLandscape = window.width > window.height
                // An iPad that does not turn is a failure, not a skip.
                if orientation.isLandscape && !isLandscape {
                    XCTFail("the iPad did not turn to landscape (\(textSize.name), window \(window.size))")
                    app.terminate()
                    continue
                }
                let context = "\(textSize.name), \(isLandscape ? "landscape" : "portrait"), window \(window.size)"
                // Where the grid may scroll, everything else is still
                // checked, slots included.
                let gridMustFit = Self.gridMustFit(textSize, in: window)

                for name in ["Yes", "No", "Emergency", "Get Attention", "Again", "Phrases", "Type", "Settings"] {
                    expectWhollyOnScreen(app.buttons[name], name, in: window, context)
                }

                var slots: [CGRect] = []
                for category in Self.everydayCategories + ["Emergency"] {
                    let button = app.buttons[category]
                    expectWhollyOnScreen(button, "the \(category) button", in: window, context)
                    button.tap()
                    // The old category's tiles already fit, so wait for the
                    // new one to be selected before reading its tiles.
                    waitUntil("\(category) was not selected (\(context))") { button.isSelected }
                    waitForLayout(in: app, landscape: isLandscape, textSize: textSize)
                    let frames = try tileFrames(in: app)
                    XCTAssertFalse(frames.isEmpty, "\(category) shows no tiles (\(context))")
                    if frames.count == Self.largestCategoryCount && slots.isEmpty {
                        slots = frames
                    }
                    for (index, frame) in frames.enumerated() {
                        if gridMustFit {
                            XCTAssertTrue(
                                window.contains(frame),
                                "\(category) tile \(index + 1) at \(frame) is cut off or scrolled away (\(context))"
                            )
                        }
                        if index < slots.count {
                            XCTAssertEqual(
                                frame.origin.x, slots[index].origin.x, accuracy: 0.5,
                                "\(category) tile \(index + 1) moved sideways (\(context))"
                            )
                            XCTAssertEqual(
                                frame.origin.y, slots[index].origin.y, accuracy: 0.5,
                                "\(category) tile \(index + 1) moved up or down (\(context))"
                            )
                        }
                    }
                }
                XCTAssertEqual(slots.count, Self.largestCategoryCount, "no category had the largest count (\(context))")

                // One gap between controls (docs/DECISIONS.md, "One spacing
                // scale"): the layout engine puts its profile's gap between
                // every two tiles of the largest category, across and down,
                // and between the safety row's controls, so the gaps drawn
                // must all measure the same. CI's simulators reserve no
                // region of the window, which would widen a gap on purpose.
                let safetyRow = try safetyRowFrames(in: app)
                XCTAssertEqual(safetyRow.count, 5, "the safety row shows \(safetyRow.count) controls (\(context))")
                for fault in EqualGaps.faults(in: [(name: "phrase tiles", frames: slots), (name: "safety row", frames: safetyRow)]) {
                    XCTFail("\(fault) (\(context))")
                }

                attachCapture(app, name: "Home, \(context)")
                app.terminate()
            }
        }
    }

    /// Fails unless every word of a spoken phrase shows in the message
    /// area once it is spoken, at the default text size. The message has
    /// the whole of the frame the layout engine keeps for it and scrolls
    /// only past it (docs/DECISIONS.md, "Home version 0 is a stand-in",
    /// *Messages shrink only for their widest word*). On CI's iPhone this
    /// phrase sets in three lines of the message's width, which its frame
    /// holds; shown in a window two lines tall, as before, "questions." is
    /// not drawn there. A wider window sets it in fewer lines, so there the
    /// test passes either way.
    @MainActor
    func testASpokenMessageShowsEveryLineItsFrameHolds() async throws {
        let phrase = "Please ask me yes or no questions."
        let app = launchedApp()
        let context = "default text, light, window \(app.windows.firstMatch.frame.size)"
        let category = app.buttons["Conversation"]
        waitToAppear(category, "Home has no Conversation category (\(context))")
        category.tap()
        let tile = app.buttons[phrase]
        waitToAppear(tile, "Conversation shows no \"\(phrase)\" (\(context))")
        tile.tap()
        let message = app.descendants(matching: .any)["homeRegion.message"].staticTexts[phrase]
        waitToAppear(message, within: .quickResponse, "\"\(phrase)\" did not show as the message (\(context))")
        // A still screen to read.
        waitForSpeechToFinish(in: app, context: context)
        attachCapture(app, name: "Home, \(context)")
        let shown = try await wordsInTheMessageArea(of: app, context: context)
        let missing = phrase.split(separator: " ")
            .map { $0.trimmingCharacters(in: .punctuationCharacters) }
            .filter { !RenderedWords.show($0, in: shown) }
        XCTAssertTrue(
            missing.isEmpty,
            "The message area does not show \(missing) of \"\(phrase)\" (\(context)); recognized \(shown)"
        )
    }
}
