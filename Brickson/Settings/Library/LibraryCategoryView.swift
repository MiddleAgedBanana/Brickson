import SwiftUI

/// One category, titled with its name: Add a Phrase, a row for each
/// phrase in Home's order, a note while it has too few phrases for Home
/// to offer it, then Change Picture, Move Category, Delete
/// Category and Rename. Emergency keeps passive words in those four rows'
/// place, because it is always one step away on Home. Every control here
/// only opens something, and what a delete did shows in a line kept for it
/// at the top.
///
/// A phrase's row shows its start (`PhrasePreview`) and answers to all of
/// it, and a long category's rows are laid out only as they scroll into
/// view (`LibraryRules.mostEagerRows`), so the screen opens at once even
/// with hundreds of long phrases (docs/DECISIONS.md, "Large libraries
/// stay responsive").
struct LibraryCategoryView: View {
    let categoryID: UUID
    @Binding var path: [SettingsRoute]

    @Environment(LibraryModel.self) private var library
    /// Which of a long category's phrase rows stands at the top of the
    /// screen, so the screen keeps it there when the text size changes:
    /// the rows not yet built are only estimated, so a distance from the
    /// top would land the person among other phrases (docs/DECISIONS.md,
    /// "Large libraries stay responsive").
    @State private var position = ScrollPosition(idType: UUID.self)

    var body: some View {
        SettingsScreen(verbatimTitle: library.category(categoryID)?.name ?? "") {
            LibraryCategoryContent(categoryID: categoryID, path: $path)
        }
        .scrollPosition($position, anchor: .top)
    }
}

private struct LibraryCategoryContent: View {
    let categoryID: UUID
    @Binding var path: [SettingsRoute]

    @Environment(LibraryModel.self) private var library
    @Environment(SetupStore.self) private var setup

    var body: some View {
        let category = library.category(categoryID)
        LibraryResultLine(text: library.categoryResults[categoryID], alternatives: resultLines(category))

        if let category {
            NavigationLink(value: SettingsRoute.newPhrase(category: categoryID)) {
                SettingsRowLabel(title: "Add a Phrase", systemImage: "plus.bubble.fill")
            }
            .settingsRowStyle()
            .accessibilityIdentifier("libraryAddPhrase")

            if category.phrases.count > LibraryRules.mostEagerRows {
                LazyVStack(alignment: .leading, spacing: SettingsMetrics.rowSpacing) {
                    phraseRows(category)
                }
                // Its rows, by their phrases, are what the screen's place
                // is kept by (`LibraryCategoryView.position`).
                .scrollTargetLayout()
            } else {
                phraseRows(category)
            }

            // Why Home dims a category with too few phrases, or shows
            // Emergency with empty spaces, and how many more it needs
            // (docs/DECISIONS.md, "Four phrases in every category"). Like
            // the Emergency paragraph below, passive words beside rows that
            // only open something.
            if let note = LibraryRules.shortNote(for: category) {
                SettingsParagraph(verbatim: note)
                    .accessibilityIdentifier("libraryShortNote")
            }

            if category.isEmergency {
                SettingsParagraph("Emergency is always one step away on Home, so it can't be renamed, moved or deleted. You can change its phrases.")
            } else {
                let deleteRefusal = self.deleteRefusal
                LibraryAskingRow(title: "Change Picture", systemImage: "photo.fill", route: .categoryPicture(categoryID), path: $path)
                    .accessibilityIdentifier("libraryChangePicture")
                LibraryAskingRow(title: "Move Category", systemImage: "arrow.up.arrow.down", route: .moveCategory(categoryID), path: $path)
                    .accessibilityIdentifier("libraryMoveCategory")
                LibraryAskingRow(title: "Delete Category", systemImage: "trash.fill", route: .deleteCategory(categoryID), path: $path)
                    .disabled(deleteRefusal != nil)
                    .accessibilityIdentifier("libraryDeleteCategory")
                // Last, so a look resting under the rows meets a screen
                // where nothing changes until words are typed
                // (docs/DECISIONS.md, "The Library's question screens").
                NavigationLink(value: SettingsRoute.categoryName(categoryID)) {
                    SettingsRowLabel(title: "Rename", systemImage: "pencil")
                }
                .settingsRowStyle()
                .accessibilityIdentifier("libraryRename")
                LibraryResultLine(text: deleteRefusal, alternatives: [deleteRefusal].compactMap { $0 }, identifier: "libraryDeleteReason")
            }
        } else {
            SettingsParagraph("This category isn't in your phrases any more.")
        }
    }

    private func phraseRows(_ category: LibrarySnapshot.Category) -> some View {
        ForEach(Array(category.phrases.enumerated()), id: \.element.id) { index, phrase in
            let preview = PhrasePreview.text(phrase.text)
            NavigationLink(value: SettingsRoute.phrase(phrase.id)) {
                SettingsRowLabel(text: Text(verbatim: preview), systemImage: "text.bubble.fill")
            }
            .settingsRowStyle()
            .accessibilityLabel(Text(verbatim: HomePhraseLabel.accessibleText(phrase.text, visible: preview)))
            .accessibilityIdentifier("libraryPhrase\(index)")
        }
    }

    /// Why Delete Category is dimmed (Home needs three everyday
    /// categories), or nil where it can ask.
    private var deleteRefusal: String? {
        library.refusal(of: .deleteCategory(categoryID), restBoard: setup.record.restBoardCategory)
    }

    /// What the line at the top can say: a phrase deleted, or the category
    /// just added. One sentence for every deleted phrase, so the line keeps
    /// its height without laying out a sentence for each phrase.
    private func resultLines(_ category: LibrarySnapshot.Category?) -> [String] {
        let deleted = category?.phrases.isEmpty == false ? [LibraryDeleteWords.deletedPhrase] : []
        let current = library.categoryResults[categoryID].map { [$0] } ?? []
        return deleted + current + LibraryMessages.anyChange
    }
}
