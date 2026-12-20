import Testing
@testable import Brickson

/// What the restore questions' choices show (`RestoreChoiceRow`): their own
/// words while they can run, then, dimmed in place, what came of them on
/// this visit, so the words carry the state (docs/DECISIONS.md,
/// "Exporting and restoring a backup").
struct RestoreChoiceRowTests {
    /// Fails if a label is reworded or its picture changed: these are the
    /// words agreed for each state.
    @Test func everyChoiceSaysTheAgreedWords() {
        let expected: [(RestoreChoiceRow, RestoreChoiceRow.Outcome, String, String)] = [
            (.add, .ready, "Add to My Phrases", "plus.square.on.square"),
            (.add, .saved, "Added to My Phrases", "checkmark"),
            (.add, .alreadyThere, "Already in Your Phrases", "checkmark"),
            (.add, .refused, "Add to My Phrases", "plus.square.on.square"),
            (.replace, .ready, "Replace My Phrases", "arrow.triangle.2.circlepath"),
            (.replace, .saved, "Phrases Replaced", "checkmark"),
            (.replace, .alreadyThere, "Phrases Already Match", "checkmark"),
            (.replace, .refused, "Replace My Phrases", "arrow.triangle.2.circlepath"),
            (.addPart, .ready, "Add This Part", "plus.square.on.square"),
            (.addPart, .saved, "Part Added", "checkmark"),
            (.addPart, .alreadyThere, "Already in Your Phrases", "checkmark"),
            (.addPart, .refused, "Part Not Added", "xmark"),
        ]
        #expect(expected.count == RestoreChoiceRow.allCases.count * RestoreChoiceRow.Outcome.allCases.count)
        for (row, outcome, title, symbol) in expected {
            #expect(row.label(outcome) == RestoreChoiceRow.Label(title: title, systemImage: symbol), "\(row), \(outcome)")
        }
    }

    /// Only a refusal that means there was nothing to do reads as already
    /// there; every other reads as refused. Fails if, say, a phrase too
    /// long were said to be already in the person's phrases.
    @Test func onlyNothingToDoReadsAsAlreadyThere() {
        for refusal in RestoreChoices.Refusal.examples(naming: "Al") {
            let nothingToDo = refusal == .nothingToAdd || refusal == .alreadyTheSame
            #expect(RestoreChoiceRow.outcome(after: refusal) == (nothingToDo ? .alreadyThere : .refused), "\(refusal)")
        }
    }

    /// Every state a choice can reach has words of its own, except Add's
    /// and Replace's other refusals, which keep the choice's own words
    /// with the reason said beside it. Fails if two states shared words, so
    /// the words would no longer say which one the choice is in.
    @Test func theWordsSayWhichStateAChoiceIsIn() {
        for row in RestoreChoiceRow.allCases {
            let titles = RestoreChoiceRow.Outcome.allCases.map { row.label($0).title }
            switch row {
            case .add, .replace:
                #expect(row.label(.refused) == row.label(.ready))
                #expect(Set(titles).count == 3, "\(row)")
            case .addPart:
                #expect(Set(titles).count == 4)
            }
        }
    }

    /// A row keeps room for every label it can show, each once. Fails if a
    /// label were left out, so showing it could make the row taller and
    /// move the controls below it under a held look.
    @Test func aRowKeepsRoomForEveryLabelItCanShow() {
        for row in RestoreChoiceRow.allCases {
            let shown = RestoreChoiceRow.Outcome.allCases.map(row.label)
            #expect(Set(row.labels) == Set(shown), "\(row)")
            #expect(row.labels.count == Set(row.labels).count, "\(row)")
        }
    }

    // MARK: The Restore question

    /// Fails if a choice can run while one is being planned or saved, or
    /// after one has saved.
    @Test func bothChoicesDimWhileOneRunsAndAfterOneSaves() {
        var outcomes = RestoreQuestionOutcomes()
        for choice in [RestoreChoices.Choice.add, .replace] {
            #expect(outcomes.isEnabled(choice, refusedAtOpen: nil, planning: false))
            #expect(!outcomes.isEnabled(choice, refusedAtOpen: nil, planning: true))
        }
        outcomes.record(.replace, saved: true)
        #expect(outcomes.isDone)
        #expect(outcomes.outcome(of: .replace, refusedAtOpen: nil) == .saved)
        #expect(outcomes.outcome(of: .add, refusedAtOpen: nil) == .ready)
        for choice in [RestoreChoices.Choice.add, .replace] {
            #expect(!outcomes.isEnabled(choice, refusedAtOpen: nil, planning: false))
        }
    }

    /// A save the store refused wrote nothing, so both choices stand as
    /// they did when the question opened. Fails if a failed save were
    /// recorded as done, dimming a choice that would still work.
    @Test func aFailedSaveLeavesBothChoicesAsTheyOpened() {
        var outcomes = RestoreQuestionOutcomes()
        outcomes.record(.add, saved: false)
        #expect(!outcomes.isDone)
        #expect(outcomes.outcome(of: .add, refusedAtOpen: nil) == .ready)
        #expect(outcomes.isEnabled(.add, refusedAtOpen: nil, planning: false))
        #expect(outcomes.isEnabled(.replace, refusedAtOpen: nil, planning: false))
        // A choice refused when the question opened stays as it opened.
        #expect(!outcomes.isEnabled(.replace, refusedAtOpen: .wouldRemoveOwnWords, planning: false))
        #expect(outcomes.outcome(of: .replace, refusedAtOpen: .alreadyTheSame) == .alreadyThere)
    }

    /// A refusal when a choice is pressed shows what the same refusal shows
    /// when the question opens, and dims the choice. Fails if a pressed
    /// choice stayed on, offering the same refusal again, or read
    /// differently from the same refusal at open.
    @Test func aRefusalAtPressShowsWhatItWouldAtOpen() {
        for choice in [RestoreChoices.Choice.add, .replace] {
            for refusal in RestoreChoices.Refusal.examples(naming: "Al") {
                var pressed = RestoreQuestionOutcomes()
                pressed.refuse(choice, because: refusal)
                let opened = RestoreQuestionOutcomes()
                #expect(
                    pressed.outcome(of: choice, refusedAtOpen: nil) == opened.outcome(of: choice, refusedAtOpen: refusal),
                    "\(choice), \(refusal)"
                )
                #expect(!pressed.isEnabled(choice, refusedAtOpen: nil, planning: false), "\(choice), \(refusal)")
                #expect(!pressed.isDone)
            }
        }
        let other = RestoreQuestionOutcomes()
        #expect(other.outcome(of: .replace, refusedAtOpen: .alreadyTheSame) == .alreadyThere)
        #expect(other.outcome(of: .replace, refusedAtOpen: .wouldRemoveOwnWords) == .refused)
    }

    // MARK: Recovery

    /// Each part shows what came of its own Add This Part on this visit, as
    /// the family pages away and back. Fails if a part's outcome showed on
    /// another part, or if a part that saved, or was refused, could be
    /// added again.
    @Test func eachPartShowsItsOwnOutcome() {
        var parts = RecoveryPartOutcomes()
        #expect(!parts.hasSaved)
        parts.record(1, saved: true)
        parts.refuse(2, because: .phraseTooLong)
        parts.refuse(3, because: .nothingToAdd)
        #expect(parts.hasSaved)
        #expect(parts.outcome(of: 0) == .ready)
        #expect(parts.outcome(of: 1) == .saved)
        #expect(parts.outcome(of: 2) == .refused)
        #expect(parts.outcome(of: 3) == .alreadyThere)
        #expect(parts.isEnabled(0, planning: false))
        #expect(!parts.isEnabled(0, planning: true))
        for part in 1...3 {
            #expect(!parts.isEnabled(part, planning: false), "part \(part)")
        }
    }

    /// A failed save wrote nothing: Add This Part stays on, so trying again
    /// is one activation away. Fails if it were recorded as an outcome.
    @Test func aFailedSaveLeavesThePartToTryAgain() {
        var parts = RecoveryPartOutcomes()
        parts.record(0, saved: false)
        #expect(parts.outcome(of: 0) == .ready)
        #expect(parts.isEnabled(0, planning: false))
        #expect(!parts.hasSaved)
    }

    /// A part refused on this visit keeps its reason, which the question's
    /// result line says again when the family pages back to it; a part not
    /// tried, or one that saved, has none. Fails if paging back showed
    /// "Part Not Added" with no reason, or a reason beside a part that was
    /// never refused.
    @Test func aRefusedPartSaysWhyWhenTheFamilyComesBack() {
        var parts = RecoveryPartOutcomes()
        parts.refuse(2, because: .phraseTooLong)
        parts.refuse(3, because: .nothingToAdd)
        parts.record(1, saved: true)
        #expect(parts.refusal(of: 0) == nil)
        #expect(parts.refusal(of: 1) == nil)
        #expect(parts.refusal(of: 2) == .phraseTooLong)
        #expect(parts.refusal(of: 3) == .nothingToAdd)
        // A save the store refused wrote nothing, so every reason stands.
        parts.record(0, saved: false)
        #expect(parts.refusal(of: 2) == .phraseTooLong)
        #expect(parts.refusal(of: 3) == .nothingToAdd)
    }

    /// A part that saves changes the library, so a part refused by the one
    /// rule an add can lift is offered again, to be planned against the
    /// library as it now is: a part that alone would bring back the
    /// category Home's rest board shows with fewer than four phrases can
    /// be added once another part has brought back the rest of it
    /// (`RestoreChoicesTests`). Every other refusal stands: an add only
    /// brings words in, so a part that would grow a category past its
    /// limit grows it past again (`RestoreChoicesTests`), and what the file
    /// holds, or a part with nothing to add, is as it was. Fails if the
    /// rest board's part stayed dimmed after a save, or if any other part
    /// were offered again only to be refused the same way.
    @Test func aSaveOffersAgainOnlyAPartAnotherAddCanLift() {
        for refusal in RestoreChoices.Refusal.examples(naming: "Family") {
            var parts = RecoveryPartOutcomes()
            parts.refuse(2, because: refusal)
            #expect(!parts.isEnabled(2, planning: false), "\(refusal)")
            parts.record(1, saved: true)
            let offeredAgain: Bool = switch refusal {
            case .rejected(.restBoardComesBackShort), .wouldRemoveOwnWords, .alreadyTheSame: true
            case .rejected, .nameTooWide, .categoryNameTooLong, .symbolNameTooLong, .nothingToAdd,
                 .damagedBackup, .phraseTooLong: false
            }
            #expect(parts.isEnabled(2, planning: false) == offeredAgain, "\(refusal)")
            #expect(parts.outcome(of: 2) == (offeredAgain ? .ready : RestoreChoiceRow.outcome(after: refusal)), "\(refusal)")
            #expect(parts.refusal(of: 2) == (offeredAgain ? nil : refusal), "\(refusal)")
            #expect(parts.outcome(of: 1) == .saved)
        }
    }
}
