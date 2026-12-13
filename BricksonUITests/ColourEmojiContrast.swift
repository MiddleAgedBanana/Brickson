import Foundation

/// Apple's contrast check and colour emoji in a person's own words
/// (docs/DECISIONS.md, "Colour emoji in a person's words").
///
/// A colour emoji keeps its own colours whatever is drawn around it: a
/// flag's red measures about 1.5:1 on every fill Brickson draws, and no one
/// fill gives every emoji 3:1. Recolouring a flag changes what it says
/// (WCAG's essential exception for flags), and a person's words are never
/// rewritten (invariant 7). So an audit that declares colour emoji on
/// screen may excuse a contrast finding only on a control whose words are
/// the person's own and hold a colour emoji. A finding on any other
/// control, on no control, or of any other kind still fails.
nonisolated enum ColourEmojiContrast {
    /// The control a contrast finding is on, when it is one to excuse:
    /// one of `controls` (the buttons on screen before the audit) whose
    /// words are a person's own, with the finding's frame to within half
    /// a point on every edge, and `label`, the words Apple read, holding
    /// a colour emoji. Apple reports such a finding on the control's
    /// words, an element with no identifier and the control's frame, so
    /// the frame is what names the control. Nil for anything else.
    static func excusedControl(
        label: String?, frame: CGRect?, among controls: [(name: String, frame: CGRect)]
    ) -> String? {
        guard let label, let frame, label.contains(where: drawsInColour) else { return nil }
        return controls.first { control in
            showsAPersonsWords(control.name) && sameFrame(control.frame, frame)
        }?.name
    }

    /// Home's phrase tiles ("phraseTile"), the Library's phrase rows and
    /// the Move question's places, each named by its place in its category:
    /// the controls whose words are a person's own. Other "libraryPhrase…"
    /// names, such as the field, are not.
    static func showsAPersonsWords(_ identifier: String) -> Bool {
        if identifier == "phraseTile" { return true }
        return ["libraryPhrase", "libraryMovePlace"].contains { prefix in
            guard identifier.hasPrefix(prefix) else { return false }
            let place = identifier.dropFirst(prefix.count)
            return !place.isEmpty && place.allSatisfy { ("0"..."9").contains($0) }
        }
    }

    /// Whether a character is drawn as a colour emoji: one shown as emoji
    /// unless asked otherwise (a flag, a face, a family), or one asked for
    /// as emoji with the variation selector U+FE0F (a keycap, ❤️). A digit,
    /// © or a heart without the selector is text.
    static func drawsInColour(_ character: Character) -> Bool {
        let scalars = character.unicodeScalars
        if scalars.contains(where: \.properties.isEmojiPresentation) { return true }
        return scalars.contains("\u{FE0F}") && scalars.contains(where: \.properties.isEmoji)
    }

    /// Whether two frames are one control's: within half a point on
    /// every edge.
    static func sameFrame(_ one: CGRect, _ other: CGRect) -> Bool {
        abs(one.minX - other.minX) <= 0.5 && abs(one.minY - other.minY) <= 0.5
            && abs(one.maxX - other.maxX) <= 0.5 && abs(one.maxY - other.maxY) <= 0.5
    }
}
