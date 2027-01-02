import Foundation
import SwiftData
import Testing
@testable import Brickson

struct LibraryRecoverySaveTests {
    private typealias F = LibraryFixtures
    private struct SaveFailed: Error {}

    /// Fails if the store writes newly recovered phrases in reverse order.
    @Test func bothRecoveryPartsSaveInBackupOrder() async throws {
        let container = try F.store()
        let backup = try #require(try F.repeatingRecovery())
        let saved = try await saveBothParts(backup, to: container)

        try expectCompleteLibrary(saved, in: container)
    }

    /// Fails if apply commits the write before calling the save that fails.
    @Test func aFailedSecondPartLeavesTheFirstAndCanBeRetried() async throws {
        let container = try F.store()
        let backup = try #require(try F.repeatingRecovery())
        let recovery = try await open(backup, in: container)
        let firstSaved = try await savePart(0, from: recovery, in: container)
        let second = try await planPart(1, from: recovery, in: container)

        #expect(throws: LibraryEditError.saveFailed) {
            try LibraryEditor.apply(second, to: container) { _ in throw SaveFailed() }
        }

        let afterFailure = try LibraryEditor.read(container)
        try #require(afterFailure == firstSaved, "A failed second save must leave the first part intact.")
        #expect(try F.counts(container).phrases == firstSaved.phraseCount)
        #expect(!container.mainContext.hasChanges)

        let afterRetry = try save(second, to: container)
        try expectCompleteLibrary(afterRetry, in: container)
    }

    /// Fails if recovered phrases are stored with fresh identities, losing
    /// the backup's mark and changing which phrases are kept after reopen.
    @Test func recoveryContinuesAfterReopeningTheStoreAndBackup() async throws {
        let backup = try #require(try F.repeatingRecovery())
        let uninterrupted = try await saveBothParts(backup, to: F.store())

        let folder = URL.temporaryDirectory.appending(path: "LibraryRecoverySaveTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let backupURL = folder.appending(path: "backup.json")
        try backup.originalData.write(to: backupURL)
        let configuration = ModelConfiguration(
            schema: PhraseLibraryStore.schema, url: folder.appending(path: "library.store"), cloudKitDatabase: .none
        )
        let firstSaved: LibrarySnapshot
        // Release the first container before reopening, and both before
        // deleting the folder. Only a value snapshot survives the first scope.
        do {
            let container = try PhraseLibraryStore.makeContainer(configuration)
            try PhraseLibrarySeeder.seedIfEmpty(container, with: F.library)
            let bytes = try Data(contentsOf: backupURL)
            let recovery = try await open(try #require(try F.recoveryBackup(from: bytes)), in: container)
            firstSaved = try await savePart(0, from: recovery, in: container)
        }
        do {
            let container = try PhraseLibraryStore.makeContainer(configuration)
            #expect(try LibraryEditor.read(container) == firstSaved)
            let bytes = try Data(contentsOf: backupURL)
            let recovery = try await open(try #require(try F.recoveryBackup(from: bytes)), in: container)
            let resumed = try await savePart(1, from: recovery, in: container)

            #expect(resumed == uninterrupted, "Reopening must preserve the same phrases, order, and identities.")
            try expectCompleteLibrary(resumed, in: container)
        }
    }

    private func open(_ backup: BackupRecovery, in container: ModelContainer) async throws -> RecoveryRestore {
        let baseline = try LibraryEditor.read(container)
        return await RecoveryRestore.prepare(id: UUID(), backup: backup, baseline: baseline)
    }

    private func planPart(_ part: Int, from recovery: RecoveryRestore, in container: ModelContainer) async throws -> LibraryPlan {
        let library = try LibraryEditor.read(container)
        return try await RestoreChoices.planRecoveryPart(part, from: recovery, library: library, restBoard: nil).get()
    }

    private func savePart(_ part: Int, from recovery: RecoveryRestore, in container: ModelContainer) async throws -> LibrarySnapshot {
        let plan = try await planPart(part, from: recovery, in: container)
        return try save(plan, to: container)
    }

    /// Fails if the store gives a saved phrase another one's identity, which
    /// two runs of the same fault would agree on.
    private func save(_ plan: LibraryPlan, to container: ModelContainer) throws -> LibrarySnapshot {
        try LibraryEditor.apply(plan, to: container)
        let saved = try LibraryEditor.read(container)
        #expect(saved == plan.after, "The store must hold what the plan says, identities included.")
        return saved
    }

    private func saveBothParts(_ backup: BackupRecovery, to container: ModelContainer) async throws -> LibrarySnapshot {
        let recovery = try await open(backup, in: container)
        _ = try await savePart(0, from: recovery, in: container)
        return try await savePart(1, from: recovery, in: container)
    }

    private func expectCompleteLibrary(_ saved: LibrarySnapshot, in container: ModelContainer) throws {
        let index = try #require(saved.categoryIndex(of: F.basicsID))
        let recovered = saved.categories[index].phrases.dropFirst(F.basics.phrases.count)
        // The final entry is the isolated overlong phrase. The only other
        // skipped entry is the copy of a phrase already in Basics.
        let expected = F.repeatingRecoverySource.categories[0].phrases.dropLast()
            .map(\.text).filter { $0 != F.basics.phrases[0].text }

        #expect(recovered.map(\.text) == expected, "The store must keep each saveable entry in backup order.")
        #expect(saved.hasUniqueIDs)
        let counts = try F.counts(container)
        #expect(counts.categories == F.library.categories.count)
        #expect(counts.phrases == F.library.phraseCount + expected.count)

        var existing = saved
        existing.categories[index].phrases = Array(saved.categories[index].phrases.prefix(F.basics.phrases.count))
        #expect(existing == F.library)
    }
}
