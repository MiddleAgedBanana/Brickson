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
