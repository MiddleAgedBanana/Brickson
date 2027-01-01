import Foundation
import Observation
import SwiftData
import Synchronization
import Testing
@testable import Brickson

/// What the Library's screens share (`LibraryModel`): what it keeps when the
/// store cannot be read, and how answers from the queue that reads and
/// saves away from the main thread (`LibraryStoreQueue`) reach it. Each
/// test names the change that would make it fail.
struct LibraryModelTests {
    /// Export shares the model's library, and Restore plans against it, so
    /// a library read before the store stopped opening must not outlive
    /// the read that failed (docs/DECISIONS.md, "Exporting and restoring a
    /// backup"). Fails if a failed read keeps the earlier library, if it
    /// says nothing, or if the next good read does not bring it back.
    @Test func aFailedReadKeepsNoLibraryAndSaysWhy() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        let model = LibraryModel()
        await model.refresh(container)
        #expect(model.snapshot != nil)
        #expect(model.readFailure == nil)

        await model.refresh(container, read: { (_: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in
            throw .libraryUnreadable
        })
        #expect(model.snapshot == nil)
        #expect(model.readFailure == LibraryEditError.libraryUnreadable.message)

        await model.refresh(container)
        #expect(model.snapshot != nil)
        #expect(model.readFailure == nil)
    }

    /// A line says what the last change did: "Added “Water”.", with a note
    /// that a phrase has the same name, stayed after the family renamed the
    /// category and the note had stopped being true, and a restore's note
    /// the same way. Fails if a change that saves leaves either line, or if
    /// one that is refused clears them.
    @Test func aChangeThatSavesClearsTheLinesOfEarlierChanges() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let model = LibraryModel()
        await model.refresh(container)
        model.categoryResults[LibraryFixtures.needsID] = "A line."
        model.backupResult = "A restore's line."

        await model.perform(.renameCategory(LibraryFixtures.needsID, name: "Basics"), in: container, restBoard: nil)
        #expect(model.categoryResults[LibraryFixtures.needsID] == "A line.")
        #expect(model.backupResult == "A restore's line.")

        await model.perform(.renameCategory(LibraryFixtures.needsID, name: "Wants"), in: container, restBoard: nil)
        #expect(model.categoryResults[LibraryFixtures.needsID] == nil)
        #expect(model.backupResult == nil)
    }

    /// Every change reads the store before it plans, and that read follows
    /// the same rule. Fails if a change whose read fails keeps the library
    /// read before it, or says nothing, or if the next change that reads
    /// the store keeps the earlier failure beside its library.
    @Test func aChangeWhoseReadFailsKeepsNoLibrary() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let model = LibraryModel()
        await model.refresh(container)
        #expect(model.snapshot != nil)
        let change = LibraryEdit.addPhrase(text: "Please.", category: LibraryFixtures.basicsID)

        let refused = await model.perform(change, in: container, restBoard: nil, read: { (_: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in
            throw .libraryUnreadable
        }).outcome
        #expect(refused == .refused(LibraryEditError.libraryUnreadable.message))
        #expect(model.snapshot == nil)
        #expect(model.readFailure == LibraryEditError.libraryUnreadable.message)

        let saved = await model.perform(change, in: container, restBoard: nil).outcome
        #expect(saved != refused)
        #expect(model.snapshot?.categories.first { $0.id == LibraryFixtures.basicsID }?.phrases.map(\.text).contains("Please.") == true)
        #expect(model.readFailure == nil)
    }

    /// A plan the store no longer matches is refused when its turn comes in
    /// the queue. Fails if a refused save shows the planned library rather
    /// than the one stored, says nothing, or clears the lines of earlier
    /// changes.
    @Test func aRefusedSaveShowsTheLibraryAsStoredAndKeepsTheLines() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let model = LibraryModel()
        await model.refresh(container)
        let planned = try LibraryEdit.addPhrase(text: "Please.", category: LibraryFixtures.basicsID)
            .plan(in: try #require(model.snapshot))
        // The store changes after the plan was made.
        await model.perform(.renameCategory(LibraryFixtures.needsID, name: "Wants"), in: container, restBoard: nil)
        let stored = try #require(model.snapshot)
        model.categoryResults[LibraryFixtures.needsID] = "A line."
        model.backupResult = "A restore's line."

        let outcome = await model.apply(planned, in: container).outcome
        #expect(outcome == .refused(LibraryEditError.libraryChanged.message))
        #expect(model.snapshot == stored)
        #expect(model.snapshot != planned.after)
        #expect(model.categoryResults[LibraryFixtures.needsID] == "A line.")
        #expect(model.backupResult == "A restore's line.")
    }

    /// A change takes its turn as it joins the queue, so changes' turns
    /// follow their steps' order; the model keeps the latest library by
    /// step and the newest lines by turn. An answer from an earlier step,
    /// handed over after a later one's, brings back neither its library
    /// nor blank lines over the later change's or over a line said since,
    /// and the earlier change's line is not said after the later change
    /// answered. Fails if `LibraryModel` keeps every answer as it comes,
    /// clears a line newer than the change that answered, or says an
    /// earlier change's line after a later change answered.
    @Test func anEarlierStepNeverReplacesALaterOne() throws {
        let model = LibraryModel()
        let plan = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: "Wants")
            .plan(in: LibraryFixtures.library)
        let needs = LibraryModel.LinePlace.category(LibraryFixtures.needsID)
        let earlierTurn = model.nextTurn()
        let laterTurn = model.nextTurn()
        let later = LibraryStoreQueue.Answer(stored: .init(plan.after, step: 2), outcome: .saved(plan))
        #expect(model.finish(later, turn: laterTurn) == .saved(plan))
        #expect(model.say("The later change's line.", at: needs, in: laterTurn))
        model.backupResult = "A line said since."

        let earlier = LibraryStoreQueue.Answer(stored: .init(LibraryFixtures.library, step: 1), outcome: .saved(plan))
        #expect(model.finish(earlier, turn: earlierTurn) == .saved(plan))
        #expect(model.snapshot == plan.after)
        #expect(model.categoryResults[LibraryFixtures.needsID] == "The later change's line.")
        #expect(model.backupResult == "A line said since.")

        // Answers in the other order than asked: the earlier change's line
        // stays unsaid once the later change has answered.
        let asked = model.nextTurn()
        let askedLater = model.nextTurn()
        let laterStill = LibraryStoreQueue.Answer(stored: .init(plan.after, step: 4), outcome: .saved(plan))
        let earlierStill = LibraryStoreQueue.Answer(stored: .init(LibraryFixtures.library, step: 3), outcome: .saved(plan))
        #expect(model.finish(laterStill, turn: askedLater) == .saved(plan))
        #expect(model.finish(earlierStill, turn: asked) == .saved(plan))
        #expect(!model.say("Added “Wants”.", at: .category(LibraryFixtures.needsID), in: asked))
        #expect(model.categoryResults[LibraryFixtures.needsID] == nil)
        #expect(model.snapshot == plan.after)
    }

    /// A change that saved clears the lines older than it whichever answer
    /// the model kept first: a read asked after it (as a restore opens) or
    /// a change refused after it may answer first, and the change still
    /// clears what its save made untrue, so a new category's line that
    /// waited for its words is not said under the category's new name.
    /// Fails if `finish` clears the lines only for an answer whose library
    /// it keeps.
    @Test(arguments: [true, false])
    func aSavedChangeClearsTheOlderLinesWhicheverAnswerCameFirst(laterRead: Bool) async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let model = LibraryModel()
        let rename = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: "Wants")
            .plan(in: LibraryFixtures.library)
        // A category was added, and its line waits for its words; a line
        // is said; then the category is renamed.
        let added = model.nextTurn()
        model.backupResult = "A line said before the rename."
        let renamed = model.nextTurn()

        // A step asked after the rename answers first.
        if laterRead {
            await model.refresh(container)
        } else {
            let refused = LibraryStoreQueue.Answer(stored: .init(rename.after, step: .max), outcome: .refused("Not saved."))
            _ = model.finish(refused, turn: model.nextTurn())
        }
        let kept = model.snapshot
        let saved = LibraryStoreQueue.Answer(stored: .init(rename.after, step: 0), outcome: .saved(rename))
        #expect(model.finish(saved, turn: renamed) == .saved(rename))
        #expect(model.snapshot == kept)
        #expect(model.backupResult == nil)
        #expect(!model.say("Added “Needs”.", at: .category(LibraryFixtures.needsID), in: added))
        #expect(model.categoryResults[LibraryFixtures.needsID] == nil)
    }

    /// A change that saved nothing, such as a category left where it is
    /// (its own Leave Here place), made no line untrue: the lines stay, and
    /// a line still waiting for its words, such as a new category's, is
    /// said after it. Fails if `finish` clears the lines, or rules out
    /// every line older than it, for a plan with no changes.
    @Test func aChangeThatChangesNothingKeepsTheLines() throws {
        let model = LibraryModel()
        let stays = try LibraryEdit.moveCategory(LibraryFixtures.needsID, before: nil)
            .plan(in: LibraryFixtures.library)
        #expect(stays.changes.isEmpty)
        let added = model.nextTurn()
        model.backupResult = "A restore's line."
        model.categoryResults[LibraryFixtures.basicsID] = "Added “Tea”."
        let left = model.nextTurn()

        let answer = LibraryStoreQueue.Answer(stored: .init(stays.after, step: 1), outcome: .saved(stays))
        #expect(model.finish(answer, turn: left) == .saved(stays))
        #expect(model.backupResult == "A restore's line.")
        #expect(model.categoryResults[LibraryFixtures.basicsID] == "Added “Tea”.")
        #expect(model.say("Added “Needs”.", at: .category(LibraryFixtures.needsID), in: added))
        #expect(model.categoryResults[LibraryFixtures.needsID] == "Added “Needs”.")
    }

    /// A change's line is as new as the change: it is said in the turn the
    /// change was asked in (`LibraryModel.say`), however long its words
    /// take after its save answers (whether they share a name,
    /// `OffTheMainThread`). Fails if a change's line replaces a line said
    /// since the change was asked, or brings back a line that a later
    /// change or Settings' reset cleared; if a later change keeps an
    /// earlier change's line said while it saved; or if a change's line
    /// goes unsaid where only older lines, a refused change, an earlier
    /// step's answer or lines in other places came before it.
    @Test func aChangesLineNeverReplacesANewerOne() throws {
        let model = LibraryModel()
        let plan = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: "Wants")
            .plan(in: LibraryFixtures.library)
        let needs = LibraryModel.LinePlace.category(LibraryFixtures.needsID)
        func saved(step: Int) -> LibraryStoreQueue.Answer {
            .init(stored: .init(plan.after, step: step), outcome: .saved(plan))
        }

        // Its own save clears the older lines, and its line is said.
        model.categoryResults[LibraryFixtures.needsID] = "An earlier change's line."
        model.backupResult = "An earlier restore's line."
        let added = model.nextTurn()
        _ = model.finish(saved(step: 2), turn: added)
        #expect(model.categoryResults[LibraryFixtures.needsID] == nil)
        #expect(model.backupResult == nil)
        #expect(model.say("Added “Wants”.", at: needs, in: added))
        #expect(model.categoryResults[LibraryFixtures.needsID] == "Added “Wants”.")

        // A refused change, an earlier step's answer and lines said in
        // other places leave its place to it.
        let stale = model.nextTurn()
        let restored = model.nextTurn()
        _ = model.finish(saved(step: 4), turn: restored)
        _ = model.finish(.init(stored: .init(plan.after, step: 5), outcome: .refused("Not saved.")), turn: model.nextTurn())
        _ = model.finish(.init(stored: .init(LibraryFixtures.library, step: 3), outcome: .saved(plan)), turn: stale)
        model.libraryResult = "Deleted “Fun”."
        model.categoryResults[LibraryFixtures.basicsID] = "Deleted “Tea”."
        #expect(model.say("Added 3 phrases.", at: .backup, in: restored))
        #expect(model.backupResult == "Added 3 phrases.")

        // A later change clears the older lines as it answers, and no line
        // of a change asked before it is said after that, in any place.
        let earlier = model.nextTurn()
        let later = model.nextTurn()
        _ = model.finish(saved(step: 6), turn: earlier)
        _ = model.finish(saved(step: 7), turn: later)
        #expect(model.categoryResults.isEmpty)
        #expect(model.backupResult == nil)
        #expect(!model.say("Added “Family”.", at: needs, in: earlier))
        #expect(!model.say("Added 3 phrases.", at: .backup, in: earlier))
        #expect(!model.say("Deleted “Work”.", at: .library, in: earlier))
        #expect(model.categoryResults.isEmpty)
        #expect(model.backupResult == nil)
        #expect(model.libraryResult == "Deleted “Fun”.")

        // An earlier change's line said while a later one saves is older
        // than the later one, which clears it as it answers.
        let first = model.nextTurn()
        let second = model.nextTurn()
        _ = model.finish(saved(step: 8), turn: first)
        #expect(model.say("Added 2 phrases.", at: .backup, in: first))
        _ = model.finish(saved(step: 9), turn: second)
        #expect(model.backupResult == nil)

        // Settings' reset clears every line, and no change asked before it
        // says one after it.
        let beforeReset = model.nextTurn()
        _ = model.finish(saved(step: 10), turn: beforeReset)
        model.reset()
        #expect(!model.say("Added 3 phrases.", at: .backup, in: beforeReset))
        #expect(!model.say("Added “Family”.", at: needs, in: beforeReset))
        #expect(model.backupResult == nil)
        #expect(model.categoryResults.isEmpty)
    }

    /// A line said while a change saves is newer than the change, whether
    /// the change saves or is refused: a backup chosen while a restore
    /// saves keeps its own line above Restore, and the restore's line,
    /// saved or refused, is not said over it. Fails if a change's answer
    /// clears a line said since the change was asked, if its own line
    /// replaces that line, or if a change that saved keeps an older line
    /// in another place.
    @Test(arguments: [true, false])
    func aLineSaidWhileAChangeSavesOutlivesIt(saves: Bool) throws {
        let model = LibraryModel()
        let plan = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: "Wants")
            .plan(in: LibraryFixtures.library)
        let chosen = "The file couldn't be opened. Nothing was changed."
        model.categoryResults[LibraryFixtures.needsID] = "An earlier change's line."
        let restore = model.nextTurn()
        model.backupResult = chosen

        let outcome: LibraryModel.Outcome = saves ? .saved(plan) : .refused(LibraryEditError.libraryChanged.message)
        #expect(model.finish(.init(stored: .init(plan.after, step: 2), outcome: outcome), turn: restore) == outcome)
        #expect(model.backupResult == chosen)
        #expect(!model.say(saves ? "Added 3 phrases." : LibraryEditError.libraryChanged.message, at: .backup, in: restore))
        #expect(model.backupResult == chosen)
        #expect((model.categoryResults[LibraryFixtures.needsID] == nil) == saves)
    }

    /// A line a screen says again in the same words is said anew: the same
    /// backup failing twice, the second time while a Move waits in the
    /// store's queue, keeps its line above Restore after the Move saves.
    /// Fails if a line a screen sets takes a turn only when its words
    /// change.
    @Test func aLineSaidAgainWhileAChangeWaitsOutlivesIt() throws {
        let model = LibraryModel()
        let move = try LibraryEdit.moveCategory(LibraryFixtures.needsID, before: LibraryFixtures.basicsID)
            .plan(in: LibraryFixtures.library)
        #expect(!move.changes.isEmpty)
        let chosen = "The file couldn't be opened. Nothing was changed."
        model.backupResult = chosen
        let moved = model.nextTurn()
        model.backupResult = chosen

        let answer = LibraryStoreQueue.Answer(stored: .init(move.after, step: 1), outcome: .saved(move))
        #expect(model.finish(answer, turn: moved) == .saved(move))
        #expect(model.backupResult == chosen)
    }

    /// A change's line said in the same words as the line already there
    /// is as new as that change, in every place: a change asked before it,
    /// whose answer and line come after it, neither clears it nor says
    /// its own line over it, as `finish` and `say` promise whichever
    /// answers first. Fails if `say` leaves the line with the older turn
    /// of the same words said before.
    @Test func aChangesLineSaidAgainTakesItsTurn() throws {
        let plan = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: "Wants")
            .plan(in: LibraryFixtures.library)
        let words = LibraryEditError.libraryChanged.message
        func refused(step: Int) -> LibraryStoreQueue.Answer {
            .init(stored: .init(plan.after, step: step), outcome: .refused(words))
        }
        for place in [LibraryModel.LinePlace.library, .backup, .category(LibraryFixtures.needsID)] {
            let model = LibraryModel()
            func line() -> String? {
                switch place {
                case .library: model.libraryResult
                case .backup: model.backupResult
                case .category(let id): model.categoryResults[id]
                }
            }

            let first = model.nextTurn()
            _ = model.finish(refused(step: 1), turn: first)
            #expect(model.say(words, at: place, in: first))
            let earlier = model.nextTurn()
            let later = model.nextTurn()
            _ = model.finish(refused(step: 3), turn: later)
            #expect(model.say(words, at: place, in: later))
            let saved = LibraryStoreQueue.Answer(stored: .init(plan.after, step: 2), outcome: .saved(plan))
            #expect(model.finish(saved, turn: earlier) == .saved(plan))
            #expect(line() == words, "at \(place)")
            #expect(!model.say("Deleted “Fun”.", at: place, in: earlier), "at \(place)")
            #expect(line() == words, "at \(place)")
        }
    }

    /// A line said again in the words it had is a new answer to its screen
    /// (`LibraryAnswer`), so VoiceOver hears it: two phrases deleted one
    /// after the other both read "Deleted the phrase.", and a backup's file
    /// that cannot be opened fails in the same words each time. A change
    /// clears its place's line as it saves and says the new one before the
    /// screen draws again, so the empty line between them is never seen.
    /// Fails if a place's answer is its words alone, as it was, or if a
    /// line said at one place makes another's say its own again.
    @Test func aLineSaidAgainIsANewAnswer() throws {
        let plan = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: "Wants")
            .plan(in: LibraryFixtures.library)
        let places = [LibraryModel.LinePlace.library, .backup, .category(LibraryFixtures.needsID)]
        for place in places {
            let model = LibraryModel()
            #expect(model.answer(at: place) == LibraryAnswer())
            for other in places where other != place {
                model.say("Another place's line.", at: other)
            }
            let others = places.filter { $0 != place }.map { model.answer(at: $0) }

            let first = model.nextTurn()
            _ = model.finish(.init(stored: .init(plan.after, step: 1), outcome: .refused("Refused.")), turn: first)
            #expect(model.say("Deleted the phrase.", at: place, in: first))
            let heard = model.answer(at: place)
            #expect(heard.words == "Deleted the phrase.", "at \(place)")

            let second = model.nextTurn()
            _ = model.finish(.init(stored: .init(plan.after, step: 2), outcome: .refused("Refused.")), turn: second)
            #expect(model.answer(at: place) == heard, "at \(place)")
            #expect(model.say("Deleted the phrase.", at: place, in: second))
            #expect(model.answer(at: place).words == "Deleted the phrase.", "at \(place)")
            #expect(model.answer(at: place) != heard, "at \(place)")
            #expect(places.filter { $0 != place }.map { model.answer(at: $0) } == others, "at \(place)")

            // The same after a change that saved, which clears the line.
            let last = model.answer(at: place)
            let saved = model.nextTurn()
            _ = model.finish(.init(stored: .init(plan.after, step: 3), outcome: .saved(plan)), turn: saved)
            #expect(model.say("Deleted the phrase.", at: place, in: saved))
            #expect(model.answer(at: place).words == "Deleted the phrase.", "at \(place)")
            #expect(model.answer(at: place) != last, "at \(place)")
        }
    }

    /// The Library's own line, such as a file that cannot be opened, is
    /// said again in the same words, and is the newest line there: a change
    /// asked before it neither clears it nor speaks over it. Fails if the
    /// second is not a new answer, or if the line takes no turn of its own.
    @Test func aScreensOwnLineSaidAgainIsHeardAndIsTheNewest() throws {
        let model = LibraryModel()
        let plan = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: "Wants")
            .plan(in: LibraryFixtures.library)
        let asked = model.nextTurn()
        model.say(LibraryBackupLines.couldNotOpen, at: .backup)
        let first = model.answer(at: .backup)
        model.say(LibraryBackupLines.couldNotOpen, at: .backup)
        let second = model.answer(at: .backup)
        #expect(second.words == LibraryBackupLines.couldNotOpen)
        #expect(second != first)

        _ = model.finish(.init(stored: .init(plan.after, step: 1), outcome: .saved(plan)), turn: asked)
        #expect(!model.say("Added 3 phrases.", at: .backup, in: asked))
        #expect(model.answer(at: .backup) == second)
    }

    /// "Added “Outings”. Add its phrases here." is said before the new
    /// category's screen is there, and a screen that first shows with its
    /// line in place shows no change to say. So the screen asks as it
    /// opens, and says the line once, only while it still stands. Fails if
    /// the line is not kept for the screen, if coming back to the screen
    /// says it again, if one place's line counts as another's, or if a line a
    /// change or Settings' reset cleared, or would not let in, is said.
    @Test func aLineSaidBeforeItsScreenOpensIsHeardOnceAsItOpens() throws {
        let plan = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: "Wants")
            .plan(in: LibraryFixtures.library)
        let place = LibraryModel.LinePlace.category(LibraryFixtures.needsID)
        let model = LibraryModel()

        #expect(model.lineToSay(at: place) == nil)
        model.say("Added.", at: place, in: model.nextTurn())
        #expect(model.lineToSay(at: .library) == nil)
        #expect(model.lineToSay(at: place) == "Added.")
        #expect(model.lineToSay(at: place) == nil)
        #expect(model.answer(at: place).words == "Added.")

        // The same words for another answer are said again, and so are
        // the same words at another place.
        model.say("Added.", at: .library, in: model.nextTurn())
        #expect(model.lineToSay(at: .library) == "Added.")
        model.say("Added.", at: place, in: model.nextTurn())
        #expect(model.lineToSay(at: place) == "Added.")

        // A change that saves before the screen opens clears the line.
        model.say("Added.", at: place, in: model.nextTurn())
        let early = model.nextTurn()
        let saved = model.nextTurn()
        _ = model.finish(.init(stored: .init(plan.after, step: 1), outcome: .saved(plan)), turn: saved)
        #expect(model.lineToSay(at: place) == nil)

        // The line of a change asked before that one comes too late, and
        // a newer line already heard is not said in its place.
        model.say("Deleted the phrase.", at: place, in: model.nextTurn())
        #expect(model.lineToSay(at: place) == "Deleted the phrase.")
        model.say("Added.", at: place, in: early)
        #expect(model.lineToSay(at: place) == nil)

        model.say("Added.", at: place, in: model.nextTurn())
        model.reset()
        #expect(model.lineToSay(at: place) == nil)
    }

    /// A delete or a restore leaves what it did on the screen under its
    /// question, which says it itself while it shows. A large restore can
    /// answer after the family went Back: then nobody has said it, so the
    /// screen underneath does, as the line changes or as it next opens.
    /// Fails if that line stays silent, if one the question said is said
    /// again behind it or on the way back, or if a question opened since
    /// counts as the one that asked.
    @Test func aQuestionsAnswerIsHeardOnceWhereverTheFamilyIs() {
        for place in [LibraryModel.LinePlace.library, .backup, .category(LibraryFixtures.needsID)] {
            let model = LibraryModel()
            let asked = UUID()
            model.screenAppeared(asked)
            model.say("Done.", at: place, in: model.nextTurn(), saidOn: asked)
            #expect(model.answer(at: place).words == "Done.", "at \(place)")
            #expect(model.lineToSay(at: place) == nil, "at \(place)")

            let late = model.nextTurn()
            model.screenDisappeared(asked)
            model.screenAppeared(UUID())
            model.say("Done.", at: place, in: late, saidOn: asked)
            #expect(model.lineToSay(at: place) == "Done.", "at \(place)")
            #expect(model.lineToSay(at: place) == nil, "at \(place)")
        }
    }

    /// A refusal the Restore question says in full leaves a shorter line
    /// on the Library underneath, in no change's turn: the newest line
    /// there, and not said over the question's. Fails if it is said, or
    /// does not show.
    @Test func aRefusalTheQuestionSaysIsNotSaidBehindIt() {
        let model = LibraryModel()
        let question = UUID()
        model.screenAppeared(question)
        for _ in 1...2 {
            model.say(LibraryBackupLines.partNotAdded, at: .backup, saidOn: question)
            #expect(model.answer(at: .backup).words == LibraryBackupLines.partNotAdded)
            #expect(model.lineToSay(at: .backup) == nil)
        }
    }

    /// A change refused while the screen that asked is in front is said
    /// there, in its own full words, and nowhere else. Fails if the screen
    /// is left silent, or if a line, Settings' foot or Home says it too.
    @Test func aRefusalIsSaidByTheScreenThatAskedWhileItIsInFront() {
        let kept = LibraryModel.Kept()
        let model = LibraryModel(kept: kept)
        let editor = UUID()
        let route = SettingsRoute.newPhrase(category: LibraryFixtures.needsID)
        let reason = LibraryEditRejection.phraseNamedLikeASafetyControl.message
        model.screenAppeared(editor)
        var said: [String] = []
        model.tellRefusal(reason, askedOn: editor, at: route, front: route) { said.append($0) }
        #expect(said == [reason])
        #expect(model.libraryResult == nil)
        #expect(model.categoryResults.isEmpty)
        #expect(kept.lateRefusals == .init())
    }

    /// A save can be refused after the family went Back, and nobody would
    /// know that their change was not made. So the Library or the category
    /// they went to says it on its own line, at once, even while the
    /// screen that asked is still sliding away. That line can be scrolled
    /// out of sight, so the foot of Settings shows it too, and VoiceOver
    /// hears it from the line alone. Fails if nobody is told, if the screen
    /// that has gone is, if nothing shows at the foot, or if Home gives
    /// VoiceOver the words as well.
    @Test func aRefusalAfterGoingBackIsToldOnTheScreenInFront() {
        let fronts: [(SettingsRoute, LibraryModel.LinePlace)] = [
            (.library, .library),
            (.libraryCategory(LibraryFixtures.needsID), .category(LibraryFixtures.needsID)),
            (.libraryCategory(LibraryFixtures.basicsID), .category(LibraryFixtures.basicsID)),
        ]
        for (front, place) in fronts {
            for stillSlidingAway in [true, false] {
                let kept = LibraryModel.Kept()
                let model = LibraryModel(kept: kept)
                let editor = UUID()
                model.screenAppeared(editor)
                if !stillSlidingAway {
                    model.screenDisappeared(editor)
                }
                model.tellRefusal(
                    LibraryEditError.libraryChanged.message, askedOn: editor, at: .phrase(UUID()), front: front
                ) { _ in Issue.record("The screen that asked has gone.") }
                #expect(model.lineToSay(at: place) == LibraryEditError.libraryChanged.message, "at \(place)")
                #expect(kept.lateRefusals.stand, "at \(place)")
                #expect(kept.lateRefusals.forHomeToSay == 0, "at \(place)")
            }
        }
    }

    /// Anywhere else there is no line to say it on: another editor, one
    /// opened again like the one that asked, Settings' other screens, or
    /// no Settings at all, since Back to Talking closes it from any screen
    /// in one activation. Then Settings' foot and Home's status line show
    /// it and Home gives VoiceOver the words, until the next Library or
    /// category screen opens and says it in full, once. Fails if nobody is
    /// told, if the screen sliding away with Settings is, if a closed
    /// visit's screens still take it, if its refusal stays unseen behind
    /// the next visit's open Library, or if it is shown for ever.
    @Test func aRefusalWithNoLineInFrontIsShownUntilTheLibraryOpens() {
        let asked = SettingsRoute.newPhrase(category: LibraryFixtures.needsID)
        let category = LibraryModel.LinePlace.category(LibraryFixtures.needsID)
        let words = LibraryEditError.saveFailed.message
        for front in [asked, .phrase(UUID()), .newCategory, .voice, nil] {
            let kept = LibraryModel.Kept()
            let model = LibraryModel(kept: kept)
            let editor = UUID()
            model.screenAppeared(editor)
            model.screenDisappeared(editor)
            model.screenAppeared(UUID())
            model.tellRefusal(words, askedOn: editor, at: asked, front: front) { _ in
                Issue.record("The screen that asked has gone.")
            }
            #expect(kept.lateRefusals.forHomeToSay == 1, "\(String(describing: front))")
            #expect(model.lineToSayAsItOpens(at: .backup) == nil)
            #expect(kept.lateRefusals.stand, "\(String(describing: front))")
            #expect(model.lineToSayAsItOpens(at: category) == words, "\(String(describing: front))")
            #expect(model.answer(at: category).words == words)
            #expect(!kept.lateRefusals.stand)
            #expect(model.lineToSayAsItOpens(at: category) == nil)
            #expect(model.lineToSayAsItOpens(at: .library) == nil)
        }

        // Settings closed: the screen that asked is in front of nothing,
        // though it shows until Settings has slid away.
        let kept = LibraryModel.Kept()
        let closed = LibraryModel(kept: kept)
        let editor = UUID()
        closed.screenAppeared(editor)
        closed.settingsClosed()
        for count in 1...2 {
            for front in [asked, .library] {
                let before = kept.lateRefusals.forHomeToSay
                closed.tellRefusal(words, askedOn: editor, at: asked, front: front) { _ in
                    Issue.record("Settings has closed.")
                }
                #expect(kept.lateRefusals.forHomeToSay == before + 1, "\(count), \(front)")
            }
        }
        #expect(closed.lineToSayAsItOpens(at: .library) == nil)
        #expect(kept.lateRefusals.stand)

        let next = LibraryModel(kept: kept)
        #expect(next.lineToSayAsItOpens(at: .library) == words)
        #expect(!kept.lateRefusals.stand)

        // The closed visit's answer comes with the next visit's Library
        // already open, so no screen is about to open and take it.
        let before = kept.lateRefusals.forHomeToSay
        closed.tellRefusal(words, askedOn: editor, at: asked, front: asked) { _ in
            Issue.record("Settings has closed.")
        }
        #expect(kept.lateRefusals.stand)
        #expect(kept.lateRefusals.forHomeToSay == before + 1)
    }

    /// A screen the family comes back to can still be scrolled past its
    /// line, so the words at Settings' foot stay until one opens at its
    /// top: for the first time in a visit, or since Settings went back to
    /// its first screen. The line takes the refusal either way, and says it
    /// once. Fails if coming back takes the words down, if a line says a
    /// refusal it holds again, or if opening at the top leaves them up.
    @Test func aRefusalStaysAtTheFootUntilAScreenOpensAtItsTop() {
        let kept = LibraryModel.Kept()
        let model = LibraryModel(kept: kept)
        let needs = LibraryModel.LinePlace.category(LibraryFixtures.needsID)
        let basics = LibraryModel.LinePlace.category(LibraryFixtures.basicsID)
        let words = LibraryEditError.saveFailed.message
        func refuse(front: SettingsRoute) {
            model.tellRefusal(words, askedOn: UUID(), at: .newCategory, front: front) { _ in
                Issue.record("The screen that asked has gone.")
            }
        }
        #expect(model.lineToSayAsItOpens(at: .library) == nil)
        #expect(model.lineToSayAsItOpens(at: needs) == nil)
        refuse(front: .phrase(UUID()))
        for place in [needs, .library] {
            #expect(model.lineToSayAsItOpens(at: place) == words, "\(place)")
            #expect(model.lineToSayAsItOpens(at: place) == nil, "\(place)")
            #expect(kept.lateRefusals.stand, "\(place)")
        }
        #expect(model.lineToSayAsItOpens(at: basics) == words)
        #expect(!kept.lateRefusals.stand)

        // Said on the line in front, in words of its own, which stay.
        model.tellRefusal(
            LibraryEditError.libraryChanged.message, askedOn: UUID(), at: .newCategory,
            front: .libraryCategory(LibraryFixtures.needsID)
        ) { _ in Issue.record("The screen that asked has gone.") }
        #expect(model.lineToSay(at: needs) == LibraryEditError.libraryChanged.message)
        #expect(model.lineToSayAsItOpens(at: needs) == nil)
        #expect(model.answer(at: needs).words == LibraryEditError.libraryChanged.message)
        #expect(kept.lateRefusals.stand)

        // An idle Settings goes back to its first screen, and the Library
        // opens anew.
        model.reset()
        #expect(kept.lateRefusals.stand)
        #expect(model.lineToSayAsItOpens(at: .library) == words)
        #expect(!kept.lateRefusals.stand)
    }

    /// "Change not saved" at Settings' foot beside an editor's "Saved."
    /// would read as being about that change. So a change that saves ends
    /// it, but only one asked since: one already waiting as the refusal
    /// came would take the words down before anyone had read them. Fails if
    /// the next save leaves them up, if an earlier one, or a change that
    /// changed nothing, takes them down, or if it brings back any already
    /// taken down.
    @Test func aChangeSavedSinceEndsARefusalAtTheFoot() throws {
        let plan = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: "Wants")
            .plan(in: LibraryFixtures.library)
        let sameName = try #require(LibraryFixtures.library.categories.first { $0.id == LibraryFixtures.needsID }).name
        let nothing = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: sameName)
            .plan(in: LibraryFixtures.library)
        #expect(nothing.changes.isEmpty)
        let kept = LibraryModel.Kept()
        let model = LibraryModel(kept: kept)
        var step = 0
        func save(_ plan: LibraryPlan, in turn: LibraryModel.Turn) {
            step += 1
            _ = model.finish(.init(stored: .init(plan.after, step: step), outcome: .saved(plan)), turn: turn)
        }
        let waiting = model.nextTurn()
        for front in [SettingsRoute.voice, .library] {
            let before = model.nextTurn()
            model.tellRefusal(
                LibraryEditError.saveFailed.message, askedOn: UUID(), at: .newCategory, front: front
            ) { _ in Issue.record("The screen that asked has gone.") }
            save(plan, in: before)
            save(nothing, in: model.nextTurn())
            #expect(kept.lateRefusals.stand, "\(front)")
            save(plan, in: model.nextTurn())
            #expect(!kept.lateRefusals.stand, "\(front)")
        }
        save(plan, in: waiting)
        #expect(!kept.lateRefusals.stand)
    }

    /// The lines on the Library and a category's screen keep room for the
    /// words any change can be refused with, and not for a rule's longer
    /// ones, which would move the rows under them. Fails if a line says
    /// words it keeps no room for, or hides a reason it has room for.
    @Test func aRefusalToldOnALineFitsTheRoomItKeeps() {
        let model = LibraryModel()
        func told(_ reason: String, in front: SettingsRoute, at place: LibraryModel.LinePlace) -> String? {
            model.tellRefusal(reason, askedOn: UUID(), at: .newCategory, front: front) { _ in
                Issue.record("The screen that asked has gone.")
            }
            return model.answer(at: place).words
        }
        let category = LibraryFixtures.needsID
        for rule in [LibraryEditRejection.phraseNamedLikeASafetyControl, .duplicatePhrase, .categoryFull] {
            #expect(told(rule.message, in: .library, at: .library) == LibraryEditError.saveFailed.message)
            #expect(told(rule.message, in: .libraryCategory(category), at: .category(category)) == LibraryEditError.saveFailed.message)
        }
        for reason in LibraryMessages.anyChange {
            #expect(told(reason, in: .library, at: .library) == reason)
            #expect(told(reason, in: .libraryCategory(category), at: .category(category)) == reason)
        }
        // The words on Home and at Settings' foot, where sound warnings go.
        #expect(!LibraryMessages.changeNotSaved.isEmpty)
        #expect(LibraryMessages.changeNotSaved.count <= 20)
        #expect(LibraryMessages.changeNotSavedSentence.count > LibraryMessages.changeNotSaved.count)
    }

    /// A restore's refusal is told on the Library's own line for it, just
    /// above Restore, in that line's words, even where a backup chosen
    /// since has left its own there: what nobody has been told is newer.
    /// Fails if the newer line silences it, or if it says words the line
    /// keeps no room for.
    @Test func aRestoresRefusalIsToldAboveRestoreOverANewerLine() {
        let model = LibraryModel()
        let question = UUID()
        model.screenAppeared(question)
        model.screenDisappeared(question)
        model.say(LibraryBackupLines.couldNotOpen, at: .backup)
        _ = model.lineToSay(at: .backup)
        model.tellRefusal(
            LibraryEditRejection.duplicatePhrase.message, askedOn: question, at: .restoreBackup, front: .library,
            backupLine: LibraryBackupLines.notRestored
        ) { _ in Issue.record("The question has gone.") }
        #expect(model.lineToSay(at: .backup) == LibraryBackupLines.notRestored)
        #expect(model.libraryResult == nil)
    }

    /// That a change could not be saved stands on the Library's line until
    /// one does, and a change asked before the refusal came, which the
    /// family could have taken for it, does not clear it. What a delete
    /// did is still true after the next change, and stays. Fails if the
    /// next save leaves the refusal up, if an earlier one takes it down
    /// before anyone has read it, or if a save clears what a delete did.
    @Test func theNextSaveClearsARefusalFromTheLibrarysLine() throws {
        let plan = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: "Wants")
            .plan(in: LibraryFixtures.library)
        let model = LibraryModel()
        let before = model.nextTurn()
        model.tellRefusal(
            LibraryEditError.saveFailed.message, askedOn: UUID(), at: .newCategory, front: .library
        ) { _ in Issue.record("The screen that asked has gone.") }
        _ = model.finish(.init(stored: .init(plan.after, step: 1), outcome: .saved(plan)), turn: before)
        #expect(model.libraryResult == LibraryEditError.saveFailed.message)
        _ = model.finish(.init(stored: .init(plan.after, step: 2), outcome: .saved(plan)), turn: model.nextTurn())
        #expect(model.libraryResult == nil)

        model.say("Deleted “Fun”.", at: .library)
        _ = model.finish(.init(stored: .init(plan.after, step: 3), outcome: .saved(plan)), turn: model.nextTurn())
        #expect(model.libraryResult == "Deleted “Fun”.")
    }

    /// The whole way, with a save the store refuses after Settings has
    /// closed: the change is asked, Back to Talking is chosen while its
    /// save is held inside its read, and its refusal reaches Home. Fails if
    /// a visit that closed keeps the refusal to itself.
    @Test func aSaveRefusedAfterSettingsClosedReachesHome() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let kept = LibraryModel.Kept()
        let model = LibraryModel(kept: kept)
        let editor = UUID()
        let route = SettingsRoute.newPhrase(category: LibraryFixtures.basicsID)
        model.screenAppeared(editor)
        let change = LibraryEdit.addPhrase(text: "Please.", category: LibraryFixtures.basicsID)
        let held = HeldRead()
        // Lets the queue's worker go even if the test stops early.
        defer { held.release() }
        let asked = Task.immediate {
            await model.perform(change, in: container, restBoard: nil, read: { (container: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in
                _ = try held.read(container)
                throw .libraryUnreadable
            }).outcome
        }
        try await held.waitUntilHolding()
        model.settingsClosed()
        held.release()
        guard case .refused(let reason) = await asked.value else {
            Issue.record("The save was not refused.")
            return
        }
        model.tellRefusal(reason, askedOn: editor, at: route, front: route) { _ in
            Issue.record("Settings has closed.")
        }
        #expect(kept.lateRefusals.stand)
        #expect(kept.lateRefusals.forHomeToSay == 1)
    }

    /// "Checking the backup…" is progress, not an answer: it is set, and
    /// heard as it comes, each time a file is chosen; set again while it
    /// stands, it is not repeated. Fails if setting a line counts as an
    /// answer, if the words are not said, or if they are not said for the
    /// next file, once the line has emptied.
    @Test func wordsShownWhileSomethingIsUnderWayAreNoAnswer() {
        let model = LibraryModel()
        for _ in 1...2 {
            model.backupResult = LibraryBackupLines.checking
            let shown = model.answer(at: .backup)
            #expect(shown == LibraryAnswer(words: LibraryBackupLines.checking))
            #expect(model.lineToSay(at: .backup) == LibraryBackupLines.checking)
            model.backupResult = LibraryBackupLines.checking
            #expect(model.answer(at: .backup) == shown)
            #expect(model.lineToSay(at: .backup) == nil)
            model.backupResult = nil
            #expect(model.lineToSay(at: .backup) == nil)
        }
    }

    /// A change takes its turn as it is asked, not as it answers: a line
    /// said while it waits in the store's queue outlives it. The save is
    /// held inside its read, so the line is said while it waits. Fails if
    /// a change takes its turn only once its save answers.
    @Test func aChangeTakesItsTurnAsItIsAsked() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let model = LibraryModel()
        await model.load(container)
        let chosen = "The file couldn't be opened. Nothing was changed."
        model.categoryResults[LibraryFixtures.needsID] = "An earlier change's line."

        let held = HeldRead()
        // Lets the queue's worker go even if the test stops early.
        defer { held.release() }
        let rename = Task.immediate {
            await model.perform(
                .renameCategory(LibraryFixtures.needsID, name: "Wants"), in: container, restBoard: nil,
                read: { (container: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in try held.read(container) }
            )
        }
        try await held.waitUntilHolding()
        model.backupResult = chosen
        held.release()
        let answered = await rename.value
        guard case .saved = answered.outcome else {
            Issue.record("the rename was refused: \(answered.outcome)")
            return
        }
        #expect(model.backupResult == chosen)
        #expect(model.categoryResults[LibraryFixtures.needsID] == nil)
        #expect(!model.say("Added 3 phrases.", at: .backup, in: answered.turn))
        #expect(model.say("Renamed.", at: .category(LibraryFixtures.needsID), in: answered.turn))
        #expect(model.categoryResults[LibraryFixtures.needsID] == "Renamed.")
    }

    /// The queue numbers its steps in the order they run, which is what
    /// the model compares. Fails if a step is not numbered, or a later
    /// one gets a lower number.
    @Test func theQueueNumbersStepsInTheOrderTheyRun() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let queue = LibraryStoreQueue()
        let read = await queue.read(container)
        let saved = await queue.perform(
            .renameCategory(LibraryFixtures.needsID, name: "Wants"), in: container, starter: nil, restBoard: nil
        )
        let refused = await queue.perform(
            .renameCategory(LibraryFixtures.id(9_999), name: "Gone"), in: container, starter: nil, restBoard: nil
        )
        let readAgain = await queue.read(container)
        guard case .saved = saved.outcome, case .refused = refused.outcome else {
            Issue.record("Expected one saved change and one refused change.")
            return
        }
        #expect(read.step > 0)
        #expect(read.step < saved.stored.step)
        #expect(saved.stored.step < refused.stored.step)
        #expect(refused.stored.step < readAgain.step)
    }

    /// Family Setup opens the Library once its library is read, waiting for
    /// the read Settings started rather than reading again; a library kept
    /// is current and not read again, and one that could not be read is
    /// tried again. The first read is held until both callers are inside
    /// `load`, so each must wait for it. Fails if `load` reads whenever it
    /// is asked, if a caller returns before the read under way answers
    /// (Family Setup would open the Library empty), or if it never tries a
    /// failed read again.
    @Test func loadingWaitsForTheReadUnderWay() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let reads = ReadCount()
        let held = HeldRead()
        // Lets the queue's worker go even if the test stops early.
        defer { held.release() }
        let counted: LibraryStoreQueue.Read = { (container: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in
            reads.count.withLock { $0 += 1 }
            return try held.read(container)
        }
        let model = LibraryModel()
        #expect(!model.isRead)
        // Each caller starts inside `Task.immediate`, so it has entered
        // `load` by the time the task is made.
        let returned = Noted([false, false])
        let first = Task.immediate {
            await model.load(container, read: counted)
            returned.value.withLock { $0[0] = true }
        }
        try await held.waitUntilHolding()
        let second = Task.immediate {
            await model.load(container, read: counted)
            returned.value.withLock { $0[1] = true }
        }
        #expect(returned.value.withLock { $0 } == [false, false])
        #expect(!model.isRead)
        held.release()
        await first.value
        await second.value
        #expect(returned.value.withLock { $0 } == [true, true])
        #expect(reads.count.withLock { $0 } == 1)
        #expect(model.snapshot == LibraryFixtures.library)
        #expect(model.isRead)

        await model.load(container, read: counted)
        #expect(reads.count.withLock { $0 } == 1)

        let failed = LibraryModel()
        await failed.load(container, read: { (_: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in
            throw .libraryUnreadable
        })
        #expect(!failed.isRead)
        #expect(failed.readFailure == LibraryEditError.libraryUnreadable.message)
        await failed.load(container, read: counted)
        #expect(reads.count.withLock { $0 } == 2)
        #expect(failed.isRead)
        #expect(failed.readFailure == nil)
    }

    /// Steps run in the order they were asked for, whatever their tasks'
    /// priorities, so of two quick choices (a picture, then another) the
    /// last is the one stored and shown (docs/DECISIONS.md, "Large
    /// libraries stay responsive"). The queue is held busy while
    /// both are asked. Fails if the queue runs a later request first, as
    /// an actor does when the later request's task has a higher priority.
    @Test func stepsRunInTheOrderAsked() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let queue = LibraryStoreQueue()
        let held = HeldRead()
        // Lets the queue's worker go even if the test stops early.
        defer { held.release() }
        let holding = Task {
            await queue.read(container, using: { (container: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in
                try held.read(container)
            })
        }
        try await held.waitUntilHolding()
        let first = Task.immediate(priority: .background) {
            await queue.perform(
                .renameCategory(LibraryFixtures.needsID, name: "First"), in: container, starter: nil, restBoard: nil
            )
        }
        let second = Task.immediate(priority: .high) {
            await queue.perform(
                .renameCategory(LibraryFixtures.needsID, name: "Second"), in: container, starter: nil, restBoard: nil
            )
        }
        held.release()
        _ = await holding.value
        let firstAnswer = await first.value
        let secondAnswer = await second.value
        #expect(firstAnswer.stored.step < secondAnswer.stored.step)
        let stored = try LibraryEditor.read(container)
        #expect(stored.categories.first { $0.id == LibraryFixtures.needsID }?.name == "Second")
    }

    /// The queue reads and saves away from the main thread, so a large
    /// library never holds up a screen (docs/DECISIONS.md, "Large
    /// libraries stay responsive"). The test asks from the main thread, so
    /// a step that ran where it was asked would be seen. Fails if a step
    /// runs on the main thread.
    @Test func stepsRunAwayFromTheMainThread() async throws {
        #expect(Self.isOnMainThread())
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let onMain = Noted<[Bool]>([])
        let noted: LibraryStoreQueue.Read = { (container: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in
            onMain.value.withLock { $0.append(Thread.isMainThread) }
            return try LibraryEditor.read(container)
        }
        let queue = LibraryStoreQueue()
        _ = await queue.read(container, using: noted)
        let answer = await queue.perform(
            .renameCategory(LibraryFixtures.needsID, name: "Wants"), in: container, starter: nil, restBoard: nil, using: noted
        )
        guard case .saved = answer.outcome else {
            Issue.record("the rename was refused: \(answer.outcome)")
            return
        }
        #expect(onMain.value.withLock { $0 } == [false, false])
        #expect(Self.isOnMainThread())
    }

    private nonisolated static func isOnMainThread() -> Bool {
        Thread.isMainThread
    }

    /// The app keeps one record of the library for every visit to
    /// Settings: a visit that closed while a restore was still being
    /// planned saves after the next visit has read the library, and that
    /// visit then shows, and Export shares, the library the save left. The
    /// next visit still reads once as it opens, and an earlier step's
    /// answer from either visit never replaces a later one's. Fails if
    /// each visit keeps a record of its own, or if a visit opens on the
    /// record without reading.
    @Test func aSaveFromAVisitThatClosedReachesTheVisitOpenNow() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let kept = LibraryModel.Kept()
        let closed = LibraryModel(kept: kept)
        await closed.load(container)

        let reads = ReadCount()
        let open = LibraryModel(kept: kept)
        #expect(!open.isRead)
        await open.load(container, read: { (container: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in
            reads.count.withLock { $0 += 1 }
            return try LibraryEditor.read(container)
        })
        #expect(reads.count.withLock { $0 } == 1)
        #expect(open.isRead)

        let outcome = await closed.perform(
            .renameCategory(LibraryFixtures.needsID, name: "Wants"), in: container, restBoard: nil
        ).outcome
        guard case .saved(let plan) = outcome else {
            Issue.record("the rename was refused: \(outcome)")
            return
        }
        #expect(open.snapshot == plan.after)

        let late = LibraryStoreQueue.Answer(stored: .init(LibraryFixtures.library, step: 1), outcome: .saved(plan))
        _ = open.finish(late, turn: open.nextTurn())
        #expect(open.snapshot == plan.after)
        #expect(closed.snapshot == plan.after)
    }

    /// The rows that open a question about a phrase or a category are
    /// dimmed while any change waits to save, from this visit to Settings or
    /// one that closed, so no such question opens on a library a save is
    /// about to replace: its words and places would redraw under a resting
    /// look as the save answered (docs/DECISIONS.md, "The Library's
    /// question screens"). Each rename
    /// is held inside its read, so the first has not saved when the second
    /// is asked, and the second has not saved when the first answers. Fails
    /// if `isSaving` misses a change from the moment it is asked, a
    /// restore's included, if it ends while another change still waits, if
    /// it stays on once every change has answered, a refused one included,
    /// or if the visit open now does not see a change the one that closed
    /// is still saving.
    @Test func everyChangeUnderWayDimsTheRowsThatAsk() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let kept = LibraryModel.Kept()
        let closed = LibraryModel(kept: kept)
        let open = LibraryModel(kept: kept)
        await open.load(container)
        #expect(!open.isSaving)

        let first = HeldRead()
        let second = HeldRead()
        // Let the queue's worker go even if the test stops early.
        defer {
            first.release()
            second.release()
        }
        let rename = Task.immediate {
            await closed.perform(
                .renameCategory(LibraryFixtures.needsID, name: "Wants"), in: container, restBoard: nil,
                read: { (container: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in try first.read(container) }
            )
        }
        // From inside the activation that asked.
        #expect(open.isSaving)
        try await first.waitUntilHolding()
        #expect(open.isSaving)
        let renameAgain = Task.immediate {
            await open.perform(
                .renameCategory(LibraryFixtures.basicsID, name: "Daily"), in: container, restBoard: nil,
                read: { (container: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in try second.read(container) }
            )
        }
        first.release()
        let renamed = await rename.value.outcome
        #expect(open.isSaving)
        #expect(closed.isSaving)
        second.release()
        let renamedAgain = await renameAgain.value.outcome
        #expect(!open.isSaving)
        #expect(!closed.isSaving)
        guard case .saved(let plan) = renamed, case .saved = renamedAgain else {
            Issue.record("a rename was refused: \(renamed), \(renamedAgain)")
            return
        }

        // A plan made before the second rename, as a restore's can be, is
        // refused, and the rows come back on.
        let restore = Task.immediate { await closed.apply(plan, in: container) }
        #expect(open.isSaving)
        let restored = await restore.value.outcome
        guard case .refused = restored else {
            Issue.record("a plan made before the store changed was saved: \(restored)")
            return
        }
        #expect(!open.isSaving)
    }

    /// Choosing "Leave … Here" while a move chosen just before it is still
    /// waiting to save puts the phrase back where the list showed it, so
    /// the last choice stands (docs/DECISIONS.md, "Large libraries stay
    /// responsive"). The earlier move is held inside its read, so it has
    /// not saved when the later choice is asked. Fails if the item's own
    /// place names nothing to go before: the earlier move would stand.
    @Test func leavingAPhraseHereAfterAMoveKeepsItWhereItWasShown() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let model = LibraryModel()
        await model.load(container)
        let shown = try #require(model.snapshot)
        let moving = LibraryFixtures.id(102)
        let places = LibraryMovePlace.places(movingPhrase: moving, in: shown)
        let end = try #require(places.last)
        let own = try #require(places.first { $0.isItself })

        let held = HeldRead()
        // Lets the queue's worker go even if the test stops early.
        defer { held.release() }
        let toTheEnd = Task.immediate {
            await model.perform(
                .movePhrase(moving, category: LibraryFixtures.basicsID, before: end.before), in: container, restBoard: nil,
                read: { (container: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in try held.read(container) }
            )
        }
        try await held.waitUntilHolding()
        let leaveHere = Task.immediate {
            await model.perform(.movePhrase(moving, category: LibraryFixtures.basicsID, before: own.before), in: container, restBoard: nil)
        }
        held.release()
        _ = await toTheEnd.value
        let outcome = await leaveHere.value.outcome
        guard case .saved = outcome else {
            Issue.record("Leave Here was refused: \(outcome)")
            return
        }
        #expect(try LibraryEditor.read(container) == shown)
        #expect(model.snapshot == shown)
    }

    /// Delete for Good names what it deleted as the delete's turn found it,
    /// read from the plan its save answers with
    /// (`LibraryDeleteWords.line`): a rename asked just before it is still
    /// waiting in the queue as the delete is asked, so the screen still
    /// shows the old name, and the rename saves first. The rename is held
    /// inside its read. Fails if a saved delete's plan is not the library
    /// its turn found, or if the line names the category as the screen
    /// last read it.
    @Test func aDeleteNamesTheCategoryAsItsTurnFoundIt() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.libraryOfFour)
        let model = LibraryModel()
        await model.load(container)
        let needs = LibraryItem.category(LibraryFixtures.needsID)
        let read = try #require(model.snapshot)
        let shown = try #require(LibraryDeleteWords.line(deleting: needs, in: read))
        #expect(shown.words == LibraryDeleteWords.deleted(category: "Needs"))

        let held = HeldRead()
        // Lets the queue's worker go even if the test stops early.
        defer { held.release() }
        let rename = Task.immediate {
            await model.perform(
                .renameCategory(LibraryFixtures.needsID, name: "Wants"), in: container, restBoard: nil,
                read: { (container: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in try held.read(container) }
            )
        }
        try await held.waitUntilHolding()
        let delete = Task.immediate {
            await model.perform(.deleteCategory(LibraryFixtures.needsID), in: container, restBoard: nil)
        }
        held.release()
        _ = await rename.value
        let outcome = await delete.value.outcome
        guard case .saved(let plan) = outcome else {
            Issue.record("the delete was refused: \(outcome)")
            return
        }
        let line = try #require(LibraryDeleteWords.line(deleting: needs, in: plan.before))
        #expect(line.words == LibraryDeleteWords.deleted(category: "Wants"))
        #expect(line.place == .library)
        // A phrase's line is said on its category's screen.
        let phrase = try #require(LibraryDeleteWords.line(deleting: .phrase(LibraryFixtures.id(102)), in: plan.before))
        #expect(phrase.words == LibraryDeleteWords.deletedPhrase)
        #expect(phrase.place == .category(LibraryFixtures.basicsID))
        #expect(LibraryDeleteWords.line(deleting: needs, in: plan.after) == nil)
    }

    /// A new category's save can answer after the family went Back and
    /// opened Add a Category again; only the screen that asked opens the
    /// category it added, so the later screen keeps its own words. Fails
    /// if any New Category screen on top opens it, or if the earlier
    /// screen leaving clears a later one that showed first.
    @Test func onlyTheNewCategoryScreenThatSavedOpensItsCategory() {
        let model = LibraryModel()
        let first = UUID()
        let second = UUID()
        let third = UUID()
        model.screenAppeared(first)
        #expect(model.isShowing(first))

        model.screenDisappeared(first)
        #expect(!model.isShowing(first))
        model.screenAppeared(second)
        #expect(!model.isShowing(first))
        #expect(model.isShowing(second))

        model.screenAppeared(third)
        model.screenDisappeared(second)
        #expect(model.isShowing(third))
        #expect(!model.isShowing(second))
    }

    /// Export is dimmed with its reason exactly when a backup could not be
    /// made, and the check follows each save. Fails if the model checks
    /// only the first read, or never.
    @Test func whetherExportCanRunFollowsEachSave() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        var over = LibraryFixtures.libraryOfFour
        let index = try #require(over.categories.firstIndex { $0.id == LibraryFixtures.basicsID })
        over.categories[index].phrases = (0...LibraryRules.mostPhrasesInACategory).map {
            .init(id: LibraryFixtures.id(10_000 + $0), text: "Phrase \($0).")
        }
        try PhraseLibrarySeeder.seedIfEmpty(container, with: over)
        let model = LibraryModel()
        await model.refresh(container)
        #expect(model.exportRefusal == BackupEncodeError.categoryTooFull.message)

        let outcome = await model.perform(.deletePhrase(LibraryFixtures.id(10_000)), in: container, restBoard: nil).outcome
        guard case .saved = outcome else {
            Issue.record("the delete was refused: \(outcome)")
            return
        }
        #expect(model.exportRefusal == nil)
    }

    /// The Move question's places are built once for each library kept and
    /// each item, and handed out as the same array each time a screen
    /// draws, so SwiftUI finds them unchanged without comparing every
    /// place, and a full category's places are not built again for each
    /// draw (docs/DECISIONS.md, "Large libraries stay responsive"). Fails
    /// if each ask builds them afresh, or if another item, or the library
    /// a save keeps, is given the places built before.
    @Test func aMoveQuestionsPlacesAreBuiltOnceForEachLibraryKept() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let model = LibraryModel()
        await model.refresh(container)
        let hello = LibraryFixtures.id(101)
        let read = try #require(model.snapshot)
        let first = model.movePlaces(for: .phrase(hello))
        #expect(first == LibraryMovePlace.places(movingPhrase: hello, in: read))
        #expect(Self.shareStorage(first, model.movePlaces(for: .phrase(hello))))

        let needs = model.movePlaces(for: .category(LibraryFixtures.needsID))
        #expect(needs == LibraryMovePlace.places(movingCategory: LibraryFixtures.needsID, in: read))

        let outcome = await model.perform(
            .movePhrase(hello, category: LibraryFixtures.basicsID, before: nil), in: container, restBoard: nil
        ).outcome
        guard case .saved = outcome else {
            Issue.record("the move was refused: \(outcome)")
            return
        }
        let saved = try #require(model.snapshot)
        let moved = model.movePlaces(for: .phrase(hello))
        #expect(moved == LibraryMovePlace.places(movingPhrase: hello, in: saved))
        #expect(moved != first)
    }

    /// A screen that reads the places is told when a save keeps a new
    /// library, as one that reads the library is, also when they come
    /// from those built before. Fails if the places built before are
    /// handed out without reading the library kept.
    @Test func placesBuiltBeforeStillFollowTheLibraryKept() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let model = LibraryModel()
        await model.refresh(container)
        let hello = LibraryFixtures.id(101)
        _ = model.movePlaces(for: .phrase(hello))
        let told = Noted(false)
        withObservationTracking {
            _ = model.movePlaces(for: .phrase(hello))
        } onChange: {
            told.value.withLock { $0 = true }
        }

        let outcome = await model.perform(
            .movePhrase(hello, category: LibraryFixtures.basicsID, before: nil), in: container, restBoard: nil
        ).outcome
        guard case .saved = outcome else {
            Issue.record("the move was refused: \(outcome)")
            return
        }
        #expect(told.value.withLock { $0 })
    }

    /// Whether two arrays share one buffer, which lets Swift's `==` find
    /// them equal without comparing their elements.
    private static func shareStorage<Element>(_ first: [Element], _ second: [Element]) -> Bool {
        first.withUnsafeBufferPointer { first in
            second.withUnsafeBufferPointer { second in first.baseAddress == second.baseAddress }
        }
    }
}

/// Counts reads made on the queue's thread, for the tests above.
private nonisolated final class ReadCount: Sendable {
    let count = Mutex(0)
}

/// A value the queue's thread, or a task, and the test both reach.
private nonisolated final class Noted<Value: Sendable>: Sendable {
    let value: Mutex<Value>

    init(_ value: Value) {
        self.value = Mutex(value)
    }
}

/// Holds one read on the queue's worker until the test lets it go, so the
/// test can ask for more while the queue is busy. A read runs
/// synchronously inside its step, so only a lock that blocks can hold it;
/// the test waits for the hold with `waitUntilHolding`, which never blocks
/// a thread. The condition guards both flags.
private nonisolated final class HeldRead: @unchecked Sendable {
    private let condition = NSCondition()
    private var held = false
    private var released = false

    /// Waits for `release()`, then reads as the app does.
    func read(_ container: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot {
        condition.lock()
        held = true
        while !released {
            condition.wait()
        }
        condition.unlock()
        return try LibraryEditor.read(container)
    }

    func release() {
        condition.lock()
        released = true
        condition.broadcast()
        condition.unlock()
    }

    /// Returns once the queue's worker is inside `read`.
    func waitUntilHolding() async throws {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(30))
        while !isHolding {
            try #require(clock.now < deadline, "The queue never reached the held read.")
            try await Task.sleep(for: .milliseconds(1))
        }
    }

    private var isHolding: Bool {
        condition.lock()
        defer { condition.unlock() }
        return held && !released
    }
}
