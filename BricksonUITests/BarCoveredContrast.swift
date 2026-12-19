import Foundation

/// Apple's contrast check and a person's words under the navigation bar
/// (docs/DECISIONS.md, "Words under the navigation bar").
///
/// A list scrolls under the navigation bar, and the system fades what
/// passes under it (the bar's scroll edge effect). Apple's contrast check
/// reads the faded words as failing; Apple's own engineers reproduced
/// this on rows under a navigation bar with no fix to offer. A list of
/// rows as tall as the Move question's always has one under the bar when
/// scrolled. So an audit that declares its list scrolled under the bar
/// may excuse a contrast finding only on a control whose words are a
/// person's own and that starts under the bar's foot. The same rows'
/// colours are still judged on every row whole below the bar.
nonisolated enum BarCoveredContrast {
    /// The control a contrast finding is on, when it is one to excuse:
    /// one of `controls` (the buttons on screen before the audit) whose
    /// words are a person's own (`ColourEmojiContrast.showsAPersonsWords`),
    /// with the finding's frame (`ColourEmojiContrast.sameFrame`), and
    /// whose top is above `barBottom`, the navigation bar's foot. Nil for
    /// anything else, and with no bar.
    static func excusedControl(
        frame: CGRect?, among controls: [(name: String, frame: CGRect)], barBottom: CGFloat?
    ) -> String? {
        guard let frame, let barBottom else { return nil }
        return controls.first { control in
            ColourEmojiContrast.showsAPersonsWords(control.name)
                && ColourEmojiContrast.sameFrame(control.frame, frame)
                && control.frame.minY < barBottom
        }?.name
    }
}
