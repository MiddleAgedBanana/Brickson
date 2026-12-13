import SwiftData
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

    /// A read asked before another but answered after it never brings back
    /// the older library. Fails if `LibraryModel` keeps every answer as it
    /// comes, whatever was asked since.
    @Test func aLateReadNeverReplacesANewerOne() async throws {
        let container = try PhraseLibraryStore.makeInMemoryContainer()
        try PhraseLibrarySeeder.seedIfEmpty(container, with: LibraryFixtures.library)
        let model = LibraryModel()
        let stale = LibrarySnapshot(categories: [LibraryFixtures.emergency])
        let late = Task {
            await model.refresh(container, read: { (_: ModelContainer) throws(LibraryEditError) -> LibrarySnapshot in
                stale
            })
        }
        // The refresh is asked and waits on the queue; its answer can only
        // reach the main actor after this test next waits.
        await Task.yield()
        model.readNow(container)
        #expect(model.snapshot == LibraryFixtures.library)
        await late.value
        #expect(model.snapshot == LibraryFixtures.library)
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
