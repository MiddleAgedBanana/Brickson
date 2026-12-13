import Foundation
import Testing
@testable import Brickson

/// `WordFit` with stand-in measurements: a list of text sizes, largest first,
/// and every character 0.6 of the point size wide. The real fonts are checked
/// against Home's real slots in `StarterLabelFitTests`.
struct WordFitTests {
    /// Accessibility sizes down to the default, as Apple's 17pt styles step.
    private static let sizes: [CGFloat] = [53, 47, 40, 33, 28, 23, 21, 19, 17]

    private static func choices(
        _ text: String, sizes: [CGFloat] = sizes, width: CGFloat, icon: CGFloat? = nil
    ) -> [WordFit.Choice] {
        WordFit.choices(
            stepCount: sizes.count,
            hasIcon: icon != nil,
            width: width,
            widestWord: { step in
                CGFloat(WordFit.words(in: text).map(\.count).max() ?? 0) * 0.6 * sizes[step]
            },
            iconAdvance: { _ in icon ?? 0 }
        )
    }

    private static func choice(_ step: Int, icon: Bool = false) -> WordFit.Choice {
        WordFit.Choice(step: step, showsIcon: icon)
    }

    /// Fails if a label that fits at the person's size is not offered at
    /// that size with its icon first.
    @Test func aLabelThatFitsIsOfferedFirstAtItsSizeWithItsIcon() {
        // "Yes" at 17pt is 30.6pt wide; with a 25pt icon it needs 55.6 plus slack.
        let result = Self.choices("Yes", sizes: [17], width: 80, icon: 25)
        #expect(result == [Self.choice(0, icon: true), Self.choice(0)])
    }

    /// Fails if a label shrinks before it has dropped its icon (AGENTS.md,
    /// "drop a decorative icon before shrinking words"), or if a smaller size
    /// is offered with the icon.
    @Test func theIconGoesBeforeTheWordsShrink() {
        // "Emergency" (9 characters) at 19pt is 102.6pt wide: it fits alone
        // in 110, not beside a 25pt icon.
        let result = Self.choices("Emergency", sizes: [19, 17], width: 110, icon: 25)
        #expect(result == [Self.choice(0), Self.choice(1)])
    }

    /// Fails if a size at which the widest word is wider than the slot is
    /// offered: drawn there, the word would break.
    @Test func sizesAtWhichAWordWouldBreakAreLeftOut() {
        // "understand." (11 characters) is 6.6pt per point of size. In a 160pt
        // label, less 2 of slack, sizes up to 23pt fit (151.8) and 28pt does
        // not (184.8).
        let result = Self.choices("I understand.", width: 160)
        #expect(result.first == Self.choice(5))
        #expect(result == (5..<Self.sizes.count).map { Self.choice($0) })
    }

    /// Fails if the default size is not always offered last, or if anything
    /// below it is ever offered (AGENTS.md, "never render below their
    /// default size").
    @Test func theDefaultSizeIsAlwaysTheLastChoiceEvenWhenItDoesNotFit() {
        // "Conversation" at 17pt is 122.4pt wide: wider than a 100pt slot.
        let result = Self.choices("Conversation", width: 100, icon: 25)
        #expect(result == [Self.choice(Self.sizes.count - 1)])
    }

    /// Fails if a person who chose a text size below the default is shrunk
    /// further: their own size is the only one.
    @Test func aSmallerChosenSizeIsNeverShrunkFurther() {
        let result = Self.choices("Conversation", sizes: [14], width: 50)
        #expect(result == [Self.choice(0)])
    }

    /// Fails if the slack beside the widest word is dropped: a word exactly
    /// as wide as the slot is not counted as fitting.
    @Test func aWordAsWideAsTheSlotDoesNotFit() {
        // "No" at 17pt is 20.4pt wide.
        #expect(Self.choices("No", sizes: [17, 17], width: 20.4) == [Self.choice(1)])
        #expect(Self.choices("No", sizes: [17, 17], width: 22.4) == [Self.choice(0), Self.choice(1)])
    }

    /// Fails if a slot with no width yet (the first layout pass) is treated
    /// as fitting anything.
    @Test func aZeroWidthSlotOffersOnlyTheDefaultSize() {
        #expect(Self.choices("Hi", width: 0, icon: 10) == [Self.choice(Self.sizes.count - 1)])
    }

    @Test func noSizesMeansNoChoices() {
        #expect(Self.choices("Hi", sizes: [], width: 100).isEmpty)
    }

    /// Fails if a label could break anywhere but between words.
    /// Fails if a label is drawn at a choice whose height does not fit when
    /// a later one does, or if the smallest choice is not drawn when none
    /// fits (nothing smaller is allowed).
    @Test func theFirstChoiceWhoseHeightFitsIsDrawn() {
        let choices = [Self.choice(0, icon: true), Self.choice(0), Self.choice(1), Self.choice(2)]
        #expect(WordFit.first(of: choices, whereHeightFits: { $0.step >= 1 }) == Self.choice(1))
        #expect(WordFit.first(of: choices, whereHeightFits: { _ in true }) == Self.choice(0, icon: true))
        #expect(WordFit.first(of: choices, whereHeightFits: { _ in false }) == Self.choice(2))
        #expect(WordFit.first(of: [], whereHeightFits: { _ in true }) == Self.choice(0))
    }

    /// Fails if a line holds more words than fit, a word is split, a line
    /// is left empty, or words are dropped or reordered.
    @Test func wordsAreSetInLinesThatFit() {
        // Every character 10pt wide; a space counts as one character.
        let measure = { (line: String) in CGFloat(line.count * 10) }
        #expect(WordFit.lines(of: "I need a drink", width: 72, measure: measure) == ["I need", "a drink"])
        #expect(WordFit.lines(of: "Yes", width: 100, measure: measure) == ["Yes"])
        // A word wider than the line keeps a line of its own, whole.
        #expect(WordFit.lines(of: "a enormous b", width: 52, measure: measure) == ["a", "enormous", "b"])
        #expect(WordFit.lines(of: "", width: 100, measure: measure).isEmpty)
    }

    /// Fails if a limit changes any of the lines it keeps, keeps more than
    /// the limit, or drops a line it has room for.
    @Test func linesWithALimitAreTheFirstOfTheFullLines() {
        let measure = { (line: String) in CGFloat(line.count * 10) }
        let texts = ["", "Yes", "I need a drink", "a enormous b",
                     String(repeating: "Please bring my glasses. ", count: 20)]
        for text in texts {
            for width: CGFloat in [0, 52, 72, 300] {
                let full = WordFit.lines(of: text, width: width, measure: measure)
                for limit in 0...(full.count + 2) {
                    let limited = WordFit.lines(of: text, width: width, limit: limit, measure: measure)
                    #expect(limited == Array(full.prefix(limit)))
                }
            }
        }
    }

    /// Fails if checking height before the widest word ever chooses a
    /// different way than the full list of choices did, for every way
    /// the widths and heights can fall with up to four sizes.
    @Test func theHeightFirstChoiceIsTheChoiceOfTheFullList() {
        let widths: [CGFloat] = [0, 10, 40, 70]
        for stepCount in 0...4 {
            for hasIcon in [false, true] {
                let ways = (hasIcon ? 1 : 0) + stepCount
                for wide in 0..<(1 << stepCount) {
                    for fitting in 0..<(1 << ways) {
                        for width in widths {
                            // A step's widest word is 30 or 60 wide; the icon 10.
                            let widestWord = { (step: Int) -> CGFloat in wide & (1 << step) == 0 ? 30 : 60 }
                            let iconAdvance = { (_: Int) -> CGFloat in 10 }
                            let heightFits = { (choice: WordFit.Choice) -> Bool in
                                let index = choice.showsIcon ? 0 : choice.step + (hasIcon ? 1 : 0)
                                return fitting & (1 << index) != 0
                            }
                            let full = WordFit.first(
                                of: WordFit.choices(
                                    stepCount: stepCount, hasIcon: hasIcon, width: width,
                                    widestWord: widestWord, iconAdvance: iconAdvance
                                ),
                                whereHeightFits: heightFits
                            )
                            let heightFirst = WordFit.choice(
                                stepCount: stepCount, hasIcon: hasIcon, width: width,
                                widestWord: widestWord, iconAdvance: iconAdvance, heightFits: heightFits
                            )
                            #expect(heightFirst == full)
                        }
                    }
                }
            }
        }
    }

    /// A phrase of 2,000 characters on a tile with room for three lines.
    /// Fails if choosing its size measures every word at every size again,
    /// which froze Home for half a minute with hundreds of such phrases.
    @Test func aLabelFarTooLongToFitMeasuresOnlyTheLinesThereIsRoomFor() {
        let text = String(repeating: "Please bring my glasses. ", count: 80)
        var measured = 0
        var widest = 0
        let chosen = WordFit.choice(
            stepCount: Self.sizes.count,
            hasIcon: false,
            width: 200,
            widestWord: { _ in widest += 1; return 50 },
            iconAdvance: { _ in 0 },
            heightFits: { choice in
                let size = Self.sizes[choice.step]
                let lines = WordFit.lines(of: text, width: 200, limit: 4) { line in
                    measured += 1
                    return CGFloat(line.count) * 0.6 * size
                }
                return lines.count <= 3
            }
        )
        #expect(chosen == Self.choice(Self.sizes.count - 1))
        #expect(widest == 0)
        #expect(measured < 40 * Self.sizes.count)
    }

    /// Fails if a label of ordinary words, or a word of exactly
    /// `longestDrawnWord` characters, is drawn any differently.
    @Test func ordinaryLabelsAreDrawnUnchanged() {
        let longest = String(repeating: "👩‍👩‍👧‍👦", count: WordFit.longestDrawnWord)
        for text in ["", "I don't know.", "  Thank\tyou.\n", "Pneumonoultramicroscopicsilicovolcanoconiosis", "Hi " + longest + " there"] {
            #expect(WordFit.drawable(text) == text)
        }
    }

    /// A phrase may hold one unbroken run of 2,000 flags, which would take
    /// seconds to measure at every size a tile tries. Fails if such a word
    /// is measured whole, if the cut splits a flag or loses the ellipsis,
    /// or if a space or a shorter word around it changes.
    @Test func aWordPastTheLimitIsCutToItsFirstCharacters() {
        let most = WordFit.longestDrawnWord
        let flags = String(repeating: "🇨🇦", count: MessageComposer.maximumLength - 20)
        let text = "Hi\t" + flags + "  see " + String(repeating: "x", count: most + 1) + "\n"
        let drawn = WordFit.drawable(text)
        #expect(drawn == "Hi\t" + String(repeating: "🇨🇦", count: most) + "…  see " + String(repeating: "x", count: most) + "…\n")
        #expect(WordFit.words(in: drawn).allSatisfy { $0.count <= most + 1 })
        #expect(WordFit.drawable(String(repeating: "x", count: most + 1)) == String(repeating: "x", count: most) + "…")
    }

    @Test func wordsSplitOnWhitespaceOnly() {
        #expect(WordFit.words(in: "I don't know.") == ["I", "don't", "know."])
        #expect(WordFit.words(in: "  Thank\tyou.\n") == ["Thank", "you."])
        #expect(WordFit.words(in: "").isEmpty)
    }
}
