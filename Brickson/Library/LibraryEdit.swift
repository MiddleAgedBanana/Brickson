import Foundation

/// One change a family makes to the phrase library, as plain data.
///
/// `plan(in:starter:makeID:)` checks the change against the library and the
/// rules, and either refuses it with a reason or returns a `LibraryPlan`:
/// the library as it will be, what changes, and whether the family must be
/// asked first. Planning never touches the store; `LibraryEditor.apply`
/// writes a plan in one save, or nothing at all.
///
/// There is deliberately no case that sets or clears the emergency flag, so
/// no edit can create a second emergency category or remove the only one
/// (docs/DECISIONS.md, "The emergency category is always there").
nonisolated enum LibraryEdit: Equatable, Sendable {
    /// A new, empty category at the end of the list. Never an emergency one.
    case addCategory(name: String, symbolName: String)
    case renameCategory(UUID, name: String)
    case changeCategorySymbol(UUID, symbolName: String)
    /// Places the category just before another one, or at the end when
    /// `before` is nil. Placing it before itself, or where it already is,
    /// changes nothing, so a repeated activation is harmless.
    case moveCategory(UUID, before: UUID?)
    /// Deletes the category and every phrase in it, in one save.
    case deleteCategory(UUID)
    /// A new phrase at the end of a category.
    case addPhrase(text: String, category: UUID)
    case editPhrase(UUID, text: String)
    /// Places the phrase in `category`, just before another phrase there,
    /// or at the end when `before` is nil. As with categories, a repeat
    /// changes nothing.
    case movePhrase(UUID, category: UUID, before: UUID?)
    case deletePhrase(UUID)
    /// Adds what a backup has that the library lacks. Moves, renames and
    /// deletes nothing (`LibraryImport.merge`).
    case merge(LibrarySnapshot)
    /// Adds one bounded part of a larger v1 backup. `mark` begins the
    /// identities the file's recovery gives, so repeats split across parts
    /// are kept as one whole-file Add would keep them
    /// (`LibraryImport.recover`).
    case recover(LibrarySnapshot, mark: RecoveryMark)
    /// Makes the library match a backup (`LibraryImport.replace`).
    case replace(LibrarySnapshot)

    nonisolated enum Kind: CaseIterable, Sendable {
        case addCategory, renameCategory, changeCategorySymbol, moveCategory, deleteCategory
        case addPhrase, editPhrase, movePhrase, deletePhrase
        case merge, replace
    }

    var kind: Kind {
        switch self {
        case .addCategory: .addCategory
        case .renameCategory: .renameCategory
        case .changeCategorySymbol: .changeCategorySymbol
        case .moveCategory: .moveCategory
        case .deleteCategory: .deleteCategory
        case .addPhrase: .addPhrase
        case .editPhrase: .editPhrase
        case .movePhrase: .movePhrase
        case .deletePhrase: .deletePhrase
        case .merge, .recover: .merge
        case .replace: .replace
        }
    }
}

nonisolated extension LibraryEdit.Kind {
    /// Deletes, merges and replaces ask the family first, with a question
    /// built in the app (invariant 3). Adding, renaming and moving do not:
    /// they lose no words.
    var asksFirst: Bool {
        switch self {
        case .deleteCategory, .deletePhrase, .merge, .replace: true
        case .addCategory, .renameCategory, .changeCategorySymbol, .moveCategory,
             .addPhrase, .editPhrase, .movePhrase: false
        }
    }
}

/// A checked edit, ready for `LibraryEditor.apply`.
nonisolated struct LibraryPlan: Equatable, Sendable {
    let kind: LibraryEdit.Kind
    /// The library the plan was made from. `LibraryEditor.apply` refuses
    /// the plan if the store no longer matches it.
    let before: LibrarySnapshot
    /// The library as it will be after the edit.
    let after: LibrarySnapshot
    let changes: LibraryChanges
    /// True when a replace would remove words the person wrote that the
    /// backup does not have. Such a replace is refused. A safety-copy
    /// exception is not adopted and requires the owner's decision before
    /// implementation (docs/DECISIONS.md, "Replacing the library").
    let needsSafetyCopy: Bool
    /// What a merge or replace kept, skipped or renumbered; nil for other
    /// edits.
    let importReport: LibraryImportReport?

    var asksFirst: Bool { kind.asksFirst }
}

nonisolated extension LibraryPlan {
    /// Whether this plan gives two controls on Home a name they did not
    /// share before (`LibrarySnapshot.sharedNames`). A restore keeps a
    /// backup's words as they are, so it says so instead.
    var bringsASharedName: Bool {
        !after.sharedNames.subtracting(before.sharedNames).isEmpty
    }
}

nonisolated extension LibraryEdit {
    /// Checks this edit against `library` and returns the plan, or throws
    /// the reason it cannot be made. Nothing is written.
    ///
    /// - Parameters:
    ///   - starter: the bundled starter library. A replace compares against
    ///     it to tell the person's own words from untouched starter phrases;
    ///     without it, every word counts as the person's.
    ///   - restBoard: the everyday category Home's rest board shows
    ///     (`SetupRecord.restBoardCategory`), if one was chosen. Home shows
    ///     it whatever it holds, so, like Emergency, a board already under
    ///     four phrases is taken no farther under, and a board whose
    ///     category was deleted comes back with four or not at all.
    ///   - makeID: makes identities for new categories and phrases. Tests
    ///     pass a predictable one; the app uses random ones.
    func plan(
        in library: LibrarySnapshot,
        starter: LibrarySnapshot? = nil,
        restBoard: UUID? = nil,
        makeID: () -> UUID = { UUID() }
    ) throws(LibraryEditRejection) -> LibraryPlan {
        let checked = try check(in: library, starter: starter, restBoard: restBoard, makeID: makeID)
        return LibraryPlan(
            kind: kind,
            before: library,
            after: checked.after,
            changes: LibraryChanges(from: library, to: checked.after),
            needsSafetyCopy: checked.needsSafetyCopy,
            importReport: checked.importReport
        )
    }

    /// Why `plan` would refuse this edit on `library`, or nil where it
    /// would make it: the same checks, without counting what the edit
    /// changes (`LibraryChanges`), which compares every phrase of the two
    /// libraries. A screen asks this as it draws, to dim a control that
    /// would only be refused (`LibraryModel.refusal`), and in a library
    /// of long phrases the count was most of what held the phrase editor
    /// as it opened (docs/DECISIONS.md, "Large libraries stay responsive").
    /// Parameters as for `plan`.
    func rejection(
        in library: LibrarySnapshot,
        starter: LibrarySnapshot? = nil,
        restBoard: UUID? = nil
    ) -> LibraryEditRejection? {
        do {
            _ = try check(in: library, starter: starter, restBoard: restBoard, makeID: { UUID() })
            return nil
        } catch {
            return error
        }
    }

    /// The library after this edit, once every rule allows it.
    private struct Checked {
        let after: LibrarySnapshot
        let needsSafetyCopy: Bool
        let importReport: LibraryImportReport?
    }

    /// Every rule `plan` and `rejection` apply, and the library they leave.
    private func check(
        in library: LibrarySnapshot,
        starter: LibrarySnapshot?,
        restBoard: UUID?,
        makeID: () -> UUID
    ) throws(LibraryEditRejection) -> Checked {
        guard library.hasUniqueIDs else { throw .libraryNeedsRepair }
        var after = library
        var importReport: LibraryImportReport?
        var importSource: LibrarySnapshot?
        var needsSafetyCopy = false

        switch self {
        case let .addCategory(name, symbolName):
            let name = try LibraryRules.categoryName(name, isEmergency: false, in: library, excluding: nil)
            let symbolName = try LibraryRules.symbol(symbolName)
            var ids = LibraryIDs(library)
            after.categories.append(LibrarySnapshot.Category(
                id: ids.newCategoryID(makeID),
                name: name,
                symbolName: symbolName,
                isEmergency: false,
                phrases: []
            ))

        case let .renameCategory(id, name):
            guard let index = library.categoryIndex(of: id) else { throw .notFound }
            after.categories[index].name = try LibraryRules.categoryName(
                name,
                isEmergency: library.categories[index].isEmergency,
                in: library,
                excluding: id
            )

        case let .changeCategorySymbol(id, symbolName):
            guard let index = library.categoryIndex(of: id) else { throw .notFound }
            after.categories[index].symbolName = try LibraryRules.symbol(symbolName)

        case let .moveCategory(id, before: target):
            guard let index = library.categoryIndex(of: id) else { throw .notFound }
            if let target, library.categoryIndex(of: target) == nil { throw .notFound }
            guard target != id else { break }
            let category = after.categories.remove(at: index)
            let destination = target.flatMap(after.categoryIndex(of:)) ?? after.categories.endIndex
            after.categories.insert(category, at: destination)

        case let .deleteCategory(id):
            guard let index = library.categoryIndex(of: id) else { throw .notFound }
            guard !library.categories[index].isEmergency else { throw .emergencyCategoryCannotBeDeleted }
            after.categories.remove(at: index)

        case let .addPhrase(text, categoryID):
            guard let index = library.categoryIndex(of: categoryID) else { throw .notFound }
            let text = try LibraryRules.phraseText(text, in: library.categories[index], excluding: nil)
            try LibraryRules.checkSafetyControlName(text)
            var ids = LibraryIDs(library)
            after.categories[index].phrases.append(LibrarySnapshot.Phrase(id: ids.newPhraseID(makeID), text: text))

        case let .editPhrase(id, text):
            guard let location = library.location(ofPhrase: id) else { throw .notFound }
            let category = library.categories[location.category]
            let text = try LibraryRules.phraseText(text, in: category, excluding: id)
            try LibraryRules.checkSafetyControlName(text, replacing: category.phrases[location.phrase].text)
            after.categories[location.category].phrases[location.phrase].text = text

        case let .movePhrase(id, categoryID, before: target):
            guard let source = library.location(ofPhrase: id),
                  let destinationCategory = library.categoryIndex(of: categoryID) else { throw .notFound }
            if let target {
                guard library.categories[destinationCategory].phrases.contains(where: { $0.id == target }) else {
                    throw .notFound
                }
            }
            guard target != id else { break }
            let phrase = library.categories[source.category].phrases[source.phrase]
            if destinationCategory != source.category {
                // Moving must leave Emergency with something to say, even
                // when imported whitespace phrases remain. It must not put
                // a second copy of the same words in one category either.
                if library.categories[source.category].isEmergency,
                   !library.categories[source.category].phrases.contains(where: {
                       $0.id != id && !LibraryText.isBlank($0.text)
                   }) {
                    throw .emergencyCategoryNeedsAPhrase
                }
                try LibraryRules.checkPhraseIsAvailable(phrase.text, in: library.categories[destinationCategory], excluding: id)
            }
            after.categories[source.category].phrases.remove(at: source.phrase)
            let phrases = after.categories[destinationCategory].phrases
            let destination = target.flatMap { target in phrases.firstIndex { $0.id == target } } ?? phrases.endIndex
            after.categories[destinationCategory].phrases.insert(phrase, at: destination)

        case let .deletePhrase(id):
            guard let location = library.location(ofPhrase: id) else { throw .notFound }
            let category = library.categories[location.category]
            if category.isEmergency, !category.phrases.contains(where: {
                $0.id != id && !LibraryText.isBlank($0.text)
            }) {
                throw .emergencyCategoryNeedsAPhrase
            }
            after.categories[location.category].phrases.remove(at: location.phrase)

        case let .merge(incoming):
            importSource = incoming
            let merged = LibraryImport.merge(incoming, into: library, makeID: makeID)
            after = merged.library
            importReport = merged.report

        case let .recover(incoming, mark):
            importSource = incoming
            let merged = LibraryImport.recover(
                incoming,
                into: library,
                mark: mark,
                makeID: makeID
            )
            after = merged.library
            importReport = merged.report

        case let .replace(incoming):
            importSource = incoming
            let replaced = LibraryImport.replace(library, with: incoming, makeID: makeID)
            after = replaced.library
            importReport = replaced.report
            let ownWords = library.ownWords(comparedWith: starter)
            needsSafetyCopy = !ownWords.isEmpty && !after.contains(ownWords)
        }

        // Validate the complete result, including retained emergency words,
        // once for each import path before a plan can reach the store.
        if let importSource {
            do {
                _ = try BackupCodec.encode(after)
            } catch BackupEncodeError.phraseTooLong {
                throw importSource.hasOverlongPhrase ? .phraseTooLong : .existingPhraseTooLongForRestore
            } catch BackupEncodeError.categoryNameTooLong {
                throw importSource.hasOverlongCategoryName ? .categoryNameTooLong : .existingCategoryNameTooLongForRestore
            } catch BackupEncodeError.categoryTooFull {
                throw Self.growsACategoryPastTheLimit(from: library, to: after) ? .categoryFull : .existingCategoryFullForRestore
            } catch BackupEncodeError.symbolNameTooLong {
                // Restore refuses a file's own long picture name before it
                // plans (`RestoreChoices`), so one here is the library's.
                throw importSource.hasOverlongSymbolName ? .unknownSymbol : .existingSymbolNameTooLongForRestore
            } catch {
                throw .restoreExceedsResourceBudget
            }
        }

        // Backstops for every kind of edit, including any added later: no
        // edit may stop Emergency from working or empty the library, and
        // identities stay unique. An empty store is refilled with the
        // starter phrases at the next launch, so emptying a library (one
        // damaged so it has no emergency category, say) would put words
        // the person never chose in place of theirs.
        if library.keepsEmergencyWorking && !after.keepsEmergencyWorking {
            throw .emergencyCategoryNeedsAPhrase
        }
        if !library.categories.isEmpty && after.categories.isEmpty {
            throw .libraryNeedsACategory
        }
        // Home has a cell for four everyday categories and needs three
        // (docs/DECISIONS.md, "Three or four everyday categories"). An edit
        // may leave a library outside them only where it was already as
        // far out: one that crosses a bound, or takes a damaged or
        // hand-made store farther out, is refused, and any other edit is
        // made, so such a store can still be edited back. Import keeps
        // every word, so a backup that would do either is refused whole.
        let everydayBefore = library.everydayCategoryCount
        let everydayAfter = after.everydayCategoryCount
        if everydayAfter > LibraryRules.mostEverydayCategories && everydayAfter > everydayBefore {
            throw .homeHasRoomForFour
        }
        if everydayAfter < LibraryRules.fewestEverydayCategories && everydayAfter < everydayBefore {
            throw .homeNeedsThree
        }
        // Four phrases in every category (docs/DECISIONS.md, "Four phrases
        // in every category"): a category with fewer leaves empty cells in
        // Home's top row, where a resting look meets the controls above.
        // A new category starts with none and is dimmed on Home until it
        // has four, so for an everyday category only crossing the bound is
        // refused. Emergency and the rest board, which Home shows whatever
        // they hold, are also taken no farther under it, and the board is
        // never brought back under it.
        try Self.keepsFour(from: library, to: after, restBoard: restBoard)
        // At most 500 phrases in a category (docs/DECISIONS.md, "Large
        // libraries stay responsive"). A category already over it keeps
        // its words and may shrink, so only growth past it is refused.
        if Self.growsACategoryPastTheLimit(from: library, to: after) {
            throw .categoryFull
        }
        guard after.hasUniqueIDs else { throw .libraryNeedsRepair }

        return Checked(after: after, needsSafetyCopy: needsSafetyCopy, importReport: importReport)
    }
}

nonisolated extension LibraryEdit {
    /// Whether `after` has a category with more than
    /// `LibraryRules.mostPhrasesInACategory` phrases and more than the
    /// category with its identity had in `library`, or for an Emergency of
    /// a new identity, more than `library`'s Emergency had: Replace keeps
    /// the library's Emergency phrases under the file's Emergency when the
    /// file's has no words. A new everyday category had none.
    static func growsACategoryPastTheLimit(from library: LibrarySnapshot, to after: LibrarySnapshot) -> Bool {
        let most = LibraryRules.mostPhrasesInACategory
        guard after.categories.contains(where: { $0.phrases.count > most }) else { return false }
        let before = Dictionary(library.categories.map { ($0.id, $0.phrases.count) }, uniquingKeysWith: max)
        let emergency = library.categories.first(where: \.isEmergency)?.phrases.count ?? 0
        return after.categories.contains { category in
            let had = before[category.id] ?? (category.isEmergency ? emergency : 0)
            return category.phrases.count > most && category.phrases.count > had
        }
    }

    /// Refuses a change that takes a category, matched by identity (or
    /// Emergency, by its flag), from `LibraryRules.fewestPhrases` phrases
    /// or more to fewer; that takes Emergency, or the everyday category
    /// `restBoard` names, from fewer to fewer still; that brings that
    /// category back, where the library no longer has it, with fewer; or
    /// that leaves Home no everyday category to offer where it had one.
    static func keepsFour(
        from library: LibrarySnapshot,
        to after: LibrarySnapshot,
        restBoard: UUID?
    ) throws(LibraryEditRejection) {
        let fewest = LibraryRules.fewestPhrases
        if let before = library.categories.first(where: \.isEmergency)?.phrases.count,
           let now = after.categories.first(where: \.isEmergency)?.phrases.count,
           now < fewest, now < before {
            throw before >= fewest ? .emergencyKeepsFour : .emergencyShortOfFour
        }
        for category in after.categories where !category.isEmergency && category.phrases.count < fewest {
            guard let before = library.categories.first(where: { $0.id == category.id && !$0.isEmergency }) else {
                // New to the library, as a category added or a backup's is,
                // so Home dims it until it has four. The exception is the
                // board: deleting its category leaves the choice stored, and
                // a backup that brings it back under that identity makes it
                // the board again, which Home shows whatever it holds.
                if category.id == restBoard {
                    throw .restBoardComesBackShort(category.name)
                }
                continue
            }
            if before.phrases.count >= fewest {
                throw .categoryKeepsFour
            }
            if category.id == restBoard && category.phrases.count < before.phrases.count {
                throw .restBoardShortOfFour
            }
        }
        if library.offeredEverydayCategoryCount > 0 && after.offeredEverydayCategoryCount == 0 {
            throw .homeNeedsAFullCategory
        }
    }
}

/// The identities already in use, so new ones never collide.
nonisolated struct LibraryIDs {
    private(set) var categoryIDs: Set<UUID>
    private(set) var phraseIDs: Set<UUID>

    init(_ library: LibrarySnapshot) {
        categoryIDs = Set(library.categories.map(\.id))
        phraseIDs = Set(library.categories.flatMap { $0.phrases.map(\.id) })
    }

    /// `preferred` if no category uses it yet, otherwise a new one.
    mutating func categoryID(preferring preferred: UUID, _ makeID: () -> UUID) -> UUID {
        if categoryIDs.insert(preferred).inserted { return preferred }
        return newCategoryID(makeID)
    }

    mutating func newCategoryID(_ makeID: () -> UUID) -> UUID {
        var id = makeID()
        while !categoryIDs.insert(id).inserted { id = makeID() }
        return id
    }

    /// `preferred` if no phrase uses it yet, otherwise a new one.
    mutating func phraseID(preferring preferred: UUID, _ makeID: () -> UUID) -> UUID {
        if phraseIDs.insert(preferred).inserted { return preferred }
        return newPhraseID(makeID)
    }

    mutating func newPhraseID(_ makeID: () -> UUID) -> UUID {
        var id = makeID()
        while !phraseIDs.insert(id).inserted { id = makeID() }
        return id
    }
}
