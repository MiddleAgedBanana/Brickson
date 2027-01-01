import Accessibility
import SwiftUI

/// A phrase or a category, for the screens that ask about either.
nonisolated enum LibraryItem: Hashable, Sendable {
    case phrase(UUID)
    case category(UUID)

    var id: UUID {
        switch self {
        case .phrase(let id), .category(let id): id
        }
    }
}

/// Words the Library's screens can show for a change that was not made.
enum LibraryMessages {
    /// Why a planned change was not written (`LibraryEditError`).
    static var failures: [String] {
        [LibraryEditError.libraryUnreadable, .libraryChanged, .saveFailed].map(\.message)
    }

    /// Why a change could not be planned, whatever it was.
    static var anyChange: [String] {
        [LibraryEditRejection.notFound, .libraryNeedsRepair].map(\.message) + failures
    }

    /// What the line on the Library or a category's screen says of a change
    /// refused for `reason` after the family left the screen that asked:
    /// the reason, where it is one both lines keep room for (`anyChange`),
    /// or else that nothing was changed, so no words can move a control.
    static func onALine(_ reason: String) -> String {
        anyChange.contains(reason) ? reason : LibraryEditError.saveFailed.message
    }

    /// The same on Home's status line and at the foot of Settings
    /// (`LibraryModel.LateRefusals`), short enough for them, like "Message
    /// not saved".
    static var changeNotSaved: String { String(localized: "Change not saved") }

    /// The picture beside it, as beside "Message not saved".
    static let changeNotSavedImage = "externaldrive.badge.exclamationmark"

    /// The full sentence, for VoiceOver, which names where to try again.
    static var changeNotSavedSentence: String {
        String(localized: "A change to your phrases couldn't be saved, so nothing was changed. Try it again in Phrases and Categories, in Settings.")
    }
}

/// What the Library's line just above Restore from a Backup can say: short
/// words only, none longer than Add's at its largest
/// (`LibraryBackupLineTests`), so the room it keeps above Restore stays
/// small at every text size (docs/DECISIONS.md, "Exporting and restoring a
/// backup"). Why a restore was refused, and the note on a shared name, are
/// said on the question, where they were shown and announced; this line
/// says only the outcome.
enum LibraryBackupLines {
    static var reading: String { String(localized: "Reading the backup…") }
    static var checking: String { String(localized: "Checking the backup…") }
    static var couldNotOpen: String { String(localized: "The file couldn't be opened. Nothing was changed.") }
    /// After Add or Replace was refused on the question.
    static var notRestored: String { String(localized: "This backup wasn't restored. Nothing was changed.") }
    /// After Add This Part was refused on the question.
    static var partNotAdded: String { String(localized: "This part wasn't added. Nothing was changed.") }

    /// What the line says after the store refused a restore's save: its
    /// own short reason, or else `outcome`, so no words the line has no
    /// room kept for can move Restore.
    static func refusedSave(_ reason: String, outcome: String) -> String {
        LibraryMessages.failures.contains(reason) ? reason : outcome
    }

    /// Every line, numbers aside. A failed save can say only
    /// `LibraryMessages.failures`: a replace that would need a safety copy
    /// is refused as a plan before any save (`RestoreChoices`), so
    /// `LibraryEditError.safetyCopyRequired` never reaches this line.
    static var every: [String] {
        [BackupDecodeError.tooLarge, .unreadable, .notABackup, .newerVersion, .damaged].map(\.message)
            + [reading, checking, couldNotOpen, notRestored, partNotAdded]
            + LibraryMessages.failures
            + [LibraryRestoreWords.replaced, LibraryRestoreWords.largestAdded]
    }
}

/// A line kept for what a change did, or why it could not be made, as
/// passive words. Every version the line can show while its screen is
/// open is laid out hidden under it, and the line keeps the tallest height
/// it has had at the text size and width it has now, so words that come
/// and go never move a control below them (AGENTS.md, "Controls keep
/// their frames across every state of a screen"). A person's own words in
/// it are never translated. A line just above the control it speaks of
/// keeps its words at its foot, beside that control. VoiceOver hears each
/// answer once as it comes, even one that reads as the last, because a
/// screen counts its answers (`LibraryAnswer`), and one that came while no
/// screen was there to say it as its screen opens; a reason that stands
/// beside a dimmed control is no answer, and is heard only as it changes.
struct LibraryResultLine: View {
    let answer: LibraryAnswer
    let alternatives: [String]
    let identifier: String
    let wordsAtFoot: Bool
    /// What the model has for VoiceOver to hear of a line it keeps, as the
    /// line changes (`LibraryModel.lineToSay`) and as its screen opens
    /// (`LibraryModel.lineToSayAsItOpens`); nil for a screen's own answer,
    /// which comes and goes with the screen.
    private let lineToSay: (() -> String?)?
    private let lineToSayAsItOpens: (() -> String?)?

    /// What a choice came to on this screen: each answer said as it comes,
    /// even one that reads as the last.
    init(answer: LibraryAnswer, alternatives: [String], identifier: String = "libraryResult", wordsAtFoot: Bool = false) {
        self.answer = answer
        self.alternatives = alternatives
        self.identifier = identifier
        self.wordsAtFoot = wordsAtFoot
        lineToSay = nil
        lineToSayAsItOpens = nil
    }

    /// The line the model keeps at `place`, which a change may set while
    /// another screen shows, or before this one opens: each answer said
    /// once, as it comes or as the screen opens.
    init(
        place: LibraryModel.LinePlace,
        in library: LibraryModel,
        alternatives: [String],
        identifier: String = "libraryResult",
        wordsAtFoot: Bool = false
    ) {
        answer = library.answer(at: place)
        self.alternatives = alternatives
        self.identifier = identifier
        self.wordsAtFoot = wordsAtFoot
        lineToSay = { library.lineToSay(at: place) }
        lineToSayAsItOpens = { library.lineToSayAsItOpens(at: place) }
    }

    /// Why the control beside the line is dimmed, or nil where it is not:
    /// it answers no choice, so it is said only as its words change. What a
    /// choice came to is never passed here, or its second time would go
    /// unheard.
    init(standing reason: String?, identifier: String) {
        self.init(
            answer: LibraryAnswer(words: reason),
            alternatives: [reason].compactMap { $0 },
            identifier: identifier
        )
    }

    var body: some View {
        SettingsReservedParagraph(
            text: Text(verbatim: answer.words ?? ""),
            alternatives: alternatives.map { Text(verbatim: $0) },
            alignment: wordsAtFoot ? .bottomLeading : .topLeading
        )
        .settingsKeepsItsTallestHeight(alignment: wordsAtFoot ? .bottom : .top)
        .accessibilityElement(children: .combine)
        .accessibilityHidden(answer.words == nil)
        .accessibilityIdentifier(identifier)
        .onAppear {
            // A line its screen first shows with is no change to see below.
            // VoiceOver is about to read the screen that opened, so the
            // words are asked to wait for that (`.low`) rather than be cut
            // off by it.
            if let words = lineToSayAsItOpens?(), !words.isEmpty {
                var announcement = AttributedString(words)
                announcement.accessibilitySpeechAnnouncementPriority = .low
                AccessibilityNotification.Announcement(announcement).post()
            }
        }
        .onChange(of: answer) { _, answer in
            // Said once as it appears, so a VoiceOver user hears what
            // their choice did without hunting for it.
            let words = if let lineToSay { lineToSay() } else { answer.words }
            if let words, !words.isEmpty {
                AccessibilityNotification.Announcement(words).post()
            }
        }
    }
}

/// Tells the Library's model while a screen shows, by the name the screen
/// gave itself, so a save that answers later knows whether the screen that
/// asked is still there (`LibraryModel.isShowing`).
private struct LibraryScreenPresence: ViewModifier {
    let screen: UUID
    @Environment(LibraryModel.self) private var library

    func body(content: Content) -> some View {
        content
            .onAppear { library.screenAppeared(screen) }
            .onDisappear { library.screenDisappeared(screen) }
    }
}

extension View {
    /// Names a screen to the Library's model while it shows
    /// (`LibraryScreenPresence`).
    func showsInLibrary(as screen: UUID) -> some View {
        modifier(LibraryScreenPresence(screen: screen))
    }
}

/// A row that opens one of the Library's question screens. It says where
/// it was on screen as it was chosen (`LibraryModel.askedFrom`), and
/// whether it is the last control of its screen, so the question puts its
/// way back there and its choices where a look that met the row cannot
/// meet them (`LibraryQuestionPlace`).
///
/// It is dimmed while any change of the library waits to save
/// (`LibraryModel.isSaving`), such as the phrase Edit Phrase has just
/// saved: its question shows the library's words and places, and a save
/// answering after it opened would redraw them under a resting look
/// (docs/DECISIONS.md, "The Library's question screens").
struct LibraryAskingRow: View {
    let title: LocalizedStringKey
    let systemImage: String
    let route: SettingsRoute
    /// The last control of its screen, with nothing under it but words.
    var isLast = false
    @Binding var path: [SettingsRoute]

    @Environment(LibraryModel.self) private var library
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    @Environment(\.settingsScrollPosition) private var scroll
    @State private var frame: CGRect?

    var body: some View {
        Button {
            activity?.recordActivity()
            library.askedFrom = frame.map { $0.offsetBy(dx: 0, dy: -(scroll?.offset ?? 0)) }
            library.askedFromLast = isLast
            path.append(route)
        } label: {
            SettingsRowLabel(title: title, systemImage: systemImage)
        }
        .settingsRowStyle()
        .disabled(library.isSaving)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(SettingsMetrics.contentSpace)) } action: { frame = $0 }
    }
}

/// The field a phrase or a category's name is typed in. Like Home's
/// message field, it has no placeholder (the system's placeholder grey
/// measures under 4.5:1) and its edge is the control fill, which stands out
/// from the screen at 3:1 or better (`PaletteTests`). It keeps room for
/// `lines` lines whatever is typed, and scrolls past them, so Save and the
/// rows under it never move while words are typed.
struct LibraryTextField: View {
    let label: LocalizedStringKey
    let lines: Int
    @Binding var text: String
    let isFocused: FocusState<Bool>.Binding

    var body: some View {
        TextField(text: $text, prompt: Text(verbatim: ""), axis: .vertical) {
            Text(label)
        }
        .typingFieldTraits()
        .font(.title3)
        .foregroundStyle(.primary)
        .lineLimit(lines, reservesSpace: true)
        .focused(isFocused)
        .accessibilityLabel(Text(label))
        .padding(Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Palette.controlFill, lineWidth: 2)
        }
    }
}

/// Places a question screen's words, its way back and its choices where
/// `LibraryQuestionPlace` says, from the row that opened the screen. Its
/// three views are the words, the way back and the choices, in the order
/// VoiceOver reads them.
nonisolated struct LibraryQuestionLayout: Layout {
    /// The row that opened the screen, in this screen's content as it
    /// first shows; nil puts the way back at the top.
    let row: CGRect?
    /// The row was the last control of its screen.
    let rowIsLast: Bool
    /// How much of the content shows without scrolling; nil until the
    /// screen has measured it.
    let visibleHeight: CGFloat?
    /// The gap between the way back and the words: the rows' gap.
    let spacing: CGFloat
    /// A row's least height (`LibraryQuestionPlace`).
    let rowHeight: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let placed = placed(width: proposal.width, subviews: subviews) else { return .zero }
        return CGSize(width: placed.width, height: placed.frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let placed = placed(width: bounds.width, subviews: subviews) else { return }
        for (subview, frame) in zip(subviews, placed.frames) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(width: frame.width, height: frame.height)
            )
        }
    }

    /// The words', the way back's and the choices' frames, in that order.
    private func placed(width: CGFloat?, subviews: Subviews) -> (width: CGFloat, frames: [CGRect])? {
        guard subviews.count == 3 else { return nil }
        let words = subviews[0]
        let back = subviews[1]
        let choices = subviews[2]
        let width = width.flatMap { $0.isFinite ? $0 : nil } ?? choices.sizeThatFits(.unspecified).width
        let place = LibraryQuestionPlace(
            row: row, rowIsLast: rowIsLast, width: width, visibleHeight: visibleHeight,
            backHeight: { back.sizeThatFits(ProposedViewSize(width: $0, height: nil)).height },
            wordsHeight: { words.sizeThatFits(ProposedViewSize(width: $0, height: nil)).height },
            choicesHeight: { choices.sizeThatFits(ProposedViewSize(width: $0, height: nil)).height },
            spacing: spacing, rowHeight: rowHeight
        )
        let choicesHeight = choices.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
        return (width, [place.words, place.back, CGRect(x: 0, y: place.choicesTop, width: width, height: choicesHeight)])
    }
}

/// Stacks rows, each as tall as the tallest of them. Move Phrase and Move
/// Category redraw their places in the new order after a move, so the
/// words trade rows: were each row as tall as its own words, a long
/// phrase's place taking a short one's would move every row under it, and
/// a look held where the chosen place was could rest nearest another
/// place, which a repeated activation would then choose (AGENTS.md,
/// invariant 10). The rows' words are the same set before and after a
/// move, so the tallest, and with it every frame, stays put.
///
/// Each row is measured once for a width, not again to place it: a
/// category's Move Phrase can list hundreds of places (docs/DECISIONS.md,
/// "Large libraries stay responsive"). SwiftUI makes a new cache whenever
/// the rows change.
nonisolated struct LibraryEqualRowsLayout: Layout {
    /// The gap between rows.
    let spacing: CGFloat

    /// The tallest row's height at each width measured since the rows
    /// last changed.
    struct Cache {
        var rowHeights: [CGFloat: CGFloat] = [:]
    }

    func makeCache(subviews: Subviews) -> Cache {
        Cache()
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil }
            ?? subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        let count = CGFloat(subviews.count)
        let height = rowHeight(width: width, subviews: subviews, cache: &cache)
        return CGSize(width: width, height: count * height + max(count - 1, 0) * spacing)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        let height = rowHeight(width: bounds.width, subviews: subviews, cache: &cache)
        for (index, subview) in subviews.enumerated() {
            subview.place(
                at: CGPoint(x: bounds.minX, y: bounds.minY + CGFloat(index) * (height + spacing)),
                proposal: ProposedViewSize(width: bounds.width, height: height)
            )
        }
    }

    /// The tallest row's height at `width`.
    private func rowHeight(width: CGFloat, subviews: Subviews, cache: inout Cache) -> CGFloat {
        if let known = cache.rowHeights[width] {
            return known
        }
        let height = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }.max() ?? 0
        cache.rowHeights[width] = height
        return height
    }
}

/// A Library question screen's content: the words, the way back in the
/// place of the row that asked, and the choices that change something
/// well clear of both (docs/DECISIONS.md, "The Library's question screens").
/// Every passive word goes in `words`, and `choices` holds only buttons.
struct LibraryQuestion<Words: View, Back: View, Choices: View>: View {
    @ViewBuilder let words: Words
    @ViewBuilder let back: Back
    @ViewBuilder let choices: Choices

    @Environment(\.settingsScreenFrames) private var frames
    @Environment(LibraryModel.self) private var library

    var body: some View {
        LibraryQuestionLayout(
            row: library.askedFrom,
            rowIsLast: library.askedFromLast,
            // Nil until the screen knows where it sits (`LibraryQuestionPlace`).
            visibleHeight: frames?.content.height,
            spacing: SettingsMetrics.rowSpacing,
            rowHeight: SettingsMetrics.rowHeight
        ) {
            // Every word the screen shows, its results and reasons too, so a
            // look resting on any of them is nearest the way back.
            VStack(alignment: .leading, spacing: SettingsMetrics.rowSpacing) {
                words
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("libraryQuestionWords")
            back
            VStack(alignment: .leading, spacing: SettingsMetrics.rowSpacing) {
                choices
            }
        }
    }
}

/// A question screen's way back: it only goes back, to the screen that
/// asked, or, once what it asked about is deleted (`returnsPast`), past
/// every screen about it. It is as tall as the place it is given, the
/// asking row's.
struct LibraryWayBack: View {
    let title: LocalizedStringKey
    /// A deleted item: the way back returns past its screens.
    var returnsPast: UUID? = nil
    @Binding var path: [SettingsRoute]
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?

    var body: some View {
        Button {
            activity?.recordActivity()
            if let returnsPast {
                while let last = path.last, last.isAbout(returnsPast) {
                    path.removeLast()
                }
            } else if !path.isEmpty {
                path.removeLast()
            }
        } label: {
            SettingsRowLabel(title: title, systemImage: "arrow.uturn.backward")
                .frame(maxHeight: .infinity)
        }
        .settingsRowStyle()
        .accessibilityIdentifier("libraryWayBack")
    }
}
