import Foundation
import SwiftData
import Testing
@testable import Brickson

/// Exporting a backup through the share sheet (`BackupFile`). Each test
/// names the change that would make it fail; the file made on another
/// thread, as the share sheet may ask for it, is in
/// `OffMainThreadCallbackTests`.
struct BackupFileTests {
    private typealias F = LibraryFixtures

    /// Fails if the date leaves the name, follows the person's calendar
    /// rather than the Gregorian one, ignores the time zone, or loses the
    /// extension. 2026-11-05 at 03:30 UTC is still 4 November in New York.
    @Test func theFileIsNamedWithTheDayItWasMade() throws {
        var calendar = Calendar(identifier: .buddhist)
        calendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        let date = Date(timeIntervalSince1970: 1_793_849_400)
        let name = BackupFile(library: F.library, madeOn: date, calendar: calendar).fileName
        #expect(name.hasPrefix(AppName.display))
        #expect(name.hasSuffix(" 2026-11-04.json"))
    }

    /// A name admitted by the editor and exporter must restore in one
    /// step. Check the inclusive scalar boundary and its first refusal.
    @Test func anExportWithACategoryNameAtTheLimitReplacesTheStarter() async throws {
        let starter = try StarterLibrary.bundled()
        let category = try #require(starter.categories.first { !$0.isEmergency })
        let atLimit = String(repeating: "A ", count: LibraryRules.maximumCategoryNameScalars / 2 - 1) + "AB"
        #expect(atLimit.unicodeScalars.count == 256)

        let rename = LibraryEdit.renameCategory(category.id, name: " " + atLimit + " ")
        let source = try rename.plan(in: starter).after
        let file = BackupFile(library: source, madeOn: Date(timeIntervalSince1970: 0))
        let decoded = try BackupCodec.decode(BackupFile.bytes(of: file))
        let choices = await RestoreChoices.prepare(backup: decoded, library: starter, starter: starter, restBoard: nil)
        #expect(try await choices.plan(for: .replace).get().after == source)

        let beyond = LibraryEdit.renameCategory(category.id, name: atLimit + "C")
        #expect(throws: LibraryEditRejection.categoryNameTooLong) { try beyond.plan(in: starter) }
        var legacy = source
        let index = try #require(legacy.categoryIndex(of: category.id))
        legacy.categories[index].name = atLimit + "C"
        #expect(throws: BackupEncodeError.categoryNameTooLong) { try BackupCodec.encode(legacy) }
        let bytes = try BackupCodecTests.uncheckedData(legacy)
        guard case .recovery(let backup) = try BackupCodec.contents(bytes) else {
            Issue.record("Expected recovery for the category name beyond the export limit")
            return
        }
        let recovery = await RecoveryRestore.prepare(id: F.id(990), backup: backup, baseline: starter)
        #expect(await RestoreChoices.planRecoveryPart(index, from: recovery, library: starter, restBoard: nil) == .failure(.categoryNameTooLong))
        #expect(backup.originalData == bytes)
    }

    /// A family changes the starter categories and fills one with its own
    /// words, up to the most phrases a category holds. Add cannot fit a
    /// fifth everyday category. Replace must still be available on a new
    /// phone, even at the exact v1 byte boundary.
    @Test(arguments: [false, true])
    func exportedLibraryReplacesTheStarterInOneStep(atByteLimit: Bool) async throws {
        let starter = try StarterLibrary.bundled()
        var source = starter
        let index = try #require(source.categories.firstIndex { !$0.isEmergency })
        let count = LibraryRules.mostPhrasesInACategory
        source.categories[index].id = F.id(9_999)
        source.categories[index].name = "Family"
        source.categories[index].phrases = (0..<count).map {
            .init(id: F.id(10_000 + $0), text: "Phrase \($0)")
        }
        source.categories[index].phrases[0].text = String(repeating: "👩‍👩‍👧‍👦", count: MessageComposer.maximumLength)
        // The same phrase reaches both limits exactly, using whole characters.
        let accents = (MessageComposer.maximumUTF8Bytes - MessageComposer.maximumLength) / 2
        let groups = (0..<MessageComposer.maximumLength).map { offset in
            "e" + String(repeating: "\u{301}", count: accents / MessageComposer.maximumLength
                + (offset < accents % MessageComposer.maximumLength ? 1 : 0))
        }
        let atLimit = groups.joined()
        #expect(atLimit.count == MessageComposer.maximumLength)
        #expect(atLimit.utf8.count == MessageComposer.maximumUTF8Bytes)
        source.categories[index].phrases[1].text = atLimit
        if atByteLimit {
            // Fill the file to the exact byte with whole characters: 25-byte
            // families while they fit, then one-byte letters, keeping every
            // phrase within both of its own limits.
            let family = "👩‍👩‍👧‍👦"
            let familyBytes = family.utf8.count
            var room = BackupCodec.maximumByteCount - (try BackupCodec.encode(source)).count
            for i in 2..<count where room > 0 {
                let text = source.categories[index].phrases[i].text
                let freeCharacters = MessageComposer.maximumLength - text.count
                let freeBytes = MessageComposer.maximumUTF8Bytes - text.utf8.count
                let wide = min(freeCharacters, freeBytes / familyBytes, room / familyBytes)
                let narrow = min(freeCharacters - wide, freeBytes - wide * familyBytes, room - wide * familyBytes)
                source.categories[index].phrases[i].text += String(repeating: family, count: wide)
                    + String(repeating: "a", count: narrow)
                room -= wide * familyBytes + narrow
            }
            #expect(room == 0)
        }
        let file = BackupFile(library: source, madeOn: Date(timeIntervalSince1970: 0))
        let data = try BackupFile.bytes(of: file)
        if atByteLimit { #expect(data.count == BackupCodec.maximumByteCount) }
        let decoded = try BackupCodec.decode(data)
        let choices = await RestoreChoices.prepare(backup: decoded, library: starter, starter: starter, restBoard: nil)
        #expect(choices.replace == .available)
        let plan = try await choices.plan(for: .replace).get()
        #expect(plan.after == source)
        let store = try PhraseLibraryStore.makeInMemoryContainer()
        store.mainContext.autosaveEnabled = false
        try PhraseLibrarySeeder.seedIfEmpty(store, with: starter)
        try LibraryEditor.apply(plan, to: store)
        let reopened = try LibraryEditor.read(store)
        #expect(reopened == source)
        #expect(try BackupCodec.encode(reopened) == data)
    }

}

/// Reading a backup the family chose (`BackupReading`), with nothing
/// changed in the library.
struct BackupReadingTests {
    private typealias F = LibraryFixtures

    private func file(_ bytes: Data) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "backup-\(UUID().uuidString).json")
        try bytes.write(to: url)
        return url
    }

    /// Fails if a readable backup is not read whole, or reading it waits
    /// on the main thread's caller.
    @Test func aBackupIsReadAsItWasWritten() async throws {
        let url = try file(BackupCodec.encode(F.library))
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(BackupReading.readNow(url) == .success(.ordinary(F.library)))
        #expect(await BackupReading.read(url) == .success(.ordinary(F.library)))
    }

    /// Fails if a file that is not a backup, a missing file or one too
    /// large is not refused with the codec's own reason.
    @Test func whatIsNotABackupIsRefused() throws {
        let notJSON = try file(Data("Hello.".utf8))
        let tooLarge = try file(Data(count: BackupCodec.maximumByteCount + 1))
        let missing = FileManager.default.temporaryDirectory.appending(path: "missing-\(UUID().uuidString).json")
        defer {
            try? FileManager.default.removeItem(at: notJSON)
            try? FileManager.default.removeItem(at: tooLarge)
        }
        #expect(BackupReading.readNow(notJSON) == .failure(.unreadable))
        #expect(BackupReading.readNow(tooLarge) == .failure(.tooLarge))
        #expect(BackupReading.readNow(missing) == .failure(.unreadable))
    }

    /// A file with an overlong final phrase must keep all preceding parts.
    @Test func aLargeBackupOpensForPagedRecovery() async throws {
        let category = LibrarySnapshot.Category(
            id: F.id(700),
            name: "Basics",
            symbolName: "star.fill",
            isEmergency: false,
            phrases: (0...512).map {
                .init(id: F.id(10_000 + $0), text: $0 == 512 ? String(repeating: "a", count: 2_001) : "Recovered \($0).")
            }
        )
        let bytes = try BackupCodecTests.uncheckedData(LibrarySnapshot(categories: [category]))
        let url = try file(bytes)
        defer { try? FileManager.default.removeItem(at: url) }

        let opened = await BackupReading.read(url)
        guard case .success(.recovery(let recovery)) = opened else {
            Issue.record("Expected bounded recovery for the large valid backup")
            return
        }
        #expect(recovery.originalData == bytes)
        #expect(recovery.partCount == 9)
        var moved = category
        moved.id = F.id(900)
        moved.name = "Moved"
        moved.phrases = [category.phrases[0]]
        var original = category
        original.phrases = []
        let baseline = LibrarySnapshot(categories: [moved, original])
        let part = try recovery.part(at: 0, matching: RecoveryIdentities(baseline)).snapshot
        #expect(part.categories[0].id == original.id)
        #expect(part.categories[0].phrases[0].id == moved.phrases[0].id)
    }
}

/// What the Restore question offers for a backup (`RestoreChoices`).
struct RestoreChoicesTests {
    private typealias F = LibraryFixtures

    private func choices(_ backup: LibrarySnapshot, starter: LibrarySnapshot? = nil) -> RestoreChoices {
        RestoreChoices(backup: backup, library: F.library, starter: starter, restBoard: nil, makeID: SequentialIDs().make)
    }

    private static let family = LibrarySnapshot.Category(
        id: F.id(400), name: "Family", symbolName: "person.2.fill", isEmergency: false,
        phrases: [.init(id: F.id(401), text: "Where is everyone?")]
    )

    /// Fails if Add stops adding what the backup brings, or Replace may
    /// remove words the person wrote (here every word counts as theirs).
    @Test func addAddsAndReplaceKeepsThePersonsWords() throws {
        // Two everyday categories, as `F.library` has: a replace takes it no
        // farther under three ("Three or four everyday categories").
        let backup = LibrarySnapshot(categories: [F.emergency, F.needs, Self.family])
        let choices = choices(backup)
        let add = try choices.planNow(for: .add).get()
        #expect(add.changes.categoriesAdded == 1)
        #expect(add.after.categories.count == 4)
        #expect(choices.add == .available)
        #expect(choices.replace == .refused(.wouldRemoveOwnWords))
    }

    /// Fails if Replace is refused where it removes only untouched
    /// starter words.
    @Test func replaceRunsWhenItRemovesOnlyStarterWords() throws {
        let backup = LibrarySnapshot(categories: [F.emergency, F.needs, Self.family])
        let choices = choices(backup, starter: F.library)
        let replace = try choices.planNow(for: .replace).get()
        #expect(replace.after.categories.map(\.name) == ["Emergency", "Needs", "Family"])
        #expect(choices.replace == .available)
    }

    /// Fails if a choice that would change nothing is offered as if it did.
    @Test func aBackupOfThisLibraryOffersNothing() {
        let choices = choices(F.library)
        #expect(choices.add == .refused(.nothingToAdd))
        #expect(choices.replace == .refused(.alreadyTheSame))
    }

    /// Fails if a backup can bring a category whose name Home's narrowest
    /// category button cannot hold, or one Home has no room for.
    @Test func aBackupHomeCannotShowIsRefusedWhole() {
        var wide = Self.family
        wide.name = "Entertainment"
        let tooWide = choices(LibrarySnapshot(categories: [F.emergency, F.needs, wide]), starter: F.library)
        #expect(tooWide.add == .refused(.nameTooWide("Entertainment")))
        #expect(tooWide.replace == .refused(.nameTooWide("Entertainment")))

        var tooLong = Self.family
        tooLong.name = String(repeating: "a ", count: MessageComposer.maximumLength / 2 + 1)
        let longName = choices(LibrarySnapshot(categories: [F.emergency, F.needs, tooLong]), starter: F.library)
        #expect(longName.add == .refused(.categoryNameTooLong))
        #expect(longName.replace == .refused(.categoryNameTooLong))

        let extra = (5...7).map { number in
            LibrarySnapshot.Category(
                id: F.id(number * 100), name: "Extra \(number)", symbolName: "star.fill", isEmergency: false,
                phrases: [.init(id: F.id(number * 100 + 1), text: "Phrase \(number).")]
            )
        }
        let fifth = choices(LibrarySnapshot(categories: [F.emergency] + extra))
        #expect(fifth.add == .refused(.rejected(.homeHasRoomForFour)))
    }

    /// The family deleted the rest board's category, and this backup holds
    /// it, under the same identity, with one phrase. Fails if Add or
    /// Replace is offered, which would make it Home's board with empty
    /// spaces, or if the same backup is refused where it is not the board.
    @Test func aBackupThatBringsTheRestBoardBackShortIsRefusedWhole() throws {
        let backup = LibrarySnapshot(categories: [F.emergency, F.needs, Self.family])
        let board = RestoreChoices(
            backup: backup, library: F.library, starter: F.library, restBoard: Self.family.id, makeID: SequentialIDs().make
        )
        #expect(board.add == .refused(.rejected(.restBoardComesBackShort("Family"))))
        #expect(board.replace == .refused(.rejected(.restBoardComesBackShort("Family"))))
        _ = try choices(backup, starter: F.library).planNow(for: .add).get()
        _ = try choices(backup, starter: F.library).planNow(for: .replace).get()
    }

    /// The app uses the async path. Fails if moving planning off the main
    /// actor changes Add or Replace availability, loses the request identity,
    /// or cannot rebuild the activated plan.
    @Test func concurrentPlanningPreservesRestoreChoices() async throws {
        let backup = LibrarySnapshot(categories: [F.emergency, F.needs, Self.family])
        let requestID = F.id(999)
        let choices = await RestoreChoices.prepare(
            id: requestID,
            backup: backup,
            library: F.library,
            starter: F.library,
            restBoard: nil
        )
        #expect(choices.id == requestID)
        #expect(choices.add == .available)
        #expect(choices.replace == .available)
        let planned = await choices.plan(for: .add)
        let add = try planned.get()
        #expect(add.changes.categoriesAdded == 1)
        #expect(add.before == F.library)
    }

    /// Fails if recovery decodes or plans the whole oversized backup, loses a
    /// later part, grows on a repeated part, or cannot re-export the result.
    @Test func recoveryPlansBoundedPartsAndRepeatsSafely() async throws {
        let source = LibrarySnapshot(categories: [
            .init(
                id: F.basicsID,
                name: "Basics",
                symbolName: "star.fill",
                isEmergency: false,
                phrases: (0...512).map {
                    .init(id: F.id(20_000 + $0), text: $0 == 512 ? String(repeating: "a", count: 2_001) : "Recovered \($0).")
                }
            ),
        ])
        let opened = try BackupCodec.contents(BackupCodecTests.uncheckedData(source))
        guard case .recovery(let backup) = opened else {
            Issue.record("Expected bounded recovery for 513 phrases")
            return
        }
        let recovery = await RecoveryRestore.prepare(id: F.id(998), backup: backup, baseline: F.library)

        let firstResult = await RestoreChoices.planRecoveryPart(
            0,
            from: recovery,
            library: F.library,
            restBoard: nil
        )
        let first = try firstResult.get()
        #expect(first.changes.phrasesAdded == BackupRecovery.maximumPhrasesPerPart)

        let repeated = await RestoreChoices.planRecoveryPart(
            0,
            from: recovery,
            library: first.after,
            restBoard: nil
        )
        #expect(repeated == .failure(.nothingToAdd))

        let secondResult = await RestoreChoices.planRecoveryPart(
            1,
            from: recovery,
            library: first.after,
            restBoard: nil
        )
        let second = try secondResult.get()
        #expect(second.changes.phrasesAdded == BackupRecovery.maximumPhrasesPerPart)
        let exported = try BackupCodec.encode(second.after)
        #expect(exported.count <= BackupCodec.maximumByteCount)
    }

    /// A Basics backup too large for one step (its last phrase is over the
    /// limit), opened for recovery. Its first part repeats Basics' first
    /// phrase under another identity; "Repeat." is in the first part and
    /// again in the second, as a family's library can say a thing twice.
    private static func repeatingRecovery() throws -> BackupRecovery? {
        let phrases: [LibrarySnapshot.Phrase] = (0...512).map { number in
            let text = switch number {
            case 0, BackupRecovery.maximumPhrasesPerPart: "Repeat."
            case 1: F.basics.phrases[0].text
            case 512: String(repeating: "a", count: MessageComposer.maximumLength + 1)
            default: "Recovered \(number)."
            }
            return .init(id: F.id(30_000 + number), text: text)
        }
        let source = LibrarySnapshot(categories: [
            .init(id: F.basicsID, name: "Basics", symbolName: "star.fill", isEmergency: false, phrases: phrases),
        ])
        guard case .recovery(let backup) = try BackupCodec.contents(BackupCodecTests.uncheckedData(source)) else {
            return nil
        }
        return backup
    }

    /// Fails if a part added after the file is opened again treats words
    /// that the file's own earlier parts added as words the library had
    /// before: the second "Repeat." would be skipped, and the library would
    /// hold one where the file and one whole-file Add hold two. Words that
    /// were there before recovery stay skipped, and the first part still
    /// adds nothing when chosen again.
    @Test func recoveryKeepsARepeatAfterTheFileIsOpenedAgain() async throws {
        let backup = try #require(try Self.repeatingRecovery())
        let first = await RecoveryRestore.prepare(id: F.id(980), backup: backup, baseline: F.library)
        let partOne = try await RestoreChoices.planRecoveryPart(0, from: first, library: F.library, restBoard: nil).get()
        // Every phrase but the one whose words Basics already has.
        #expect(partOne.changes.phrasesAdded == BackupRecovery.maximumPhrasesPerPart - 1)

        // The family closes Settings and opens the same file again.
        let reopened = await RecoveryRestore.prepare(id: F.id(981), backup: backup, baseline: partOne.after)
        let partTwo = try await RestoreChoices.planRecoveryPart(1, from: reopened, library: partOne.after, restBoard: nil).get()
        #expect(partTwo.changes.phrasesAdded == BackupRecovery.maximumPhrasesPerPart)
        let basics = try #require(partTwo.after.categories.first { $0.id == F.basicsID })
        #expect(basics.phrases.filter { $0.text == "Repeat." }.count == 2)
        #expect(basics.phrases.filter { $0.text == F.basics.phrases[0].text }.count == 1)

        // The same as if the file had stayed open.
        let stayedOpen = try await RestoreChoices.planRecoveryPart(1, from: first, library: partOne.after, restBoard: nil).get()
        #expect(stayedOpen.after == partTwo.after)
        #expect(await RestoreChoices.planRecoveryPart(0, from: reopened, library: partTwo.after, restBoard: nil) == .failure(.nothingToAdd))
    }

    /// Fails if adding a part again after the family edited one of its
    /// phrases keeps adding the part's words, a copy for every Add. Like
    /// one whole-file Add after an edit, the first Add brings the file's
    /// words back once, and the next adds nothing. Words that recovery did
    /// not add under the file's own identities, typed by the family or
    /// brought back after an edit, are the library's own, so a later part
    /// holding the same words skips them as one whole-file Add would.
    @Test func recoveryAddsAPartsWordsOnceAfterAnEdit() async throws {
        let backup = try #require(try Self.repeatingRecovery())
        let recovery = await RecoveryRestore.prepare(id: F.id(982), backup: backup, baseline: F.library)
        let added = try await RestoreChoices.planRecoveryPart(0, from: recovery, library: F.library, restBoard: nil).get()

        var edited = added.after
        let basics = try #require(edited.categoryIndex(of: F.basicsID))
        let repeated = try #require(edited.categories[basics].phrases.firstIndex { $0.text == "Repeat." })
        edited.categories[basics].phrases[repeated].text = "Repeat, please."
        // Typed by hand, the same words as a phrase in the second part.
        edited.categories[basics].phrases.append(.init(id: F.id(39_999), text: "Recovered 70."))

        let again = try await RestoreChoices.planRecoveryPart(0, from: recovery, library: edited, restBoard: nil).get()
        #expect(again.changes.phrasesAdded == 1)
        #expect(again.after.categories[basics].phrases.last?.text == "Repeat.")
        #expect(await RestoreChoices.planRecoveryPart(0, from: recovery, library: again.after, restBoard: nil) == .failure(.nothingToAdd))

        let partTwo = try await RestoreChoices.planRecoveryPart(1, from: recovery, library: again.after, restBoard: nil).get()
        #expect(partTwo.changes.phrasesAdded == BackupRecovery.maximumPhrasesPerPart - 2)
        #expect(partTwo.after.categories[basics].phrases.filter { $0.text == "Recovered 70." }.count == 1)
        #expect(partTwo.after.categories[basics].phrases.filter { $0.text == "Repeat." }.count == 1)
    }

    /// The family restored this file in parts before, chose its Family
    /// category for Home's rest board, then deleted that category. Opened
    /// again, the file brings Family back under the same identity
    /// (`RecoveryMark`), so it is the board again, in two parts: sixty-four
    /// phrases, then one. The second alone would bring the board back with
    /// one phrase, so it is refused; once the first has brought it back,
    /// the same part adds its phrase. Fails if the restore planner kept a
    /// refusal for what the library holds once the library had changed.
    /// This test runs only the planner; that the part question offers
    /// such a part again after a save (`RecoveryPartOutcomes`) is checked
    /// by `RestoreChoiceRowTests.aSaveOffersAgainOnlyAPartAnotherAddCanLift`.
    @Test func aPartRefusedForTheLibraryIsAddedOnceAnotherPartChangesIt() async throws {
        let source = LibrarySnapshot(categories: [
            .init(
                id: F.id(400), name: "Family", symbolName: "person.2.fill", isEmergency: false,
                phrases: (0...BackupRecovery.maximumPhrasesPerPart).map { .init(id: F.id(40_000 + $0), text: "Family \($0).") }
            ),
            // Over the limit, so the file opens in parts.
            .init(
                id: F.basicsID, name: "Basics", symbolName: "star.fill", isEmergency: false,
                phrases: [.init(id: F.id(40_999), text: String(repeating: "a", count: MessageComposer.maximumLength + 1))]
            ),
        ])
        guard case .recovery(let backup) = try BackupCodec.contents(BackupCodecTests.uncheckedData(source)) else {
            Issue.record("Expected recovery for a phrase over the limit")
            return
        }
        // The second part is the category's last phrase alone.
        #expect(backup.position(of: 1)?.firstPhraseNumber == BackupRecovery.maximumPhrasesPerPart + 1)
        #expect(backup.position(of: 1)?.lastPhraseNumber == BackupRecovery.maximumPhrasesPerPart + 1)

        let before = await RecoveryRestore.prepare(id: F.id(983), backup: backup, baseline: F.library)
        let restored = try await RestoreChoices.planRecoveryPart(0, from: before, library: F.library, restBoard: nil).get()
        let board = try #require(restored.after.categories.first { $0.name == "Family" }?.id)
        // The board's category deleted: the library is as it was.
        let deleted = LibrarySnapshot(categories: restored.after.categories.filter { $0.id != board })
        #expect(deleted == F.library)

        let again = await RecoveryRestore.prepare(id: F.id(984), backup: backup, baseline: deleted)
        let alone = await RestoreChoices.planRecoveryPart(1, from: again, library: deleted, restBoard: board)
        #expect(alone == .failure(.rejected(.restBoardComesBackShort("Family"))))

        let first = try await RestoreChoices.planRecoveryPart(0, from: again, library: deleted, restBoard: board).get()
        #expect(first.changes.phrasesAdded == BackupRecovery.maximumPhrasesPerPart)
        #expect(first.after.categories.contains { $0.id == board })
        let second = try await RestoreChoices.planRecoveryPart(1, from: again, library: first.after, restBoard: board).get()
        #expect(second.changes.phrasesAdded == 1)
    }

    /// A part refused because it would grow a category past
    /// `LibraryRules.mostPhrasesInACategory` phrases stays refused once
    /// another part of that category has been added: an add only grows
    /// the category, so the part grows it past the limit again. The file's
    /// Family is the library's, holding six fewer than the limit, and comes
    /// in two parts: sixty-four phrases, refused, then six, which fit.
    /// Fails if another part's add could lift a full category's refusal,
    /// which `RecoveryPartOutcomes` relies on to keep such a part dimmed
    /// (`RestoreChoices.Refusal.standsAfterAnAdd`).
    @Test func aPartRefusedForAFullCategoryStaysRefusedOnceAnotherPartIsAdded() async throws {
        let most = LibraryRules.mostPhrasesInACategory
        let tail = 6
        let family = LibrarySnapshot.Category(
            id: F.id(410), name: "Family", symbolName: "person.2.fill", isEmergency: false,
            phrases: (0..<(most - tail)).map { .init(id: F.id(41_000 + $0), text: "Own \($0).") }
        )
        let library = LibrarySnapshot(categories: F.library.categories + [family])
        let source = LibrarySnapshot(categories: [
            .init(
                id: family.id, name: family.name, symbolName: family.symbolName, isEmergency: false,
                phrases: (0..<(BackupRecovery.maximumPhrasesPerPart + tail)).map { .init(id: F.id(42_000 + $0), text: "Family \($0).") }
            ),
            // Over the limit, so the file opens in parts.
            .init(
                id: F.basicsID, name: "Basics", symbolName: "star.fill", isEmergency: false,
                phrases: [.init(id: F.id(42_999), text: String(repeating: "a", count: MessageComposer.maximumLength + 1))]
            ),
        ])
        guard case .recovery(let backup) = try BackupCodec.contents(BackupCodecTests.uncheckedData(source)) else {
            Issue.record("Expected recovery for a phrase over the limit")
            return
        }
        #expect(backup.position(of: 1)?.firstPhraseNumber == BackupRecovery.maximumPhrasesPerPart + 1)
        #expect(backup.position(of: 1)?.lastPhraseNumber == BackupRecovery.maximumPhrasesPerPart + tail)

        let recovery = await RecoveryRestore.prepare(id: F.id(985), backup: backup, baseline: library)
        let full = await RestoreChoices.planRecoveryPart(0, from: recovery, library: library, restBoard: nil)
        #expect(full == .failure(.rejected(.categoryFull)))

        let fits = try await RestoreChoices.planRecoveryPart(1, from: recovery, library: library, restBoard: nil).get()
        #expect(fits.changes.phrasesAdded == tail)
        #expect(fits.after.categories.first { $0.id == family.id }?.phrases.count == most)

        let again = await RestoreChoices.planRecoveryPart(0, from: recovery, library: fits.after, restBoard: nil)
        #expect(again == .failure(.rejected(.categoryFull)))
        #expect(RestoreChoices.Refusal.rejected(.categoryFull).standsAfterAnAdd)
    }

    /// Fails if recovery's identities stop carrying the file's mark, if
    /// another file's or an ordinary identity carries it, or if two files
    /// that differ by one byte share a mark.
    @Test func recoveryMarksOnlyItsOwnFilesIdentities() throws {
        let backup = try #require(try Self.repeatingRecovery())
        let part = try backup.part(at: 0).snapshot
        #expect(backup.mark.isOn(part.categories[0].id))
        #expect(part.categories[0].phrases.allSatisfy { backup.mark.isOn($0.id) })
        #expect(!F.library.categories.flatMap(\.phrases).contains { backup.mark.isOn($0.id) })
        #expect(!backup.mark.isOn(UUID()))

        guard case .recovery(let changed) = try BackupCodec.contents(backup.originalData + Data(" ".utf8)) else {
            Issue.record("Expected recovery for the same file with a space after it")
            return
        }
        #expect(changed.mark != backup.mark)
        #expect(!part.categories[0].phrases.contains { changed.mark.isOn($0.id) })
    }

    /// A rejected part cannot introduce words the editor would refuse.
    @Test func recoveryRefusesAnOverlongPhraseAndLeavesTheFileAlone() async throws {
        var source = F.library
        let text = String(repeating: "x", count: MessageComposer.maximumLength + 1)
        source.categories[0].phrases[0].text = text
        let bytes = try BackupCodecTests.uncheckedData(source)
        guard case .recovery(let backup) = try BackupCodec.contents(bytes) else {
            Issue.record("Expected an overlong phrase to use recovery")
            return
        }
        let recovery = await RecoveryRestore.prepare(id: F.id(997), backup: backup, baseline: F.library)
        let planned = await RestoreChoices.planRecoveryPart(0, from: recovery, library: F.library, restBoard: nil)
        #expect(planned == .failure(.phraseTooLong))
        #expect(backup.originalData == bytes)
        for edit in [LibraryEdit.merge(source), .replace(source), .recover(source, mark: backup.mark)] {
            #expect(throws: LibraryEditRejection.phraseTooLong) {
                try edit.plan(in: F.library)
            }
        }
        #expect(choices(source).add == .refused(.rejected(.phraseTooLong)))
        #expect(choices(source).replace == .refused(.rejected(.phraseTooLong)))
        #expect(throws: LibraryEditRejection.phraseTooLong) {
            try LibraryRules.phraseText(text, in: F.basics, excluding: nil)
        }
        var editor = MessageComposer()
        #expect(editor.apply(.propose(text)).reachedLimit)
        #expect(editor.text.isEmpty)
    }

    /// Make clear the long words are already in the library and explain
    /// how to unblock Add. The incoming backup has only short phrases.
    @Test func addExplainsHowToFixAnExistingOverlongPhrase() throws {
        var library = F.library
        library.categories[0].phrases[0].text = String(repeating: "x", count: MessageComposer.maximumLength + 1)
        let choices = RestoreChoices(backup: F.library, library: library, starter: nil, restBoard: nil)
        #expect(choices.add == .refused(.rejected(.existingPhraseTooLongForRestore)))
        let message = try #require(choices.add.refusal?.message)
        #expect(message.contains("already in your library"))
        #expect(message.contains("Shorten"))
    }

    /// Every refusal has words of its own. Fails if one is empty or two
    /// read the same.
    @Test func everyRefusalHasItsOwnWords() {
        let refusals: [RestoreChoices.Refusal] = [
            .rejected(.homeNeedsThree), .rejected(.restBoardComesBackShort("Family")), .wouldRemoveOwnWords,
            .nameTooWide("Entertainment"), .categoryNameTooLong, .symbolNameTooLong,
            .nothingToAdd, .alreadyTheSame, .damagedBackup, .phraseTooLong,
        ]
        for refusal in refusals {
            #expect(!refusal.message.isEmpty)
        }
        #expect(Set(refusals.map(\.message)).count == refusals.count)
    }
}
