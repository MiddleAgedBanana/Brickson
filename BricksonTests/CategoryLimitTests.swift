import Foundation
import Testing
@testable import Brickson

/// At most `LibraryRules.mostPhrasesInACategory` phrases in a category
/// (docs/DECISIONS.md, "Large libraries stay responsive"). Each test's
/// comment names the change that would make it fail.
struct CategoryLimitTests {
    private typealias F = LibraryFixtures
    private static let most = LibraryRules.mostPhrasesInACategory

    /// `library` with Basics holding `count` phrases, numbered from 10,000.
    private static func library(basicsHolding count: Int, from library: LibrarySnapshot = F.libraryOfFour) -> LibrarySnapshot {
        var library = library
        let index = library.categories.firstIndex { $0.id == F.basicsID }!
        library.categories[index].phrases = (0..<count).map {
            .init(id: F.id(10_000 + $0), text: "Phrase \($0).")
        }
        return library
    }

    private static func phrases(_ count: Int, from first: Int) -> [LibrarySnapshot.Phrase] {
        (0..<count).map { .init(id: F.id(first + $0), text: "Incoming \(first + $0).") }
    }

    /// Fails if the limit stops refusing a phrase added to a full
    /// category, or starts refusing one added to a category with room.
    @Test func aPhraseCanBeAddedUpToTheLimitAndNoFurther() throws {
        let almost = Self.library(basicsHolding: Self.most - 1)
        let full = try LibraryEdit.addPhrase(text: "One more.", category: F.basicsID).plan(in: almost).after
        #expect(full.categories.first { $0.id == F.basicsID }?.phrases.count == Self.most)
        #expect(throws: LibraryEditRejection.categoryFull) {
            try LibraryEdit.addPhrase(text: "Past the limit.", category: F.basicsID).plan(in: full)
        }
    }

    /// Fails if a move into a full category is made, or a move within one
    /// (which adds nothing to it) is refused.
    @Test func aPhraseCannotMoveIntoAFullCategoryButMovesWithinOne() throws {
        let full = Self.library(basicsHolding: Self.most)
        #expect(throws: LibraryEditRejection.categoryFull) {
            try LibraryEdit.movePhrase(F.id(301), category: F.basicsID, before: nil).plan(in: full)
        }
        let moved = try LibraryEdit.movePhrase(F.id(10_000), category: F.basicsID, before: nil).plan(in: full)
        #expect(moved.after.categories.first { $0.id == F.basicsID }?.phrases.last?.id == F.id(10_000))
    }

    /// Fails if a category saved with more than the limit (before the
    /// limit existed) loses a word, cannot be edited or shrink, or grows.
    @Test func aCategoryAlreadyOverTheLimitKeepsItsWordsAndOnlyShrinks() throws {
        let over = Self.library(basicsHolding: Self.most + 100)
        let edited = try LibraryEdit.editPhrase(F.id(10_000), text: "Changed.").plan(in: over)
        #expect(edited.after.categories.first { $0.id == F.basicsID }?.phrases.count == Self.most + 100)
        let deleted = try LibraryEdit.deletePhrase(F.id(10_001)).plan(in: over)
        #expect(deleted.after.categories.first { $0.id == F.basicsID }?.phrases.count == Self.most + 99)
        _ = try LibraryEdit.movePhrase(F.id(10_002), category: F.needsID, before: nil).plan(in: over)
        #expect(throws: LibraryEditRejection.categoryFull) {
            try LibraryEdit.addPhrase(text: "Another.", category: F.basicsID).plan(in: over)
        }
    }

    /// Fails if Add can fill a category past the limit, or if it is refused
    /// for a full category it adds nothing to.
    @Test func addingABackupCannotFillACategoryPastTheLimit() throws {
        let half = Self.library(basicsHolding: Self.most / 2 + 1)
        var basics = half.categories.first { $0.id == F.basicsID }!
        basics.phrases = Self.phrases(Self.most / 2, from: 40_000)
        #expect(throws: LibraryEditRejection.categoryFull) {
            try LibraryEdit.merge(LibrarySnapshot(categories: [basics])).plan(in: half)
        }
        let full = Self.library(basicsHolding: Self.most)
        let family = LibrarySnapshot.Category(
            id: F.id(800), name: "Family", symbolName: "person.2.fill", isEmergency: false,
            phrases: Self.phrases(4, from: 50_000)
        )
        let replacedTrips = LibrarySnapshot(categories: full.categories.filter { $0.id != F.tripsID } + [family])
        _ = try LibraryEdit.replace(replacedTrips).plan(in: full)
    }

    /// Fails if a restore into a library that already has an overfull
    /// category is refused as the file's fault (`categoryFull`) rather than
    /// with `existingCategoryFullForRestore`, whose fixed words say the
    /// category is already in the library and to move or delete some of
    /// its phrases first.
    @Test func aRestoreIntoAnOverfullLibrarySaysWhatToFix() throws {
        let over = Self.library(basicsHolding: Self.most + 1)
        let note = LibrarySnapshot(categories: [
            .init(id: F.needsID, name: "Needs", symbolName: "hand.raised.fill", isEmergency: false, phrases: [
                .init(id: F.id(60_000), text: "A new need."),
            ]),
        ])
        #expect(throws: LibraryEditRejection.existingCategoryFullForRestore) {
            try LibraryEdit.merge(note).plan(in: over)
        }
    }

    /// Fails if a Replace that keeps the library's overfull Emergency,
    /// under the file's own Emergency of another identity because the
    /// file's has no words, is refused as the file's fault: the file adds
    /// nothing to it, so the family is told to fix the library.
    @Test func anOverfullEmergencyKeptByReplaceIsTheLibrarysToFix() throws {
        var over = F.libraryOfFour
        let index = over.categories.firstIndex(where: \.isEmergency)!
        over.categories[index].phrases = (0..<Self.most + 1).map { .init(id: F.id(20_000 + $0), text: "Help \($0).") }
        var file = F.libraryOfFour
        file.categories[index] = .init(id: F.id(900), name: "Emergency", symbolName: over.categories[index].symbolName,
                                       isEmergency: true, phrases: [])
        #expect(throws: LibraryEditRejection.existingCategoryFullForRestore) {
            try LibraryEdit.replace(file).plan(in: over)
        }
    }

    /// Fails if the writer saves a category over the limit, or refuses one
    /// at it.
    @Test func theWriterRefusesAnOverfullCategory() throws {
        _ = try BackupCodec.encode(Self.library(basicsHolding: Self.most))
        #expect(throws: BackupEncodeError.categoryTooFull) {
            try BackupCodec.encode(Self.library(basicsHolding: Self.most + 1))
        }
    }

    /// Fails if a file holding an overfull category opens with Add and
    /// Replace, or if recovery adds a part that takes the category past
    /// the limit, or refuses one that fits.
    @Test func aFileWithAnOverfullCategoryIsRecoveredWhileEachPartFits() async throws {
        let source = LibrarySnapshot(categories: [
            .init(id: F.id(800), name: "Family", symbolName: "person.2.fill", isEmergency: false,
                  phrases: Self.phrases(Self.most + 10, from: 70_000)),
        ])
        let opened = try BackupCodec.contents(BackupCodecTests.uncheckedData(source))
        guard case .recovery(let backup) = opened else {
            Issue.record("Expected an overfull category to open in recovery")
            return
        }
        // Even offered whole, neither Add nor Replace would take it.
        let whole = await RestoreChoices.prepare(backup: source, library: F.library, starter: nil, restBoard: nil)
        for choice in [RestoreChoices.Choice.add, .replace] {
            guard case .failure(let refusal) = await whole.plan(for: choice) else {
                Issue.record("Expected \(choice) to be refused for an overfull category")
                continue
            }
            #expect(refusal == .rejected(.categoryFull))
        }
        // `library` has room for one more everyday category on Home.
        let recovery = await RecoveryRestore.prepare(id: F.id(996), backup: backup, baseline: F.library)
        var library = F.library
        var refused = 0
        for part in 0..<backup.partCount {
            switch await RestoreChoices.planRecoveryPart(part, from: recovery, library: library, restBoard: nil) {
            case .success(let plan):
                library = plan.after
            case .failure(let refusal):
                #expect(refusal == .rejected(.categoryFull))
                refused += 1
            }
        }
        let family = library.categories.first { $0.name == "Family" }
        #expect(family?.phrases.count == Self.most - Self.most % BackupRecovery.maximumPhrasesPerPart)
        #expect(refused == 1)
        _ = try BackupCodec.encode(library)
    }
}
