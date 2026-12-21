import UIKit
import XCTest

// The text sizes, appearances, sizes and storage a test asks for, and the
// arguments they become, are in LaunchArguments.swift.

extension XCTestCase {
    /// Launches Brickson the way every UI test should: on test-only storage,
    /// with short idle limits (unless `idleLimits` asks for the long ones,
    /// for a test slower than they are, or the real ones), with UIKit's
    /// animations off (unless `keepsUIKitAnimations` is true, for a test
    /// about one), in English,
    /// at the given text size, appearance and orientation, with Home at
    /// touch's sizes unless `sizes` asks for others. It waits for Home
    /// (unless `waitsForHome` is false, for a test that starts on another
    /// screen) and fails if Home says changes won't be kept, which would
    /// mean the test storage did not open.
    ///
    /// UIKit's animations are off because XCTest waits after every action
    /// until each UIKit animation it saw start has finished, and on
    /// GitHub's iPad simulators that wait stopped being answered as the
    /// keyboard went; every later wait in that launch then ran for a full
    /// minute (docs/DECISIONS.md, "Tests").
    ///
    /// Orientation is simulator-wide and is restored to portrait. Appearance
    /// is a debug launch preference because XCUIDevice.appearance can report
    /// success without changing the app in command-line simulator runs.
    @MainActor
    @discardableResult
    func launchedApp(
        textSize: UITestTextSize = .large,
        appearance: UITestAppearance = .light,
        orientation: UIDeviceOrientation = .portrait,
        storage: UITestStorage = .fresh,
        sizes: UITestSizes = .touch,
        arguments: [String] = [],
        idleLimits: UITestIdleLimits = .short,
        keepsUIKitAnimations: Bool = false,
        waitsForHome: Bool = true,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIApplication {
        let device = XCUIDevice.shared
        addTeardownBlock {
            await MainActor.run {
                XCUIDevice.shared.orientation = .portrait
            }
        }
        device.orientation = orientation

        let app = XCUIApplication()
        app.launchArguments = UITestLaunch.arguments(
            textSize: textSize,
            appearance: appearance,
            storage: storage,
            sizes: sizes,
            idleLimits: idleLimits,
            keepsUIKitAnimations: keepsUIKitAnimations,
            extra: arguments
        )
        let clock = ContinuousClock()
        let start = clock.now
        app.launch()
        let launch = clock.now - start
        guard waitsForHome else { return app }

        // A simulator that has just started can take most of a minute to
        // show the first launch on GitHub's busy machines (docs/HANDOFF.md).
        waitToAppear(
            app.buttons["Yes"], within: .launch,
            "Home did not appear after a launch that took \(UIWaitReport.seconds(launch)) s",
            file: file, line: line
        )
        XCTAssertFalse(
            app.descendants(matching: .any)
                .matching(NSPredicate(format: "label BEGINSWITH %@", "Phrases can't be saved"))
                .firstMatch.exists,
            "Home says changes won't be kept: the test storage did not open",
            file: file, line: line
        )
        return app
    }

    /// Keeps a picture of the screen, its accessibility tree, and every
    /// button's label, identifier and frame (JSON) in the test's results, so
    /// the layout can be measured after the run, also from CI's uploaded
    /// result bundles. `name` says which screen and configuration it is.
    @MainActor
    func attachCapture(_ app: XCUIApplication, name: String) {
        // The app's own screenshot is cropped after a landscape rotation on
        // some simulator runtimes; the screen's keeps everything.
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)

        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = name + "-accessibility"
        tree.lifetime = .keepAlways
        add(tree)

        if let snapshot = try? app.snapshot() {
            let capture = ControlCapture(root: snapshot)
            if let json = try? JSONEncoder.sortedPretty.encode(capture) {
                let frames = XCTAttachment(data: json, uniformTypeIdentifier: "public.json")
                frames.name = name + "-buttons.json"
                frames.lifetime = .keepAlways
                add(frames)
            }
        }
    }

    /// Checks that a control can be activated: it exists, it is hittable,
    /// it lies wholly inside the window, and it is at least 44 points each
    /// way (invariant 1). `context` names the state and configuration in
    /// the failure message.
    @MainActor
    func assertReachable(
        _ label: String,
        in app: XCUIApplication,
        context: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let control = app.buttons[label].firstMatch
        guard waitToAppear(control, within: .quickResponse, "\(label) is missing (\(context))", file: file, line: line) else {
            return
        }
        let identity = SnapshotControlGeometry.Identity(identifier: control.identifier, label: control.label)
        let located: SnapshotControlGeometry.Located
        do {
            located = try SnapshotControlGeometry.locate(
                in: app.snapshot(), frame: { $0.frame }, isWindow: { $0.elementType == .window },
                target: identity,
                identity: { $0.elementType == .button ? .init(identifier: $0.identifier, label: $0.label) : nil },
                children: { $0.children }
            )
        } catch {
            let reason = (error as? SnapshotControlGeometry.Failure).map { String(describing: $0) } ?? "snapshotUnavailable"
            XCTFail("\(label) has no unique coherent control/window geometry (\(context)): \(reason)", file: file, line: line)
            return
        }
        let frame = located.control
        XCTAssertTrue(control.isHittable, "\(label) cannot be activated (\(context)); frame \(frame)", file: file, line: line)
        XCTAssertTrue(
            located.window.insetBy(dx: -1, dy: -1).contains(frame),
            "\(label) is not wholly on screen (\(context)): frame \(frame), window \(located.window)",
            file: file, line: line
        )
        XCTAssertGreaterThanOrEqual(frame.width, 44, "\(label) is narrower than 44pt (\(context))", file: file, line: line)
        XCTAssertGreaterThanOrEqual(frame.height, 44, "\(label) is shorter than 44pt (\(context))", file: file, line: line)
    }

    /// Runs Apple's automated accessibility audit on the screen as it is
    /// (contrast, element labels, hit regions, Dynamic Type support, clipped
    /// text) and reports each issue with the element it names, so the
    /// failure says what to fix. Set `continueAfterFailure = true` first to
    /// see every issue, not only the first.
    ///
    /// One kind of issue is expected and not reported: the audit's guess
    /// that a phrase's label is "not human-readable", on Home's phrase
    /// tiles and on the Library's phrase rows. Each label is the phrase
    /// itself, the person's own words, which VoiceOver must read exactly as
    /// written; the audit flagged the starter phrase "Maybe." on CI, on a
    /// tile and on a row. An empty label still fails.
    ///
    /// `types` narrows the audit to some kinds of issue, for a screen the
    /// audit service cannot finish in time all at once.
    ///
    /// `colourEmojiShowing` declares that a person's words on the screen
    /// hold colour emoji, whose own colours no fill can bring to 3:1
    /// (`ColourEmojiContrast`; docs/DECISIONS.md, "Colour emoji in a
    /// person's words"). The contrast check then runs alone first and
    /// excuses only a finding on a control whose words are the person's
    /// own and hold a colour emoji, matched by its frame to the buttons on
    /// screen as the audit starts. Every other kind then runs with no
    /// exception. Nothing has to be excused: Apple's check reports such
    /// findings on some runs and not others, so the audit passes whether
    /// it reports one or none. The exception is narrow in what it may
    /// excuse, not in whether it is used.
    ///
    /// `listUnderTheBar` declares that the screen's list is scrolled under
    /// the navigation bar, whose scroll edge effect fades the words passing
    /// under it (`BarCoveredContrast`; docs/DECISIONS.md, "Words under the
    /// navigation bar"). The contrast check then runs alone first in the
    /// same way and also excuses a finding on a control whose words are
    /// the person's own and that starts above the bar's foot.
    ///
    /// The audit is only evidence about a still screen. It reads a
    /// screenshot and the accessibility tree a moment apart, so text that
    /// leaves the screen in between is reported as "Potentially
    /// inaccessible text" on no element: Home's "Speaking" line did that on
    /// CI when the voice finished just as the audit began (issue #30). So
    /// it first waits for speech to finish (`waitForSpeechToFinish`).
    @MainActor
    func assertPassesAccessibilityAudit(
        _ app: XCUIApplication,
        context: String,
        types: XCUIAccessibilityAuditType = .all,
        colourEmojiShowing: Bool = false,
        listUnderTheBar: Bool = false,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        guard colourEmojiShowing || listUnderTheBar, types.contains(.contrast) else {
            try runAudit(app, context: context, types: types, excusing: nil, file: file, line: line)
            return
        }
        let onScreen = try screenControls(in: app, window: app.windows.firstMatch.frame)
        let bar = app.navigationBars.firstMatch
        let excused = ContrastExcusal(
            onScreen: onScreen.map { (name: $0.name, frame: $0.frame) },
            colourEmoji: colourEmojiShowing,
            barBottom: listUnderTheBar && bar.exists ? bar.frame.maxY : nil
        )
        try runAudit(app, context: "\(context), contrast", types: .contrast, excusing: excused, file: file, line: line)
        let others = types.subtracting(.contrast)
        if !others.isEmpty {
            try runAudit(app, context: context, types: others, excusing: nil, file: file, line: line)
        }
    }

    /// One run of Apple's audit for `assertPassesAccessibilityAudit`,
    /// failing on every issue but the phrase-label guess and, with
    /// `excusing`, the findings it allows.
    @MainActor
    private func runAudit(
        _ app: XCUIApplication,
        context: String,
        types: XCUIAccessibilityAuditType,
        excusing: ContrastExcusal?,
        file: StaticString,
        line: UInt
    ) throws {
        try AccessibilityAuditRunner.perform(settle: {
            waitForSpeechToFinish(in: app, context: context, file: file, line: line)
        }) {
            try app.performAccessibilityAudit(for: types) { issue in
                MainActor.assumeIsolated {
                    if isPhraseLabelGuess(issue) { return true }
                    if let excusing, excusing.allows(issue) { return true }
                    // Some findings identify no element. Keep the screen
                    // and tree at reporting time, not only before the audit
                    // changes Dynamic Type, and retain Apple's native issue.
                    self.attachCapture(app, name: "Audit failure, \(context), type \(issue.auditType.rawValue)")
                    let element = issue.element.map {
                        "\"\($0.label)\" (identifier \"\($0.identifier)\", frame \($0.frame))"
                    } ?? "no element"
                    XCTFail(
                        "Accessibility audit (\(context); type \(issue.auditType.rawValue)): \(issue.compactDescription) on \(element). \(issue.detailedDescription)",
                        file: file, line: line
                    )
                    // The contextual failure above survives a later service
                    // timeout. False also preserves XCTest's original issue
                    // and any diagnostic attachments it can provide.
                    return false
                }
            }
        }
    }

    /// Waits until Home's "Speaking" line has gone: the voice has finished,
    /// or the speech watchdog has ended the phrase (invariant 4). Returns
    /// at once when nothing is speaking. Nothing else on Home changes by
    /// itself, so the screen is then still. Fails if "Speaking" still shows
    /// after `UIWait.speechEnd`: speech that never ends is a failure of its
    /// own. On an overloaded CI Mac the simulator's voice has taken more
    /// than 30 seconds to say "Yes.", once more than a minute, which is
    /// why that limit stretches there (`UIWait`).
    @MainActor
    func waitForSpeechToFinish(
        in app: XCUIApplication,
        context: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        // The status line's English words (StatusLines in HomeView). Its
        // hidden copies, which keep the line's height, carry no label.
        waitToDisappear(
            app.staticTexts["Speaking"], within: .speechEnd,
            "\"Speaking\" still showed (\(context)): the phrase never ended",
            file: file, line: line
        )
    }

    /// The words drawn in Home's message area, the column beside Phrases
    /// and Type from the message's top to its status line's foot, read
    /// from a capture of the screen (`RenderedWords`). An element's
    /// accessibility frame would not do: a word scrolled out of the
    /// message's sight keeps its frame. The crop is attached.
    @MainActor
    func wordsInTheMessageArea(of app: XCUIApplication, context: String) async throws -> [String] {
        let region = app.descendants(matching: .any)["homeRegion.message"]
        let phrases = app.buttons["phrases"]
        XCTAssertTrue(region.exists && phrases.exists, "Home's message area or Phrases is missing (\(context))")
        let area = CGRect(
            x: region.frame.minX, y: region.frame.minY,
            width: phrases.frame.minX - region.frame.minX, height: region.frame.height
        )
        let screen = app.frame
        let image = try XCTUnwrap(app.screenshot().image.cgImage, "no capture of Home (\(context))")
        let scaleX = CGFloat(image.width) / screen.width
        let scaleY = CGFloat(image.height) / screen.height
        let pixels = CGRect(
            x: (area.minX - screen.minX) * scaleX, y: (area.minY - screen.minY) * scaleY,
            width: area.width * scaleX, height: area.height * scaleY
        ).integral
        let crop = try XCTUnwrap(
            area.width > 0 ? image.cropping(to: pixels) : nil,
            "the message area at \(area) is not on the screen (\(context))"
        )
        let attachment = XCTAttachment(image: UIImage(cgImage: crop))
        attachment.name = "\(context), message area"
        attachment.lifetime = .keepAlways
        add(attachment)
        return try await RenderedWords.read(crop)
    }

    /// Samples the empty gutter between Yes and No, not the coloured
    /// controls (which occupy most of a phone screenshot and have the same
    /// fill in both appearances). The screenshot is independent evidence
    /// that the requested appearance reached the rendered app.
    @MainActor
    func backgroundBrightness(of app: XCUIApplication, name: String) -> Double? {
        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)

        let yes = app.buttons["Yes"].frame
        let no = app.buttons["No"].frame
        guard no.minX - yes.maxX > 4,
              let image = screenshot.image.cgImage,
              app.frame.width > 0, app.frame.height > 0 else { return nil }
        let scaleX = Double(image.width) / app.frame.width
        let scaleY = Double(image.height) / app.frame.height
        let point = CGPoint(x: (yes.maxX + no.minX) / 2, y: yes.midY)
        let sampleRect = CGRect(
            x: (point.x - app.frame.minX) * scaleX - 1,
            y: (point.y - app.frame.minY) * scaleY - 1,
            width: 3, height: 3
        )
        guard CGRect(x: 0, y: 0, width: image.width, height: image.height).contains(sampleRect),
              let sample = image.cropping(to: sampleRect) else { return nil }
        var pixels = [UInt8](repeating: 0, count: 3 * 3 * 4)
        let drawn = pixels.withUnsafeMutableBytes { bytes -> Bool in
            guard let context = CGContext(
                data: bytes.baseAddress, width: 3, height: 3, bitsPerComponent: 8,
                bytesPerRow: 3 * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(sample, in: CGRect(x: 0, y: 0, width: 3, height: 3))
            return true
        }
        guard drawn else { return nil }
        let brightness = stride(from: 0, to: pixels.count, by: 4).map { offset in
            (Double(pixels[offset]) + Double(pixels[offset + 1]) + Double(pixels[offset + 2])) / (3 * 255)
        }
        return brightness.reduce(0, +) / Double(brightness.count)
    }

}

/// The audit's guess that a phrase's label is "not human-readable"
/// (`assertPassesAccessibilityAudit`). Phrase tiles carry the identifier
/// "phraseTile" (HomeView's PhraseGrid), and the Library's phrase rows
/// "libraryPhrase" and their place in their category
/// (`LibraryCategoryView`); its other "libraryPhrase…" names, such as the
/// field, are not rows and are not excused.
@MainActor
private func isPhraseLabelGuess(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
    guard issue.auditType == .sufficientElementDescription, let element = issue.element else { return false }
    let identifier = element.identifier
    let rowPlace = identifier.hasPrefix("libraryPhrase") ? identifier.dropFirst("libraryPhrase".count) : ""
    let isPhrase = identifier == "phraseTile" || (!rowPlace.isEmpty && rowPlace.allSatisfy(\.isASCII) && rowPlace.allSatisfy(\.isNumber))
    guard isPhrase else { return false }
    return !element.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
}

/// The contrast findings an audit that declares colour emoji
/// (`ColourEmojiContrast`) or a list under the navigation bar
/// (`BarCoveredContrast`) excuses.
@MainActor
private final class ContrastExcusal {
    private let onScreen: [(name: String, frame: CGRect)]
    private let colourEmoji: Bool
    private let barBottom: CGFloat?

    /// `onScreen`: the buttons on screen as the audit starts.
    /// `colourEmoji`: whether colour emoji in a person's words are
    /// declared. `barBottom`: the navigation bar's foot, where a list is
    /// declared scrolled under it.
    init(onScreen: [(name: String, frame: CGRect)], colourEmoji: Bool, barBottom: CGFloat?) {
        self.onScreen = onScreen
        self.colourEmoji = colourEmoji
        self.barBottom = barBottom
    }

    /// True for a contrast finding on a control whose words are a
    /// person's own and either hold a colour emoji, where declared, or
    /// start under the navigation bar, where declared; false for anything
    /// else, including a finding on no element.
    func allows(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        guard issue.auditType == .contrast, let element = issue.element else { return false }
        let emoji = colourEmoji
            && ColourEmojiContrast.excusedControl(label: element.label, frame: element.frame, among: onScreen) != nil
        return emoji
            || BarCoveredContrast.excusedControl(frame: element.frame, among: onScreen, barBottom: barBottom) != nil
    }
}

/// The buttons on screen, as `attachCapture` records them.
private struct ControlCapture: Encodable {
    struct Control: Encodable {
        let label: String
        let identifier: String
        let isEnabled: Bool
        let isSelected: Bool
        let x: Double
        let y: Double
        let width: Double
        let height: Double
        let hasAncestorWindow: Bool
        let ancestorWindowIndex: Int?
        let ancestorWindowFrame: [String: Double]?
    }

    let schemaVersion = 2
    let rootSnapshotFrame: [String: Double]
    let windowFrames: [[String: Double]]
    let controls: [Control]

    @MainActor
    init(root: any XCUIElementSnapshot) {
        self.rootSnapshotFrame = Self.rect(root.frame)
        var windows: [[String: Double]] = []
        var controls: [Control] = []
        var pending: [(any XCUIElementSnapshot, Int?)] = [(root, nil)]
        while let (element, inheritedWindow) = pending.popLast() {
            var window = inheritedWindow
            if element.elementType == .window {
                window = windows.count
                windows.append(Self.rect(element.frame))
            }
            if element.elementType == .button {
                controls.append(Control(
                    label: element.label,
                    identifier: element.identifier,
                    isEnabled: element.isEnabled,
                    isSelected: element.isSelected,
                    x: element.frame.minX,
                    y: element.frame.minY,
                    width: element.frame.width,
                    height: element.frame.height,
                    hasAncestorWindow: window != nil,
                    ancestorWindowIndex: window,
                    ancestorWindowFrame: window.map { windows[$0] }
                ))
            }
            pending.append(contentsOf: element.children.reversed().map { ($0, window) })
        }
        self.windowFrames = windows
        self.controls = controls
    }

    private static func rect(_ frame: CGRect) -> [String: Double] {
        ["x": frame.minX, "y": frame.minY, "width": frame.width, "height": frame.height]
    }
}

private extension JSONEncoder {
    static var sortedPretty: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}
