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
        })
        #expect(refused == .refused(LibraryEditError.libraryUnreadable.message))
        #expect(model.snapshot == nil)
        #expect(model.readFailure == LibraryEditError.libraryUnreadable.message)

        let saved = await model.perform(change, in: container, restBoard: nil)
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

        let outcome = await model.apply(planned, in: container)
        #expect(outcome == .refused(LibraryEditError.libraryChanged.message))
        #expect(model.snapshot == stored)
        #expect(model.snapshot != planned.after)
        #expect(model.categoryResults[LibraryFixtures.needsID] == "A line.")
        #expect(model.backupResult == "A restore's line.")
    }

    /// The queue's answers can only come back in the order its steps ran,
    /// and the model keeps the latest: an answer from an earlier step
    /// brings back neither its library nor blank lines over a later
    /// change's. Fails if `LibraryModel` keeps every answer as it comes,
    /// or clears the lines for an answer it does not keep.
    @Test func anEarlierStepNeverReplacesALaterOne() throws {
        let model = LibraryModel()
        let plan = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: "Wants")
            .plan(in: LibraryFixtures.library)
        let later = LibraryStoreQueue.Answer(stored: .init(plan.after, step: 2), outcome: .saved(plan))
        #expect(model.finish(later) == .saved(plan))
        model.categoryResults[LibraryFixtures.needsID] = "The later change's line."
        model.backupResult = "The later restore's line."

        let earlier = LibraryStoreQueue.Answer(stored: .init(LibraryFixtures.library, step: 1), outcome: .saved(plan))
        #expect(model.finish(earlier) == .saved(plan))
        #expect(model.snapshot == plan.after)
        #expect(model.categoryResults[LibraryFixtures.needsID] == "The later change's line.")
        #expect(model.backupResult == "The later restore's line.")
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
    /// tried again. Fails if `load` reads whenever it is asked, never
    /// waits for the read under way, or never tries a failed read again.
    @Test func loadingWaitsForTheReadUnderWay() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let reads = ReadCount()
        let counted: LibraryStoreQueue.Read = { (container: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in
            reads.count.withLock { $0 += 1 }
            return try LibraryEditor.read(container)
        }
        let model = LibraryModel()
        #expect(!model.isRead)
        // Both are asked before either read can answer: the main actor runs
        // the second while the first waits on the queue.
        let first = Task { await model.load(container, read: counted) }
        let second = Task { await model.load(container, read: counted) }
        await first.value
        await second.value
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

        let outcome = await model.perform(.deletePhrase(LibraryFixtures.id(10_000)), in: container, restBoard: nil)
        guard case .saved = outcome else {
            Issue.record("the delete was refused: \(outcome)")
            return
        }
        #expect(model.exportRefusal == nil)
    }
}

/// Counts reads made on the queue's thread, for the test above.
private nonisolated final class ReadCount: Sendable {
    let count = Mutex(0)
}
