import Foundation
import Testing
@testable import Brickson

/// Byte-for-byte comparison of a person's words (`LibraryText.sameBytes`),
/// which every library change, backup and Home's grid rely on to notice a
/// changed word (docs/DECISIONS.md, "Backup file format").
struct LibraryTextTests {
    /// Fails if the comparison stops comparing bytes, say by comparing
    /// lengths and then Swift's `==`: these are the same words to `==`
    /// and the same length in bytes, but different bytes.
    @Test func equivalentTextOfTheSameLengthIsNotTheSame() {
        let dotAboveFirst = "\u{1E0A}\u{0323}"
        let dotBelowFirst = "\u{1E0C}\u{0307}"
        #expect(dotAboveFirst == dotBelowFirst)
        #expect(dotAboveFirst.utf8.count == dotBelowFirst.utf8.count)
        #expect(!LibraryText.sameBytes(dotAboveFirst, dotBelowFirst))
        #expect(!LibraryText.sameBytes("Caf\u{E9}.", "Cafe\u{301}."))
    }

    /// Fails if a shortcut answers before every byte is compared: the
    /// longest phrases differ here only in their last byte, or only in
    /// length.
    @Test func everyByteCounts() {
        let longest = String(repeating: "Read ", count: MessageComposer.maximumLength / 5 - 1) + "Read"
        let family = String(repeating: "\u{1F469}\u{200D}\u{1F469}\u{200D}\u{1F467}\u{200D}\u{1F466}", count: 400)
        for words in [longest, family] {
            #expect(LibraryText.sameBytes(words + ".", String(decoding: Array((words + ".").utf8), as: UTF8.self)))
            #expect(!LibraryText.sameBytes(words + ".", words + "!"))
            #expect(!LibraryText.sameBytes(words, words + "."))
            #expect(!LibraryText.sameBytes(words + ".", words))
        }
        #expect(LibraryText.sameBytes("", ""))
        #expect(!LibraryText.sameBytes("", "."))
        #expect(!LibraryText.sameBytes(".", ""))
    }

    /// Fails if text handed over by a framework (on Apple's platforms a
    /// bridged string, whose bytes can come one at a time) compares
    /// differently, or if `contiguous` changes a byte or leaves the text
    /// where its bytes cannot be compared as memory.
    @Test func textFromAFrameworkComparesTheSame() {
        let words = "Caf\u{E9} " + String(repeating: "\u{1F469}\u{200D}\u{1F467} ", count: 300)
        #if canImport(ObjectiveC)
        let handedOver = NSString(string: words) as String
        #else
        let handedOver = String(NSString(string: words))
        #endif
        #expect(LibraryText.sameBytes(handedOver, words))
        #expect(!LibraryText.sameBytes(handedOver, words + "."))
        let contiguous = LibraryText.contiguous(handedOver)
        #expect(contiguous.isContiguousUTF8)
        #expect(LibraryText.sameBytes(contiguous, words))
        #expect(Array(contiguous.utf8) == Array(words.utf8))
    }
}
