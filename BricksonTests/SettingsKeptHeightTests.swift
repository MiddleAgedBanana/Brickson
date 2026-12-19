import CoreGraphics
import SwiftUI
import Testing
@testable import Brickson

/// The height a view in Settings keeps while its screen is open
/// (`SettingsKeptHeight`, behind `settingsKeepsItsTallestHeight()`): the
/// Library's result line and Voice Settings' Personal Voice card keep the
/// tallest height they have had, so words that get shorter pull nothing
/// under a resting pointer (AGENTS.md, invariant 10), but only at the
/// text size and width they have now (docs/DECISIONS.md, "The Library in
/// Settings").
struct SettingsKeptHeightTests {
    private typealias Kept = SettingsKeptHeight<DynamicTypeSize>

    private func reading(_ height: CGFloat, width: CGFloat = 370, at size: DynamicTypeSize = .large) -> Kept.Reading {
        Kept.Reading(size: CGSize(width: width, height: height), textSize: size)
    }

    /// Nothing measured keeps nothing, so a view first lays out at its
    /// own height. Fails if a new keeper starts with a height of its own.
    @Test func nothingMeasuredKeepsNothing() {
        #expect(Kept().height(at: .large) == 0)
    }

    /// The reason the height is kept: words that get shorter while the
    /// screen is open, at one text size and width, leave the view as tall
    /// as it was. Fails if the kept height follows the words down.
    @Test func wordsThatGetShorterKeepTheTallestHeight() {
        var kept = Kept()
        kept.measured(reading(120))
        kept.measured(reading(80))

        #expect(kept.height(at: .large) == 120)
    }

    /// Words that get longer still push what is below down. Fails if the
    /// kept height stays at the first one measured.
    @Test func wordsThatGetLongerRaiseTheKeptHeight() {
        var kept = Kept()
        kept.measured(reading(80))
        kept.measured(reading(120))

        #expect(kept.height(at: .large) == 120)
    }

    /// The Mac's run of the Move question's test on an iPhone simulator,
    /// 2026-12-13: Apple's text-clipping check took the result line from
    /// 42.3 points to 373.3 at a larger text size and back, and the line
    /// kept 373.3, a blank gap that dropped the places below the screen.
    /// Fails if a height measured at one text size is kept at another.
    @Test func aNewTextSizeMeasuresAgain() {
        var kept = Kept()
        kept.measured(reading(42.3))
        kept.measured(reading(373.3, at: .accessibility5))
        #expect(kept.height(at: .accessibility5) == 373.3)

        kept.measured(reading(42.3))
        #expect(kept.height(at: .large) == 42.3)
    }

    /// Between a change of text size and the view's next measurement, the
    /// view keeps nothing, so it lays out at its own height for the new
    /// size. Fails if the height kept at the old size is given at the new
    /// one.
    @Test func aTextSizeNotYetMeasuredKeepsNothing() {
        var kept = Kept()
        kept.measured(reading(373.3, at: .accessibility5))

        #expect(kept.height(at: .large) == 0)
    }

    /// A wider window (an iPad turned, or Split View made wider) wraps
    /// the words onto fewer lines. Fails if the height measured at the
    /// narrower width is kept, which would leave the same blank gap.
    @Test func aNewWidthMeasuresAgain() {
        var kept = Kept()
        kept.measured(reading(120, width: 370))
        kept.measured(reading(80, width: 700))

        #expect(kept.height(at: .large) == 80)
    }

    /// A width that differs only by rounding in layout is the same width.
    /// Fails if such a difference starts again and lets shorter words pull
    /// what is below up.
    @Test func roundingInTheWidthIsTheSameWidth() {
        var kept = Kept()
        kept.measured(reading(120, width: 370))
        kept.measured(reading(80, width: 370.25))

        #expect(kept.height(at: .large) == 120)
    }

    /// After a round trip through another text size, the tallest height
    /// is kept again at the size the view came back to. Fails if a change
    /// of text size leaves the view no longer keeping its tallest height.
    @Test func theTallestIsKeptAgainAfterARoundTrip() {
        var kept = Kept()
        kept.measured(reading(120))
        kept.measured(reading(300, at: .accessibility5))
        kept.measured(reading(120))
        kept.measured(reading(80))

        #expect(kept.height(at: .large) == 120)
    }
}
