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

    /// Fails if deferred layout drops any text, splits an emoji or cuts a
    /// word even though a space permits breaking between words instead.
    @Test func scrollingPassagesRetainTheWholeMessage() {
        let words = String(repeating: "in a little while ", count: 111) + "ok"
        let emoji = String(repeating: "👩‍👩‍👧‍👦", count: MessageComposer.maximumLength)
        for text in [words, emoji, String(repeating: "x", count: MessageComposer.maximumLength)] {
            let passages = HomePhraseLabel.passages(in: text)
            #expect(passages.count > 1)
            #expect(passages.allSatisfy { !$0.isEmpty && $0.count <= 128 })
            #expect(passages.joined().utf8.elementsEqual(text.utf8))
            #expect(passages.flatMap { Array($0) } == Array(text))
        }
        #expect(HomePhraseLabel.passages(in: words).dropLast().allSatisfy { $0.last == " " })
    }
}
