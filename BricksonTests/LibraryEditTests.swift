import Foundation
import Testing
@testable import Brickson

/// The rules for changing a library, checked without a store. Each test
/// names the change that would make it fail.
struct LibraryEditTests {
    private typealias F = LibraryFixtures
    private let library = LibraryFixtures.library

    private func makePlan(_ edit: LibraryEdit, in library: LibrarySnapshot? = nil) throws -> LibraryPlan {
        let ids = SequentialIDs()
        return try edit.plan(in: library ?? self.library, makeID: ids.make)
    }

    /// `library` with Emergency down to its first phrase, as only a damaged
    /// or hand-made store can be: no edit takes Emergency farther under
    /// four ("Four phrases in every category").
    private var withOneEmergencyPhrase: LibrarySnapshot {
        var one = library
        one.categories[1].phrases.removeLast()
        return one
    }

    private func names(_ library: LibrarySnapshot) -> [String] {
        library.categories.map(\.name)
    }

    private func texts(_ library: LibrarySnapshot, _ categoryID: UUID) -> [String] {
        library.categories.first { $0.id == categoryID }?.phrases.map(\.text) ?? []
    }

    // MARK: Every kind

    /// Fails if a kind of edit is added whose sample changes nothing, or
    /// that the planner refuses on the library it is made in.
    @Test(arguments: LibraryEdit.Kind.allCases)
    func everyKindPlansAChange(kind: LibraryEdit.Kind) throws {
        let edit = F.sampleEdit(kind)
        #expect(edit.kind == kind)
        let plan = try makePlan(edit, in: F.sampleLibrary(kind))
        #expect(plan.kind == kind)
        #expect(plan.before == F.sampleLibrary(kind))
        #expect(!plan.changes.isEmpty)
        #expect(plan.after.keepsEmergencyWorking)
        #expect(plan.after.hasUniqueIDs)
    }

    /// Invariant 3: every delete, merge and replace asks first. Fails if a
    /// kind is moved to the wrong side.
    @Test func deletesMergesAndReplacesAskFirst() {
        let asking = Set(LibraryEdit.Kind.allCases.filter(\.asksFirst))
        #expect(asking == [.deleteCategory, .deletePhrase, .merge, .replace])
    }

    /// Fails if the planner stops checking identities before matching by
    /// them.
    @Test func aLibraryWithRepeatedIdentitiesCannotBeEdited() {
        var broken = library
        broken.categories[2].phrases.append(.init(id: F.id(101), text: "Copy."))
        #expect(throws: LibraryEditRejection.libraryNeedsRepair) {
            try makePlan(.addPhrase(text: "New.", category: F.needsID), in: broken)
        }
    }

    /// A screen dims a control that would only be refused by asking
    /// `rejection` as it draws, which skips counting what the edit changes
    /// (docs/DECISIONS.md, "Large libraries stay responsive"). Fails if
    /// `rejection` ever answers differently from `plan`: a check it skips,
    /// an answer of nil where `plan` refuses, or a refusal where `plan`
    /// would make the edit.
    @Test func aRejectionIsThePlansOwnAnswer() {
        var damaged = library
        damaged.categories[2].phrases.append(.init(id: F.id(101), text: "Copy."))
        let libraries = [library, F.libraryOfFour, withOneEmergencyPhrase, damaged]
        var answers: [LibraryEditRejection?] = []
        for library in libraries {
            let categories = library.categories.map(\.id)
            let phrases = library.categories.flatMap(\.phrases).map(\.id)
            var edits = categories.map(LibraryEdit.deleteCategory) + phrases.map(LibraryEdit.deletePhrase)
            edits += [.deleteCategory(F.id(999)), .deletePhrase(F.id(999))]
            edits += LibraryEdit.Kind.allCases.map(F.sampleEdit)
            edits += [
                .addCategory(name: "   ", symbolName: "star.fill"),
                .addPhrase(text: "", category: F.needsID),
                .renameCategory(F.emergencyID, name: ""),
                .movePhrase(F.id(201), category: F.needsID, before: nil),
            ]
            for restBoard in [nil] + categories {
                for edit in edits {
                    let planned: LibraryEditRejection?
                    do {
                        _ = try edit.plan(in: library, starter: F.library, restBoard: restBoard)
                        planned = nil
                    } catch {
                        planned = error
                    }
                    let rejection = edit.rejection(in: library, starter: F.library, restBoard: restBoard)
                    #expect(rejection == planned, "\(edit.kind) with rest board \(String(describing: restBoard))")
                    if !answers.contains(where: { $0 == planned }) { answers.append(planned) }
                }
            }
        }
        // The cases reach both answers, and several different refusals.
        #expect(answers.contains { $0 == nil })
        #expect(answers.count(where: { $0 != nil }) >= 5)
    }

    // MARK: Categories

    @Test func aNewCategoryGoesAtTheEndAndIsNeverAnEmergencyOne() throws {
        let plan = try makePlan(.addCategory(name: "  Family  ", symbolName: "person.2.fill"))

        #expect(names(plan.after) == ["Basics", "Emergency", "Needs", "Family"])
        let added = try #require(plan.after.categories.last)
        #expect(added.id == F.id(900))
        #expect(!added.isEmergency)
        #expect(added.phrases.isEmpty)
        #expect(plan.changes.categoriesAdded == 1)
        #expect(plan.changes.categoriesMoved == 0)
    }

    @Test func aCategoryNeedsAName() {
        #expect(throws: LibraryEditRejection.emptyName) {
            try makePlan(.addCategory(name: " \n ", symbolName: "star.fill"))
        }
    }

    /// Names that read and sound the same are one name. Fails if the
    /// comparison stops ignoring case, accents, spacing or punctuation.
    @Test(arguments: ["basics", "BASICS!", " Básics ", "Ba-sics", "Ｂａｓｉｃｓ"])
    func categoryNamesMustDiffer(name: String) {
        #expect(throws: LibraryEditRejection.duplicateCategoryName) {
            try makePlan(.addCategory(name: name, symbolName: "star.fill"))
        }
        #expect(throws: LibraryEditRejection.duplicateCategoryName) {
            try makePlan(.renameCategory(F.needsID, name: name))
        }
    }

    /// Standalone invisible decorations cannot make a second category
    /// with the same visible name. Fails if comparison keeps these blank
    /// Characters; neither validation nor import may rewrite their bytes.
    @Test(arguments: [
        ("Needs", "Needs\u{200B}"),
        ("Basics", "\u{2060}Basics\u{FEFF}"),
        ("Needs", "Ne\u{00AD}eds"),
        ("Basics", "Ba\u{0000}sics"),
        ("Needs", "Needs\u{0007}"),
        ("Basics", "Ba\u{FEFF}sics"),
    ])
    func standaloneBlankDecorationsDoNotMakeDistinctNames(base: String, decorated: String) throws {
        #expect(throws: LibraryEditRejection.duplicateCategoryName) {
            try makePlan(.addCategory(name: decorated, symbolName: "star.fill"))
        }
        let other = base == "Needs" ? F.basicsID : F.needsID
        #expect(throws: LibraryEditRejection.duplicateCategoryName) {
            try makePlan(.renameCategory(other, name: decorated))
        }
        // Keeping one's own name still succeeds. U+200B is already in
        // Foundation's whitespace set, so the existing edge trim removes it.
        let own = base == "Needs" ? F.needsID : F.basicsID
        let renamed = try makePlan(.renameCategory(own, name: decorated))
        let category = try #require(renamed.after.categories.first { $0.id == own })
        #expect(LibraryText.sameBytes(category.name, decorated == "Needs\u{200B}" ? base : decorated))
    }

    /// Name comparison never becomes a sanitizer, even when an import
    /// creates names the editor would consider duplicates. Fails if either
    /// edit storage or merge/Replace strips a standalone blank Character.
    @Test(arguments: ["\u{200B}", "\u{2060}", "\u{FEFF}", "\u{00AD}", "\u{0000}", "\u{0007}"])
    func comparisonOnlyDropsStandaloneBlankCharacters(blank: String) throws {
        let name = "New" + blank + " category"
        let added = try makePlan(.addCategory(name: name, symbolName: "star.fill"))
        #expect(LibraryText.sameBytes(try #require(added.after.categories.last).name, name))
        let importedName = "Needs" + blank
        // Two everyday categories, so a replace leaves the library no
        // farther under three ("Three or four everyday categories").
        let incoming = LibrarySnapshot(categories: [
            F.friends,
            .init(id: F.id(800), name: importedName, symbolName: "star.fill", isEmergency: false,
                  phrases: [.init(id: F.id(801), text: blank + "Words." + blank)]),
        ])
        for edit in [LibraryEdit.merge(incoming), .replace(incoming)] {
            let plan = try makePlan(edit)
            let category = try #require(plan.after.categories.first { LibraryText.sameBytes($0.name, importedName) })
            #expect(LibraryText.sameBytes(category.name, importedName))
            #expect(LibraryText.sameBytes(try #require(category.phrases.first).text, blank + "Words." + blank))
        }
    }

    /// Fails if stripping symbols collapses distinct emoji names, including
    /// composed sequences, into one empty or format-only comparison key.
    @Test(arguments: [
        ("😀", "🎉"), ("👩‍💻", "👩‍🚀"), ("☀️", "❄️"),
        ("👩‍💻", "👩💻"), ("می\u{200C}خواهم", "میخواهم"),
        ("क्\u{200D}ष", "क्\u{200C}ष"),
        ("\u{1F3F4}\u{E0067}\u{E0062}\u{E0065}\u{E006E}\u{E0067}\u{E007F}",
         "\u{1F3F4}\u{E0067}\u{E0062}\u{E0073}\u{E0063}\u{E0074}\u{E007F}"),
    ])
    func distinctSymbolCategoryNamesCanBeAdded(first: String, second: String) throws {
        let firstPlan = try makePlan(.addCategory(name: first, symbolName: "star.fill"))
        let secondPlan = try makePlan(
            .addCategory(name: second, symbolName: "star.fill"), in: firstPlan.after
        )
        #expect(names(secondPlan.after).suffix(2) == [first, second])
        #expect(secondPlan.after.hasUniqueIDs)
    }

    /// The same distinction must survive rename, not just category creation.
    /// Fails if rename still uses a symbol-stripping comparison.
    @Test(arguments: [
        ("😀", "🎉"), ("👩‍💻", "👩‍🚀"), ("☀️", "❄️"),
        ("👩‍💻", "👩💻"), ("می\u{200C}خواهم", "میخواهم"),
        ("क्\u{200D}ष", "क्\u{200C}ष"),
        ("\u{1F3F4}\u{E0067}\u{E0062}\u{E0065}\u{E006E}\u{E0067}\u{E007F}",
         "\u{1F3F4}\u{E0067}\u{E0062}\u{E0073}\u{E0063}\u{E0074}\u{E007F}"),
    ])
    func distinctSymbolCategoryNamesCanBeRenamed(first: String, second: String) throws {
        let firstPlan = try makePlan(.renameCategory(F.basicsID, name: first))
        let secondPlan = try makePlan(.renameCategory(F.needsID, name: second), in: firstPlan.after)
        #expect(names(secondPlan.after) == [first, "Emergency", second])
    }

    /// Fails if preserving symbols bypasses duplicate checks or prevents a
    /// category from keeping its own name.
    @Test(arguments: ["😀", "👩‍💻", "☀️"])
    func identicalSymbolCategoryNamesRemainDuplicates(name: String) throws {
        let firstPlan = try makePlan(.renameCategory(F.basicsID, name: name))
        #expect(throws: LibraryEditRejection.duplicateCategoryName) {
            try makePlan(.addCategory(name: name, symbolName: "star.fill"), in: firstPlan.after)
        }
        #expect(throws: LibraryEditRejection.duplicateCategoryName) {
            try makePlan(.renameCategory(F.needsID, name: name), in: firstPlan.after)
        }
        let unchanged = try makePlan(.renameCategory(F.basicsID, name: name), in: firstPlan.after)
        #expect(unchanged.after == firstPlan.after)
    }

    /// A category named like a Home control would be a second button with
    /// that name. Fails if validation omits an alternate input label,
    /// such as Again's Repeat alias or Get Attention's Help, or Stop, from
    /// either add or rename.
    @Test(arguments: ["Yes", "no.", "EMERGENCY", "Get attention", "help!", "Again!", "Repeat", "repeat!", "Stop.", "Stop Alert", "Settings", "Speak"])
    func homeControlNamesAreReserved(name: String) {
        #expect(throws: LibraryEditRejection.reservedCategoryName) {
            try makePlan(.addCategory(name: name, symbolName: "star.fill"))
        }
        #expect(throws: LibraryEditRejection.reservedCategoryName) {
            try makePlan(.renameCategory(F.needsID, name: name))
        }
    }

    /// Symbols must not disguise a fixed control or alias as a category.
    /// Fails if reservation uses the symbol-preserving category comparison.
    @Test(
        arguments: ["Yes", "No", "Emergency", "Again", "Repeat", "GetAttention", "Stop Alert", "Settings", "Speak"],
        ["😀", "👩‍💻", "☀️"]
    )
    func symbolDecoratedHomeControlNamesStayReserved(control: String, decoration: String) {
        let name = decoration + control + decoration
        #expect(throws: LibraryEditRejection.reservedCategoryName) {
            try makePlan(.addCategory(name: name, symbolName: "star.fill"))
        }
        #expect(throws: LibraryEditRejection.reservedCategoryName) {
            try makePlan(.renameCategory(F.needsID, name: name))
        }
    }

    /// The emergency category has no button of its own, so it keeps a name
    /// like "Emergency". Fails if the reserved names apply to it.
    @Test func theEmergencyCategoryMayBeNamedEmergency() throws {
        let plan = try makePlan(.renameCategory(F.emergencyID, name: "EMERGENCY"))
        #expect(plan.after.categories[1].name == "EMERGENCY")
    }

    @Test func aCategoryMayChangeItsOwnNamesCase() throws {
        let plan = try makePlan(.renameCategory(F.needsID, name: "NEEDS"))
        #expect(names(plan.after) == ["Basics", "Emergency", "NEEDS"])
        #expect(plan.changes.categoriesChanged == 1)
    }

    @Test func symbolsComeFromTheList() throws {
        #expect(throws: LibraryEditRejection.unknownSymbol) {
            try makePlan(.changeCategorySymbol(F.needsID, symbolName: "not.a.symbol"))
        }
        #expect(throws: LibraryEditRejection.unknownSymbol) {
            try makePlan(.addCategory(name: "Family", symbolName: "person.3.sequence.fill.badge.plus"))
        }
        let plan = try makePlan(.changeCategorySymbol(F.needsID, symbolName: "drop.fill"))
        #expect(plan.after.categories[2].symbolName == "drop.fill")
    }

    @Test func editsOfMissingItemsAreRefused() {
        let missing = F.id(999)
        let edits: [LibraryEdit] = [
            .renameCategory(missing, name: "X"),
            .changeCategorySymbol(missing, symbolName: "star.fill"),
            .moveCategory(missing, before: nil),
            .moveCategory(F.needsID, before: missing),
            .deleteCategory(missing),
            .addPhrase(text: "X.", category: missing),
            .editPhrase(missing, text: "X."),
            .movePhrase(missing, category: F.needsID, before: nil),
            .movePhrase(F.id(101), category: missing, before: nil),
            .movePhrase(F.id(101), category: F.needsID, before: F.id(102)),
            .deletePhrase(missing),
        ]
        for edit in edits {
            #expect(throws: LibraryEditRejection.notFound, "\(edit)") { try makePlan(edit) }
        }
    }

    // MARK: Moving

    @Test func aCategoryMovesBeforeAnotherOrToTheEnd() throws {
        let earlier = try makePlan(.moveCategory(F.needsID, before: F.basicsID))
        #expect(names(earlier.after) == ["Needs", "Basics", "Emergency"])

        let last = try makePlan(.moveCategory(F.basicsID, before: nil))
        #expect(names(last.after) == ["Emergency", "Needs", "Basics"])
    }

    /// A held look can repeat a move. Placing an item where it already is
    /// must change nothing, so the repeat is harmless (invariant 10). Fails
    /// if moves become relative ("one place earlier").
    @Test func repeatingAMoveChangesNothing() throws {
        let first = try makePlan(.moveCategory(F.needsID, before: F.basicsID))
        let again = try LibraryEdit.moveCategory(F.needsID, before: F.basicsID).plan(in: first.after)
        #expect(again.changes.isEmpty)
        #expect(again.after == first.after)

        let phrase = try makePlan(.movePhrase(F.id(103), category: F.basicsID, before: F.id(101)))
        let phraseAgain = try LibraryEdit.movePhrase(F.id(103), category: F.basicsID, before: F.id(101))
            .plan(in: phrase.after)
        #expect(phraseAgain.changes.isEmpty)
    }

    @Test func placingAnItemBeforeItselfChangesNothing() throws {
        #expect(try makePlan(.moveCategory(F.needsID, before: F.needsID)).changes.isEmpty)
        #expect(try makePlan(.movePhrase(F.id(102), category: F.basicsID, before: F.id(102))).changes.isEmpty)
    }

    @Test func aPhraseMovesWithinAndBetweenCategories() throws {
        let within = try makePlan(.movePhrase(F.id(103), category: F.basicsID, before: F.id(101)))
        #expect(texts(within.after, F.basicsID) == ["Goodbye.", "Hello.", "Thank you."])

        let between = try makePlan(.movePhrase(F.id(101), category: F.needsID, before: nil))
        #expect(texts(between.after, F.basicsID) == ["Thank you.", "Goodbye."])
        #expect(texts(between.after, F.needsID) == ["I'm thirsty.", "Hello."])
        #expect(between.after.location(ofPhrase: F.id(101))?.category == 2)
    }

    /// The stored words may predate today's length limit. Moving preserves
    /// every byte, while adding a second copy in the same category is refused.
    @Test func aLegacyLongPhraseMovesWithoutChangingItsWords() throws {
        var library = library
        let text = " " + String(repeating: "e\u{301}", count: MessageComposer.maximumLength + 1) + " "
        library.categories[0].phrases[0].text = text
        let move = LibraryEdit.movePhrase(F.id(101), category: F.needsID, before: nil)
        let moved = try makePlan(move, in: library).after
        let phrase = try #require(moved.categories[2].phrases.last)
        #expect(phrase.id == F.id(101))
        #expect(phrase.text.utf8.elementsEqual(text.utf8))

        library.categories[2].phrases.append(.init(id: F.id(302), text: LibraryText.trimmed(text)))
        #expect(throws: LibraryEditRejection.duplicatePhrase) {
            try makePlan(move, in: library)
        }
    }

    /// The editor never stores the surrounding spaces. They must not make
    /// an otherwise valid phrase cross the stored length limit.
    @Test func phraseLengthIsMeasuredAfterTrimming() throws {
        let text = String(repeating: "a", count: MessageComposer.maximumLength)
        let plan = try makePlan(.addPhrase(text: " " + text + " ", category: F.basicsID))
        #expect(plan.after.categories[0].phrases.last?.text == text)
    }

    @Test func aPhraseCannotMoveIntoACategoryThatAlreadySaysIt() {
        var library = library
        library.categories[2].phrases.append(.init(id: F.id(302), text: "hello."))
        #expect(throws: LibraryEditRejection.duplicatePhrase) {
            try makePlan(.movePhrase(F.id(101), category: F.needsID, before: nil), in: library)
        }
    }


    /// Fails if a non-rendering name or phrase can enter through the editor,
    /// including replacing Emergency's last words. No import is sanitized.
    @Test(arguments: [" \n\t", "\u{00A0}", "\u{2060}", "\u{FEFF}", "\u{200D}", "\u{FE0F}", "\u{034F}", "\u{E0100}", "\u{0000}", "\u{0007}", " \u{2060}\u{FE0F}\u{0000}\n"])
    func invisibleEditorInputIsBlank(blank: String) throws {
        #expect(throws: LibraryEditRejection.emptyName) {
            try makePlan(.addCategory(name: blank, symbolName: "star.fill"))
        }
        #expect(throws: LibraryEditRejection.emptyName) {
            try makePlan(.renameCategory(F.needsID, name: blank))
        }
        #expect(throws: LibraryEditRejection.emptyText) {
            try makePlan(.addPhrase(text: blank, category: F.basicsID))
        }
        #expect(throws: LibraryEditRejection.emptyText) {
            try makePlan(.editPhrase(F.id(101), text: blank))
        }
        let one = withOneEmergencyPhrase
        #expect(throws: LibraryEditRejection.emptyText) {
            try makePlan(.editPhrase(F.id(201), text: blank), in: one)
        }
    }

    /// Fails if the blank check strips meaningful joiners or variation
    /// selectors, or rejects all strings containing an invisible scalar.
    /// Each is also a category name, so none may be a Home control's name
    /// ("Help" is Get Attention's other name).
    @Test(arguments: ["\u{2060}Water.\u{FEFF}", "\u{0000}Water.\u{0000}", "می\u{200C}خواهم", "क्\u{200D}ष", "👩‍💻", "☀️", "\u{2060}e\u{0301}\u{FEFF}"])
    func meaningfulTextKeepsItsScalars(text: String) throws {
        #expect(!LibraryText.isBlank(text))
        let category = try makePlan(.addCategory(name: text, symbolName: "star.fill"))
        #expect(LibraryText.sameBytes(try #require(category.after.categories.last).name, text))
        let phrase = try makePlan(.addPhrase(text: text, category: F.basicsID))
        #expect(LibraryText.sameBytes(try #require(phrase.after.categories[0].phrases.last).text, text))
        let one = withOneEmergencyPhrase
        let edited = try makePlan(.editPhrase(F.id(201), text: text), in: one)
        #expect(edited.after.keepsEmergencyWorking)
        #expect(LibraryText.sameBytes(edited.after.categories[1].phrases[0].text, text))
    }

    // MARK: Phrases

    @Test func aNewPhraseIsTrimmedAndGoesAtTheEnd() throws {
        let plan = try makePlan(.addPhrase(text: "\tPlease. \n", category: F.basicsID))
        #expect(texts(plan.after, F.basicsID) == ["Hello.", "Thank you.", "Goodbye.", "Please."])
        #expect(plan.after.categories[0].phrases.last?.id == F.id(900))
        #expect(plan.changes.phrasesMoved == 0)
    }

    @Test func aPhraseNeedsWords() {
        #expect(throws: LibraryEditRejection.emptyText) {
            try makePlan(.addPhrase(text: "   ", category: F.basicsID))
        }
        #expect(throws: LibraryEditRejection.emptyText) {
            try makePlan(.editPhrase(F.id(101), text: "\n"))
        }
    }

    /// Case does not make a different phrase; punctuation does, because it
    /// changes how the words are said.
    @Test func phrasesInACategoryMustDiffer() throws {
        #expect(throws: LibraryEditRejection.duplicatePhrase) {
            try makePlan(.addPhrase(text: "hello.", category: F.basicsID))
        }
        #expect(throws: LibraryEditRejection.duplicatePhrase) {
            try makePlan(.editPhrase(F.id(102), text: "HELLO."))
        }
        _ = try makePlan(.addPhrase(text: "Hello!", category: F.basicsID))
        _ = try makePlan(.addPhrase(text: "Hello.", category: F.needsID))
        _ = try makePlan(.editPhrase(F.id(101), text: "HELLO."))
    }

    @Test func editingAPhraseKeepsItsIdentityAndPlace() throws {
        let plan = try makePlan(.editPhrase(F.id(102), text: "Thanks."))
        #expect(plan.after.categories[0].phrases[1] == .init(id: F.id(102), text: "Thanks."))
        #expect(plan.changes.phrasesChanged == 1)
        #expect(plan.changes.phrasesMoved == 0)
    }

    /// Deleting closes the gap, which moves every later phrase. The plan
    /// says so, for the screens that ask first.
    @Test func deletingAPhraseReportsThePhrasesThatShift() throws {
        let plan = try makePlan(.deletePhrase(F.id(101)))
        #expect(texts(plan.after, F.basicsID) == ["Thank you.", "Goodbye."])
        #expect(plan.changes.phrasesRemoved == 1)
        #expect(plan.changes.phrasesMoved == 2)
    }

    @Test func deletingACategoryDeletesItsPhrases() throws {
        let plan = try makePlan(.deleteCategory(F.basicsID), in: F.libraryOfFour)
        #expect(names(plan.after) == ["Emergency", "Needs", "Friends", "Trips"])
        #expect(plan.changes.categoriesRemoved == 1)
        #expect(plan.changes.phrasesRemoved == 3)
        #expect(plan.after.phraseCount == 5)
    }

    // MARK: Emergency (decision E1)

    /// Fails if the emergency category can be deleted: Home's Emergency
    /// control would have nothing to open.
    @Test func theEmergencyCategoryCannotBeDeleted() {
        #expect(throws: LibraryEditRejection.emergencyCategoryCannotBeDeleted) {
            try makePlan(.deleteCategory(F.emergencyID))
        }
    }

    @Test func theEmergencyCategoryKeepsItsLastPhrase() throws {
        let one = withOneEmergencyPhrase
        #expect(throws: LibraryEditRejection.emergencyCategoryNeedsAPhrase) {
            try LibraryEdit.deletePhrase(F.id(201)).plan(in: one)
        }
        #expect(throws: LibraryEditRejection.emergencyCategoryNeedsAPhrase) {
            try LibraryEdit.movePhrase(F.id(201), category: F.basicsID, before: nil).plan(in: one)
        }
        // Its words can still change, and it can still move within itself.
        _ = try LibraryEdit.editPhrase(F.id(201), text: "Help me.").plan(in: one)
        _ = try LibraryEdit.movePhrase(F.id(201), category: F.emergencyID, before: nil).plan(in: one)
    }

    /// Fails if an invisible imported phrase counts as something
    /// Emergency can say, even though its tile produces no speech.
    @Test(arguments: [" \n\t", "\u{00A0}", "\u{2060}", "\u{FEFF}", "\u{200D}", "\u{FE0F}", "\u{034F}", "\u{E0100}", "\u{0000}", "\u{0007}", " \u{2060}\u{FE0F}\u{0000}\n"])
    func emergencyNeedsWordsNotOnlyAStoredPhrase(blank: String) {
        var onlyBlank = library
        onlyBlank.categories[1].phrases = [.init(id: F.id(201), text: blank)]
        #expect(!onlyBlank.keepsEmergencyWorking)
    }

    /// Fails if an imported blank lets a delete or move remove Emergency's
    /// last phrase with words. Imports must still keep the blank's bytes.
    /// The backup gives Emergency five phrases, one with words, so that
    /// removing a blank leaves the four it keeps ("Four phrases in every
    /// category").
    @Test(arguments: [" \n\t", "\u{00A0}", "\u{2060}", "\u{FEFF}", "\u{200D}", "\u{FE0F}", "\u{034F}", "\u{E0100}", "\u{0000}", "\u{0007}", " \u{2060}\u{FE0F}\u{0000}\n"])
    func importedBlankCannotReplaceTheLastEmergencyWords(blank: String) throws {
        var backup = library
        backup.categories[1].phrases[1].text = blank
        backup.categories[1].phrases += (203...205).map { .init(id: F.id($0), text: blank) }
        let imported = try makePlan(.replace(backup)).after
        #expect(imported.keepsEmergencyWorking)
        #expect(imported.categories[1].phrases.count == 5)
        #expect(Array(imported.categories[1].phrases[1].text.utf8) == Array(blank.utf8))

        #expect(throws: LibraryEditRejection.emergencyCategoryNeedsAPhrase) {
            try makePlan(.deletePhrase(F.id(201)), in: imported)
        }
        #expect(throws: LibraryEditRejection.emergencyCategoryNeedsAPhrase) {
            try makePlan(.movePhrase(F.id(201), category: F.basicsID, before: nil), in: imported)
        }

        // Removing the blank, editing the words, and reordering within
        // Emergency all keep a reachable phrase with words.
        let removedBlank = try makePlan(.deletePhrase(F.id(202)), in: imported)
        #expect(texts(removedBlank.after, F.emergencyID) == ["I need help now.", blank, blank, blank])
        let edited = try makePlan(.editPhrase(F.id(201), text: "Help me."), in: imported)
        #expect(edited.after.keepsEmergencyWorking)
        let reordered = try makePlan(.movePhrase(F.id(201), category: F.emergencyID, before: nil), in: imported)
        #expect(reordered.after.keepsEmergencyWorking)
        #expect(Array(reordered.after.categories[1].phrases[0].text.utf8) == Array(blank.utf8))
    }

    /// A library that already broke the rule (from a damaged store) can
    /// still be edited, as long as the edit does not make it worse.
    /// An empty store is refilled with the starter phrases at the next
    /// launch. Fails if an edit can empty a library (one damaged so it has
    /// no emergency category), which would put starter words in place of
    /// the person's.
    @Test func noEditEmptiesTheLibrary() throws {
        let onlyBasics = LibrarySnapshot(categories: [F.basics])
        #expect(throws: LibraryEditRejection.libraryNeedsACategory) {
            try LibraryEdit.deleteCategory(F.basicsID).plan(in: onlyBasics)
        }
        #expect(throws: LibraryEditRejection.libraryNeedsACategory) {
            try LibraryEdit.replace(.empty).plan(in: onlyBasics)
        }
    }

    @Test func aLibraryWithoutEmergencyCanStillBeEdited() throws {
        let noEmergency = LibrarySnapshot(categories: [F.basics, F.needs])
        let plan = try makePlan(.addPhrase(text: "Please.", category: F.basicsID), in: noEmergency)
        #expect(plan.after.phraseCount == 5)
    }

    // MARK: Home's room for categories

    /// Emergency and `count` everyday categories, each with one phrase.
    /// Category ids are 1100, 1200…; each phrase's follows its category's.
    private func libraryWith(everyday count: Int, from first: Int = 1) -> LibrarySnapshot {
        LibrarySnapshot(categories: [F.emergency] + (first..<(first + count)).map(everyday))
    }

    private func everyday(_ number: Int) -> LibrarySnapshot.Category {
        LibrarySnapshot.Category(
            id: F.id(1000 + number * 100),
            name: "Category \(number)",
            symbolName: "star.fill",
            isEmergency: false,
            phrases: [.init(id: F.id(1001 + number * 100), text: "Phrase \(number).")]
        )
    }

    /// Home has a cell for four everyday categories (docs/DECISIONS.md,
    /// "Home's slot plan", *Open: a library with more than four everyday
    /// categories*). Fails if an add can make a fifth.
    @Test func aFifthEverydayCategoryIsRefused() throws {
        #expect(throws: LibraryEditRejection.homeHasRoomForFour) {
            try makePlan(.addCategory(name: "Family", symbolName: "person.2.fill"), in: libraryWith(everyday: 4))
        }
        let fourth = try makePlan(.addCategory(name: "Family", symbolName: "person.2.fill"), in: libraryWith(everyday: 3))
        #expect(fourth.after.categories.filter { !$0.isEmergency }.count == 4)
    }

    /// Import keeps every word, so a backup that would make a fifth is
    /// refused whole, never trimmed. Fails if merge or replace skips the
    /// rule, or applies it to categories the library already has.
    @Test func aBackupThatWouldMakeAFifthIsRefusedWhole() throws {
        #expect(throws: LibraryEditRejection.homeHasRoomForFour) {
            try makePlan(.merge(libraryWith(everyday: 1, from: 5)), in: libraryWith(everyday: 4))
        }
        #expect(throws: LibraryEditRejection.homeHasRoomForFour) {
            try makePlan(.merge(libraryWith(everyday: 2, from: 4)), in: libraryWith(everyday: 3))
        }
        #expect(throws: LibraryEditRejection.homeHasRoomForFour) {
            try makePlan(.replace(libraryWith(everyday: 5)), in: libraryWith(everyday: 4))
        }
        // The same categories again add nothing, and one more makes four.
        let again = try makePlan(.merge(libraryWith(everyday: 4)), in: libraryWith(everyday: 4))
        #expect(again.changes.isEmpty)
        let fourth = try makePlan(.merge(libraryWith(everyday: 1, from: 4)), in: libraryWith(everyday: 3))
        #expect(fourth.after.categories.count == 5)
    }

    /// Fewer than three everyday categories can leave Again, which speaks,
    /// nearest Stop's empty well (docs/DECISIONS.md, "Get Attention and
    /// Stop on Home", *Open: fewer than three everyday categories*). Fails
    /// if a delete or a replace can take a library below three.
    @Test func theThirdEverydayCategoryStays() throws {
        let three = libraryWith(everyday: 3)
        #expect(throws: LibraryEditRejection.homeNeedsThree) {
            try makePlan(.deleteCategory(F.id(1100)), in: three)
        }
        #expect(throws: LibraryEditRejection.homeNeedsThree) {
            try makePlan(.replace(libraryWith(everyday: 2)), in: three)
        }
        let fromFour = try makePlan(.deleteCategory(F.id(1100)), in: libraryWith(everyday: 4))
        #expect(fromFour.after.categories.filter { !$0.isEmergency }.count == 3)
        // Deleting its phrases leaves the category, so it is not refused.
        let emptied = try makePlan(.deletePhrase(F.id(1101)), in: three)
        #expect(emptied.after.categories.count == 4)
    }

    /// Only a damaged or hand-made store can be outside the bounds. It can
    /// still be edited, so the family can bring it back, by any edit that
    /// leaves it no farther out. Fails if the rule refuses one.
    @Test func aLibraryOutsideTheBoundsCanStillBeEdited() throws {
        let two = libraryWith(everyday: 2)
        let third = try makePlan(.addCategory(name: "Family", symbolName: "person.2.fill"), in: two)
        #expect(third.after.everydayCategoryCount == 3)
        _ = try makePlan(.addPhrase(text: "More.", category: F.id(1100)), in: two)
        _ = try makePlan(.renameCategory(F.id(1100), name: "First"), in: two)
        _ = try makePlan(.merge(libraryWith(everyday: 1, from: 3)), in: two)
        _ = try makePlan(.replace(libraryWith(everyday: 2, from: 3)), in: two)
        let six = libraryWith(everyday: 6)
        let fifth = try makePlan(.deleteCategory(F.id(1100)), in: six)
        #expect(fifth.after.everydayCategoryCount == 5)
        _ = try makePlan(.addPhrase(text: "More.", category: F.id(1600)), in: six)
        _ = try makePlan(.replace(libraryWith(everyday: 5)), in: six)
        _ = try makePlan(.replace(libraryWith(everyday: 6, from: 7)), in: six)
    }

    /// A library outside the bounds goes no farther out: one with more than
    /// four everyday categories gains none, and one with fewer than three
    /// loses none (docs/DECISIONS.md, "Three or four everyday categories").
    /// Fails if a delete, an add, a merge or a replace can take it farther
    /// out, or if crossing from one side to the other is allowed.
    @Test func aLibraryOutsideTheBoundsGoesNoFartherOut() throws {
        let two = libraryWith(everyday: 2)
        #expect(throws: LibraryEditRejection.homeNeedsThree) {
            try makePlan(.deleteCategory(F.id(1100)), in: two)
        }
        #expect(throws: LibraryEditRejection.homeNeedsThree) {
            try makePlan(.replace(libraryWith(everyday: 1)), in: two)
        }
        #expect(throws: LibraryEditRejection.homeNeedsThree) {
            try makePlan(.deleteCategory(F.id(1100)), in: libraryWith(everyday: 1))
        }
        let six = libraryWith(everyday: 6)
        #expect(throws: LibraryEditRejection.homeHasRoomForFour) {
            try makePlan(.addCategory(name: "Family", symbolName: "person.2.fill"), in: six)
        }
        #expect(throws: LibraryEditRejection.homeHasRoomForFour) {
            try makePlan(.merge(libraryWith(everyday: 1, from: 7)), in: six)
        }
        #expect(throws: LibraryEditRejection.homeHasRoomForFour) {
            try makePlan(.replace(libraryWith(everyday: 7)), in: six)
        }
        // Crossing from one side to the other is refused as before.
        #expect(throws: LibraryEditRejection.homeHasRoomForFour) {
            try makePlan(.replace(libraryWith(everyday: 5)), in: two)
        }
        #expect(throws: LibraryEditRejection.homeNeedsThree) {
            try makePlan(.replace(libraryWith(everyday: 2)), in: six)
        }
    }

    // MARK: Four phrases in every category

    /// A category numbered `number` holding `count` phrases; Emergency's
    /// where `isEmergency`. Ids 5000 + number × 100, its phrases' after it.
    private func category(_ number: Int, phrases count: Int, isEmergency: Bool = false) -> LibrarySnapshot.Category {
        LibrarySnapshot.Category(
            id: F.id(5000 + number * 100),
            name: isEmergency ? "Emergency" : "Full \(number)",
            symbolName: "star.fill",
            isEmergency: isEmergency,
            phrases: (0..<count).map { .init(id: F.id(5001 + number * 100 + $0), text: "Phrase \(number)-\($0).") }
        )
    }

    private func phraseID(_ number: Int, _ index: Int) -> UUID {
        F.id(5001 + number * 100 + index)
    }

    /// Emergency with `emergency` phrases, then everyday categories 1, 2…
    /// with `everyday` phrases each.
    private func library(emergency: Int, everyday: [Int]) -> LibrarySnapshot {
        LibrarySnapshot(categories: [category(0, phrases: emergency, isEmergency: true)]
            + everyday.enumerated().map { category($0.offset + 1, phrases: $0.element) })
    }

    /// The bound is the widest grid's columns (docs/DECISIONS.md, "Four
    /// phrases in every category"). Fails if the two drift apart.
    @Test func theFloorIsTheWidestGridsColumns() {
        #expect(LibraryRules.fewestPhrases == HomeLayout.mostColumns)
        #expect(LibraryRules.homeOffers(phrases: HomeLayout.mostColumns))
        #expect(!LibraryRules.homeOffers(phrases: HomeLayout.mostColumns - 1))
    }

    /// An everyday category with four phrases fills the grid's top row;
    /// with fewer, Home dims it. Fails if a delete, a move to another
    /// category or a replace can take one from four to three, or if a
    /// category with more than four cannot lose one.
    @Test func anEverydayCategoryWithFourKeepsFour() throws {
        let four = library(emergency: 6, everyday: [4, 6, 6])
        #expect(throws: LibraryEditRejection.categoryKeepsFour) {
            try makePlan(.deletePhrase(phraseID(1, 0)), in: four)
        }
        #expect(throws: LibraryEditRejection.categoryKeepsFour) {
            try makePlan(.movePhrase(phraseID(1, 3), category: F.id(5200), before: nil), in: four)
        }
        #expect(throws: LibraryEditRejection.categoryKeepsFour) {
            try makePlan(.replace(library(emergency: 6, everyday: [3, 6, 6])), in: four)
        }
        // Within the category, a move keeps its count.
        _ = try makePlan(.movePhrase(phraseID(1, 3), category: F.id(5100), before: phraseID(1, 0)), in: four)
        let five = library(emergency: 6, everyday: [5, 6, 6])
        let deleted = try makePlan(.deletePhrase(phraseID(1, 0)), in: five)
        #expect(deleted.after.categories[1].phrases.count == 4)
        let moved = try makePlan(.movePhrase(phraseID(1, 4), category: F.id(5200), before: nil), in: five)
        #expect(moved.after.categories[2].phrases.count == 7)
    }

    /// Emergency is never dimmed (invariant 2), so it keeps four too.
    /// Fails if a delete, a move out or a replace can take it from four to
    /// three, or if Emergency with more than four cannot lose one.
    @Test func emergencyWithFourKeepsFour() throws {
        let four = library(emergency: 4, everyday: [6, 6, 6])
        #expect(throws: LibraryEditRejection.emergencyKeepsFour) {
            try makePlan(.deletePhrase(phraseID(0, 0)), in: four)
        }
        #expect(throws: LibraryEditRejection.emergencyKeepsFour) {
            try makePlan(.movePhrase(phraseID(0, 0), category: F.id(5100), before: nil), in: four)
        }
        #expect(throws: LibraryEditRejection.emergencyKeepsFour) {
            try makePlan(.replace(library(emergency: 2, everyday: [6, 6, 6])), in: four)
        }
        let six = library(emergency: 6, everyday: [6, 6, 6])
        let deleted = try makePlan(.deletePhrase(phraseID(0, 0)), in: six)
        #expect(deleted.after.categories[0].phrases.count == 5)
    }

    /// An everyday category under four is dimmed on Home, so only crossing
    /// the bound is refused for it: a new category starts with none, and
    /// one that never reached four can still be edited, a phrase deleted
    /// included. Emergency, and a rest board, which Home shows whatever
    /// they hold, can still grow back. Fails if the rule refuses an edit
    /// that does not cross, or takes nothing farther under.
    @Test func aCategoryUnderFourCanStillBeEdited() throws {
        let short = library(emergency: 2, everyday: [3, 6, 6])
        let added = try makePlan(.addCategory(name: "Trips", symbolName: "car.fill"), in: short)
        #expect(added.after.categories.last?.phrases.isEmpty == true)
        _ = try makePlan(.deletePhrase(phraseID(1, 0)), in: short)
        _ = try makePlan(.movePhrase(phraseID(1, 0), category: F.id(5200), before: nil), in: short)
        let grown = try makePlan(.addPhrase(text: "One more.", category: F.id(5100)), in: short)
        #expect(grown.after.categories[1].phrases.count == 4)
        let emergencyGrown = try makePlan(.addPhrase(text: "Come now.", category: F.id(5000)), in: short)
        #expect(emergencyGrown.after.categories[0].phrases.count == 3)
        // A backup may bring a category with fewer: Home dims it.
        _ = try makePlan(.merge(LibrarySnapshot(categories: [category(4, phrases: 2)])), in: library(emergency: 6, everyday: [6, 6, 6]))
        // And a replace may bring one under its own identity, new here.
        let withNew = LibrarySnapshot(categories: library(emergency: 6, everyday: [6, 6, 6]).categories + [category(4, phrases: 1)])
        _ = try makePlan(.replace(withNew), in: library(emergency: 6, everyday: [6, 6, 6]))
    }

    /// Home never dims Emergency (invariant 2), so an Emergency already
    /// under four, which only a damaged or hand-made store holds, shows
    /// empty cells; no edit adds to them (docs/DECISIONS.md, "Four phrases
    /// in every category"). Fails if a delete, a move out or a replace can
    /// take it farther under, or if an edit that does not is refused.
    @Test func emergencyUnderFourGoesNoFartherUnder() throws {
        let three = library(emergency: 3, everyday: [6, 6, 6])
        #expect(throws: LibraryEditRejection.emergencyShortOfFour) {
            try makePlan(.deletePhrase(phraseID(0, 0)), in: three)
        }
        #expect(throws: LibraryEditRejection.emergencyShortOfFour) {
            try makePlan(.movePhrase(phraseID(0, 0), category: F.id(5100), before: nil), in: three)
        }
        #expect(throws: LibraryEditRejection.emergencyShortOfFour) {
            try makePlan(.replace(library(emergency: 2, everyday: [6, 6, 6])), in: three)
        }
        // Its words can change, its order too, and it can grow.
        _ = try makePlan(.editPhrase(phraseID(0, 0), text: "Help me."), in: three)
        _ = try makePlan(.movePhrase(phraseID(0, 2), category: F.id(5000), before: phraseID(0, 0)), in: three)
        let grown = try makePlan(.movePhrase(phraseID(1, 0), category: F.id(5000), before: nil), in: three)
        #expect(grown.after.categories[0].phrases.count == 4)
        // Its last phrase with words keeps its own reason.
        #expect(throws: LibraryEditRejection.emergencyCategoryNeedsAPhrase) {
            try makePlan(.deletePhrase(phraseID(0, 0)), in: library(emergency: 1, everyday: [6, 6, 6]))
        }
    }

    /// Home shows the rest board whatever it holds (docs/DECISIONS.md, "The
    /// late-stage profile"), so a board already under four, which only a
    /// damaged or hand-made store can hold, goes no farther under, as
    /// Emergency does. Fails if a delete, a move out or a replace can take
    /// the board farther under, if an edit that does not is refused, or if
    /// the rule reaches a category that is not the board.
    @Test func aShortRestBoardGoesNoFartherUnder() throws {
        let short = library(emergency: 6, everyday: [3, 6, 6, 6])
        let board = F.id(5100)
        func plan(_ edit: LibraryEdit, restBoard: UUID? = board) throws -> LibraryPlan {
            try edit.plan(in: short, restBoard: restBoard, makeID: SequentialIDs().make)
        }
        #expect(throws: LibraryEditRejection.restBoardShortOfFour) {
            try plan(.deletePhrase(phraseID(1, 0)))
        }
        #expect(throws: LibraryEditRejection.restBoardShortOfFour) {
            try plan(.movePhrase(phraseID(1, 0), category: F.id(5200), before: nil))
        }
        #expect(throws: LibraryEditRejection.restBoardShortOfFour) {
            try plan(.replace(library(emergency: 6, everyday: [2, 6, 6, 6])))
        }
        // Its words and order can change, and it can grow.
        _ = try plan(.editPhrase(phraseID(1, 0), text: "New words."))
        _ = try plan(.movePhrase(phraseID(1, 2), category: board, before: phraseID(1, 0)))
        let grown = try plan(.addPhrase(text: "One more.", category: board))
        #expect(grown.after.categories[1].phrases.count == 4)
        // Deleting the board is not refused: Home then shows every category.
        _ = try plan(.deleteCategory(board))
        // Another category under four is not the board, and with no board
        // this one is dimmed on Home like any other.
        _ = try plan(.deletePhrase(phraseID(1, 0)), restBoard: F.id(5200))
        _ = try plan(.deletePhrase(phraseID(1, 0)), restBoard: nil)
        // A board with four or more keeps four by the rule for every
        // category.
        #expect(throws: LibraryEditRejection.categoryKeepsFour) {
            try LibraryEdit.deletePhrase(phraseID(2, 0))
                .plan(in: library(emergency: 6, everyday: [3, 4, 6, 6]), restBoard: F.id(5200))
        }
    }

    /// Deleting the rest board's category leaves the choice stored
    /// (`SetupRecord.restBoardCategory`), and Home shows every category
    /// until a category with that identity is back. A backup that brings
    /// it back with fewer than four would make it a short board, so Add
    /// and Replace are refused whole, naming it. Fails if either can bring
    /// the board back short (none or three), if one that brings it back
    /// with four is refused, or if the rule reaches a category that is not
    /// the board.
    @Test func aRestBoardComesBackWithFourOrNotAtAll() throws {
        // Category 4 was the board, and has been deleted.
        let withoutBoard = library(emergency: 6, everyday: [6, 6, 6])
        let board = F.id(5400)
        func plan(_ edit: LibraryEdit, restBoard: UUID? = board) throws -> LibraryPlan {
            try edit.plan(in: withoutBoard, restBoard: restBoard, makeID: SequentialIDs().make)
        }
        for short in [0, 3] {
            // An older backup that held the board under its own identity.
            let backup = library(emergency: 6, everyday: [6, 6, 6, short])
            #expect(throws: LibraryEditRejection.restBoardComesBackShort("Full 4")) {
                try plan(.merge(backup))
            }
            #expect(throws: LibraryEditRejection.restBoardComesBackShort("Full 4")) {
                try plan(.replace(backup))
            }
            // With no board, or another one, it comes back as any short
            // category does, and Home dims it.
            _ = try plan(.merge(backup), restBoard: nil)
            _ = try plan(.replace(backup), restBoard: F.id(5100))
        }
        // With four it comes back as the board.
        let full = library(emergency: 6, everyday: [6, 6, 6, 4])
        let merged = try plan(.merge(full))
        #expect(merged.after.categories.last?.id == board)
        #expect(merged.after.categories.last?.phrases.count == 4)
        _ = try plan(.replace(full))
    }

    /// Home offers an everyday category only once it has four, so a
    /// library keeps one that does. Fails if deleting a category or a
    /// replace can leave none where there was one, or if a library that
    /// had none cannot be edited.
    @Test func homeKeepsOneCategoryToOffer() throws {
        let one = library(emergency: 6, everyday: [4, 2, 0, 1])
        #expect(throws: LibraryEditRejection.homeNeedsAFullCategory) {
            try makePlan(.deleteCategory(F.id(5100)), in: one)
        }
        #expect(throws: LibraryEditRejection.homeNeedsAFullCategory) {
            // New identities, as a backup from another library has, so no
            // category of `one` crosses the bound on its own.
            try makePlan(.replace(LibrarySnapshot(categories: [
                category(0, phrases: 6, isEmergency: true), category(6, phrases: 0), category(7, phrases: 2), category(8, phrases: 1),
            ])), in: one)
        }
        _ = try makePlan(.deleteCategory(F.id(5200)), in: one)
        let none = library(emergency: 6, everyday: [3, 2, 0, 1])
        _ = try makePlan(.deleteCategory(F.id(5100)), in: none)
    }
}

/// Bringing a backup into a library: `LibraryImport` through
/// `LibraryEdit.merge` and `.replace`. `library` has two everyday
/// categories, and no replace takes it to fewer ("Three or four everyday
/// categories"), so a backup replaced into it here brings at least two.
struct LibraryImportTests {
    private typealias F = LibraryFixtures
    private let library = LibraryFixtures.library

    private func merge(_ incoming: LibrarySnapshot, into library: LibrarySnapshot? = nil) throws -> LibraryPlan {
        let ids = SequentialIDs()
        return try LibraryEdit.merge(incoming).plan(in: library ?? self.library, makeID: ids.make)
    }

    private func replace(
        _ library: LibrarySnapshot? = nil,
        with incoming: LibrarySnapshot,
        starter: LibrarySnapshot? = nil
    ) throws -> LibraryPlan {
        let ids = SequentialIDs()
        return try LibraryEdit.replace(incoming).plan(in: library ?? self.library, starter: starter, makeID: ids.make)
    }

    private func texts(_ library: LibrarySnapshot, _ categoryID: UUID) -> [String] {
        library.categories.first { $0.id == categoryID }?.phrases.map(\.text) ?? []
    }

    // MARK: Merge

    /// Fails if merge stops skipping what is already there.
    @Test func mergingALibraryIntoItselfAddsNothing() throws {
        let plan = try merge(library)
        #expect(plan.changes.isEmpty)
        #expect(plan.importReport?.phrasesAlreadyThere == library.phraseCount)
    }

    /// Merge only ever adds. Fails if it sorts, inserts in the middle,
    /// renames or deletes.
    @Test func mergeMovesAndChangesNothingAlreadyThere() throws {
        let incoming = LibrarySnapshot(categories: [
            .init(id: F.id(400), name: "Family", symbolName: "person.2.fill", isEmergency: false, phrases: [
                .init(id: F.id(401), text: "Where is everyone?"),
            ]),
            .init(id: F.basicsID, name: "Basics", symbolName: "star.fill", isEmergency: false, phrases: [
                .init(id: F.id(104), text: "See you soon."),
                .init(id: F.id(101), text: "Hello."),
            ]),
        ])
        let plan = try merge(incoming)

        #expect(plan.after.categories.map(\.name) == ["Basics", "Emergency", "Needs", "Family"])
        #expect(texts(plan.after, F.basicsID) == ["Hello.", "Thank you.", "Goodbye.", "See you soon."])
        #expect(plan.changes.categoriesMoved == 0)
        #expect(plan.changes.categoriesChanged == 0)
        #expect(plan.changes.categoriesRemoved == 0)
        #expect(plan.changes.phrasesMoved == 0)
        #expect(plan.changes.phrasesChanged == 0)
        #expect(plan.changes.phrasesRemoved == 0)
        #expect(plan.changes.categoriesAdded == 1)
        #expect(plan.changes.phrasesAdded == 2)
    }

    /// A backup's category name is the person's words too. Fails if merge
    /// joins categories whose names differ, by identity or by a loose
    /// match, which would drop the backup's name.
    @Test func aCategoryWhoseNameDiffersIsAddedWithItsName() throws {
        let incoming = LibrarySnapshot(categories: [
            .init(id: F.basicsID, name: "Renamed elsewhere", symbolName: "star.fill", isEmergency: false, phrases: [
                .init(id: F.id(104), text: "See you soon."),
                .init(id: F.id(101), text: "Hello."),
            ]),
            .init(id: F.id(500), name: "needs!", symbolName: "drop.fill", isEmergency: false, phrases: [
                .init(id: F.id(501), text: "I'm hungry."),
            ]),
        ])
        let plan = try merge(incoming)

        #expect(plan.after.categories.map(\.name) == ["Basics", "Emergency", "Needs", "Renamed elsewhere", "needs!"])
        #expect(texts(plan.after, F.basicsID) == ["Hello.", "Thank you.", "Goodbye."])
        // The identity was taken, so the renamed category gets a new one;
        // "Hello." is already in the library and is not copied.
        #expect(plan.after.categories[3].id == F.id(900))
        #expect(plan.after.categories[3].phrases.map(\.text) == ["See you soon."])
        #expect(texts(plan.after, F.id(500)) == ["I'm hungry."])

        let twice = try LibraryEdit.merge(incoming).plan(in: plan.after, makeID: SequentialIDs(startingAt: 950).make)
        #expect(twice.changes.isEmpty)
    }

    /// A backup that says the same thing twice in one category keeps both
    /// tiles, the first time and every time. Fails if merge checks against
    /// what it has just added.
    @Test func aRepeatedPhraseInOneBackupCategoryIsKept() throws {
        let incoming = LibrarySnapshot(categories: [
            .init(id: F.id(400), name: "Family", symbolName: "person.2.fill", isEmergency: false, phrases: [
                .init(id: F.id(401), text: "Where is everyone?"),
                .init(id: F.id(402), text: "Where is everyone?"),
            ]),
        ])
        let plan = try merge(incoming)
        #expect(texts(plan.after, F.id(400)) == ["Where is everyone?", "Where is everyone?"])
        #expect(plan.after.categories.last?.phrases.map(\.id) == [F.id(401), F.id(402)])

        let replaced = try replace(with: LibrarySnapshot(categories: [F.emergency, F.needs] + incoming.categories))
        #expect(texts(replaced.after, F.id(400)) == ["Where is everyone?", "Where is everyone?"])

        let twice = try LibraryEdit.merge(incoming).plan(in: plan.after, makeID: SequentialIDs(startingAt: 950).make)
        #expect(twice.changes.isEmpty)
    }

    /// Fails if merge remembers phrases it has just added and skips a
    /// repeat that shares their identity (a hand-edited backup), instead
    /// of giving the repeat a new identity as replace does.
    @Test func aRepeatedIdentityInOneBackupIsKeptWithANewOne() throws {
        let incoming = LibrarySnapshot(categories: [
            .init(id: F.id(400), name: "Family", symbolName: "person.2.fill", isEmergency: false, phrases: [
                .init(id: F.id(401), text: "Where is everyone?"),
                .init(id: F.id(401), text: "Where is everyone?"),
            ]),
        ])
        let plan = try merge(incoming)
        #expect(texts(plan.after, F.id(400)) == ["Where is everyone?", "Where is everyone?"])
        #expect(plan.after.hasUniqueIDs)
        #expect(plan.importReport?.phrasesGivenNewIdentity == 1)

        let twice = try LibraryEdit.merge(incoming).plan(in: plan.after, makeID: SequentialIDs(startingAt: 950).make)
        #expect(twice.changes.isEmpty)
    }

    /// Fails if merging twice adds anything the first merge did not.
    @Test func mergingTwiceIsTheSameAsMergingOnce() throws {
        let incoming = LibrarySnapshot(categories: [
            .init(id: F.id(400), name: "Family", symbolName: "person.2.fill", isEmergency: false, phrases: [
                .init(id: F.id(401), text: "Where is everyone?"),
            ]),
            .init(id: F.basicsID, name: "Basics", symbolName: "star.fill", isEmergency: false, phrases: [
                // Same identity as "Hello.", different words.
                .init(id: F.id(101), text: "Hi there."),
            ]),
        ])
        let once = try merge(incoming)
        let twice = try LibraryEdit.merge(incoming).plan(in: once.after, makeID: SequentialIDs(startingAt: 950).make)

        #expect(twice.changes.isEmpty)
        #expect(twice.after == once.after)
    }

    /// A legacy-sized Add may exceed the first remediation's 128-phrase
    /// threshold. Fails if it is locked out, if a second Add grows it again,
    /// or if the accepted result cannot be exported and decoded losslessly.
    @Test func aLargeMergeRepeatsAndReopensSafely() throws {
        let incoming = LibrarySnapshot(categories: [
            .init(
                id: F.basicsID,
                name: "Basics",
                symbolName: "star.fill",
                isEmergency: false,
                phrases: (0..<200).map { index in
                    .init(id: F.id(10_000 + index), text: "Recovered phrase \(index).")
                }
            ),
        ])
        let once = try merge(incoming)
        #expect(once.after.categories[0].phrases.count == F.basics.phrases.count + 200)

        let twice = try LibraryEdit.merge(incoming).plan(
            in: once.after,
            makeID: SequentialIDs(startingAt: 20_000).make
        )
        #expect(twice.changes.isEmpty)
        #expect(twice.after == once.after)

        let exported = try BackupCodec.encode(once.after)
        let reopened = try BackupCodec.decode(exported)
        #expect(reopened == once.after)
        #expect(try BackupCodec.encode(reopened) == exported)
    }

    /// Each incoming category fits one-step restore, while byte-equal names
    /// merge both into Basics, which would then hold more than
    /// `LibraryRules.mostPhrasesInACategory` phrases. Fails if Add stops
    /// counting a category's phrases after names are matched, or refuses
    /// a merge that ends at the limit.
    @Test func aMergeThatFillsACategoryPastTheLimitIsRefusedWhole() throws {
        func incoming(_ counts: [Int]) -> LibrarySnapshot {
            LibrarySnapshot(categories: counts.enumerated().map { category, count in
                .init(
                    id: F.id(30_000 + category),
                    name: "Basics",
                    symbolName: "star.fill",
                    isEmergency: false,
                    phrases: (0..<count).map { phrase in
                        .init(
                            id: F.id(40_000 + category * 1_000 + phrase),
                            text: "Recovered \(category)-\(phrase)."
                        )
                    }
                )
            })
        }
        let most = LibraryRules.mostPhrasesInACategory
        let past = incoming([256, 256])
        #expect(try BackupCodec.decode(BackupCodec.encode(past)) == past)
        #expect(throws: LibraryEditRejection.categoryFull) {
            try LibraryEdit.merge(past).plan(in: library, makeID: SequentialIDs().make)
        }
        // Exactly the room left, split between the two: Basics ends at the
        // limit, and one phrase more is refused.
        let room = most - F.basics.phrases.count
        let plan = try LibraryEdit.merge(incoming([room / 2, room - room / 2])).plan(in: library, makeID: SequentialIDs().make)
        #expect(plan.after.categories[0].phrases.count == most)
        #expect(try BackupCodec.decode(BackupCodec.encode(plan.after)) == plan.after)
        #expect(throws: LibraryEditRejection.categoryFull) {
            try LibraryEdit.merge(incoming([room / 2, room - room / 2 + 1])).plan(in: library, makeID: SequentialIDs().make)
        }
    }

    /// Fails if Add can persist a result that no longer fits the original
    /// 8 MiB v1 export contract. The refusal is computed before any save.
    @Test func aMergeWhoseResultCannotBeReexportedIsRefusedWhole() throws {
        // Fill Needs to within one long ASCII phrase of 8 MiB with phrases
        // of 2,000 four-person families (50,000 bytes each), then 2,000-x
        // phrases, keeping every category at or under its phrase limit.
        // Each phrase of one kind encodes to the same number of bytes, so
        // the counts are worked out once instead of encoding again and again.
        let needs = try #require(library.categories.firstIndex { $0.id == F.needsID })
        let family = String(repeating: "👨‍👩‍👧‍👦", count: MessageComposer.maximumLength)
        let longest = String(repeating: "x", count: MessageComposer.maximumLength)
        func adding(_ texts: [String], from first: Int, to base: LibrarySnapshot) -> LibrarySnapshot {
            var grown = base
            grown.categories[needs].phrases += texts.enumerated().map { .init(id: F.id(first + $0), text: $1) }
            return grown
        }
        let base = try BackupCodec.encode(library).count
        let perFamily = try BackupCodec.encode(adding([family], from: 80_000, to: library)).count - base
        let perLongest = try BackupCodec.encode(adding([longest], from: 80_000, to: library)).count - base
        let families = (BackupCodec.maximumByteCount - base) / perFamily - 1
        let longOnes = (BackupCodec.maximumByteCount - base - families * perFamily) / perLongest
        let nearLimit = adding(
            Array(repeating: family, count: families) + Array(repeating: longest, count: longOnes),
            from: 80_000,
            to: library
        )
        let size = try BackupCodec.encode(nearLimit).count
        #expect(size <= BackupCodec.maximumByteCount)
        #expect(BackupCodec.maximumByteCount - size < perLongest)
        #expect(nearLimit.categories[needs].phrases.count <= LibraryRules.mostPhrasesInACategory)
        var category = F.basics
        category.phrases = (0..<8).map { index in
            .init(id: F.id(90_000 + index), text: String(repeating: "y", count: 1_990) + String(index))
        }
        let incoming = LibrarySnapshot(categories: [category])
        #expect(throws: LibraryEditRejection.restoreExceedsResourceBudget) {
            try LibraryEdit.merge(incoming).plan(in: nearLimit, makeID: SequentialIDs().make)
        }
    }

    /// The local phrase keeps its words and identity; the backup's words are
    /// added under a new identity. Fails if merge overwrites by identity.
    @Test func theSameIdentityWithDifferentWordsKeepsBoth() throws {
        let incoming = LibrarySnapshot(categories: [
            .init(id: F.basicsID, name: "Basics", symbolName: "star.fill", isEmergency: false, phrases: [
                .init(id: F.id(101), text: "Hi there."),
            ]),
        ])
        let plan = try merge(incoming)

        #expect(plan.after.categories[0].phrases.first == .init(id: F.id(101), text: "Hello."))
        #expect(plan.after.categories[0].phrases.last == .init(id: F.id(900), text: "Hi there."))
        #expect(plan.importReport?.phrasesGivenNewIdentity == 1)
    }

    /// Two devices each made a "Needs" category. Fails if merge matches by
    /// identity only.
    @Test func categoriesWithTheSameNameBecomeOne() throws {
        let incoming = LibrarySnapshot(categories: [
            .init(id: F.id(500), name: "Needs", symbolName: "drop.fill", isEmergency: false, phrases: [
                .init(id: F.id(501), text: "I'm hungry."),
            ]),
        ])
        let plan = try merge(incoming)

        #expect(plan.after.categories.count == 3)
        #expect(texts(plan.after, F.needsID) == ["I'm thirsty.", "I'm hungry."])
        #expect(plan.after.categories[2].name == "Needs")
    }

    /// Fails if a backup can bring a second emergency category, whose
    /// phrases Emergency could not reach.
    @Test func everyIncomingEmergencyCategoryFeedsTheOneEmergencyCategory() throws {
        let incoming = LibrarySnapshot(categories: [
            .init(id: F.id(600), name: "Urgent", symbolName: "star.fill", isEmergency: true, phrases: [
                .init(id: F.id(601), text: "Call the nurse."),
            ]),
            .init(id: F.id(700), name: "Emergency", symbolName: "star.fill", isEmergency: true, phrases: [
                .init(id: F.id(701), text: "I need help now."),
                .init(id: F.id(702), text: "Come quickly."),
            ]),
        ])
        let plan = try merge(incoming)

        #expect(plan.after.categories.filter(\.isEmergency).count == 1)
        #expect(texts(plan.after, F.emergencyID) == [
            "I need help now.", "Please come here.", "Call the nurse.", "Come quickly.",
        ])

        let intoNone = try merge(incoming, into: LibrarySnapshot(categories: [F.basics]))
        #expect(intoNone.after.categories.filter(\.isEmergency).count == 1)
        #expect(intoNone.after.keepsEmergencyWorking)
    }

    /// Import keeps a backup's words exactly. Fails if the editor's rules
    /// (trimming, reserved names, near-duplicates, the symbol list) leak
    /// into import.
    @Test(arguments: ["Yes", "Repeat", "  👩‍💻  ", "  🎉 \n"])
    func importKeepsWhatTheEditorWouldRefuse(categoryName: String) throws {
        let long = String(String(repeating: "Very long words. ", count: 400).prefix(MessageComposer.maximumLength))
        let incoming = LibrarySnapshot(categories: [
            .init(id: F.id(800), name: categoryName, symbolName: "no.such.symbol", isEmergency: false, phrases: [
                .init(id: F.id(801), text: "  spaced  "),
                .init(id: F.id(802), text: "hello."),
                .init(id: F.id(803), text: "Hello."),
                .init(id: F.id(804), text: long),
            ]),
        ])
        let plan = try merge(incoming)
        let added = try #require(plan.after.categories.last)

        #expect(LibraryText.sameBytes(added.name, categoryName))
        #expect(added.symbolName == "no.such.symbol")
        #expect(added.phrases.map(\.text) == ["  spaced  ", "hello.", "Hello.", long])
    }


    /// Fails if import applies editor validation or rewrites invisible
    /// category names or phrase text. Both merge and replace keep the bytes.
    @Test(arguments: [" \n\t", "\u{00A0}", "\u{2060}", "\u{FEFF}", "\u{200D}", "\u{FE0F}", "\u{034F}", "\u{E0100}", "\u{0000}", "\u{0007}", " \u{2060}\u{FE0F}\u{0000}\n"])
    func invisibleImportsKeepTheirBytes(blank: String) throws {
        let incoming = LibrarySnapshot(categories: [
            .init(id: F.id(800), name: blank, symbolName: "star.fill", isEmergency: false, phrases: [
                .init(id: F.id(801), text: blank),
            ]),
        ])
        let merged = try merge(incoming)
        let replaced = try replace(with: LibrarySnapshot(categories: [F.emergency, F.needs] + incoming.categories))
        for plan in [merged, replaced] {
            let category = try #require(plan.after.categories.last)
            #expect(LibraryText.sameBytes(category.name, blank))
            #expect(LibraryText.sameBytes(try #require(category.phrases.first).text, blank))
        }
    }

    /// Fails if invisible backup content prevents Replace from retaining
    /// the current Emergency words. The incoming invisible bytes stay too.
    @Test(arguments: [" \n\t", "\u{00A0}", "\u{2060}", "\u{FEFF}", "\u{200D}", "\u{FE0F}", "\u{034F}", "\u{E0100}", "\u{0000}", "\u{0007}", " \u{2060}\u{FE0F}\u{0000}\n"])
    func replaceKeepsEmergencyWordsAlongsideInvisibleBackupText(blank: String) throws {
        let incoming = LibrarySnapshot(categories: [
            .init(id: F.id(600), name: "Emergency", symbolName: "star.fill", isEmergency: true, phrases: [
                .init(id: F.id(601), text: blank),
            ]),
            F.basics,
            F.needs,
        ])
        let plan = try replace(with: incoming)
        #expect(plan.after.keepsEmergencyWorking)
        #expect(plan.importReport?.keptCurrentEmergencyPhrases == true)
        let emergency = try #require(plan.after.categories.first { $0.isEmergency })
        #expect(emergency.phrases.count == 3)
        #expect(LibraryText.sameBytes(try #require(emergency.phrases.first).text, blank))
        #expect(emergency.phrases.dropFirst().map(\.text) == F.emergency.phrases.map(\.text))
    }

    /// Only a phrase with no characters at all is skipped. Fails if import
    /// trims, so that spaces or line breaks someone kept are lost.
    @Test func onlyEmptyPhrasesAreSkipped() throws {
        let incoming = LibrarySnapshot(categories: [
            .init(id: F.basicsID, name: "Basics", symbolName: "star.fill", isEmergency: false, phrases: [
                .init(id: F.id(110), text: ""),
                .init(id: F.id(111), text: " \n\t"),
                .init(id: F.id(112), text: "Please."),
            ]),
        ])
        let plan = try merge(incoming)

        #expect(Array(texts(plan.after, F.basicsID).suffix(2)) == [" \n\t", "Please."])
        #expect(plan.changes.phrasesAdded == 2)
        #expect(plan.importReport?.emptyPhrasesSkipped == 1)
    }

    /// A phrase moved to another category here is the same phrase as in an
    /// older backup. Fails if merge copies it back.
    @Test func aPhraseMovedHereIsNotCopiedBack() throws {
        let moved = try LibraryEdit.movePhrase(F.id(101), category: F.needsID, before: nil).plan(in: library).after
        let plan = try merge(library, into: moved)
        #expect(plan.changes.isEmpty)
    }

    // MARK: Replace

    @Test func replaceMakesTheLibraryMatchTheBackup() throws {
        let incoming = LibrarySnapshot(categories: [F.needs, F.emergency, F.friends])
        let plan = try replace(with: incoming)

        #expect(plan.after == incoming)
        #expect(plan.changes.categoriesRemoved == 1)
        #expect(plan.asksFirst)
    }

    /// Replace keeps the backup's structure. Fails if it joins categories
    /// by name, as merge does, which would lose one of them.
    @Test func replaceKeepsCategoriesThatShareAName() throws {
        let twin = LibrarySnapshot.Category(id: F.id(400), name: "Needs", symbolName: "drop.fill", isEmergency: false, phrases: [
            .init(id: F.id(401), text: "I'm hungry."),
        ])
        let incoming = LibrarySnapshot(categories: [F.needs, twin, F.emergency])
        let plan = try replace(with: incoming)

        #expect(plan.after == incoming)
    }

    /// A repeated identity in a backup gets a new one, so nothing is lost
    /// and the store never holds two items with one identity.
    @Test func replaceRenumbersRepeatedIdentities() throws {
        let clash = LibrarySnapshot.Category(id: F.needsID, name: "More needs", symbolName: "drop.fill", isEmergency: false, phrases: [
            .init(id: F.id(301), text: "I'm hungry."),
        ])
        let plan = try replace(with: LibrarySnapshot(categories: [F.needs, clash, F.emergency]))

        #expect(plan.after.hasUniqueIDs)
        #expect(plan.after.categories.map(\.name) == ["Needs", "More needs", "Emergency"])
        #expect(plan.after.categories[1].phrases.map(\.text) == ["I'm hungry."])
        #expect(plan.importReport?.phrasesGivenNewIdentity == 1)
    }

    /// Invariant 7: a replace that would lose the person's words needs a
    /// safety copy first. Fails if the check is dropped or inverted.
    @Test func replacingThePersonsWordsNeedsASafetyCopy() throws {
        let incoming = LibrarySnapshot(categories: [F.emergency, F.friends, F.trips])
        #expect(try replace(with: incoming).needsSafetyCopy)
        // Compared with the starter library, untouched starter items are not
        // the person's words, but an edited one is.
        #expect(try !replace(with: incoming, starter: library).needsSafetyCopy)
        let edited = try LibraryEdit.editPhrase(F.id(101), text: "Hi.").plan(in: library).after
        #expect(try replace(edited, with: incoming, starter: library).needsSafetyCopy)
    }

    @Test func replacingNothingOrLosingNothingNeedsNoSafetyCopy() throws {
        let emptyLibrary = LibrarySnapshot(categories: [])
        #expect(try !replace(emptyLibrary, with: library).needsSafetyCopy)
        // A backup that holds every word in the library loses nothing.
        let bigger = LibrarySnapshot(categories: library.categories + [
            .init(id: F.id(400), name: "Family", symbolName: "person.2.fill", isEmergency: false, phrases: []),
        ])
        #expect(try !replace(with: bigger).needsSafetyCopy)
    }

    /// Fails if a replace can leave Emergency with nothing to open.
    @Test func replaceKeepsTheCurrentEmergencyPhrasesWhenTheBackupHasNone() throws {
        let noEmergency = LibrarySnapshot(categories: [F.needs, F.friends])
        let plan = try replace(with: noEmergency)
        #expect(plan.after.keepsEmergencyWorking)
        #expect(texts(plan.after, F.emergencyID) == ["I need help now.", "Please come here."])
        #expect(plan.importReport?.keptCurrentEmergencyPhrases == true)

        let blankEmergency = LibrarySnapshot(categories: [
            .init(id: F.id(800), name: "Emergency", symbolName: "star.fill", isEmergency: true, phrases: [
                .init(id: F.id(801), text: " "),
            ]),
            F.needs,
            F.friends,
        ])
        let blank = try replace(with: blankEmergency)
        #expect(blank.after.keepsEmergencyWorking)
        #expect(blank.after.categories.filter(\.isEmergency).first?.phrases.map(\.text)
            == [" ", "I need help now.", "Please come here."])

        // The backup has the current emergency phrases, with the same
        // identities, in an ordinary category. They are still kept in
        // Emergency, under new identities.
        let elsewhere = LibrarySnapshot(categories: [
            .init(id: F.id(400), name: "Saved", symbolName: "star.fill", isEmergency: false, phrases: F.emergency.phrases),
            F.friends,
        ])
        let moved = try replace(with: elsewhere)
        #expect(moved.after.hasUniqueIDs)
        #expect(moved.after.categories.filter(\.isEmergency).first?.phrases.map(\.text)
            == ["I need help now.", "Please come here."])
        #expect(texts(moved.after, F.id(400)) == ["I need help now.", "Please come here."])
    }
}
