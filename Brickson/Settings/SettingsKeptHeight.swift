import CoreGraphics

/// The height a view in Settings keeps while its screen is open
/// (`settingsKeepsItsTallestHeight()`): the tallest it has measured at
/// the text size and width it has now.
///
/// Kept, so words that get shorter while the screen is open pull nothing
/// below them up under a resting pointer (AGENTS.md, invariant 10). Only
/// at that text size and width, because a larger text size or a narrower
/// window makes the same words taller: a height kept from either would
/// stay as a blank gap once the text size or the width comes back, and
/// on the Library's question screens the choices sit twice that gap
/// lower (`LibraryQuestionPlace`). So a new text size, or a new width,
/// starts again from the view's next measurement, and until then the
/// view keeps nothing and takes its own height.
nonisolated struct SettingsKeptHeight<TextSize: Equatable & Sendable> {
    /// One measurement of the view: its size, at the text size it was
    /// laid out at. The text size travels with the size, so a reading
    /// taken at one text size is never kept for another.
    struct Reading: Equatable, Sendable {
        let size: CGSize
        let textSize: TextSize
    }

    /// Widths closer than this are one width: half a point is less than
    /// any change of a window's width, and more than layout's rounding.
    static var sameWidth: CGFloat { 0.5 }

    /// The text size and width the kept height was measured at, with the
    /// tallest height measured at them; nil before the first measurement.
    private var kept: Reading?

    /// The least height the view takes at `textSize`: the kept height if
    /// it was measured at that text size, and none (0) otherwise.
    func height(at textSize: TextSize) -> CGFloat {
        guard let kept, kept.textSize == textSize else {
            return 0
        }
        return kept.size.height
    }

    /// Takes in a new measurement. At the kept text size and width, the
    /// taller of the two is kept; at any other, this one is kept alone.
    mutating func measured(_ reading: Reading) {
        guard let kept, kept.textSize == reading.textSize,
              abs(kept.size.width - reading.size.width) < Self.sameWidth
        else {
            kept = reading
            return
        }
        self.kept = Reading(
            size: CGSize(width: kept.size.width, height: max(kept.size.height, reading.size.height)),
            textSize: kept.textSize
        )
    }
}
