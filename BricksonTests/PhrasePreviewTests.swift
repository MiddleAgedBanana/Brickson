import Testing
@testable import Brickson

/// The words Settings shows for a phrase in a list (`PhrasePreview`;
/// docs/DECISIONS.md, "Large libraries stay responsive").
struct PhrasePreviewTests {
    private static let most = PhrasePreview.maximumLength

    /// Fails if a phrase that fits is changed in any way, even one at the
    /// limit or made of characters of many parts.
    @Test func aPhraseThatFitsIsShownWhole() {
        let family = "\u{1F468}\u{1F3FB}\u{200D}\u{1F469}\u{1F3FB}\u{200D}\u{1F467}\u{1F3FB}\u{200D}\u{1F466}\u{1F3FB}"
        for phrase in ["", "Hello.", " Spaces kept. ", String(repeating: "a", count: Self.most),
                       String(repeating: family, count: Self.most)] {
            #expect(PhrasePreview.text(phrase) == phrase)
        }
    }

    /// Fails if a long phrase is cut inside a word when a word ends in the
    /// second half, if the preview grows past the limit, or if its start
    /// changes.
    @Test func aLongPhraseEndsAtAWord() {
        let phrase = String(repeating: "Please bring my glasses. ", count: 80)
        let preview = PhrasePreview.text(phrase)
        #expect(preview.hasSuffix("…"))
        #expect(preview.count <= Self.most + 1)
        #expect(phrase.hasPrefix(String(preview.dropLast())))
        // The next character of the phrase is a space: the cut is at a word.
        let kept = preview.dropLast().count
        #expect(Array(phrase)[kept].isWhitespace)
        #expect(kept > Self.most / 2)
    }

    /// Fails if a word longer than half the preview is not cut at the
    /// limit, or a character of many parts is split.
    @Test func oneLongWordIsCutAtTheLimitBetweenCharacters() {
        let flag = "\u{1F1E8}\u{1F1E6}"
        for phrase in [String(repeating: "x", count: 2_000), "Hi " + String(repeating: flag, count: 500)] {
            let preview = PhrasePreview.text(phrase)
            #expect(preview.count == Self.most + 1)
            #expect(phrase.hasPrefix(String(preview.dropLast())))
        }
    }

    /// An older library can hold a character of thousands of parts, or
    /// megabytes in one field. Fails if either reaches the preview, or if
    /// the words before it are lost.
    @Test func anOversizedCharacterEndsThePreview() {
        let joined = Array(repeating: "\u{1F44D}", count: 4_000).joined(separator: "\u{200D}")
        #expect(PhrasePreview.text("Call me " + joined + " later.") == "Call me…")
        #expect(PhrasePreview.text(joined) == "…")
        let accents = "e" + String(repeating: "\u{301}", count: 1_000_000)
        #expect(PhrasePreview.text("Hello " + accents) == "Hello…")
        let megabytes = String(repeating: "word ", count: 400_000)
        let preview = PhrasePreview.text(megabytes)
        #expect(preview.count <= Self.most + 1)
        #expect(megabytes.hasPrefix(String(preview.dropLast())))
    }
}
