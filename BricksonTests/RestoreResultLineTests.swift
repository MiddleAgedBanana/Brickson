import Testing
@testable import Brickson

/// A restore's result line lays out every sentence it can show before any
/// shows (`RestoreChoices.Refusal.resultLine`), so a refusal never makes it
/// taller and moves Add This Part, Previous Part or Next Part under a held
/// look.
struct RestoreResultLineTests {
    /// Fails if a case is left out of `LibraryEditRejection.examples`: this
    /// switch must name every case to build, and every case's number must
    /// come back.
    @Test func everyRejectionIsAnExample() {
        let numbers = LibraryEditRejection.examples().map(Self.number(of:))
        #expect(numbers.count == Self.rejectionCount)
        #expect(Set(numbers) == Set(0..<Self.rejectionCount))
    }

    /// Fails if a case is left out of `RestoreChoices.Refusal.examples`.
    @Test func everyRefusalIsAnExample() {
        let numbers = RestoreChoices.Refusal.examples().map(Self.number(of:))
        #expect(Set(numbers) == Set(0..<Self.refusalCount))
        #expect(numbers.count == Self.refusalCount - 1 + Self.rejectionCount)
    }

    /// Fails if a result line names a word from the backup, which the
    /// reserved sentences cannot hold, such as `.nameTooWide` returning
    /// its `message`.
    @Test func theResultLineNeverNamesAWordFromTheBackup() {
        let short = RestoreChoices.Refusal.examples(naming: "Al")
        let long = RestoreChoices.Refusal.examples(naming: "Grandchildren's afternoon visits and appointments")
        // The examples do name the word where a case has one, so this test
        // can fail.
        #expect(short.map(\.message) != long.map(\.message))
        #expect(short.map(\.resultLine) == long.map(\.resultLine))
        for refusal in short + long {
            #expect(RestoreChoices.Refusal.everyResultLine.contains(refusal.resultLine))
            #expect(!refusal.resultLine.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    /// A refusal that names nothing says the same on the line as beside a
    /// dimmed choice. Fails if `resultLine` rewords one of them.
    @Test func aRefusalThatNamesNothingKeepsItsWords() {
        let short = RestoreChoices.Refusal.examples(naming: "Al")
        let long = RestoreChoices.Refusal.examples(naming: "Grandchildren's visits")
        var unnamed = 0
        for (one, other) in zip(short, long) where one.message == other.message {
            #expect(one.resultLine == one.message)
            unnamed += 1
        }
        #expect(unnamed == short.count - 2)
    }

    /// A part whose words are all in the library says so of the part, not
    /// of the whole backup, whose other parts may still have words to add;
    /// every other refusal reads as on the one-step line. Fails if the
    /// part's sentence is the backup's, or is not reserved.
    @Test func aPartAlreadyAddedSaysSoOfThePart() {
        let part = RestoreChoices.Refusal.nothingToAdd.partResultLine
        #expect(part != RestoreChoices.Refusal.nothingToAdd.resultLine)
        #expect(part.contains("part"))
        #expect(RestoreChoices.Refusal.everyResultLine.contains(part))
        for refusal in RestoreChoices.Refusal.examples(naming: "Al") where refusal != .nothingToAdd {
            #expect(refusal.partResultLine == refusal.resultLine)
        }
    }

    /// The line says which way out to take, without the name.
    @Test func theRestBoardLineStillSaysWhatToDo() {
        let line = RestoreChoices.Refusal.rejected(.restBoardComesBackShort("Family")).resultLine
        #expect(!line.contains("Family"))
        #expect(line.contains("Set Up Step by Step"))
    }

    // MARK: Numbering every case

    private static let rejectionCount = 29

    private static func number(of rejection: LibraryEditRejection) -> Int {
        switch rejection {
        case .emptyName: 0
        case .categoryNameTooLong: 1
        case .emptyText: 2
        case .phraseTooLong: 3
        case .characterTooLarge: 4
        case .existingPhraseTooLongForRestore: 5
        case .existingCategoryNameTooLongForRestore: 6
        case .categoryFull: 7
        case .existingCategoryFullForRestore: 8
        case .duplicateCategoryName: 9
        case .duplicatePhrase: 10
        case .reservedCategoryName: 11
        case .phraseNamedLikeASafetyControl: 12
        case .unknownSymbol: 13
        case .emergencyCategoryCannotBeDeleted: 14
        case .emergencyCategoryNeedsAPhrase: 15
        case .libraryNeedsACategory: 16
        case .homeHasRoomForFour: 17
        case .homeNeedsThree: 18
        case .categoryKeepsFour: 19
        case .emergencyKeepsFour: 20
        case .homeNeedsAFullCategory: 21
        case .emergencyShortOfFour: 22
        case .restBoardShortOfFour: 23
        case .restBoardComesBackShort: 24
        case .notFound: 25
        case .libraryNeedsRepair: 26
        case .restoreExceedsResourceBudget: 27
        case .existingSymbolNameTooLongForRestore: 28
        }
    }

    private static let refusalCount = 9

    private static func number(of refusal: RestoreChoices.Refusal) -> Int {
        switch refusal {
        case .rejected: 0
        case .wouldRemoveOwnWords: 1
        case .nameTooWide: 2
        case .categoryNameTooLong: 3
        case .symbolNameTooLong: 4
        case .nothingToAdd: 5
        case .alreadyTheSame: 6
        case .damagedBackup: 7
        case .phraseTooLong: 8
        }
    }
}

/// The Library's line just above Restore from a Backup keeps room only for
/// short words (`LibraryBackupLines`), so the reserve above the control
/// stays near one Add line's height at every text size, and Restore sits
/// close to the screen's foot when the Library is scrolled to its end.
struct LibraryBackupLineTests {
    /// Fails if a longer line joins the Library's: a refusal's reason, the
    /// note on a shared name, or a read failure worded at length, such as
    /// "This backup was made by a newer version of the app. Update the
    /// app, then try again. Nothing was changed."
    @Test func noLineIsLongerThanTheLargestAdd() {
        let largest = LibraryRestoreWords.largestAdded
        #expect(LibraryBackupLines.every.contains(largest))
        for line in LibraryBackupLines.every {
            #expect(line.count <= largest.count, "\(line.count) characters")
        }
    }

    /// What a refusal or a shared name said is said only on the question,
    /// where it was shown and announced. A damaged file is the one reason
    /// both can give, since it can be found when the file opens or when a
    /// part is read. Fails if another of the question's lines comes back
    /// to the Library.
    @Test func theQuestionsOwnWordsStayOnTheQuestion() {
        let shared = LibraryBackupLines.every.filter(RestoreChoices.Refusal.everyResultLine.contains)
        #expect(shared == [BackupDecodeError.damaged.message])
        let note = LibraryRules.restoredSharedNameNote
        #expect(!LibraryBackupLines.every.contains { $0.contains(note) })
    }

    /// Every line the Library can be left with is laid out under it before
    /// any shows. Fails if one is dropped from `LibraryBackupLines.every`,
    /// which would let it make the line taller and move nothing, or move
    /// Restore, when it appears.
    @Test func everyLineTheLibraryCanShowIsReserved() {
        let reachable = Self.decodeErrors.filter(Self.reachesTheLibrary).map(\.message)
            + LibraryMessages.failures
            + [
                LibraryBackupLines.reading,
                LibraryBackupLines.checking,
                LibraryBackupLines.couldNotOpen,
                LibraryBackupLines.notRestored,
                LibraryBackupLines.partNotAdded,
                LibraryRestoreWords.replaced,
                LibraryRestoreWords.largestAdded,
            ]
        #expect(reachable.count == 15)
        for line in reachable {
            #expect(LibraryBackupLines.every.contains(line), "\(line.count) characters")
        }
    }

    /// A save the store refused keeps its own short reason on the Library;
    /// any other, which no restore reaches today (a replace that would need
    /// a safety copy is refused before it is saved), says only the outcome
    /// rather than words the line has no room kept for. Fails if
    /// `refusedSave` passes every reason through, or none.
    @Test func aRefusedSaveSaysOnlyWhatTheLineKeepsRoomFor() {
        for failure in LibraryMessages.failures {
            #expect(LibraryBackupLines.refusedSave(failure, outcome: LibraryBackupLines.notRestored) == failure)
        }
        let unreserved = LibraryEditError.safetyCopyRequired.message
        #expect(!LibraryBackupLines.every.contains(unreserved))
        #expect(LibraryBackupLines.refusedSave(unreserved, outcome: LibraryBackupLines.notRestored) == LibraryBackupLines.notRestored)
        #expect(LibraryBackupLines.refusedSave(unreserved, outcome: LibraryBackupLines.partNotAdded) == LibraryBackupLines.partNotAdded)
    }

    /// Every `BackupDecodeError`, each placed by the switch below.
    private static let decodeErrors: [BackupDecodeError] = [
        .tooLarge, .recoveryRequired, .categoryNameTooLong, .phraseTooLong,
        .unreadable, .notABackup, .newerVersion, .damaged,
    ]

    /// The failures a file can bring before any question opens: only
    /// `BackupReading` reaches the Library's line. `recoveryRequired` comes
    /// only from `BackupCodec.decode`, which the Library never calls, and
    /// the two that name something too long only from a recovery part,
    /// which the question reads. A new case fails to build here until it
    /// is placed, and is then listed above.
    private static func reachesTheLibrary(_ error: BackupDecodeError) -> Bool {
        switch error {
        case .tooLarge, .unreadable, .notABackup, .newerVersion, .damaged: true
        case .recoveryRequired, .categoryNameTooLong, .phraseTooLong: false
        }
    }
}
