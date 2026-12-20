import SwiftUI
import Testing
@testable import Brickson

/// `FittedLabel` sets only the lines that can show, and `LabelFont.choice`
/// checks height before the widest word, so a tile holding 2,000 characters
/// costs no more than one it fills (docs/DECISIONS.md, "Large libraries
/// stay responsive"). These pin both against the full computation they
/// replaced, with the real fonts.
struct FittedLabelBoundTests {
    private static let texts = [
        "", "Yes", "I need a drink of water, please.",
        "Everyday Words", "سأعود قريباً. سأعود قريباً.",
        "A 👩‍👩‍👧‍👦 🇨🇦 phrase",
        String(repeating: "x", count: 2_000),
        String(String(repeating: "Please bring my glasses and the blue blanket. ", count: 50).prefix(2_000)),
    ]
    // Kept few: each measures a 2,000-character phrase in full at every size.
    private static let fonts: [LabelFont] = [.compactTile, .regularTile, .category]
    private static let boxes = [
        CGSize(width: 0, height: 0), CGSize(width: 90, height: 60),
        CGSize(width: 150, height: 110), CGSize(width: 400, height: 90),
    ]

    /// Fails if the height-first choice ever differs from the choice of the
    /// full list measured in full, with or without an icon, at the default
    /// and the largest text sizes.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func theChoiceIsTheFullComputationsChoice(size: DynamicTypeSize) {
        let steps = LabelFont.steps(downFrom: size)
        for font in Self.fonts {
            for text in Self.texts {
                for icon in [nil, "star.fill"] as [String?] {
                    for box in Self.boxes {
                        let full = WordFit.first(
                            of: font.choices(for: text, systemImage: icon, steps: steps, width: box.width),
                            whereHeightFits: { choice in
                                let step = steps[choice.step]
                                let room = choice.showsIcon ? icon.map { font.iconAdvance($0, at: step) } ?? 0 : 0
                                return font.textHeight(text, width: box.width - room, at: step) <= box.height
                            }
                        )
                        #expect(font.choice(for: text, systemImage: icon, steps: steps, size: box) == full)
                    }
                }
            }
        }
    }

    /// Fails if the bounded fit answers differently from comparing the full
    /// text height, at every size a label can be drawn at.
    @Test func fittingIsTheFullHeightCompared() {
        for font in Self.fonts {
            for step in LabelFont.steps(downFrom: .accessibility5) {
                for text in Self.texts {
                    for box in Self.boxes {
                        let full = font.textHeight(text, width: box.width, at: step) <= box.height
                        #expect(font.fits(text, width: box.width, height: box.height, at: step) == full)
                    }
                }
            }
        }
    }

    /// Fails if the lines drawn are not the full set's first lines, if a
    /// label that fits at any size loses a line, or if a label too long for
    /// its space is drawn in fewer lines than can show at the smallest size.
    @Test func theDrawnLinesAreTheFirstLinesAndAllThatCanShow() {
        for font in Self.fonts {
            for size in [DynamicTypeSize.large, .accessibility5] {
                let steps = LabelFont.steps(downFrom: size)
                let smallest = steps.last ?? size
                for text in Self.texts {
                    for box in Self.boxes {
                        let drawn = font.mostDrawnLines(within: box.height, smallest: smallest)
                        #expect(CGFloat(drawn - 1) * font.lineHeight(at: smallest) > box.height)
                        for step in steps {
                            let full = font.lines(text, width: box.width, at: step)
                            let bounded = font.lines(text, width: box.width, at: step, limit: drawn)
                            #expect(bounded == Array(full.prefix(drawn)))
                            if font.textHeight(text, width: box.width, at: step) <= box.height {
                                #expect(bounded == full)
                            }
                        }
                    }
                }
            }
        }
    }
}
