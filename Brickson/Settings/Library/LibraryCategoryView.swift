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
/// it (docs/DECISIONS.md, "Large libraries stay responsive"). A category
/// of more than `LibraryRules.mostEagerRows` phrases shows them a page at
/// a time (`LibraryPages`): under Add a Phrase, a line naming the page's
/// phrases, then Previous Phrases and Next Phrases, then the page. So the
/// screen opens at once even with hundreds of long phrases, and every row
/// stays where it was when the text size changes (docs/DECISIONS.md,
/// "Long lists show a page at a time").
struct LibraryCategoryView: View {
    let categoryID: UUID
    @Binding var path: [SettingsRoute]

    @Environment(LibraryModel.self) private var library

    var body: some View {
        SettingsScreen(verbatimTitle: library.category(categoryID)?.name ?? "") {
            LibraryCategoryContent(categoryID: categoryID, path: $path)
        }
    }
}

private struct LibraryCategoryContent: View {
    let categoryID: UUID
    @Binding var path: [SettingsRoute]

    @Environment(LibraryModel.self) private var library
    @Environment(SetupStore.self) private var setup
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    @Environment(\.settingsScreenFrames) private var frames

    /// The page of a long category showing, from zero. Kept while the
    /// screen is in the stack, so coming back from a phrase shows the same
    /// page, and brought within the category if it shrinks.
    @State private var page = 0

    var body: some View {
        let category = library.category(categoryID)
        LibraryResultLine(answer: library.answer(at: .category(categoryID)), alternatives: resultLines(category))
            .onAppear {
                // A category just added opens with its line in place.
                if let line = library.lineOnArrival(at: .category(categoryID)) {
                    LibraryResultLine.sayOnArrival(line)
                }
            }

        if let category {
            NavigationLink(value: SettingsRoute.newPhrase(category: categoryID)) {
                SettingsRowLabel(title: "Add a Phrase", systemImage: "plus.bubble.fill")
            }
            .settingsRowStyle()
            .accessibilityIdentifier("libraryAddPhrase")

            let pages = LibraryPages(rows: category.phrases.count)
            let shown = pages.clamped(page)
            if pages.isPaged {
                // Under the top row, as the Restore screen's parts are
                // (docs/DECISIONS.md, "Long lists show a page at a time").
                // The line keeps room for its widest numbers, so Previous
                // and Next keep their frames as the pages turn.
                SettingsReservedParagraph(
                    text: Text(verbatim: pages.line(of: shown, naming: .phrases)),
                    alternatives: [Text(verbatim: pages.widestLine(naming: .phrases))]
                )
                .monospacedDigit()
                Button {
                    turn(to: shown - 1, of: pages)
                } label: {
                    SettingsRowLabel(title: "Previous Phrases", systemImage: "arrow.up")
                }
                .settingsRowStyle()
                .disabled(!pages.hasPage(before: shown))
                .accessibilityIdentifier("libraryPreviousPhrases")
                Button {
                    turn(to: shown + 1, of: pages)
                } label: {
                    SettingsRowLabel(title: "Next Phrases", systemImage: "arrow.down")
                }
                .settingsRowStyle()
                .disabled(!pages.hasPage(after: shown))
                .accessibilityIdentifier("libraryNextPhrases")
            }
            // The page and everything under it, which keep room under
            // Previous and Next for a short last page, so a turn never
            // pulls the list down under them (`LibraryPages.roomUnderTheTurns`).
            VStack(alignment: .leading, spacing: SettingsMetrics.rowSpacing) {
                rowsAndFoot(category, pages.rows(of: shown))
            }
            .frame(maxWidth: .infinity, minHeight: pages.isPaged ? roomUnderTheTurns : nil, alignment: .topLeading)
        } else {
            SettingsParagraph("This category isn't in your phrases any more.")
        }
    }

    /// The least height the page and what follows it keep, once the
    /// screen knows how much of it shows; nil until then.
    private var roomUnderTheTurns: CGFloat? {
        frames.map {
            LibraryPages.roomUnderTheTurns(
                shown: $0.content.height, gutter: SettingsMetrics.gutter, spacing: SettingsMetrics.rowSpacing
            )
        }
    }

    /// The rows `shown` numbers, then the short note and the rows that
    /// ask about the whole category.
    @ViewBuilder
    private func rowsAndFoot(_ category: LibrarySnapshot.Category, _ shown: Range<Int>) -> some View {
        phraseRows(category, shown)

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
            LibraryResultLine(standing: deleteRefusal, identifier: "libraryDeleteReason")
        }
    }

    /// The rows of the phrases `shown` numbers, each named by its place in
    /// the whole category.
    private func phraseRows(_ category: LibrarySnapshot.Category, _ shown: Range<Int>) -> some View {
        ForEach(Array(category.phrases[shown].enumerated()), id: \.element.id) { offset, phrase in
            let index = shown.lowerBound + offset
            let preview = PhrasePreview.text(phrase.text)
            NavigationLink(value: SettingsRoute.phrase(phrase.id)) {
                SettingsRowLabel(text: Text(verbatim: preview), systemImage: "text.bubble.fill")
            }
            .settingsRowStyle()
            .accessibilityLabel(Text(verbatim: HomePhraseLabel.accessibleText(phrase.text, visible: preview)))
            .accessibilityIdentifier("libraryPhrase\(index)")
        }
    }

    /// Shows `page`, if the category has it. A press of a dimmed end does
    /// nothing.
    private func turn(to page: Int, of pages: LibraryPages) {
        activity?.recordActivity()
        guard page == pages.clamped(page) else { return }
        self.page = page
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
