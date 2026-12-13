/// The words Home draws for a phrase tile or the typed message. The
/// scrolling message includes every character a person can type. Older
/// stores can still contain longer words, or a character of more parts
/// than `MessageComposer.maximumScalarsPerCharacter`. Keep their previews
/// within today's limits without splitting a character or changing speech.
/// Pure, so the unit tests and any platform can check it.
nonisolated enum HomePhraseLabel {
    static func visibleText(_ text: String) -> String {
        let byteLimit = MessageComposer.maximumUTF8Bytes
        // Include one complete scalar beyond the byte limit so an unfinished
        // character crossing it can be discarded, even for a very long run
        // of combining marks. Never segment the entire oversized field.
        let sample = text.utf8.count > byteLimit
            ? String(decoding: text.utf8.prefix(byteLimit + 4), as: UTF8.self)
            : text
        var prefix = sample.prefix(MessageComposer.maximumLength)
        // A character with more parts than anyone can type now ends the
        // preview: laying out one of 65,535 bytes had not finished after
        // 75 seconds (docs/DECISIONS.md, "Large libraries stay
        // responsive"). Speech keeps every word.
        if let oversized = prefix.firstIndex(where: MessageComposer.isOversized) {
            prefix = prefix[..<oversized]
        }
        while prefix.utf8.count > byteLimit {
            prefix = prefix.dropLast()
        }
        return prefix.utf8.count == text.utf8.count ? text : String(prefix) + "…"
    }

    /// Long, unbroken runs of flags or joined characters take much longer
    /// for Text to shape than ordinary words. A 512-flag run took about
    /// 130 ms at AX5 on the Mac simulator, and 768 flags took 300 ms.
    /// A run of 1,024 family emoji took about 125 ms. Keep smaller runs
    /// and ordinary paragraphs together, and defer layout of larger runs.
    static func passages(in text: String) -> [String] {
        guard WordFit.words(in: text).contains(where: needsDeferredLayout) else { return [text] }
        var remaining = text[...]
        var result: [String] = []
        while !remaining.isEmpty {
            let next = remaining.prefix(128)
            if next.endIndex == remaining.endIndex {
                result.append(String(remaining))
                break
            }
            let end = next.lastIndex(where: \.isWhitespace).map { next.index(after: $0) } ?? next.endIndex
            result.append(String(remaining[..<end]))
            remaining = remaining[end...]
        }
        return result
    }

    private static func needsDeferredLayout(_ word: Substring) -> Bool {
        var regionalIndicators = 0
        var joiners = 0
        for scalar in word.unicodeScalars {
            switch scalar.value {
            case 0x1F1E6...0x1F1FF:
                regionalIndicators += 1
                if regionalIndicators > 1_024 { return true }
            case 0x200D:
                joiners += 1
                if joiners > 3_072 { return true }
            default:
                break
            }
        }
        return false
    }

    /// Preserve distinguishable endings for assistive technologies within
    /// the byte limit. A legacy field of several megabytes, or one holding
    /// an oversized character, stays out of the accessibility tree as well
    /// as the visual layout: Voice Control's names and Hover Text draw it.
    static func accessibleText(_ text: String, visible: String) -> String {
        text.utf8.count <= MessageComposer.maximumUTF8Bytes && !MessageComposer.hasOversizedCharacter(text)
            ? text : visible
    }
}
