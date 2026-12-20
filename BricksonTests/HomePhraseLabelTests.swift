import SwiftUI
import Testing
@testable import Brickson

/// Home shows the same words that Speak passes to the speech engine.
struct HomePhraseLabelTests {
    /// Fails if the scrollable message drops the end of a permitted draft,
    /// including one whose characters each span multiple Unicode scalars.
    @Test func theLongestDraftIsShownInFull() throws {
        let count = MessageComposer.maximumLength
        for character in ["a", "e\u{301}", "👩‍👩‍👧‍👦"] {
            let original = String(repeating: character, count: count)
            var composer = MessageComposer()
            let edit = composer.apply(.propose(original))
            #expect(!edit.reachedLimit)
            let spoken = try #require(composer.apply(.speak).textToSpeak)
            #expect(HomePhraseLabel.visibleText(spoken).utf8.elementsEqual(original.utf8))
        }
    }

    /// Fails if a preview splits the last family emoji into separate people
    /// or adds an ellipsis to text that still fits.
    @Test func legacyPreviewsEndBetweenCharacters() {
        let prefix = String(repeating: "a", count: MessageComposer.maximumLength - 1)
        let fits = prefix + "👩‍👩‍👧‍👦"
        #expect(HomePhraseLabel.visibleText(fits) == fits)
        #expect(HomePhraseLabel.visibleText(fits + "!") == fits + "…")
    }

    /// A legacy phrase may contain more than 64 KiB in just one character.
    /// A partial cluster must never reach visual or accessibility layout.
    @Test func oversizedCombiningSequencesStayOutOfTheLabel() {
        let text = "Hello " + "e" + String(repeating: "\u{301}", count: MessageComposer.maximumUTF8Bytes)
        let visible = HomePhraseLabel.visibleText(text)
        #expect(visible == "Hello …")
        #expect(HomePhraseLabel.accessibleText(text, visible: visible) == visible)
    }

    /// A phrase stored before one character was limited to
    /// `MessageComposer.maximumScalarsPerCharacter` parts can still hold
    /// one of thousands. Fails if that character reaches the visible or
    /// accessible label (laying it out froze Home), if the accessible label
    /// loses a word on either side of it, or if the largest characters
    /// people type are cut.
    @Test func aCharacterOfThousandsOfPartsStaysOutOfTheLabel() {
        let joined = Array(repeating: "👍", count: 4_000).joined(separator: "\u{200D}")
        for (text, accessible) in [("Call me " + joined + " later.", "Call me … later."), ("Call me " + joined, "Call me …")] {
            let visible = HomePhraseLabel.visibleText(text)
            #expect(visible == "Call me …")
            #expect(HomePhraseLabel.accessibleText(text, visible: visible) == accessible)
        }
        let longest = "e" + String(repeating: "\u{301}", count: MessageComposer.maximumScalarsPerCharacter - 1)
        let family = "\u{1F468}\u{1F3FB}\u{200D}\u{1F469}\u{1F3FB}\u{200D}\u{1F467}\u{1F3FB}\u{200D}\u{1F466}\u{1F3FB}"
        let england = "\u{1F3F4}\u{E0067}\u{E0062}\u{E0065}\u{E006E}\u{E0067}\u{E007F}"
        let largest = "Hi " + family + " " + england + " " + longest + "."
        #expect(HomePhraseLabel.visibleText(largest) == largest)
        #expect(HomePhraseLabel.accessibleText(largest, visible: largest) == largest)
    }

    /// Fails if VoiceOver or Voice Control loses the words between two
    /// oversized characters, if a run of them leaves more than one "…", or
    /// if the label keeps any of their parts.
    @Test func theAccessibleLabelKeepsEveryWordAroundOversizedCharacters() {
        let oversized = "e" + String(repeating: "\u{301}", count: MessageComposer.maximumScalarsPerCharacter)
        let text = "Pass " + oversized + " the salt " + oversized + oversized + " please."
        let visible = HomePhraseLabel.visibleText(text)
        #expect(visible == "Pass …")
        #expect(HomePhraseLabel.accessibleText(text, visible: visible) == "Pass … the salt … please.")
    }

    /// A legacy phrase within 2,000 characters can still pass 64 KiB when
    /// every character is large. Fails if the preview passes the byte
    /// limit, splits a character, keeps fewer characters than fit, or
    /// adds an ellipsis to text exactly at the limit.
    @Test func legacyPreviewsStopAtTheByteLimitBetweenCharacters() {
        // 63 bytes and 32 scalars: as large as a character may be.
        let large = "e" + String(repeating: "\u{301}", count: MessageComposer.maximumScalarsPerCharacter - 1)
        let fitting = MessageComposer.maximumUTF8Bytes / large.utf8.count
        let text = String(repeating: large, count: MessageComposer.maximumLength)
        #expect(HomePhraseLabel.isOverByteLimit(text))
        #expect(HomePhraseLabel.visibleText(text) == String(repeating: large, count: fitting) + "…")
        let exact = String(repeating: "a", count: MessageComposer.maximumUTF8Bytes - fitting * large.utf8.count)
            + String(repeating: large, count: fitting)
        #expect(exact.utf8.count == MessageComposer.maximumUTF8Bytes)
        #expect(!HomePhraseLabel.isOverByteLimit(exact))
        #expect(HomePhraseLabel.visibleText(exact) == exact)
        #expect(HomePhraseLabel.isOverByteLimit(exact + "a"))
    }

    /// Ordinary sentences must flow through one text layout, even at the
    /// typing limit. Fails if an artificial passage boundary breaks a line.
    @Test func ordinaryWordsFlowAsOneParagraphAtTheTypingLimit() {
        let words = "I will keep the appointment and call my sister this afternoon. "
        let text = String(String(repeating: words, count: 40).prefix(MessageComposer.maximumLength))
        #expect(text.count == MessageComposer.maximumLength)
        #expect(HomePhraseLabel.passages(in: text) == [text])
    }

    @Test func wordsAroundEmojiKeepOneFlowingParagraph() {
        let text = String(repeating: "I'll be there soon. 👩‍👩‍👧‍👦 🇨🇦 ", count: 74)
        #expect(HomePhraseLabel.passages(in: text) == [text])
        let smiles = String(repeating: "😀", count: MessageComposer.maximumLength)
        #expect(HomePhraseLabel.passages(in: smiles) == [smiles])
    }

    /// Fails if deferred layout drops any text, splits an emoji or cuts a
    /// word even though a space permits breaking between words instead.
    @Test func scrollingPassagesRetainTheWholeMessage() {
        for emoji in ["👩‍👩‍👧‍👦", "🇨🇦"] {
            let text = "I am here. " + String(repeating: emoji, count: 1_500) + " See you soon."
            let passages = HomePhraseLabel.passages(in: text)
            #expect(passages.count > 1)
            #expect(passages.allSatisfy { !$0.isEmpty && $0.count <= 128 })
            #expect(passages.joined().utf8.elementsEqual(text.utf8))
            #expect(passages.flatMap { Array($0) } == Array(text))
            #expect(passages.first == "I am here. ")
        }
    }

    /// Message fitting keeps the same type-size choices and exact line
    /// measurement as the former eager scan, even for repeated words.
    @Test func lazyMessageFitMatchesTheEagerFit() {
        for text in ["", "I will call my sister. I will call again.", "سأعود قريباً. سأعود قريباً.",
                     "A 👩‍👩‍👧‍👦 🇨🇦 phrase", String(repeating: "x", count: 100)] {
            for size in [DynamicTypeSize.large, .accessibility5] {
                for width: CGFloat in [0, 120, 300] {
                    let font = LabelFont.message
                    let steps = LabelFont.steps(downFrom: size)
                    let smallest = steps.last ?? size
                    let step = font.choices(for: text, systemImage: nil, steps: steps, width: width).first?.step
                    let expected: MessageFit
                    if let step, font.widestWord(text, at: steps[step]) <= width - WordFit.widthSlack {
                        let scale = min(1, font.pointSize(at: smallest) / font.pointSize(at: size))
                        expected = MessageFit(
                            lines: font.lines(text, width: width, at: steps[step]),
                            smallestScale: scale,
                            cap: size
                        )
                    } else {
                        expected = MessageFit(lines: nil, smallestScale: 1, cap: smallest)
                    }
                    #expect(font.messageFit(for: text, at: size, width: width) == expected)
                }
            }
        }
    }
}
