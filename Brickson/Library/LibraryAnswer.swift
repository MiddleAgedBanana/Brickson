import Foundation

/// What a Library screen's last choice came to, and how many of its choices
/// have answered, so its result line says each answer once as it comes, even
/// one that reads as the one before (`LibraryResultLine`). Two moves in a
/// row both read "Moved.", two pictures chosen both read "Saved.", and a
/// save refused again gives the same reason: compared by its words alone,
/// the second would change nothing SwiftUI can see, and VoiceOver would
/// hear nothing of it. Pure, so the unit tests and any platform can check
/// it.
nonisolated struct LibraryAnswer: Equatable, Sendable {
    /// The words the line shows; nil until a choice has answered.
    private(set) var words: String?
    /// How many choices have answered. It never goes down while the screen
    /// is open, not even as the line empties: the same answer can follow
    /// before SwiftUI draws the empty line, and must still be a new one.
    private(set) var count: Int

    init(words: String? = nil, count: Int = 0) {
        self.words = words
        self.count = count
    }

    /// A choice has answered with `words`.
    mutating func answer(_ words: String) {
        self.words = words
        count += 1
    }

    /// Shows words that answer no choice, such as "Saving…" while one is
    /// under way, or empties the line. The line says them as they change.
    mutating func show(_ words: String?) {
        self.words = words
    }

    /// An editor's field took, or refused, what was typed (`outcome`). New
    /// words empty the line, which spoke of the ones before; an edit refused
    /// says why each time, since each is a keystroke that did nothing.
    ///
    /// - Parameters:
    ///   - atLimit: the reason where the words are as long as they can be.
    ///   - refusingCharacter: the reason where a character has too many
    ///     parts; nil for a category's name, whose characters are not
    ///     limited (`MessageComposer.Outcome.refusedCharacter`).
    mutating func typed(_ outcome: MessageComposer.Outcome, atLimit: String, refusingCharacter: String? = nil) {
        if outcome.draftChanged {
            show(nil)
        }
        if outcome.reachedLimit {
            answer(atLimit)
        }
        if outcome.refusedCharacter, let refusingCharacter {
            answer(refusingCharacter)
        }
    }

    /// This answer, or, until a choice has one to show, the reason that
    /// stands beside a dimmed choice.
    func orStanding(_ reason: String?) -> LibraryAnswer {
        LibraryAnswer(words: words ?? reason, count: count)
    }
}
