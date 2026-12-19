import Foundation

/// The rules a family's edits must follow (docs/DECISIONS.md, "Editing the
/// library"). They apply to edits made in the editor only. Import keeps a
/// backup's words exactly as they are (invariant 7), so none of these
/// rules apply to it.
nonisolated enum LibraryRules {
    /// The pictures a family can choose for a category. `LibraryRulesTests`
    /// checks that each one exists, because a misspelled SF Symbol name
    /// draws nothing at all, with no error.
    static let symbolChoices: [String] = [
        "square.grid.2x2.fill",
        "bubble.left.and.bubble.right.fill",
        "text.bubble.fill",
        "exclamationmark.triangle.fill",
        "hand.raised.fill",
        "hand.thumbsup.fill",
        "heart.fill",
        "star.fill",
        "face.smiling",
        "person.fill",
        "person.2.fill",
        "house.fill",
        "bed.double.fill",
        "fork.knife",
        "cup.and.saucer.fill",
        "drop.fill",
        "pills.fill",
        "cross.case.fill",
        "figure.walk",
        "car.fill",
        "phone.fill",
        "tv.fill",
        "music.note",
        "book.fill",
        "gamecontroller.fill",
        "sun.max.fill",
        "leaf.fill",
        "pawprint.fill",
        "gift.fill",
        "calendar",
        "clock.fill",
        "questionmark.circle.fill",
    ]

    /// The picture a new category starts with.
    static let newCategorySymbol = "square.grid.2x2.fill"

    /// Home has a cell for four everyday categories (`HomeLayout.categoryCapacity`)
    /// and needs three, or Again can be nearest Stop's empty well
    /// (docs/DECISIONS.md, "Three or four everyday categories").
    static let mostEverydayCategories = HomeLayout.categoryCapacity
    static let fewestEverydayCategories = 3

    /// The most phrases a category holds. Home's grid, a category's screen
    /// and the Move question each lay out one category, so this bounds
    /// what any screen lays out, and with four everyday categories and
    /// Emergency it bounds a library at 2,500 phrases (docs/DECISIONS.md,
    /// "Large libraries stay responsive"). A category that already has more
    /// keeps every phrase and may shrink, but never grow.
    static let mostPhrasesInACategory = 500

    /// The most tiles or rows a list lays out all at once. A longer list,
    /// such as a category grown far past a communication board, does not:
    /// Home's grid lays out only the rows that scroll into view, and
    /// Settings shows a category's phrases and the Move question's places
    /// this many at a time (`LibraryPages`; docs/DECISIONS.md, "Large
    /// libraries stay responsive" and "Long lists show a page at a time").
    /// At this many or fewer the eager stacks stay, whose accessibility
    /// audits pass at the largest text sizes where a lazy stack's did not
    /// (docs/log/2026-10-21-ui-test-diagnosis.md).
    static let mostEagerRows = 64

    /// The fewest phrases a category holds for Home to show it: as many as
    /// the widest phrase grid has columns, so the grid's top row is always
    /// full and no empty cell borders the controls above it, where a
    /// resting look would meet them (docs/DECISIONS.md, "Four phrases in
    /// every category"). Every phrase counts, words or not: each takes a
    /// cell.
    static let fewestPhrases = HomeLayout.mostColumns

    /// Whether Home offers a category holding `phrases` phrases: an
    /// everyday one with fewer is dimmed in its place, so it cannot show.
    static func homeOffers(phrases: Int) -> Bool {
        phrases >= fewestPhrases
    }

    /// What a category's screen in the Library says while `category` has
    /// fewer than `fewestPhrases` phrases, so the family knows why Home
    /// dims it, or why Emergency shows empty spaces, and how many to add.
    /// Nil once it has enough.
    static func shortNote(for category: LibrarySnapshot.Category) -> String? {
        let missing = fewestPhrases - category.phrases.count
        guard missing > 0 else { return nil }
        return category.isEmergency
            ? String(localized: "Emergency should have at least four phrases, so Home never shows it with empty spaces. Add \(missing) more.")
            : String(localized: "Home shows “\(category.name)” once it has four phrases. Until then it is dimmed there. Add \(missing) more.")
    }

    /// Names of controls on Home and on the family screens' safety bar. A
    /// category with one of these names would be a second button with the
    /// same name, which Voice Control ("Tap Yes") and VoiceOver cannot tell
    /// apart. Read every name directly from Home, including aliases such
    /// as Repeat for Again, so the editor cannot drift from the controls.
    static var reservedCategoryNames: [String] {
        (HomeControlNames.fixed + HomeControlNames.wells).flatMap(\.inputLabels) + [
            String(localized: "Speak"),
        ]
    }

    /// Symbols must not disguise a Home control name. Reuse Home's spoken
    /// form and keep the existing space-insensitive reservation, so neither
    /// "Yes😀" nor "GetAttention" becomes a category button.
    private static func reservedCategoryNameKey(_ name: String) -> String {
        HomeControlNames.spokenForm(name).filter { !$0.isWhitespace }
    }

    /// Refuses words that would give a phrase the name of a control one
    /// activation away from every Home state (`HomeControlNames`), compared
    /// as Voice Control hears them. `current` is the phrase's stored text
    /// when it is being edited: a phrase a backup brought with such a name
    /// can keep it, as only an edit that gives one a name is refused.
    static func checkSafetyControlName(_ proposed: String, replacing current: String? = nil) throws(LibraryEditRejection) {
        guard let name = safetyControlName(in: proposed), current.flatMap(safetyControlName(in:)) != name else { return }
        throw .phraseNamedLikeASafetyControl
    }

    /// The name of a control one activation away that `text` is said as,
    /// or nil. Word breaks count, so "Y E S" is not "Yes"; a name run
    /// together, "GetAttention", is still the control's.
    private static func safetyControlName(in text: String) -> String? {
        let form = HomeControlNames.spokenForm(text)
        let names = HomeControlNames.oneActivationAway.flatMap(\.inputLabels).map(HomeControlNames.spokenForm)
        return names.first { $0 == form || (!form.contains(" ") && reservedCategoryNameKey($0) == form) }
    }

    /// What the Library adds where saved words are too wide for Home's
    /// narrowest phrase buttons (docs/DECISIONS.md, "Words wider than
    /// Home's narrowest buttons").
    static var wideWordNote: String {
        String(localized: "A word in it is wider than Home's narrowest phrase buttons, so on the narrowest screens it can wrap onto a second line.")
    }

    /// What the Library adds where saved words are a name another control
    /// on Home answers to (docs/DECISIONS.md, "Phrases named like Home's
    /// controls"). "May": Stop, Speak, Clear and Put Back show only some of
    /// the time, and what Voice Control does is a device check.
    static var sharedNameNote: String {
        String(localized: "Another button on Home answers to these words too, so Voice Control may ask which one is meant.")
    }

    /// The same, after a restore, whose words were not typed here.
    static var restoredSharedNameNote: String {
        String(localized: "Another button on Home answers to some of these words too, so Voice Control may ask which one is meant.")
    }

    /// A line kept for what Save did: `opening`, then each note that
    /// applies, in whole sentences.
    static func savedLine(_ opening: String, isWide: Bool = false, sharesAName: Bool) -> String {
        ([opening] + (isWide ? [wideWordNote] : []) + (sharesAName ? [sharedNameNote] : [])).joined(separator: " ")
    }

    /// Every line Save can leave on Edit Phrase, for the line to keep the
    /// tallest one's height: rows sit under it (`LibraryResultLine`).
    static var savedPhraseLines: [String] {
        let saved = String(localized: "Saved.")
        return [false, true].flatMap { isWide in
            [false, true].map { savedLine(saved, isWide: isWide, sharesAName: $0) }
        }
    }

    /// Bounds the amount of text a category can give to Home's font checks.
    static let maximumCategoryNameScalars = 256

    static func categoryNameFits(_ name: String) -> Bool {
        name.unicodeScalars.prefix(maximumCategoryNameScalars + 1).count <= maximumCategoryNameScalars
    }

    /// Whether a category's picture name is short enough to read safely
    /// from a backup, the same bound as a name's. Every picture offered is
    /// far shorter; only a library saved before restore checked it can
    /// hold a longer one. The writer and the restore check share this, so
    /// a backup Brickson writes always opens.
    static func symbolNameFits(_ symbolName: String) -> Bool {
        symbolName.unicodeScalars.prefix(maximumCategoryNameScalars + 1).count <= maximumCategoryNameScalars
    }

    /// The name to store for a category, or why it cannot be used.
    /// `excluding` is the category being renamed, which may keep its own name.
    static func categoryName(
        _ proposed: String,
        isEmergency: Bool,
        in library: LibrarySnapshot,
        excluding id: UUID?
    ) throws(LibraryEditRejection) -> String {
        let name = LibraryText.trimmed(proposed)
        guard categoryNameFits(name) else { throw .categoryNameTooLong }
        guard !LibraryText.isBlank(name) else { throw .emptyName }
        let key = LibraryText.nameKey(name)
        // The emergency category has no button of its own: the Emergency
        // control opens it. So it may keep a name like "Emergency".
        if !isEmergency {
            let reserved = Set(reservedCategoryNames.map(reservedCategoryNameKey))
            guard !reserved.contains(reservedCategoryNameKey(name)) else { throw .reservedCategoryName }
        }
        let taken = library.categories.contains { other in
            other.id != id && LibraryText.nameKey(other.name) == key
        }
        guard !taken else { throw .duplicateCategoryName }
        return name
    }

    /// The text to store for a phrase, or why it cannot be used.
    /// `excluding` is the phrase being edited, which may keep its own words.
    static func phraseText(
        _ proposed: String,
        in category: LibrarySnapshot.Category,
        excluding id: UUID?
    ) throws(LibraryEditRejection) -> String {
        let text = LibraryText.trimmed(proposed)
        guard MessageComposer.fits(text) else {
            // Typing refuses both, so only an older phrase being saved
            // again can hold an oversized character.
            throw MessageComposer.fits(text.filter { !MessageComposer.isOversized($0) })
                ? .characterTooLarge : .phraseTooLong
        }
        try checkPhraseIsAvailable(text, in: category, excluding: id)
        return text
    }

    /// Moving a stored phrase preserves its bytes and uses the same blank
    /// and duplicate checks as editing, even for older over-limit words.
    static func checkPhraseIsAvailable(
        _ text: String,
        in category: LibrarySnapshot.Category,
        excluding id: UUID?
    ) throws(LibraryEditRejection) {
        guard !LibraryText.isBlank(text) else { throw .emptyText }
        let key = LibraryText.phraseKey(text)
        let taken = category.phrases.contains { other in
            other.id != id && LibraryText.phraseKey(other.text) == key
        }
        guard !taken else { throw .duplicatePhrase }
    }

    static func symbol(_ symbolName: String) throws(LibraryEditRejection) -> String {
        guard symbolChoices.contains(symbolName) else { throw .unknownSymbol }
        return symbolName
    }
}

/// Why an edit was refused. Nothing was changed. Each case has a sentence
/// the family can read, which stays on screen until they act.
nonisolated enum LibraryEditRejection: Error, Equatable, Sendable {
    case emptyName
    case categoryNameTooLong
    case emptyText
    case phraseTooLong
    /// A phrase holds a character of more than
    /// `MessageComposer.maximumScalarsPerCharacter` Unicode scalars, which
    /// only a phrase saved before that limit can.
    case characterTooLarge
    case existingPhraseTooLongForRestore
    case existingCategoryNameTooLongForRestore
    /// The edit would leave a category with more than
    /// `LibraryRules.mostPhrasesInACategory` phrases, and more than it had.
    case categoryFull
    /// A category already in the library has more phrases than a backup
    /// holds, so a restore's result could not be exported.
    case existingCategoryFullForRestore
    /// A category already in the library has a picture name too long for
    /// a backup (`LibraryRules.symbolNameFits`), which only a library saved
    /// before that check can, so a restore's result could not be exported.
    case existingSymbolNameTooLongForRestore
    case duplicateCategoryName
    case duplicatePhrase
    case reservedCategoryName
    /// A phrase would take the name of a control that must stay one
    /// activation away (invariant 10).
    case phraseNamedLikeASafetyControl
    case unknownSymbol
    /// The emergency category can never be deleted (decision E1).
    case emergencyCategoryCannotBeDeleted
    /// The emergency category always keeps at least one phrase (E1).
    case emergencyCategoryNeedsAPhrase
    /// The edit would leave no categories at all.
    case libraryNeedsACategory
    /// The edit would give Home more than four everyday categories.
    case homeHasRoomForFour
    /// The edit would leave Home fewer than three everyday categories.
    case homeNeedsThree
    /// The edit would take an everyday category from four phrases or more
    /// to fewer, and Home would dim it.
    case categoryKeepsFour
    /// The edit would take Emergency from four phrases or more to fewer.
    case emergencyKeepsFour
    /// The edit would leave no everyday category with four phrases, so
    /// Home would offer none.
    case homeNeedsAFullCategory
    /// Emergency already has fewer than four phrases, and the edit would
    /// leave it fewer still.
    case emergencyShortOfFour
    /// The everyday category Home's rest board shows already has fewer
    /// than four phrases, and the edit would leave it fewer still.
    case restBoardShortOfFour
    /// The everyday category Home's rest board was set to show is not in
    /// the library (it was deleted, so Home shows every category), and the
    /// edit, a restore, would bring it back, named here, with fewer than
    /// four phrases.
    case restBoardComesBackShort(String)
    /// The category or phrase is no longer in the library.
    case notFound
    /// Two items in the stored library share an identity, so an edit
    /// cannot tell which one it means. Nothing Brickson writes does this.
    case libraryNeedsRepair
    /// The resulting library would no longer fit the original version 1
    /// encoded-size contract. The whole restore is refused before persistence.
    case restoreExceedsResourceBudget

    /// One of every case, naming `word` where a case names one, so a line
    /// can reserve every sentence it may show before it shows one
    /// (`RestoreChoices.Refusal.everyResultLine`). `RestoreResultLineTests`
    /// fails when a case is missing.
    static func examples(naming word: String = "") -> [LibraryEditRejection] {
        [
            .emptyName, .categoryNameTooLong, .emptyText, .phraseTooLong, .characterTooLarge,
            .existingPhraseTooLongForRestore, .existingCategoryNameTooLongForRestore,
            .categoryFull, .existingCategoryFullForRestore, .existingSymbolNameTooLongForRestore,
            .duplicateCategoryName, .duplicatePhrase, .reservedCategoryName,
            .phraseNamedLikeASafetyControl, .unknownSymbol,
            .emergencyCategoryCannotBeDeleted, .emergencyCategoryNeedsAPhrase, .libraryNeedsACategory,
            .homeHasRoomForFour, .homeNeedsThree, .categoryKeepsFour, .emergencyKeepsFour,
            .homeNeedsAFullCategory, .emergencyShortOfFour, .restBoardShortOfFour,
            .restBoardComesBackShort(word),
            .notFound, .libraryNeedsRepair, .restoreExceedsResourceBudget,
        ]
    }

    var message: String {
        switch self {
        case .emptyName:
            String(localized: "Type a name for this category.")
        case .categoryNameTooLong:
            String(localized: "That's as long as a name can be.")
        case .phraseTooLong:
            String(localized: "That's as long as a phrase can be.")
        case .characterTooLarge:
            String(localized: "A character in this phrase has too many parts. Remove it, then save.")
        case .categoryFull:
            String(localized: "A category can hold up to \(LibraryRules.mostPhrasesInACategory) phrases, and this would put more in one.")
        case .existingCategoryFullForRestore:
            String(localized: "A category already in your library has more than \(LibraryRules.mostPhrasesInACategory) phrases, too many for a backup. Move or delete some of them in the Library, then try again.")
        case .existingSymbolNameTooLongForRestore:
            String(localized: "A category already in your library has a picture name too long for a backup. Choose its picture again in the Library, then try again.")
        case .existingPhraseTooLongForRestore:
            String(localized: "A phrase already in your library is too long for a backup. Shorten it in the Library, then try again.")
        case .existingCategoryNameTooLongForRestore:
            String(localized: "A category name already in your library is too long for a backup. Shorten it in the Library, then try again.")
        case .emptyText:
            String(localized: "Type the words for this phrase.")
        case .duplicateCategoryName:
            String(localized: "Another category already has this name. Choose a different name.")
        case .duplicatePhrase:
            String(localized: "This category already has this phrase.")
        case .reservedCategoryName:
            String(localized: "A button on Home already has this name. Choose a different name.")
        case .phraseNamedLikeASafetyControl:
            String(localized: "A button on Home that must always be one step away already answers to this. Add another word, such as “Help me.” or “Yes, please.”")
        case .unknownSymbol:
            String(localized: "Choose a picture from the list.")
        case .emergencyCategoryCannotBeDeleted:
            String(localized: "Emergency can't be deleted, so it's always one step away. You can change its phrases.")
        case .emergencyCategoryNeedsAPhrase:
            String(localized: "Emergency needs at least one phrase. Change this phrase's words instead.")
        case .libraryNeedsACategory:
            String(localized: "The library needs at least one category. Add another before deleting this one.")
        case .homeHasRoomForFour:
            String(localized: "Home has room for four categories besides Emergency, and this would make more.")
        case .homeNeedsThree:
            String(localized: "Home needs at least three categories besides Emergency, and this would leave fewer.")
        case .categoryKeepsFour:
            String(localized: "Home shows a category while it has at least four phrases, and this would leave one with fewer. Change a phrase's words instead, or add a phrase first.")
        case .emergencyKeepsFour:
            String(localized: "Emergency keeps at least four phrases, so Home never shows it with empty spaces. Change a phrase's words instead, or add a phrase first.")
        case .homeNeedsAFullCategory:
            String(localized: "Home needs at least one category besides Emergency with four phrases, and this would leave none.")
        case .emergencyShortOfFour:
            String(localized: "Emergency has fewer than four phrases, so Home shows it with empty spaces, and this would make more of them. Change a phrase's words instead, or add phrases first.")
        case .restBoardShortOfFour:
            String(localized: "Home's rest board has fewer than four phrases, so Home shows it with empty spaces, and this would make more of them. Change a phrase's words instead, or add phrases first.")
        case .restBoardComesBackShort(let name):
            String(localized: "This backup brings back “\(name)” with fewer than four phrases, and Home's rest board is set to show it, so Home would show it with empty spaces. First, in Set Up Step by Step, answer “Which phrases does Home show?” with Every Category or another category.")
        case .notFound:
            String(localized: "This was changed or deleted somewhere else. Go back and try again.")
        case .libraryNeedsRepair:
            String(localized: "Two items in this library have the same identity, so it can't be changed safely.")
        case .restoreExceedsResourceBudget:
            String(localized: "This backup would make your phrase library too large for one backup file. Nothing was changed.")
        }
    }
}
