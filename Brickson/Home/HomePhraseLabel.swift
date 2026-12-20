/// The words Home draws for a phrase tile or the typed message. The
/// scrolling message includes every character a person can type. Older
/// stores can still contain longer words, or a character of more parts
/// than `MessageComposer.maximumScalarsPerCharacter`. Keep their previews
/// within today's limits without splitting a character or changing speech.
/// Pure, so the unit tests and any platform can check it.
nonisolated enum HomePhraseLabel {
    static func visibleText(_ text: String) -> String {
        let byteLimit = MessageComposer.maximumUTF8Bytes
        // Whether the field is over the byte limit, found by stepping at
        // most that far, never by counting a field of several megabytes.
        let overBytes = isOverByteLimit(text)
        // Include one complete scalar beyond the byte limit so an unfinished
        // character crossing it can be discarded, even for a very long run
        // of combining marks. Never segment the entire oversized field.
        let sample = overBytes
            ? String(decoding: text.utf8.prefix(byteLimit + 4), as: UTF8.self)
            : text
        // One pass, at most `maximumLength` characters: stop before the
        // character that would pass the byte limit, and before a character
        // with more parts than anyone can type now. Laying out one of
        // 65,535 bytes had not finished after 75 seconds (docs/DECISIONS.md,
        // "Large libraries stay responsive"). Speech keeps every word.
        var end = sample.endIndex
        var characters = 0
        var bytes = 0
        for index in sample.indices {
            let character = sample[index]
            bytes += character.utf8.count
            if characters == MessageComposer.maximumLength || MessageComposer.isOversized(character) || bytes > byteLimit {
                end = index
                break
            }
            characters += 1
        }
        return overBytes || end != sample.endIndex ? String(sample[..<end]) + "…" : text
    }

    /// Whether `text` holds more than `MessageComposer.maximumUTF8Bytes`,
    /// found without counting past it: a bridged string can count its
    /// UTF-8 only by walking all of it.
    static func isOverByteLimit(_ text: String) -> Bool {
        !text.utf8.dropFirst(MessageComposer.maximumUTF8Bytes).isEmpty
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
    /// the byte limit. A legacy field of several megabytes stays out of the
    /// accessibility tree as well as the visual layout: Voice Control's
    /// names and Hover Text draw it. Below that, every word stays, and only
    /// a character with more parts than anyone can type now gives way to
    /// "…" (one for each run of them), because drawing it froze Home.
    static func accessibleText(_ text: String, visible: String) -> String {
        guard !isOverByteLimit(text) else { return visible }
        guard MessageComposer.hasOversizedCharacter(text) else { return text }
        var result = ""
        var afterOversized = false
        for character in text {
            if MessageComposer.isOversized(character) {
                if !afterOversized { result.append("…") }
                afterOversized = true
            } else {
                result.append(character)
                afterOversized = false
            }
        }
        return result
    }
}
