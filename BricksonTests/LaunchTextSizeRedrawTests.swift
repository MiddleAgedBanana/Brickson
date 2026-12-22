import SwiftUI
import Testing
import UIKit
@testable import Brickson

/// UI-test launches draw a new text size before anything else the run loop
/// has to do (`--text-size-redraw=first`), because Apple's text-size checks
/// give each size a fixed time and measured the size before it when the
/// app got no turn in time (docs/DECISIONS.md, "Tests"). A person's launch
/// draws it on the screen's next refresh.
///
/// Each test turns the run loop itself, without suspending, so nothing else
/// changes the window meanwhile.
struct LaunchTextSizeRedrawTests {
    // Leaving the drawing to the screen's next refresh fails this, and so
    // does not hearing the notice in the form Apple's check posts it.
    @Test func aUITestLaunchDrawsANewTextSizeFirst() throws {
        let center = NotificationCenter()
        let token = LaunchOptions.parse(["--fresh-test-storage", "--text-size-redraw=first"]).applyTextSizeRedraw(in: center)
        defer { withExtendedLifetime(token) {} }
        #expect((token != nil) == LaunchOptions.readsLaunchArguments)
        #expect(try sizeDrawnFirst(noticeOn: center) == (LaunchOptions.readsLaunchArguments ? .accessibility2 : .large))
    }

    // Changing when a person's launch draws, or a test launch's that did
    // not ask or has no test storage, fails this.
    @Test(arguments: [[], ["--fresh-test-storage"], ["--text-size-redraw=first"]])
    func otherLaunchesLeaveDrawingToTheNextRefresh(arguments: [String]) throws {
        let center = NotificationCenter()
        let token = LaunchOptions.parse(arguments).applyTextSizeRedraw(in: center)
        defer { withExtendedLifetime(token) {} }
        #expect(token == nil)
        #expect(try sizeDrawnFirst(noticeOn: center) == .large)
    }

    /// Changes a window's text size from Large to Accessibility 2 the way
    /// Apple's check does (the size, then the notice, then a turn of the run
    /// loop) and returns the size on screen after the blocks the change
    /// queued and before the turn does anything else.
    private func sizeDrawnFirst(noticeOn center: NotificationCenter) throws -> DynamicTypeSize? {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let probe = TextSizeProbe()
        let window = UIWindow(windowScene: scene)
        window.traitOverrides.preferredContentSizeCategory = .large
        window.rootViewController = UIHostingController(rootView: TextSizeProbeView(probe: probe))
        window.isHidden = false
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        try #require(probe.drawn == .large)

        let size = UIContentSizeCategory.accessibilityLarge
        window.traitOverrides.preferredContentSizeCategory = size
        window.updateTraitsIfNeeded()
        center.post(
            name: UIContentSizeCategory.didChangeNotification,
            object: scene.screen,
            userInfo: [UIContentSizeCategory.newValueUserInfoKey: size.rawValue]
        )
        // Still the old size: were it drawn already, this could not fail.
        try #require(probe.drawn == .large)

        RunLoop.main.perform { MainActor.assumeIsolated { probe.drawnFirst = probe.drawn } }
        RunLoop.main.run(mode: .default, before: .now)
        return probe.drawnFirst
    }
}

/// The text size a view was last drawn at.
private final class TextSizeProbe {
    var drawn: DynamicTypeSize?
    var drawnFirst: DynamicTypeSize?
}

private struct TextSizeProbeView: View {
    let probe: TextSizeProbe
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let _ = probe.drawn = dynamicTypeSize
        Text(verbatim: "Hello.")
    }
}
