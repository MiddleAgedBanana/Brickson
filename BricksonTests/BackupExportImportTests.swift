import Foundation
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

    /// Fails if ShareLink export adopts revision 2's one-step caps and locks
    /// out a previously exportable 513-phrase category or 65-KiB phrase.
    @Test func exportKeepsTheOriginalVersionOneBoundary() throws {
        let longText = String(repeating: "x", count: BackupCodec.maximumFieldByteCount + 1_024)
        let library = LibrarySnapshot(categories: [
            .init(
                id: F.id(700),
                name: "Recovered",
                symbolName: "star.fill",
                isEmergency: false,
                phrases: (0...BackupCodec.maximumPhrasesPerCategory).map {
                    .init(id: F.id(10_000 + $0), text: $0 == 0 ? longText : "Recovered \($0).")
                }
            ),
        ])
        let file = BackupFile(library: library, madeOn: Date(timeIntervalSince1970: 0))
        let bytes = try BackupFile.bytes(of: file)
        #expect(bytes.count <= BackupCodec.maximumByteCount)
        guard case .recovery(let recovery) = try BackupCodec.contents(bytes) else {
            Issue.record("Expected the exported legacy-sized library to use recovery")
            return
        }
        #expect(recovery.originalData == bytes)
        #expect(recovery.phraseCount == BackupCodec.maximumPhrasesPerCategory + 1)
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

    /// Fails if a valid v1 file above the one-step limit is refused or fully
    /// decoded instead of opening its bounded recovery index off-main.
    @Test func aLargeBackupOpensForPagedRecovery() async throws {
        let category = LibrarySnapshot.Category(
            id: F.id(700),
            name: "Basics",
            symbolName: "star.fill",
            isEmergency: false,
            phrases: (0...BackupCodec.maximumPhrasesPerCategory).map {
                .init(id: F.id(10_000 + $0), text: "Recovered \($0).")
            }
        )
        let bytes = try BackupCodec.encode(LibrarySnapshot(categories: [category]))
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
        tooLong.name = String(repeating: "a ", count: 200)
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
                phrases: (0...BackupCodec.maximumPhrasesPerCategory).map {
                    .init(id: F.id(20_000 + $0), text: "Recovered \($0).")
                }
            ),
        ])
        let opened = try BackupCodec.contents(BackupCodec.encode(source))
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

    /// Fails if recovery shortens a phrase above the one-step field limit or
    /// refuses it merely because that one source field is large.
    @Test func recoveryKeepsAnOversizedPhraseWhole() async throws {
        let text = String(repeating: "x", count: BackupCodec.maximumFieldByteCount + 1_024)
        let source = LibrarySnapshot(categories: [
            .init(
                id: F.basicsID,
                name: "Basics",
                symbolName: "star.fill",
                isEmergency: false,
                phrases: [.init(id: F.id(30_000), text: text)]
            ),
        ])
        guard case .recovery(let backup) = try BackupCodec.contents(BackupCodec.encode(source)) else {
            Issue.record("Expected bounded recovery for the oversized phrase")
            return
        }
        let recovery = await RecoveryRestore.prepare(id: F.id(997), backup: backup, baseline: F.library)
        let planned = await RestoreChoices.planRecoveryPart(
            0,
            from: recovery,
            library: F.library,
            restBoard: nil
        )
        let plan = try planned.get()
        let restored = try #require(plan.after.categories.first { $0.id == F.basicsID }?.phrases.last?.text)
        #expect(Array(restored.utf8) == Array(text.utf8))
        let visible = HomePhraseLabel.visibleText(restored)
        #expect(visible.unicodeScalars.count == HomePhraseLabel.maximumScalarCount + 1)
        #expect(visible.hasSuffix("…"))
        #expect(HomePhraseLabel.visibleText("Please open the window.") == "Please open the window.")
        #expect(try BackupCodec.encode(plan.after).count <= BackupCodec.maximumByteCount)
    }

    /// Every refusal has words of its own. Fails if one is empty or two
    /// read the same.
    @Test func everyRefusalHasItsOwnWords() {
        let refusals: [RestoreChoices.Refusal] = [
            .rejected(.homeNeedsThree), .rejected(.restBoardComesBackShort("Family")), .wouldRemoveOwnWords,
            .nameTooWide("Entertainment"), .categoryNameTooLong, .symbolNameTooLong,
            .nothingToAdd, .alreadyTheSame, .damagedBackup,
        ]
        for refusal in refusals {
            #expect(!refusal.message.isEmpty)
        }
        #expect(Set(refusals.map(\.message)).count == refusals.count)
    }
}
