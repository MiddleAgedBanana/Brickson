import Foundation

/// What Home's message area says before anything has been spoken: the line
/// that tells a family where setup is, until Family Setup has been opened
/// once (`FirstRunHint`), and then the placeholder.
///
/// These are Home's own short sentences, not a person's message, so they
/// are drawn like a label, whole in the message's frame
/// (`LabelFont.emptyMessage`, `FittedLabel`), never scrolled like a long
/// message. `HomeLayoutEngineFontTests` checks that every one fits the
/// message's frame at every text size, Bold Text off and on: in every
/// window people use and on the folding phone for every request Home can
/// make, and in every window from 320 to 1,432 points wide for touch.
nonisolated enum EmptyMessage {
    /// The placeholder, once the family has found setup.
    static var placeholder: String {
        String(
            localized: "Choose a phrase to speak it.",
            comment: "Shown where the spoken message appears, before anything has been spoken."
        )
    }

    /// What the message area says, with or without the setup hint.
    static func text(showsSetupHint: Bool) -> String {
        showsSetupHint ? FirstRunHint.text : placeholder
    }

    /// Every sentence the message area can say before anything is spoken.
    static var everyText: [String] {
        [FirstRunHint.text, placeholder]
    }
}
