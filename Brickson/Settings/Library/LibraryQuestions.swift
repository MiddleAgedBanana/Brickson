import SwiftData
import SwiftUI

// The Library's question screens: Delete, Move, Change Picture and a
// chosen backup. Each puts its way back in the place of the row that
// asked, its words beside it and its choices well clear of both, below
// them, or above the way back where the row was its screen's last
// (`LibraryQuestion`; docs/DECISIONS.md, "The Library's question
// screens"). Nothing changes until a choice is made, and each choice
// changes the library in one save, or not at all.

// MARK: - Delete

/// Delete Phrase or Delete Category: what goes and what keeps a copy, Keep
/// in the place of the row that asked, and Delete for Good well clear of it.
/// Delete for Good deletes and the screen stays: it dims in place, so a
/// repeat on it does nothing, the words say what it did, and Keep reads
/// Done, which returns past the deleted item's screens to the one above
/// it, where the same words show.
struct LibraryDeleteQuestion: View {
    let item: LibraryItem
    @Binding var path: [SettingsRoute]

    var body: some View {
        SettingsScreen(title: title) {
            LibraryDeleteContent(item: item, path: $path)
        }
    }

    private var title: LocalizedStringKey {
        switch item {
        case .phrase: "Delete Phrase"
        case .category: "Delete Category"
        }
    }
}

private struct LibraryDeleteContent: View {
    let item: LibraryItem
    @Binding var path: [SettingsRoute]

    @Environment(LibraryModel.self) private var library
    @Environment(SetupStore.self) private var setup
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    @Environment(\.modelContext) private var modelContext
    @State private var result: String?
    /// The question as it was first asked, kept after the delete so the
    /// words never change height under the way back.
    @State private var asked: String?
    /// Deleted: Delete for Good dims, and Keep reads Done.
    @State private var isDone = false
    /// The delete is being saved: a repeat on Delete for Good does nothing,
    /// and Settings waits to reset.
    @State private var isSaving = false

    var body: some View {
        let refusal = self.refusal
        LibraryQuestion {
            SettingsParagraph(verbatim: asked ?? question)
                .onAppear {
                    if asked == nil {
                        asked = question
                    }
                }
            LibraryResultLine(
                text: result ?? refusal,
                alternatives: [refusal, deletedLine].compactMap { $0 } + (result.map { [$0] } ?? []) + LibraryMessages.anyChange,
                identifier: "libraryQuestionResult"
            )
        } back: {
            LibraryWayBack(title: backTitle, returnsPast: isDone ? item.id : nil, path: $path)
        } choices: {
            Button(action: deleteForGood) {
                SettingsRowLabel(title: "Delete for Good", systemImage: "trash.fill")
            }
            .settingsRowStyle()
            .disabled(isDone || refusal != nil)
            .holdsSettingsIdleReset(isSaving)
            .accessibilityIdentifier("libraryDeleteForGood")
        }
    }

    private var backTitle: LocalizedStringKey {
        if isDone {
            return "Done"
        }
        switch item {
        case .phrase: return "Keep Phrase"
        case .category: return "Keep Category"
        }
    }

    /// What the line will say once the item is deleted, as the library was
    /// last read, so the line has room for it.
    private var deletedLine: String? {
        library.snapshot.flatMap { LibraryDeleteWords.line(deleting: item, in: $0)?.words }
    }

    private var change: LibraryEdit {
        switch item {
        case .phrase(let id): .deletePhrase(id)
        case .category(let id): .deleteCategory(id)
        }
    }

    /// Why Delete for Good is dimmed, or nil where it can delete. Once the
    /// item is deleted, nothing: the line says what was done.
    private var refusal: String? {
        isDone ? nil : library.refusal(of: change, restBoard: setup.record.restBoardCategory)
    }

    private var question: String {
        switch item {
        case .phrase(let id):
            guard let text = library.phrase(id)?.phrase.text else { return Self.gone }
            return String(localized: "Delete “\(text)”? It will be gone from \(AppName.display). A backup you exported still has it.")
        case .category(let id):
            guard let name = library.category(id)?.name else { return Self.gone }
            let words = String(localized: "Delete “\(name)” and every phrase in it? They will be gone from \(AppName.display). A backup you exported still has them.")
            guard setup.record.restBoardCategory == id else { return words }
            return words + " " + String(localized: "Home's rest board shows this category, so Home will show every category instead.")
        }
    }

    private static var gone: String {
        String(localized: "This isn't in your phrases any more.")
    }

    private func deleteForGood() {
        activity?.recordActivity()
        guard !isDone, !isSaving else { return }
        isSaving = true
        // Started inside the activation, so the change joins the queue
        // before anything asked after it (`LibraryStoreQueue`).
        Task.immediate {
            let answered = await library.perform(change, in: modelContext.container, restBoard: setup.record.restBoardCategory)
            isSaving = false
            switch answered.outcome {
            case .saved(let plan):
                isDone = true
                // The words name the item as the delete's turn found it,
                // read from the library its plan was made from, which
                // holds it: a rename asked just before may have saved
                // after the screen last read the library. The screen
                // above says them too, once Done returns there.
                let line = LibraryDeleteWords.line(deleting: item, in: plan.before)
                result = line?.words
                if let line {
                    library.say(line.words, at: line.place, in: answered.turn)
                }
            case .refused(let reason):
                result = reason
            }
        }
    }
}

// MARK: - Move

/// Move Phrase or Move Category: each item above the one moving as a
/// place before it, the item itself as Leave Here, and each item below as
/// a place after it (`LibraryMovePlace`). Places are absolute
/// (`LibraryEdit.movePhrase`, `.moveCategory`), so choosing one again
/// changes nothing. The screen stays after a move, the list redrawn in the
/// new order in the same frames (`LibraryEqualRowsLayout`): the row chosen
/// now reads Leave … Here, so the result shows where it was chosen, and
/// the line above says it. Leave It Here, in the place of the row that
/// asked, goes back.
struct LibraryMoveQuestion: View {
    let item: LibraryItem
    @Binding var path: [SettingsRoute]

    @Environment(LibraryModel.self) private var library

    var body: some View {
        // TRIAL (d): a long Move question is a SwiftUI `List`, whose rows
        // the system builds as they scroll into view.
        if isLong {
            SettingsListScreen(title: title) {
                LibraryMoveContent(item: item, path: $path, inList: true)
            }
        } else {
            SettingsScreen(title: title) {
                LibraryMoveContent(item: item, path: $path, inList: false)
            }
        }
    }

    /// A phrase's places are one for each of the category's phrases
    /// (`LibraryMovePlace`), as many as the content's own test counts.
    private var isLong: Bool {
        guard case .phrase(let id) = item, let found = library.phrase(id) else { return false }
        return found.category.phrases.count > LibraryRules.mostEagerRows
    }

    private var title: LocalizedStringKey {
        switch item {
        case .phrase: "Move Phrase"
        case .category: "Move Category"
        }
    }
}

private struct LibraryMoveContent: View {
    let item: LibraryItem
    @Binding var path: [SettingsRoute]
    /// TRIAL (d): the content is a `List`'s rows.
    let inList: Bool

    @Environment(LibraryModel.self) private var library
    @Environment(SetupStore.self) private var setup
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    @Environment(\.modelContext) private var modelContext
    /// What the last choice came to. Counted, so a second move that reads
    /// "Moved." as the first did is heard too (`LibraryAnswer`).
    @State private var answer = LibraryAnswer()
    /// Moves being saved: Settings waits to reset until each has answered.
    /// A second move is never refused, since each is planned in its turn.
    @State private var saving = 0
    /// A long list's row height, once its stand-in has measured every
    /// place (`LibraryTallestPlaceRow`); nil until then.
    @State private var rowHeight: CGFloat?

    var body: some View {
        if inList {
            listBody
        } else {
            stackBody
        }
    }

    /// TRIAL (d): the question's words and way back are the list's first
    /// row, with the stand-in behind them at the rows' width, then one row
    /// for each place, each at least as tall as the stand-in, as on
    /// 7af7182's lazy stack.
    @ViewBuilder private var listBody: some View {
        let places = self.places
        LibraryQuestion {
            SettingsParagraph(verbatim: words.shown)
                .accessibilityLabel(Text(verbatim: words.spoken))
            LibraryResultLine(answer: answer, alternatives: results, identifier: "libraryQuestionResult")
        } back: {
            LibraryWayBack(title: "Leave It Here", path: $path)
        } choices: {
            Color.clear.frame(height: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .top) {
            LibraryTallestPlaceRow(places: places)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { height in
                    rowHeight = height
                }
        }
        .holdsSettingsIdleReset(saving > 0)
        if let rowHeight {
            ForEach(Array(places.enumerated()), id: \.offset) { index, place in
                row(index, place)
                    .frame(minHeight: rowHeight)
            }
        }
    }

    private var stackBody: some View {
        let places = self.places
        return LibraryQuestion {
            SettingsParagraph(verbatim: words.shown)
                .accessibilityLabel(Text(verbatim: words.spoken))
            LibraryResultLine(answer: answer, alternatives: results, identifier: "libraryQuestionResult")
        } back: {
            LibraryWayBack(title: "Leave It Here", path: $path)
        } choices: {
            // By place, not by item, so each row keeps its frame and only
            // its words change after a move; every row is as tall as the
            // tallest, and keeps room for every look its item's place can
            // take, so words that trade rows move none of them.
            if places.count > LibraryRules.mostEagerRows {
                // A long list builds only the rows that show, as a
                // category's phrase rows do. Every row is as tall as a
                // stand-in measured once with every place's words, so
                // the rows not yet built are exactly where the stack
                // expects them, and none moves as it is built
                // (docs/DECISIONS.md, "Large libraries stay responsive").
                // At least as tall, not exactly: when the text size
                // changes, the stand-in's new height arrives an update
                // after the words grow, and in between a row grows with
                // its words rather than cutting them. At rest no row's
                // words need more than the stand-in's, so all are one
                // height.
                LazyVStack(alignment: .leading, spacing: SettingsMetrics.rowSpacing) {
                    if let rowHeight {
                        ForEach(Array(places.enumerated()), id: \.offset) { index, place in
                            row(index, place)
                                .frame(minHeight: rowHeight)
                        }
                    }
                }
                // As wide before its rows are built as after, so the
                // stand-in measures at the rows' width.
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(alignment: .top) {
                    LibraryTallestPlaceRow(places: places)
                        .onGeometryChange(for: CGFloat.self) { proxy in
                            proxy.size.height
                        } action: { height in
                            rowHeight = height
                        }
                }
            } else {
                LibraryEqualRowsLayout(spacing: SettingsMetrics.rowSpacing) {
                    ForEach(Array(places.enumerated()), id: \.offset) { index, place in
                        row(index, place)
                    }
                }
            }
        }
        .holdsSettingsIdleReset(saving > 0)
    }

    private func row(_ index: Int, _ place: LibraryMovePlace) -> some View {
        LibraryMovePlaceRow(place: place) {
            move(to: place)
        }
        .accessibilityIdentifier("libraryMovePlace\(index)")
    }

    private var results: [String] {
        [String(localized: "Moved."), String(localized: "It's already there.")] + LibraryMessages.anyChange
    }

    /// Where the item can go, in Home's order (`LibraryMovePlace`).
    private var places: [LibraryMovePlace] {
        guard let snapshot = library.snapshot else { return [] }
        switch item {
        case .phrase(let id):
            return LibraryMovePlace.places(movingPhrase: id, in: snapshot)
        case .category(let id):
            return LibraryMovePlace.places(movingCategory: id, in: snapshot)
        }
    }

    /// The question, showing a phrase's preview and saying it whole, as
    /// its places do.
    private var words: (shown: String, spoken: String) {
        switch item {
        case .phrase(let id):
            guard let found = library.phrase(id) else {
                let gone = String(localized: "This isn't in your phrases any more.")
                return (gone, gone)
            }
            let preview = PhrasePreview.text(found.phrase.text)
            let whole = HomePhraseLabel.accessibleText(found.phrase.text, visible: preview)
            return (
                String(localized: "Choose where “\(preview)” goes in \(found.category.name). Home shows the phrases in this order."),
                String(localized: "Choose where “\(whole)” goes in \(found.category.name). Home shows the phrases in this order.")
            )
        case .category(let id):
            guard let category = library.category(id) else {
                let gone = String(localized: "This isn't in your phrases any more.")
                return (gone, gone)
            }
            let words = String(localized: "Choose where “\(category.name)” goes. Home shows the categories in this order.")
            return (words, words)
        }
    }

    private func move(to place: LibraryMovePlace) {
        activity?.recordActivity()
        let change: LibraryEdit
        switch item {
        case .phrase(let id):
            guard let category = library.phrase(id)?.category.id else { return }
            change = .movePhrase(id, category: category, before: place.before)
        case .category(let id):
            change = .moveCategory(id, before: place.before)
        }
        // Each choice joins the queue inside its activation and is planned
        // against the library as stored when its turn comes, so two in
        // quick succession run in the order chosen and both land where
        // chosen (`LibraryStoreQueue`). The item's own place joins too: it
        // names the item after it, so it puts the item back where the list
        // shows it even when a move chosen just before has not saved yet,
        // and the last choice stands.
        saving += 1
        Task.immediate {
            let outcome = await library.perform(change, in: modelContext.container, restBoard: setup.record.restBoardCategory).outcome
            saving -= 1
            switch outcome {
            case .saved(let plan):
                answer.answer(plan.changes.isEmpty ? String(localized: "It's already there.") : String(localized: "Moved."))
            case .refused(let reason):
                answer.answer(reason)
            }
        }
    }
}

/// One of the Move question's places: a row showing the place's words and
/// answering to its whole phrase (`LibraryMovePlace`). It keeps room for
/// every look its item's place can take, the others laid out hidden under
/// it and left out of the accessibility tree, as `RestoreChoiceRowLabel`
/// does, so a move, after which the row may read "After" where it read
/// "Before", changes no row's height.
struct LibraryMovePlaceRow: View {
    let place: LibraryMovePlace
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .leading) {
                ForEach(place.looks.filter { $0 != place.look }, id: \.self) { look in
                    SettingsRowLabel(text: Text(verbatim: look.label), systemImage: look.systemImage)
                        .hidden()
                        .accessibilityHidden(true)
                }
                SettingsRowLabel(text: Text(verbatim: place.label), systemImage: place.systemImage)
            }
            .frame(maxHeight: .infinity)
        }
        .settingsRowStyle()
        .accessibilityLabel(Text(verbatim: place.accessibilityLabel))
    }
}

/// A stand-in for the tallest of a long Move question's rows, never seen
/// or reached: the rows' own button, look and label
/// (`LibraryMovePlaceRow`) around every look of every place at once, laid
/// one over another, so it is exactly as tall as the tallest row would be,
/// at the width, text size and weight the rows have
/// (`LibraryTallestPlaceRowTests`). Each row then takes its height as its
/// least, so a long list can build only the rows that show and still
/// keep every row as tall as the tallest (`LibraryMoveContent`; docs/DECISIONS.md,
/// "Large libraries stay responsive"). The words are set apart by
/// picture, since each picture leaves its words a width of its own, and
/// kept in the order of their items. A move changes neither which looks
/// each item's place can take nor that order, so it measures nothing
/// again.
struct LibraryTallestPlaceRow: View {
    let places: [LibraryMovePlace]

    /// One look of one item's place.
    private struct Measured: Identifiable {
        let id: UUID
        let label: String
    }

    /// Every look of every place, set apart by picture and kept in the
    /// order of their items.
    private static func groups(_ places: [LibraryMovePlace]) -> [String: [Measured]] {
        var groups: [String: [Measured]] = [:]
        for place in places.sorted(by: { $0.item.uuidString < $1.item.uuidString }) {
            for look in place.looks {
                groups[look.systemImage, default: []].append(Measured(id: place.item, label: look.label))
            }
        }
        return groups
    }

    var body: some View {
        let groups = Self.groups(places)
        Button {} label: {
            ZStack(alignment: .topLeading) {
                ForEach(groups.keys.sorted(), id: \.self) { systemImage in
                    SettingsRowLabelLook(systemImage: systemImage) {
                        ZStack(alignment: .topLeading) {
                            ForEach(groups[systemImage] ?? []) { look in
                                Text(verbatim: look.label)
                            }
                        }
                    }
                }
            }
        }
        .settingsRowStyle()
        .fixedSize(horizontal: false, vertical: true)
        .hidden()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Change Picture

/// Change Picture: the pictures a category can have, each a row with its
/// name in words, the one it has marked with a check. Choosing one saves it
/// and the screen stays; choosing the one it has changes nothing. The rows
/// are as wide as the way back: under the nearest-centre rule a narrower
/// button below a wide row is nearer its corners than its own centre is
/// (docs/DECISIONS.md, "The Library's question screens").
struct LibraryPictureQuestion: View {
    let categoryID: UUID
    @Binding var path: [SettingsRoute]

    var body: some View {
        SettingsScreen(title: "Change Picture") {
            LibraryPictureContent(categoryID: categoryID, path: $path)
        }
    }
}

private struct LibraryPictureContent: View {
    let categoryID: UUID
    @Binding var path: [SettingsRoute]

    @Environment(LibraryModel.self) private var library
    @Environment(SetupStore.self) private var setup
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    @Environment(\.modelContext) private var modelContext
    @State private var result: String?
    /// Pictures being saved, as on the Move question.
    @State private var saving = 0

    var body: some View {
        let category = library.category(categoryID)
        LibraryQuestion {
            if let category {
                SettingsParagraph(verbatim: String(localized: "Choose a picture for “\(category.name)”. It shows on the category's button on Home."))
                SettingsReservedParagraph(
                    text: Text(verbatim: Self.now(category.symbolName)),
                    alternatives: LibraryRules.symbolChoices.map { Text(verbatim: Self.now($0)) }
                )
                LibraryResultLine(
                    text: result,
                    alternatives: [String(localized: "Saved.")] + [LibraryEditRejection.unknownSymbol.message] + LibraryMessages.anyChange,
                    identifier: "libraryQuestionResult"
                )
            } else {
                SettingsParagraph(verbatim: String(localized: "This isn't in your phrases any more."))
            }
        } back: {
            LibraryWayBack(title: "Keep Picture", path: $path)
        } choices: {
            if let category {
                ForEach(LibraryRules.symbolChoices, id: \.self) { symbol in
                    picture(symbol, isChosen: symbol == category.symbolName)
                }
            }
        }
        .holdsSettingsIdleReset(saving > 0)
    }

    private static func now(_ symbolName: String) -> String {
        String(localized: "Now: \(LibrarySymbolNames.name(of: symbolName)).")
    }

    private func picture(_ symbol: String, isChosen: Bool) -> some View {
        Button {
            choose(symbol)
        } label: {
            HStack {
                SettingsRowLabel(text: Text(verbatim: LibrarySymbolNames.name(of: symbol)), systemImage: symbol)
                // The check keeps its room on every row, so no name moves
                // when the choice does.
                Image(systemName: "checkmark.circle.fill")
                    .font(.body.weight(.bold))
                    .foregroundStyle(Palette.fillLabel)
                    .opacity(isChosen ? 1 : 0)
                    .accessibilityHidden(true)
            }
        }
        .settingsRowStyle()
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityIdentifier("libraryPicture-\(symbol)")
    }

    private func choose(_ symbol: String) {
        activity?.recordActivity()
        saving += 1
        // Joins the queue inside the activation, so of two quick choices
        // the last is the one saved and shown (`LibraryStoreQueue`).
        Task.immediate {
            let outcome = await library.perform(
                .changeCategorySymbol(categoryID, symbolName: symbol), in: modelContext.container, restBoard: setup.record.restBoardCategory
            ).outcome
            saving -= 1
            switch outcome {
            case .saved:
                result = String(localized: "Saved.")
            case .refused(let reason):
                result = reason
            }
        }
    }
}

// MARK: - Restore

/// What a restore did, in words.
enum LibraryRestoreWords {
    static func added(_ changes: LibraryChanges) -> String {
        added(categories: changes.categoriesAdded, phrases: changes.phrasesAdded)
    }

    private static func added(categories: Int, phrases: Int) -> String {
        String(localized: "Added. New categories: \(categories). New phrases: \(phrases). Nothing was removed or moved.")
    }

    static var replaced: String {
        String(localized: "Replaced. Your phrases now match this backup.")
    }

    /// What a restore's line says: what it did, then a note where it
    /// brought a name two of Home's controls now share, since a backup's
    /// words are never changed on the way in (docs/DECISIONS.md, "Phrases
    /// named like Home's controls"). Finding that compares Home's names
    /// across both libraries, long enough in a large one to hold the
    /// screen, so it runs away from the main thread (docs/DECISIONS.md,
    /// "Large libraries stay responsive").
    static func line(_ words: String, after plan: LibraryPlan) async -> String {
        let bringsASharedName = await OffTheMainThread.answer { plan.bringsASharedName }
        return bringsASharedName ? "\(words) \(LibraryRules.restoredSharedNameNote)" : words
    }

    /// Add's line with its numbers at their largest: the longest words a
    /// restore can say without the note.
    static var largestAdded: String {
        added(
            categories: LibraryRules.mostEverydayCategories + 1,
            phrases: BackupCodec.maximumByteCount / BackupRecovery.phraseOverhead
        )
    }

    /// The lines a restore can leave on its question, numbers aside.
    static var results: [String] {
        let note = LibraryRules.restoredSharedNameNote
        return [replaced, "\(replaced) \(note)", "\(largestAdded) \(note)"]
    }
}

/// A restore choice's words and picture (`RestoreChoiceRow`): what it shows
/// now, laid over every other label it can show, hidden, so its row is as
/// tall as its tallest label at every text size, measured by SwiftUI's
/// own layout rather than estimated, and never moves as the state changes
/// (AGENTS.md, "Controls keep their frames across every state of a
/// screen"). The hidden labels are left out of the accessibility tree.
struct RestoreChoiceRowLabel: View {
    let row: RestoreChoiceRow
    let outcome: RestoreChoiceRow.Outcome

    var body: some View {
        let shown = row.label(outcome)
        ZStack(alignment: .leading) {
            ForEach(row.labels.filter { $0 != shown }, id: \.self) { label in
                SettingsRowLabel(text: Text(label.title), systemImage: label.systemImage)
                    .hidden()
                    .accessibilityHidden(true)
            }
            SettingsRowLabel(text: Text(shown.title), systemImage: shown.systemImage)
        }
    }
}

/// The Restore question for a backup the family chose: what it holds,
/// Cancel in the place of Restore from a Backup, and Add to My Phrases and
/// Replace My Phrases well above it, Restore being the Library's last row, each dimmed with its reason where it
/// can't run (`RestoreChoices`). After either saves, both dim in place, the
/// one chosen saying what it did, and Cancel reads Done
/// (`RestoreQuestionOutcomes`).
struct LibraryRestoreQuestion: View {
    @Binding var path: [SettingsRoute]

    var body: some View {
        SettingsScreen(title: "Restore from a Backup") {
            LibraryRestoreContent(path: $path)
        }
    }
}

private struct LibraryRestoreContent: View {
    @Binding var path: [SettingsRoute]

    @Environment(LibraryModel.self) private var library
    @Environment(SetupStore.self) private var setup
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    @Environment(\.modelContext) private var modelContext
    @State private var result: String?
    /// What came of Add and Replace on this visit (`RestoreQuestionOutcomes`).
    @State private var outcomes = RestoreQuestionOutcomes()
    /// The one choice currently being planned, then saved, away from the
    /// main actor. Its identity prevents a late result from an earlier
    /// screen or backup from being applied; while it is set, the choices
    /// are dimmed and Settings waits to reset.
    @State private var planRequestID: UUID?
    /// The bounded part of a larger v1 backup currently offered.
    @State private var recoveryPart = 0
    /// What came of each part's Add This Part on this visit
    /// (`RecoveryPartOutcomes`).
    @State private var parts = RecoveryPartOutcomes()

    var body: some View {
        LibraryQuestion {
            if let choices = library.restore {
                SettingsParagraph(verbatim: Self.summary(of: choices.backup))
                SettingsParagraph("Add to My Phrases adds what this backup has that your phrases don't. It removes and moves nothing.")
                LibraryResultLine(
                    text: choices.add.refusal?.message,
                    alternatives: [choices.add.refusal?.message].compactMap { $0 },
                    identifier: "libraryRestoreAddReason"
                )
                SettingsParagraph("Replace My Phrases makes your phrases match this backup, in its order.")
                LibraryResultLine(
                    text: choices.replace.refusal?.message,
                    alternatives: [choices.replace.refusal?.message].compactMap { $0 },
                    identifier: "libraryRestoreReplaceReason"
                )
                LibraryResultLine(
                    text: result,
                    alternatives: LibraryRestoreWords.results + [Self.checking, Self.saving] + RestoreChoices.Refusal.everyResultLine
                        + (result.map { [$0] } ?? []) + LibraryMessages.anyChange,
                    identifier: "libraryQuestionResult"
                )
            } else if let recovery = library.recovery {
                SettingsParagraph(verbatim: Self.recoverySummary(recovery.backup))
                SettingsParagraph(verbatim: Self.oneStepLimits)
                SettingsParagraph(verbatim: Self.recoveryExplanation)
                SettingsReservedParagraph(
                    text: Text(verbatim: Self.partSummary(recovery.backup.position(of: recoveryPart))),
                    alternatives: Self.partAlternatives(recovery.backup)
                )
                .monospacedDigit()
                LibraryResultLine(
                    text: result,
                    alternatives: LibraryRestoreWords.results + [Self.checking, Self.saving] + RestoreChoices.Refusal.everyResultLine
                        + (result.map { [$0] } ?? []) + LibraryMessages.anyChange,
                    identifier: "libraryQuestionResult"
                )
            } else {
                SettingsParagraph("There's no backup to restore. Go back and choose one.")
            }
        } back: {
            LibraryWayBack(title: backTitle, path: $path)
        } choices: {
            if let choices = library.restore {
                restoreChoice(.add, from: choices, refusedAtOpen: choices.add.refusal, identifier: "libraryRestoreAdd")
                restoreChoice(.replace, from: choices, refusedAtOpen: choices.replace.refusal, identifier: "libraryRestoreReplace")
            } else if let recovery = library.recovery {
                Button {
                    selectRecoveryPart(recoveryPart - 1)
                } label: {
                    SettingsRowLabel(title: "Previous Part", systemImage: "arrow.up")
                }
                .settingsRowStyle()
                .disabled(planRequestID != nil || recoveryPart == 0)
                .accessibilityIdentifier("libraryRestorePreviousPart")

                let part = parts.outcome(of: recoveryPart)
                Button {
                    recover(recoveryPart, from: recovery)
                } label: {
                    RestoreChoiceRowLabel(row: .addPart, outcome: part)
                }
                .settingsRowStyle()
                .disabled(!parts.isEnabled(recoveryPart, planning: planRequestID != nil))
                .accessibilityLabel(Text(RestoreChoiceRow.addPart.label(part).title))
                .accessibilityIdentifier("libraryRestoreAddPart")

                Button {
                    selectRecoveryPart(recoveryPart + 1)
                } label: {
                    SettingsRowLabel(title: "Next Part", systemImage: "arrow.down")
                }
                .settingsRowStyle()
                .disabled(planRequestID != nil || recoveryPart + 1 >= recovery.backup.partCount)
                .accessibilityIdentifier("libraryRestoreNextPart")
            }
        }
        .holdsSettingsIdleReset(planRequestID != nil)
    }

    private var backTitle: LocalizedStringKey {
        if outcomes.isDone || parts.hasSaved {
            return "Done"
        }
        return "Cancel"
    }

    /// Add to My Phrases or Replace My Phrases: dimmed with its reason
    /// where it can't run, and showing what came of it once pressed.
    private func restoreChoice(
        _ choice: RestoreChoices.Choice,
        from choices: RestoreChoices,
        refusedAtOpen: RestoreChoices.Refusal?,
        identifier: String
    ) -> some View {
        let outcome = outcomes.outcome(of: choice, refusedAtOpen: refusedAtOpen)
        let row = RestoreChoiceRow(choice)
        return Button {
            restore(choice, from: choices)
        } label: {
            RestoreChoiceRowLabel(row: row, outcome: outcome)
        }
        .settingsRowStyle()
        .disabled(!outcomes.isEnabled(choice, refusedAtOpen: refusedAtOpen, planning: planRequestID != nil))
        .accessibilityLabel(Text(row.label(outcome).title))
        .accessibilityIdentifier(identifier)
    }

    private static func summary(of backup: LibrarySnapshot) -> String {
        let phrases = backup.categories.reduce(0) { $0 + $1.phrases.count }
        return String(localized: "Categories in this backup: \(backup.categories.count). Phrases in it: \(phrases).")
    }

    private static let checking = String(localized: "Checking the backup…")

    private static let saving = String(localized: "Saving…")

    private static func recoverySummary(_ backup: BackupRecovery) -> String {
        String(localized: "Categories in this backup: \(backup.categoryCount). Phrases in it: \(backup.phraseCount).")
    }

    private static let oneStepLimits = String(localized: "Brickson saves backups up to 8 MiB. Each phrase can have up to \(MessageComposer.maximumLength) characters and \(MessageComposer.maximumUTF8Bytes / 1024) KiB of text.")

    private static let recoveryExplanation = String(localized: "This file needs to be restored in parts. Add up to \(BackupRecovery.maximumPhrasesPerPart) phrases at a time. You can skip a part that doesn't fit. The file stays unchanged.")

    /// Reserve both wordings with the largest numbers in the file, so
    /// paging cannot move Add This Part under a held look.
    private static func partAlternatives(_ backup: BackupRecovery) -> [Text] {
        [0, backup.phraseCount].map { count in
            Text(verbatim: partSummary(BackupRecovery.PartPosition(
                number: backup.partCount, count: backup.partCount,
                categoryNumber: backup.categoryCount, categoryCount: backup.categoryCount,
                firstPhraseNumber: count, lastPhraseNumber: count, phraseCountInCategory: count
            )))
        }
    }

    private static func partSummary(_ part: BackupRecovery.PartPosition?) -> String {
        guard let part else {
            return BackupDecodeError.damaged.message
        }
        if part.phraseCountInCategory == 0 {
            return String(localized: "Part \(part.number) of \(part.count). Category \(part.categoryNumber) of \(part.categoryCount). This category has no phrases.")
        }
        return String(localized: "Part \(part.number) of \(part.count). Category \(part.categoryNumber) of \(part.categoryCount). Phrases \(part.firstPhraseNumber) through \(part.lastPhraseNumber) of \(part.phraseCountInCategory).")
    }

    private func selectRecoveryPart(_ part: Int) {
        activity?.recordActivity()
        guard let recovery = library.recovery,
              part >= 0,
              part < recovery.backup.partCount,
              planRequestID == nil
        else { return }
        recoveryPart = part
        result = nil
    }

    private func restore(
        _ choice: RestoreChoices.Choice,
        from choices: RestoreChoices
    ) {
        activity?.recordActivity()
        guard !outcomes.isDone, planRequestID == nil else { return }
        let requestID = UUID()
        planRequestID = requestID
        result = Self.checking
        Task {
            let planned = await choices.plan(for: choice)
            guard planRequestID == requestID,
                  !outcomes.isDone,
                  path.last == .restoreBackup,
                  library.restore?.id == choices.id
            else { return }
            let plan: LibraryPlan
            switch planned {
            case .success(let checked):
                plan = checked
            case .failure(let refusal):
                planRequestID = nil
                // The choice dims and shows what the same refusal shows
                // when the question opens (`RestoreQuestionOutcomes`).
                outcomes.refuse(choice, because: refusal)
                result = refusal.resultLine
                // The reason stays here, where it was shown and announced;
                // the Library's line keeps room only for short words
                // (`LibraryBackupLines`).
                library.backupResult = LibraryBackupLines.notRestored
                return
            }
            // Both stay dim while it saves. `LibraryEditor.apply` makes the
            // final before-snapshot check before its one save. The save
            // runs away from the main actor; the family may leave while it
            // does, and the Library's line above Restore says what it did,
            // unless a newer line was said there meanwhile, such as why a
            // backup chosen since cannot be opened (`LibraryModel.say`).
            // The note on a shared name is said only here. Once it saves,
            // the other choice was planned against the library as it was,
            // so both stay dim; a save the store refused wrote nothing, so
            // both stand as they opened.
            result = Self.saving
            let answered = await library.apply(plan, in: modelContext.container)
            switch answered.outcome {
            case .saved(let saved):
                let words = switch choice {
                case .add: LibraryRestoreWords.added(saved.changes)
                case .replace: LibraryRestoreWords.replaced
                }
                // "Saving…" stays until the line is ready.
                let line = await LibraryRestoreWords.line(words, after: saved)
                planRequestID = nil
                outcomes.record(choice, saved: true)
                result = line
                library.say(words, at: .backup, in: answered.turn)
            case .refused(let reason):
                planRequestID = nil
                outcomes.record(choice, saved: false)
                result = reason
                library.say(LibraryBackupLines.refusedSave(reason, outcome: LibraryBackupLines.notRestored), at: .backup, in: answered.turn)
            }
        }
    }

    private func recover(
        _ part: Int,
        from recovery: RecoveryRestore
    ) {
        activity?.recordActivity()
        guard planRequestID == nil, recovery.backup.position(of: part) != nil else { return }
        let requestID = UUID()
        planRequestID = requestID
        result = Self.checking
        Task {
            // A failed save whose read back also failed keeps no library,
            // so this part reads it again rather than doing nothing, and
            // says why where it still cannot.
            await library.load(modelContext.container)
            guard planRequestID == requestID,
                  path.last == .restoreBackup,
                  library.recovery?.id == recovery.id
            else { return }
            guard let current = library.snapshot else {
                planRequestID = nil
                let line = library.readFailure ?? LibraryEditError.libraryUnreadable.message
                result = line
                library.backupResult = line
                return
            }
            let planned = await RestoreChoices.planRecoveryPart(
                part,
                from: recovery,
                library: current,
                restBoard: setup.record.restBoardCategory
            )
            guard planRequestID == requestID,
                  path.last == .restoreBackup,
                  recoveryPart == part,
                  library.recovery?.id == recovery.id
            else { return }
            let plan: LibraryPlan
            switch planned {
            case .success(let checked):
                plan = checked
            case .failure(let refusal):
                planRequestID = nil
                // The same library gives the same answer, since recovery
                // only adds, so the part dims and says so
                // (`RecoveryPartOutcomes`).
                parts.refuse(part, because: refusal)
                result = refusal.partResultLine
                library.backupResult = LibraryBackupLines.partNotAdded
                return
            }
            result = Self.saving
            let answered = await library.apply(plan, in: modelContext.container)
            switch answered.outcome {
            case .saved(let saved):
                let words = LibraryRestoreWords.added(saved.changes)
                // "Saving…" stays until the line is ready.
                let line = await LibraryRestoreWords.line(words, after: saved)
                planRequestID = nil
                parts.record(part, saved: true)
                result = line
                library.say(words, at: .backup, in: answered.turn)
            case .refused(let reason):
                planRequestID = nil
                parts.record(part, saved: false)
                result = reason
                library.say(LibraryBackupLines.refusedSave(reason, outcome: LibraryBackupLines.partNotAdded), at: .backup, in: answered.turn)
            }
        }
    }
}
