import Foundation
import Testing
@testable import Brickson

/// What a Library screen's last choice came to (`LibraryAnswer`): its
/// result line says each answer once as it comes (`LibraryResultLine`).
/// Each test names the change that would make it fail.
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

    /// Fails if words shown without counting, as the reasons beside dimmed
    /// controls are, stop following the words: the line would stay silent
    /// when they change, or speak when they do not.
    @Test func wordsShownWithoutCountingChangeOnlyWithTheWords() {
        #expect(LibraryAnswer(words: "Saved.") == LibraryAnswer(words: "Saved."))
        #expect(LibraryAnswer(words: "Saved.") != LibraryAnswer(words: "Deleted."))
        #expect(LibraryAnswer(words: nil) == LibraryAnswer())
    }

    /// A part of a backup refused, then another refused for the same
    /// reason: "Checking the backup…" stands between them, and may go
    /// before SwiftUI draws it. Fails if words shown while a choice is
    /// under way, or an emptied line, start the count again or take the
    /// last answer's place in it: the second reason would then equal the
    /// first, and VoiceOver would hear nothing of it.
    @Test(arguments: ["Checking the backup…", nil])
    func anAnswerAfterOtherWordsIsStillANewAnswer(between: String?) {
        var answer = LibraryAnswer()
        answer.answer("Too long.")
        let first = answer
        answer.show(between)
        #expect(answer.words == between)
        #expect(answer != first)
        answer.answer("Too long.")
        #expect(answer.words == "Too long.")
        #expect(answer != first)
    }

    /// Showing the words a line already has answers nothing, so the line
    /// says nothing. Fails if `show` counts as `answer` does.
    @Test func wordsShownAgainAreNoNewAnswer() {
        var answer = LibraryAnswer()
        answer.show("Checking the backup…")
        let shown = answer
        answer.show("Checking the backup…")
        #expect(answer == shown)
    }

    /// Typing on past the longest phrase, or name, does nothing each time,
    /// so each time is said. Fails if the second refusal equals the first,
    /// as it did while the editors compared the words alone.
    @Test func typingPastTheLimitIsRefusedAloudEachTime() {
        let phrase = LibraryEditorWords(restoring: String(repeating: "a", count: MessageComposer.maximumLength))
        let name = LibraryEditorWords.categoryName(
            restoring: String(repeating: "a", count: LibraryRules.maximumCategoryNameScalars)
        )
        for var words in [phrase, name] {
            var answer = LibraryAnswer()
            answer.typed(words.composer.apply(.propose(words.composer.text + "b")), atLimit: "Full.")
            #expect(answer.words == "Full.")
            let first = answer
            answer.typed(words.composer.apply(.propose(words.composer.text + "b")), atLimit: "Full.")
            #expect(answer.words == "Full.")
            #expect(answer != first)
        }
    }

    /// A character of too many parts is refused aloud each time too, in its
    /// own words. Fails if the editors stop saying why it did not go in, or
    /// say it only the first time.
    @Test func aCharacterOfTooManyPartsIsRefusedAloudEachTime() {
        let accents = String(repeating: "\u{301}", count: MessageComposer.maximumScalarsPerCharacter + 1)
        var words = LibraryEditorWords(restoring: "Tea")
        var answer = LibraryAnswer()
        answer.typed(words.composer.apply(.propose("Tea e" + accents)), atLimit: "Full.", refusingCharacter: "Too many parts.")
        #expect(answer.words == "Too many parts.")
        let first = answer
        answer.typed(words.composer.apply(.propose("Tea e" + accents)), atLimit: "Full.", refusingCharacter: "Too many parts.")
        #expect(answer.words == "Too many parts.")
        #expect(answer != first)
    }

    /// New words empty the line, which spoke of the words before; the field
    /// given back the words it has, as after a refused edit, changes
    /// nothing. Fails if "Saved." stays over words not saved, if the
    /// field's own echo empties a refusal before it is read, or if emptying
    /// the line starts its count again.
    @Test func newWordsEmptyTheLineAndTheFieldsEchoDoesNot() {
        var words = LibraryEditorWords(restoring: "Tea")
        var answer = LibraryAnswer()
        answer.answer("Saved.")
        let saved = answer
        answer.typed(words.composer.apply(.propose("Tea")), atLimit: "Full.")
        #expect(answer == saved)
        answer.typed(words.composer.apply(.propose("Tea please")), atLimit: "Full.")
        #expect(answer == LibraryAnswer(count: 1))
    }

    /// The Delete question's line gives the reason Delete for Good is
    /// dimmed until a delete has answered. Fails if the reason covers the
    /// answer, or if a second failed delete, in the words of the first,
    /// equals it.
    @Test func aStandingReasonShowsUntilAChoiceHasAnswered() {
        var answer = LibraryAnswer()
        #expect(answer.orStanding(nil).words == nil)
        #expect(answer.orStanding("Home needs three.").words == "Home needs three.")
        answer.answer("It couldn't be saved.")
        let first = answer.orStanding("Home needs three.")
        #expect(first.words == "It couldn't be saved.")
        answer.answer("It couldn't be saved.")
        #expect(answer.orStanding("Home needs three.") != first)
    }
}
