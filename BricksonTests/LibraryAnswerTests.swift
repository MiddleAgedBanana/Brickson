import Foundation
import Testing
@testable import Brickson

/// What a question's last choice came to (`LibraryAnswer`): its result
/// line says each answer once as it comes (`LibraryResultLine`).
struct LibraryAnswerTests {
    /// Two moves in a row both read "Moved.". Fails if the second answer
    /// equals the first: SwiftUI would see no change in the line, and
    /// VoiceOver would hear nothing of the second move.
    @Test func anAnswerThatReadsAsTheLastIsStillANewAnswer() {
        let none = LibraryAnswer()
        var first = none
        first.answer("Moved.")
        var second = first
        second.answer("Moved.")
        #expect(none.words == nil)
        #expect(first.words == "Moved.")
        #expect(second.words == "Moved.")
        #expect(first != none)
        #expect(second != first)
    }

    /// Fails if words shown without counting, as the lines whose answers
    /// never repeat show them, stop following the words: the line would
    /// stay silent when they change, or speak when they do not.
    @Test func wordsShownWithoutCountingChangeOnlyWithTheWords() {
        #expect(LibraryAnswer(words: "Saved.") == LibraryAnswer(words: "Saved."))
        #expect(LibraryAnswer(words: "Saved.") != LibraryAnswer(words: "Deleted."))
        #expect(LibraryAnswer(words: nil) == LibraryAnswer())
    }
}
