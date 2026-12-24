import Foundation
import UIKit

extension LaunchOptions {
    /// Draws every new text size first thing when the run loop next turns,
    /// for the rest of this launch, when a UI test asked
    /// (`--text-size-redraw=first`, with test storage, in a debug build).
    /// Otherwise it changes nothing and returns nil, so a person's launch
    /// always draws a new size on the screen's next refresh, as every app
    /// does. Observing ends when the returned token goes, so keep it.
    ///
    /// Apple's text-size accessibility checks run inside the app: for each
    /// of twelve sizes they set the size, turn the run loop for about a
    /// fifth of a second and then measure whatever is drawn. The app
    /// normally draws a few milliseconds into that wait. On a busy Mac it
    /// sometimes got no processor time until the wait was over, so the
    /// check measured the size before it, reported every text on the screen
    /// and moved on (docs/DECISIONS.md, "Tests"). A block queued here runs
    /// in that wait's first turn of the run loop, ahead of input and the
    /// screen's refresh, with only blocks queued earlier before it. So a
    /// late start does not lose the size, and drawing stays inside the wait
    /// instead of lengthening the check. Apple's documentation does not
    /// promise that order: it was measured. Only what already needs drawing
    /// is drawn: text that does not grow is still reported.
    @MainActor
    func applyTextSizeRedraw(in center: NotificationCenter = .default) -> NotificationCenter.ObservationToken? {
        guard activeTextSizeRedraw == .first else { return nil }
        return center.addObserver(of: nil, for: UIContentSizeCategory.DidChangeMessage.self) { _ in
            let asked = ContinuousClock.now
            RunLoop.main.perform(inModes: [.common]) {
                MainActor.assumeIsolated {
                    let began = ContinuousClock.now
                    defer {
                        NSLog("%@", "TEXT-SIZE-REDRAW waited \(began - asked), took \(ContinuousClock.now - began)")
                    }
                    for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
                        for window in scene.windows {
                            window.layoutIfNeeded()
                        }
                    }
                }
            }
        }
    }
}
