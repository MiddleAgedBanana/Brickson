import SwiftUI

/// The building blocks every Settings screen shares, so each screen looks
/// and measures the same.
///
/// Colours are only pairs `PaletteTests` already pins: `Palette.fillLabel`
/// on `Palette.controlFill` or `Palette.phraseFill` for controls, and primary
/// ink on the screen for text, card edges and dimmed rows. The system's
/// secondary gray, grouped-list headers and dimmed buttons are not used:
/// they measure under 4.5:1 (AGENTS.md, invariant 6).
enum SettingsMetrics {
    static let gutter = Spacing.large
    static let rowSpacing = Spacing.large
    /// Settings is mostly used by a family member's touch, but the person
    /// may reach it by a stray dwell, so its controls keep Home's size
    /// rather than a list row's.
    static let rowHeight: CGFloat = 64

    /// The room a row's words keep above and below them inside the row, on
    /// top of the system's own (`SettingsRowButtonStyle.systemVerticalInset`),
    /// at the text size `size`. A row of one line, or of two at the default
    /// size, is centred in its least height and never uses it; a row whose
    /// words fill it puts its icon, beside the first line, this much further
    /// from the rows' corner. Without it, at the default size, that icon's
    /// top corner sat 9 points down and 14 in, on the curve of the rows' one
    /// corner (`SettingsRowButtonStyle.shape`), where the system's capsule
    /// had cut it. Four points is the least step of `Spacing` that keeps it
    /// 2 points inside the curve (2 points leave it 1.4 inside), and the
    /// same below keeps the words centred and the last line's end off the
    /// bottom corner. At the accessibility sizes the system leaves more room
    /// by itself (17 points down and 27 in at the largest, on CI's iPad),
    /// and a row of one line already fills its least height, so none is
    /// added there and no row grows (AGENTS.md, invariant 6;
    /// docs/DECISIONS.md, "Concentric corners").
    static func wordsRoom(at size: DynamicTypeSize) -> CGFloat {
        size.isAccessibilitySize ? 0 : Spacing.xxSmall
    }
    /// The name of each screen's content as a coordinate space, from the
    /// top leading corner of its first view (`SettingsScreen`). Every
    /// screen's content starts at the same height, under the same safety
    /// bar and navigation bar, so a frame measured in one screen's content
    /// means the same place in the next (`SettingsLanding`).
    nonisolated static let contentSpace = "settingsContent"
}

/// A full-width row that opens another screen or does one thing. The words
/// wrap between words beside the icon, never shrinking; a full-width row
/// leaves room for every word with its icon (AGENTS.md, "Words never
/// break"). Settings' root gives its row a narrower width only where it
/// holds the words on one line (`SettingsRowPlace`).
struct SettingsRowLabel: View {
    let title: Text
    let systemImage: String

    init(title: LocalizedStringKey, systemImage: String) {
        self.title = Text(title)
        self.systemImage = systemImage
    }

    /// For words that are formatted rather than looked up, such as a
    /// localized percent.
    init(text: Text, systemImage: String) {
        title = text
        self.systemImage = systemImage
    }

    var body: some View {
        SettingsRowLabelLook(systemImage: systemImage) {
            title
        }
    }
}

/// `SettingsRowLabel`'s look around any title: the same icon, font, ink,
/// width and least height. A stand-in that measures a row's words through
/// it is exactly as tall as the row (the Move question's
/// `LibraryTallestPlaceRow`).
struct SettingsRowLabelLook<Title: View>: View {
    let systemImage: String
    @ViewBuilder let title: Title

    /// Off, the row is drawn unfilled, with primary ink
    /// (`SettingsRowButtonStyle`).
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Label {
            title
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: systemImage)
        }
        .font(.title3.weight(.semibold))
        .foregroundStyle(isEnabled ? Palette.fillLabel : Color.primary)
        .multilineTextAlignment(.leading)
        .padding(.vertical, SettingsMetrics.wordsRoom(at: dynamicTypeSize))
        .frame(maxWidth: .infinity, minHeight: SettingsMetrics.rowHeight, alignment: .leading)
    }
}

/// Settings' row: the system's bordered prominent button, `Palette.fillLabel`
/// on `fill`.
///
/// Dimmed, the system draws a light gray with paler words, which Apple's
/// audit measured under 4.5:1 on the Library's Add a Category on CI
/// (AGENTS.md, invariant 6). So a dimmed row is drawn over with the look
/// Home gives a control that is off (`HomeButtonLook`): unfilled, with a
/// primary-ink edge and primary-ink words on the screen, pairs
/// `PaletteTests` pins. The system's button stays underneath, so the row
/// keeps its frame, its place in the accessibility tree and its identity
/// as it dims and comes back (AGENTS.md, "Controls keep their frames
/// across every state of a screen").
struct SettingsRowButtonStyle: PrimitiveButtonStyle {
    let fill: Color

    /// The room the system's bordered prominent button leaves beside its
    /// words, measured on CI's captures: the dimmed look draws its words
    /// there, so they do not move as the row dims. The system's value, so
    /// not a step of the spacing scale (docs/DECISIONS.md, "One spacing
    /// scale").
    static let systemWordsInset: CGFloat = 14

    /// The room the system's bordered prominent button leaves above and
    /// below its words, measured on CI's captures: a row of one line is
    /// the label's least height (`SettingsMetrics.rowHeight`) and this
    /// above and below.
    static let systemVerticalInset: CGFloat = 7

    /// Every row's corner, however tall the row: half the height of a row
    /// of one line, so a row of one line is the system's capsule, as
    /// before, and a row whose words wrap keeps that corner. The system
    /// rounds a taller row by half its own height, which left the start of
    /// its first and last lines, and its icon, off the fill, white on the
    /// screen, on the Move question's tallest places on CI. A row's words
    /// keep room from this corner's curve
    /// (`SettingsMetrics.wordsRoom(at:)`; AGENTS.md, invariant 6;
    /// docs/DECISIONS.md, "Concentric corners").
    static let shape = ButtonBorderShape.roundedRectangle(radius: SettingsMetrics.rowHeight / 2 + systemVerticalInset)

    func makeBody(configuration: Configuration) -> some View {
        SettingsRowButton(configuration: configuration, fill: fill)
    }
}

private struct SettingsRowButton: View {
    let configuration: PrimitiveButtonStyleConfiguration
    let fill: Color
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        BorderedProminentButtonStyle().makeBody(configuration: configuration)
            .tint(fill)
            .buttonBorderShape(SettingsRowButtonStyle.shape)
            .overlay {
                if !isEnabled {
                    ZStack {
                        Rectangle().fill(Palette.screen)
                        SettingsRowButtonStyle.shape.strokeBorder(Color.primary, lineWidth: 2)
                        // The system's own inset for the words (measured on
                        // CI's captures), so they sit where they did.
                        configuration.label
                            .padding(.horizontal, SettingsRowButtonStyle.systemWordsInset)
                    }
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
                }
            }
    }
}

/// The label of a button that shares its row with another, such as Hear and
/// Use. As on Home's quick controls,
/// the icon sits in a slot of its own above the words, so it never takes
/// width from them, and the words wrap between words without shrinking.
/// (A label that dropped its icon only when the words did not fit, through
/// `ViewThatFits`, failed Apple's Dynamic Type audit.)
struct SettingsPairLabel: View {
    let title: Text
    let systemImage: String

    init(title: LocalizedStringKey, systemImage: String) {
        self.title = Text(title)
        self.systemImage = systemImage
    }

    /// Off, the button is drawn unfilled, with primary ink
    /// (`SettingsRowButtonStyle`).
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        VStack(spacing: Spacing.xxSmall) {
            Image(systemName: systemImage)
                .font(.system(size: 20, weight: .semibold))
                .frame(height: 22)
                .accessibilityHidden(true)
            title
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.title3.weight(.semibold))
        .foregroundStyle(isEnabled ? Palette.fillLabel : Color.primary)
        .frame(maxWidth: .infinity, minHeight: SettingsMetrics.rowHeight)
    }
}

extension View {
    /// The look of every row and action button in Settings: white on the
    /// control fill (5.98:1), or on `fill`, and dimmed with words that
    /// still read (`SettingsRowButtonStyle`).
    func settingsRowStyle(fill: Color = Palette.controlFill) -> some View {
        buttonStyle(SettingsRowButtonStyle(fill: fill))
    }

    /// Keeps the view at the tallest it has been since its screen opened
    /// at the text size and width it has now (`SettingsKeptHeight`), so
    /// words that get shorter while the screen is open (Personal Voice
    /// turned on in the Settings app, say) pull nothing below them up under
    /// a resting pointer (AGENTS.md, invariant 10), and a text size or
    /// width that comes back leaves no blank gap. Words that get longer
    /// still push what is below down; where every version is known,
    /// reserve them all instead (`SettingsReservedParagraph`). The view
    /// fills its width, so the width measured is the room it is given,
    /// never its words' own. Its content sits at the top of the height
    /// kept, or at its foot where `alignment` says.
    func settingsKeepsItsTallestHeight(alignment: VerticalAlignment = .top) -> some View {
        modifier(SettingsTallestHeight(alignment: alignment))
    }
}

private struct SettingsTallestHeight: ViewModifier {
    let alignment: VerticalAlignment
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var kept = SettingsKeptHeight<DynamicTypeSize>()

    func body(content: Content) -> some View {
        let textSize = dynamicTypeSize
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: SettingsKeptHeight<DynamicTypeSize>.Reading.self) { proxy in
                SettingsKeptHeight<DynamicTypeSize>.Reading(size: proxy.size, textSize: textSize)
            } action: { reading in
                kept.measured(reading)
            }
            .frame(minHeight: kept.height(at: textSize), alignment: Alignment(horizontal: .center, vertical: alignment))
    }
}

/// A heading inside a screen. Primary ink, never the system's gray.
struct SettingsHeading: View {
    let text: Text

    init(_ key: LocalizedStringKey) {
        text = Text(key)
    }

    /// For words already localized, such as `PersonalVoiceGuidance`'s.
    init(verbatim: String) {
        text = Text(verbatim: verbatim)
    }

    var body: some View {
        text
            .font(.title2.weight(.bold))
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Passive reading text: never a control.
struct SettingsParagraph: View {
    let text: Text

    init(_ key: LocalizedStringKey) {
        text = Text(key)
    }

    init(verbatim: String) {
        text = Text(verbatim: verbatim)
    }

    /// For words that are formatted rather than looked up, such as a
    /// localized percent.
    init(text: Text) {
        self.text = text
    }

    var body: some View {
        text
            .font(.body)
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Numbered steps in the Settings app. VoiceOver reads each step as one
/// element, number first.
struct SettingsSteps: View {
    let steps: [LocalizedStringKey]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                    // Read with its step, so the order is clear when
                    // VoiceOver moves backward or straight to one step.
                    Text(verbatim: "\(index + 1).")
                        .font(.body.weight(.semibold))
                    Text(step)
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .foregroundStyle(.primary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Passive text whose words change with a choice made on the same screen.
/// Every version is laid out, hidden, under the current one, so the text
/// keeps the height of its longest version and choosing never moves the
/// controls below it (AGENTS.md, "Controls keep their frames across every
/// state of a screen"). Only the current words are read. The words sit at
/// the top of the space kept, or at its foot where `alignment` says, so
/// that words just above a control stay beside it, whatever their length.
struct SettingsReservedParagraph: View {
    let text: Text
    let alternatives: [Text]
    var alignment: Alignment = .topLeading

    var body: some View {
        ZStack(alignment: alignment) {
            ForEach(alternatives.indices, id: \.self) { index in
                SettingsParagraph(text: alternatives[index])
                    .hidden()
                    .accessibilityHidden(true)
            }
            SettingsParagraph(text: text)
        }
    }
}

/// A passive, outlined block of text, such as a check-in or a warning.
/// The outline is primary ink, so it clears 3:1 everywhere.
struct SettingsCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            content
        }
        .padding(Spacing.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.primary, lineWidth: 2)
        }
    }
}

/// A scrolling Settings screen with the shared gutters, scroll activity and
/// title.
///
/// It gives its content where the screen sits in the window
/// (`\.settingsScreenFrames`), from the cover's navigation stack and what
/// the screen keeps at its top for the navigation bar, and names its
/// content as a coordinate space (`SettingsMetrics.contentSpace`).
struct SettingsScreen<Content: View>: View {
    let title: Text
    let content: Content

    init(title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.title = Text(title)
        self.content = content()
    }

    /// For a title in the person's own words, such as a category's name,
    /// which is never looked up for translation.
    init(verbatimTitle: String, @ViewBuilder content: () -> Content) {
        title = Text(verbatim: verbatimTitle)
        self.content = content()
    }

    @Environment(\.settingsCover) private var cover
    /// What the system keeps at each edge of this screen: the navigation
    /// bar at its top.
    @State private var safeArea: HomeLayout.Insets?
    @State private var scroll = SettingsScrollPosition()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SettingsMetrics.rowSpacing) {
                content
            }
            .coordinateSpace(.named(SettingsMetrics.contentSpace))
            .padding(SettingsMetrics.gutter)
            .environment(\.settingsScreenFrames, frames)
            .environment(\.settingsScrollPosition, scroll)
        }
        // Kept without redrawing the screen: only a row whose next screen
        // takes its place reads it, when chosen.
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top
        } action: { _, offset in
            scroll.offset = offset
        }
        .onGeometryChange(for: HomeLayout.Insets.self) { proxy in
            let insets = proxy.safeAreaInsets
            return HomeLayout.Insets(top: insets.top, leading: insets.leading, bottom: insets.bottom, trailing: insets.trailing)
        } action: { safeArea = $0 }
        .recordsSettingsScrolling()
        .background(Palette.screen)
        .navigationTitle(title)
        .toolbarTitleDisplayMode(.inline)
    }

    private var frames: SettingsScreenFrames? {
        guard let cover, let safeArea else { return nil }
        return SettingsScreenFrames(stack: cover.stack, safeArea: safeArea, gutter: SettingsMetrics.gutter)
    }
}

/// TRIAL (d), never to merge: `SettingsScreen` as a SwiftUI `List` in the
/// plain style, for a long list's screen. Each view of the content is a
/// row, inset by the gutter, with no separator and the screen's colour,
/// rows apart by the rows' gap, and no disclosure indicator, so a row
/// looks as it does in `SettingsScreen`. The list is the content's
/// coordinate space and keeps no scroll offset, so a row that asks reads
/// where it shows (within a gutter of `SettingsScreen`'s reading).
struct SettingsListScreen<Content: View>: View {
    let title: Text
    let content: Content

    init(title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.title = Text(title)
        self.content = content()
    }

    init(verbatimTitle: String, @ViewBuilder content: () -> Content) {
        title = Text(verbatim: verbatimTitle)
        self.content = content()
    }

    @Environment(\.settingsCover) private var cover
    @State private var safeArea: HomeLayout.Insets?
    @State private var scroll = SettingsScrollPosition()

    var body: some View {
        List {
            content
                .listRowInsets(EdgeInsets(top: 0, leading: SettingsMetrics.gutter, bottom: 0, trailing: SettingsMetrics.gutter))
                .listRowSeparator(.hidden)
                .listRowBackground(Palette.screen)
        }
        .listStyle(.plain)
        .listRowSpacing(SettingsMetrics.rowSpacing)
        .environment(\.defaultMinListRowHeight, 0)
        .navigationLinkIndicatorVisibility(.hidden)
        .contentMargins(
            .vertical,
            EdgeInsets(top: SettingsMetrics.gutter, leading: 0, bottom: SettingsMetrics.gutter, trailing: 0),
            for: .scrollContent
        )
        .scrollContentBackground(.hidden)
        .coordinateSpace(.named(SettingsMetrics.contentSpace))
        .environment(\.settingsScreenFrames, frames)
        .environment(\.settingsScrollPosition, scroll)
        .onGeometryChange(for: HomeLayout.Insets.self) { proxy in
            let insets = proxy.safeAreaInsets
            return HomeLayout.Insets(top: insets.top, leading: insets.leading, bottom: insets.bottom, trailing: insets.trailing)
        } action: { safeArea = $0 }
        .recordsSettingsScrolling()
        .background(Palette.screen)
        .navigationTitle(title)
        .toolbarTitleDisplayMode(.inline)
    }

    private var frames: SettingsScreenFrames? {
        guard let cover, let safeArea else { return nil }
        return SettingsScreenFrames(stack: cover.stack, safeArea: safeArea, gutter: SettingsMetrics.gutter)
    }
}

/// What Settings' cover gives every screen in it (`SettingsView`): Home's
/// frames in the same window and at the same text size, and the frame of
/// the navigation stack the screens are pages of, in the window.
nonisolated struct SettingsCover: Equatable, Sendable {
    let home: HomeLayout
    let stack: CGRect
}

/// How far a Settings screen has scrolled down from its top, kept outside
/// SwiftUI's view updates so scrolling redraws nothing. A row whose next
/// screen takes its place reads it when chosen, to say where it was on
/// screen: a row that opens a Library question (`LibraryModel.askedFrom`),
/// Go Through Setup Again (`SettingsLanding.goThroughRow`) and Family
/// Setup's Voice Settings row (`SettingsLanding.voiceRow`).
final class SettingsScrollPosition {
    var offset: CGFloat = 0
}

extension EnvironmentValues {
    /// Set by Settings' cover; nil anywhere else.
    @Entry var settingsCover: SettingsCover? = nil
    /// Set by each `SettingsScreen` for its content; nil anywhere else.
    @Entry var settingsScrollPosition: SettingsScrollPosition? = nil
    /// Where this Settings screen sits in the window, once it has measured
    /// what it keeps for its navigation bar (`SettingsScreen`).
    @Entry var settingsScreenFrames: SettingsScreenFrames? = nil
}

/// Places a Settings screen's first control and the words about it where
/// `SettingsLeadIn` says, with the control where `placement` puts it. It
/// measures the control with its words on one line and at each width it
/// might get, and the words at the width they get. Its two views are the
/// control and the words, in the order VoiceOver reads them.
nonisolated struct SettingsLeadInLayout: Layout {
    /// Where the control goes, in the content.
    enum Placement: Equatable, Sendable {
        /// Where `SettingsRowPlace` puts Settings' first row, from Home's
        /// frames and where the screen sits in the window.
        case fromHome(HomeLayout, SettingsScreenFrames)
        /// In the place of the row that opened this screen, measured in
        /// its own screen's content: Family Setup's Set Up Step by Step
        /// (`SettingsLeadIn.control(inPlaceOf:width:height:)`).
        case inPlaceOf(CGRect)
        /// Across the width at the top, until anything else is known.
        case atTheTop
    }

    let placement: Placement
    /// Whether the control comes first; otherwise the words do.
    let controlFirst: Bool
    /// The gap between the control and the words: the rows' gap.
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        leadIn(width: proposal.width, subviews: subviews)?.size ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let leadIn = leadIn(width: bounds.width, subviews: subviews) else { return }
        let frames = controlFirst ? [leadIn.control, leadIn.words] : [leadIn.words, leadIn.control]
        for (subview, frame) in zip(subviews, frames) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(width: frame.width, height: frame.height)
            )
        }
    }

    /// Nothing but the control and the words is placed: a lead-in has
    /// exactly these two.
    private func leadIn(width: CGFloat?, subviews: Subviews) -> SettingsLeadIn? {
        guard subviews.count == 2 else { return nil }
        let control = subviews[controlFirst ? 0 : 1]
        let words = subviews[controlFirst ? 1 : 0]
        let idealWidth = control.sizeThatFits(.unspecified).width
        let height = { (proposed: CGFloat) in control.sizeThatFits(ProposedViewSize(width: proposed, height: nil)).height }
        // Asked for its own width, it stacks at the control's.
        let width = width.flatMap { $0.isFinite ? $0 : nil } ?? idealWidth
        let frame: CGRect
        switch placement {
        case .fromHome(let home, let screen):
            let row = SettingsRowPlace(
                home: home, rowIdealWidth: idealWidth, rowHeight: height, content: screen.content, navigationBar: screen.navigationBar
            ).row
            // At the trailing side, as `SettingsRowPlace` puts it, and never
            // wider than the content this screen was given.
            let rowWidth = min(row.width, width)
            frame = CGRect(
                x: width - rowWidth, y: row.minY - screen.content.minY,
                width: rowWidth, height: rowWidth == row.width ? row.height : height(rowWidth)
            )
        case .inPlaceOf(let row):
            frame = SettingsLeadIn.control(inPlaceOf: row, width: width, height: height)
        case .atTheTop:
            frame = CGRect(x: 0, y: 0, width: width, height: height(width))
        }
        return SettingsLeadIn(
            width: width, spacing: spacing, control: frame, besideWidth: idealWidth,
            wordsHeight: { words.sizeThatFits(ProposedViewSize(width: $0, height: nil)).height }
        )
    }
}
