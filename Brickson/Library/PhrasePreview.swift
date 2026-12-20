/// The words Settings shows for a phrase in a list: the whole phrase up to
/// `maximumLength` characters, and past that its start, ended at a word
/// where one ends in the second half, with an ellipsis. A list of hundreds
/// of 2,000-character phrases then lays out a few lines a row, not pages
/// (docs/DECISIONS.md, "Large libraries stay responsive"). The row's
/// accessibility label keeps the whole phrase (`HomePhraseLabel.accessibleText`),
/// and Home and speech always use it. A character of more parts than
/// anyone can type now (`MessageComposer.isOversized`), which only an older
/// library can hold, ends the preview before it. Pure, so the unit tests
/// and any platform can check it.
nonisolated enum PhrasePreview {
    /// About two lines on an iPad in Settings, at the default text size.
    static let maximumLength = 120

    static func text(_ phrase: String) -> String {
        // Never segment a whole long field: a character within the limit
        // holds at most 32 scalars of at most 4 bytes, so this sample
        // holds every character the preview can show, and one more.
        let sampleBytes = (maximumLength + 2) * 4 * MessageComposer.maximumScalarsPerCharacter
        let sample = phrase.utf8.count > sampleBytes
            ? String(decoding: phrase.utf8.prefix(sampleBytes), as: UTF8.self)
            : phrase
        var shown = sample.prefix(maximumLength + 1)
        if let oversized = shown.firstIndex(where: MessageComposer.isOversized) {
            shown = shown[..<oversized]
        } else if shown.count <= maximumLength {
            return phrase
        }
        if shown.count > maximumLength {
            shown = shown.prefix(maximumLength)
            if let space = shown.lastIndex(where: \.isWhitespace),
               shown.distance(from: shown.startIndex, to: space) >= maximumLength / 2 {
                shown = shown[..<space]
            }
        }
        while let last = shown.last, last.isWhitespace {
            shown = shown.dropLast()
        }
        return String(shown) + "…"
    }
}
