import Foundation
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

    /// A save's line can wait for work done after the save answered
    /// (whether its words share a name, `OffTheMainThread`). It is said
    /// only where nothing was said since, as if it had been ready as its
    /// save answered. Fails if a late line replaces the line of a later
    /// change, a later backup's or Settings' reset, if a line set or
    /// cleared anywhere goes unnoticed, or if a late line goes unsaid
    /// where only its own save, a refused change or an earlier step's
    /// answer came before it.
    @Test func aLineSaidLateNeverReplacesALaterOne() throws {
        let model = LibraryModel()
        let plan = try LibraryEdit.renameCategory(LibraryFixtures.needsID, name: "Wants")
            .plan(in: LibraryFixtures.library)
        let needs = LibraryModel.LateLine.category(LibraryFixtures.needsID)

        // Its own save clears the lines before the mark is taken.
        model.categoryResults[LibraryFixtures.needsID] = "An earlier change's line."
        _ = model.finish(.init(stored: .init(plan.after, step: 2), outcome: .saved(plan)))
        var mark = model.linesSaid
        #expect(model.sayLate("Added “Wants”.", at: needs, since: mark))
        #expect(model.categoryResults[LibraryFixtures.needsID] == "Added “Wants”.")

        // A refused change, and an answer from an earlier step, say nothing.
        mark = model.linesSaid
        _ = model.finish(.init(stored: .init(plan.after, step: 3), outcome: .refused("Not saved.")))
        _ = model.finish(.init(stored: .init(LibraryFixtures.library, step: 1), outcome: .saved(plan)))
        #expect(model.sayLate("Added 3 phrases.", at: .backup, since: mark))
        #expect(model.backupResult == "Added 3 phrases.")

        // A later change clears the lines first.
        mark = model.linesSaid
        _ = model.finish(.init(stored: .init(plan.after, step: 4), outcome: .saved(plan)))
        #expect(!model.sayLate("Added “Family”.", at: needs, since: mark))
        #expect(model.categoryResults[LibraryFixtures.needsID] == nil)
        #expect(!model.sayLate("Added 3 phrases.", at: .backup, since: mark))
        #expect(model.backupResult == nil)

        // A backup chosen since says why it cannot be opened.
        mark = model.linesSaid
        model.backupResult = "The file couldn't be opened. Nothing was changed."
        #expect(!model.sayLate("Added 3 phrases.", at: .backup, since: mark))
        #expect(model.backupResult == "The file couldn't be opened. Nothing was changed.")

        // Every line counts, set or cleared.
        mark = model.linesSaid
        model.libraryResult = "Deleted “Fun”."
        #expect(!model.sayLate("Added 3 phrases.", at: .backup, since: mark))
        mark = model.linesSaid
        model.categoryResults[LibraryFixtures.basicsID] = "Deleted “Tea”."
        #expect(!model.sayLate("Added 3 phrases.", at: .backup, since: mark))
        mark = model.linesSaid
        model.reset()
        #expect(!model.sayLate("Added 3 phrases.", at: .backup, since: mark))
        #expect(model.backupResult == nil)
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
        )
        guard case .saved(let plan) = outcome else {
            Issue.record("the rename was refused: \(outcome)")
            return
        }
        #expect(open.snapshot == plan.after)

        let late = LibraryStoreQueue.Answer(stored: .init(LibraryFixtures.library, step: 1), outcome: .saved(plan))
        _ = open.finish(late)
        #expect(open.snapshot == plan.after)
        #expect(closed.snapshot == plan.after)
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
        let outcome = await leaveHere.value
        guard case .saved = outcome else {
            Issue.record("Leave Here was refused: \(outcome)")
            return
        }
        #expect(try LibraryEditor.read(container) == shown)
        #expect(model.snapshot == shown)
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
        model.newCategoryScreenAppeared(first)
        #expect(model.opensAddedCategory(from: first))

        model.newCategoryScreenDisappeared(first)
        #expect(!model.opensAddedCategory(from: first))
        model.newCategoryScreenAppeared(second)
        #expect(!model.opensAddedCategory(from: first))
        #expect(model.opensAddedCategory(from: second))

        model.newCategoryScreenAppeared(third)
        model.newCategoryScreenDisappeared(second)
        #expect(model.opensAddedCategory(from: third))
        #expect(!model.opensAddedCategory(from: second))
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
