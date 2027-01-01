import SwiftData
import SwiftUI

/// Edit Phrase, or New Phrase from a category's Add a Phrase: the field,
/// Save, a line kept for what Save did, then Move Phrase and Delete Phrase
/// (Edit Phrase only).
///
/// Save is dimmed until the words differ from what the field first showed
/// (`LibraryEditorWords`), so a look resting on it meets nothing to do, and
/// Return saves, as it speaks on Home: the field's words go through
/// `MessageComposer`, so a typed line break never reaches the phrase. New Phrase empties its field after a
/// save, ready for the next. Words not yet saved hold Settings' idle
/// reset, and typing counts as activity.
///
/// A phrase with a word wider than Home's narrowest phrase buttons is saved
/// with a note that it may wrap there (`HomeWordRoom`; docs/DECISIONS.md,
/// "Words wider than Home's narrowest buttons"), and one with a name another
/// control on Home answers to with a note saying so, except the names of the
/// controls one activation away, which are refused (docs/DECISIONS.md,
/// "Phrases named like Home's controls").
struct LibraryPhraseEditor: View {
    let phraseID: UUID?
    /// The category a new phrase goes in; unused when editing.
    let categoryID: UUID?
    @Binding var path: [SettingsRoute]

    var body: some View {
        SettingsScreen(title: title) {
            LibraryPhraseEditorContent(phraseID: phraseID, categoryID: categoryID, path: $path)
        }
    }

    private var title: LocalizedStringKey {
        if phraseID == nil {
            return "New Phrase"
        }
        return "Edit Phrase"
    }
}

private struct LibraryPhraseEditorContent: View {
    let phraseID: UUID?
    let categoryID: UUID?
    @Binding var path: [SettingsRoute]

    @Environment(LibraryModel.self) private var library
    @Environment(SetupStore.self) private var setup
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    @Environment(\.modelContext) private var modelContext
    @State private var words = LibraryEditorWords()
    @State private var text = ""
    /// What typing and Save last came to (`LibraryAnswer`).
    @State private var answer = LibraryAnswer()
    @State private var hasLoaded = false
    /// Names this screen, so a save refused after the family left it is
    /// told where they are (`LibraryModel.tellRefusal`).
    @State private var screen = UUID()
    @FocusState private var isFocused: Bool

    var body: some View {
        LibraryTextField(label: "Phrase", lines: 4, text: $text, isFocused: $isFocused)
            .accessibilityIdentifier("libraryPhraseField")
            .onAppear(perform: load)
            .showsInLibrary(as: screen)
            .task {
                // A new phrase is typed straight away.
                if phraseID == nil {
                    isFocused = true
                }
            }
            .onChange(of: text) { _, proposed in
                edit(proposed)
            }

        Button(action: save) {
            SettingsRowLabel(title: "Save", systemImage: "checkmark")
        }
        .settingsRowStyle(fill: Palette.phraseFill)
        .disabled(!canSave)
        // While it saves, Settings waits to reset, even if the words typed
        // meanwhile are the ones the field first showed.
        .holdsSettingsIdleReset(canSave || words.isSaving)
        .accessibilityIdentifier("librarySave")

        LibraryResultLine(answer: answer, alternatives: resultLines, identifier: "libraryEditorResult")

        if let phraseID {
            let deleteRefusal = deleteRefusal(of: phraseID)
            LibraryAskingRow(title: "Move Phrase", systemImage: "arrow.up.arrow.down", route: .movePhrase(phraseID), path: $path)
                .accessibilityIdentifier("libraryMovePhrase")
            LibraryAskingRow(title: "Delete Phrase", systemImage: "trash.fill", route: .deletePhrase(phraseID), isLast: true, path: $path)
                .disabled(deleteRefusal != nil)
                .accessibilityIdentifier("libraryDeletePhrase")
            LibraryResultLine(standing: deleteRefusal, identifier: "libraryDeleteReason")
        }
    }

    private var canSave: Bool { words.canSave }

    /// Why Delete Phrase is dimmed (Emergency's last phrase with words, a
    /// category's fourth phrase, or any phrase of an Emergency or a rest
    /// board already under four), or nil. Asked once each time the editor
    /// draws, which is every character typed.
    private func deleteRefusal(of phraseID: UUID) -> String? {
        library.refusal(of: .deletePhrase(phraseID), restBoard: setup.record.restBoardCategory)
    }

    private var resultLines: [String] {
        LibraryRules.savedPhraseLines + [String(localized: "That's as long as a phrase can be."), Self.characterNotAdded]
            + [LibraryEditRejection.emptyText, .duplicatePhrase, .phraseNamedLikeASafetyControl, .characterTooLarge, .categoryFull]
                .map(\.message)
            + (answer.words.map { [$0] } ?? []) + LibraryMessages.anyChange
    }

    /// Typing or pasting a character of more parts than a phrase allows
    /// (`MessageComposer.maximumScalarsPerCharacter`) leaves the field as
    /// it was and says why.
    private static var characterNotAdded: String {
        String(localized: "That character has too many parts to add.")
    }

    private func load() {
        guard !hasLoaded else { return }
        hasLoaded = true
        guard let phraseID, let found = library.phrase(phraseID) else { return }
        words = LibraryEditorWords(restoring: found.phrase.text)
        text = words.composer.text
    }

    private func edit(_ proposed: String) {
        activity?.recordActivity()
        let outcome = words.composer.apply(.propose(proposed))
        answer.typed(outcome, atLimit: String(localized: "That's as long as a phrase can be."), refusingCharacter: Self.characterNotAdded)
        if outcome.fieldNeedsUpdate {
            text = words.composer.text
        }
        if outcome.textToSpeak != nil {
            // Return saves.
            save()
        }
    }

    private func save() {
        activity?.recordActivity()
        guard canSave else { return }
        let typed = words.composer.text
        let change: LibraryEdit
        if let phraseID {
            change = .editPhrase(phraseID, text: typed)
        } else if let categoryID {
            change = .addPhrase(text: typed, category: categoryID)
        } else {
            return
        }
        words.isSaving = true
        let screen = screen
        let route = path.last
        // Started inside the activation, so the change joins the queue
        // before anything asked after it (`LibraryStoreQueue`).
        Task.immediate {
            let outcome = await library.perform(change, in: modelContext.container, restBoard: setup.record.restBoardCategory).outcome
            switch outcome {
            case .saved(let plan):
                let stored = LibraryText.trimmed(typed)
                let isWide = !HomeWordRoom.wordsTooWide(inPhrase: stored).isEmpty
                let shownIn = categoryID ?? phraseID.flatMap { library.phrase($0)?.category.id }
                // Compared with every phrase of the category, away from the
                // main thread; Save stays dim until the line is ready.
                let after = plan.after
                let sharesAName = await OffTheMainThread.answer {
                    shownIn.map { after.sharesAName(phrase: stored, inCategory: $0) } ?? false
                }
                words.isSaving = false
                // At the largest text sizes on a phone the keyboard covers
                // the line, and a note is there to be read. Nothing moves
                // with it.
                if isWide || sharesAName {
                    isFocused = false
                }
                // Words typed while it saved stay in the field, unsaved.
                let typedSince = words.composer.text != typed
                if phraseID == nil {
                    let name = categoryID.flatMap { library.category($0)?.name } ?? ""
                    answer.answer(LibraryRules.savedLine(String(localized: "Added “\(stored)” to \(name)."), isWide: isWide, sharesAName: sharesAName))
                    if !typedSince {
                        words = LibraryEditorWords()
                        text = ""
                    }
                } else {
                    answer.answer(LibraryRules.savedLine(String(localized: "Saved."), isWide: isWide, sharesAName: sharesAName))
                    // Save compares the field with the words now saved.
                    var saved = LibraryEditorWords(restoring: stored)
                    if typedSince {
                        saved.composer = words.composer
                    }
                    words = saved
                    text = words.composer.text
                }
            case .refused(let reason):
                words.isSaving = false
                // The reason is there to be read too.
                isFocused = false
                library.tellRefusal(reason, askedOn: screen, at: route, front: path.last) { answer.answer($0) }
            }
        }
    }
}

/// Rename, or New Category from the Library's Add a Category: the field,
/// Save and a line kept for what Save did, as on the phrase editor.
///
/// A name with a word too wide for Home's narrowest category button is
/// refused, naming the word, because a category's name has no second line
/// to wrap onto (`HomeWordRoom`). A name a phrase also has is saved with a
/// note saying so (docs/DECISIONS.md, "Phrases named like Home's controls").
/// New Category opens the new category's screen in place of itself once
/// saved, so Add a Phrase is one activation away.
struct LibraryNameEditor: View {
    /// The category being renamed; nil for a new one.
    let categoryID: UUID?
    @Binding var path: [SettingsRoute]

    var body: some View {
        SettingsScreen(title: title) {
            LibraryNameEditorContent(categoryID: categoryID, path: $path)
        }
    }

    private var title: LocalizedStringKey {
        if categoryID == nil {
            return "New Category"
        }
        return "Rename Category"
    }
}

private struct LibraryNameEditorContent: View {
    let categoryID: UUID?
    @Binding var path: [SettingsRoute]

    @Environment(LibraryModel.self) private var library
    @Environment(SetupStore.self) private var setup
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    @Environment(\.modelContext) private var modelContext
    @State private var words = LibraryEditorWords.categoryName()
    @State private var text = ""
    /// What typing and Save last came to (`LibraryAnswer`).
    @State private var answer = LibraryAnswer()
    @State private var hasLoaded = false
    /// Names this screen, so a new category's save opens the category
    /// only while this same screen shows (`LibraryModel.isShowing`), and a
    /// save refused after the family left it is told where they are
    /// (`LibraryModel.tellRefusal`).
    @State private var screen = UUID()
    @FocusState private var isFocused: Bool

    var body: some View {
        LibraryTextField(label: "Category Name", lines: 2, text: $text, isFocused: $isFocused)
            // A new category's field takes no words while it saves, since
            // the screen then opens the category saved.
            .disabled(words.isSaving && categoryID == nil)
            .accessibilityIdentifier("libraryNameField")
            .onAppear(perform: load)
            .showsInLibrary(as: screen)
            .task {
                if categoryID == nil {
                    isFocused = true
                }
            }
            .onChange(of: text) { _, proposed in
                edit(proposed)
            }

        Button(action: save) {
            SettingsRowLabel(title: "Save", systemImage: "checkmark")
        }
        .settingsRowStyle(fill: Palette.phraseFill)
        .disabled(!canSave)
        .holdsSettingsIdleReset(canSave || words.isSaving)
        .accessibilityIdentifier("librarySave")

        LibraryResultLine(answer: answer, alternatives: resultLines, identifier: "libraryEditorResult")
    }

    private var canSave: Bool { words.canSave }

    private var resultLines: [String] {
        [
            String(localized: "Saved."),
            LibraryRules.savedLine(String(localized: "Saved."), sharesAName: true),
            String(localized: "That's as long as a name can be."),
        ]
            + [LibraryEditRejection.emptyName, .duplicateCategoryName, .reservedCategoryName, .homeHasRoomForFour].map(\.message)
            + (answer.words.map { [$0] } ?? []) + LibraryMessages.anyChange
    }

    private func load() {
        guard !hasLoaded else { return }
        hasLoaded = true
        guard let categoryID, let category = library.category(categoryID) else { return }
        words = .categoryName(restoring: category.name)
        text = words.composer.text
    }

    private func edit(_ proposed: String) {
        activity?.recordActivity()
        let outcome = words.composer.apply(.propose(proposed))
        answer.typed(outcome, atLimit: String(localized: "That's as long as a name can be."))
        if outcome.fieldNeedsUpdate {
            text = words.composer.text
        }
        if outcome.textToSpeak != nil {
            save()
        }
    }

    private func save() {
        activity?.recordActivity()
        guard canSave else { return }
        let typed = words.composer.text
        let name = LibraryText.trimmed(typed)
        guard LibraryRules.categoryNameFits(name) else {
            isFocused = false
            answer.answer(LibraryEditRejection.categoryNameTooLong.message)
            return
        }
        if let word = HomeWordRoom.wordsTooWide(inCategoryName: name).first {
            isFocused = false
            answer.answer(String(localized: "“\(word)” is too wide for Home's category buttons. Choose a shorter word."))
            return
        }
        let change: LibraryEdit = categoryID.map { LibraryEdit.renameCategory($0, name: name) }
            ?? LibraryEdit.addCategory(name: name, symbolName: LibraryRules.newCategorySymbol)
        words.isSaving = true
        let screen = screen
        let route = path.last
        // Started inside the activation, so the change joins the queue
        // before anything asked after it (`LibraryStoreQueue`).
        Task.immediate {
            let answered = await library.perform(change, in: modelContext.container, restBoard: setup.record.restBoardCategory)
            switch answered.outcome {
            case .saved(let plan):
                let before = Set(plan.before.categories.map(\.id))
                let savedID = categoryID ?? plan.after.categories.first { !before.contains($0.id) }?.id
                // Compared with every phrase of every category, away from
                // the main thread; Save stays dim until the line is ready.
                let after = plan.after
                let sharesAName = await OffTheMainThread.answer {
                    savedID.map { after.sharesAName(category: $0) } ?? false
                }
                words.isSaving = false
                if categoryID == nil {
                    guard let added = savedID else { return }
                    library.say(
                        LibraryRules.savedLine(String(localized: "Added “\(name)”. Add its phrases here."), sharesAName: sharesAName),
                        at: .category(added),
                        in: answered.turn
                    )
                    // Only from the screen that asked: if the family went
                    // Back and opened Add a Category again meanwhile, that
                    // screen keeps its words, and the category waits in
                    // the Library's list with its line.
                    if library.isShowing(screen),
                       let last = path.indices.last, path[last] == .newCategory {
                        path[last] = .libraryCategory(added)
                    }
                } else {
                    if sharesAName {
                        isFocused = false
                    }
                    answer.answer(LibraryRules.savedLine(String(localized: "Saved."), sharesAName: sharesAName))
                    // Words typed while it saved stay in the field, unsaved,
                    // and Save compares them with the name now saved.
                    var saved = LibraryEditorWords.categoryName(restoring: name)
                    if words.composer.text != typed {
                        saved.composer = words.composer
                    }
                    words = saved
                    text = words.composer.text
                }
            case .refused(let reason):
                words.isSaving = false
                isFocused = false
                library.tellRefusal(reason, askedOn: screen, at: route, front: path.last) { answer.answer($0) }
            }
        }
    }
}
