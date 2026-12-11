import Accessibility
import SwiftData
import SwiftUI

/// Home: a phrase is chosen, the speech engine says it, and the message
/// shows it to the person listening.
///
/// Its frames come from the layout engine (docs/PORTING.md, step 4); its
/// controls are still Brickson's first ones, until Home is ported (step 5).
/// It keeps the rules that matter from the first build: every control is a standard `Button` with a label
/// (invariant 1), every tile speaks on the first activation (invariant 2), a
/// lingering look cannot make a phrase stutter (`SpokenUtteranceTracker`),
/// and nothing moves when state changes (the message and its status lines
/// keep their size).
///
/// Every frame comes from the layout engine (`HomeLayout`), from the space
/// the window gives Home, the person's text size and Bold Text, and the
/// library's largest category, never from which device it is on, in the
/// slot plan's own arrangement (`HomeLayout.Modes.phrasesAndTyping`). Top
/// to bottom: the message with its status line, and beside it Phrases above
/// Type; the safety row (on compact widths Yes, No and Emergency, then
/// Again and Get Attention; on regular ones Emergency, Yes, No, Again and
/// Get Attention in one row); the categories with Stop's well at their
/// leading top and Settings at their trailing end; then the phrase grid,
/// which takes what is left. Standard stacks place them, each at the size
/// the engine gives it, so the frames are the engine's and right-to-left
/// languages mirror them.
///
/// Typing is a state of Home (docs/DECISIONS.md, "Typing on Home"): Type,
/// offered where the whole safety row ends above the keyboard's room
/// (`HomeLayout.offersTyping`), puts the field in the message's place and
/// opens Apple's keyboard, Speak takes Again's place, Clear and Put Back
/// take two categories' places (`HomeLayout.typingCells`), the other
/// categories and the phrase tiles are dimmed in place, so nothing that
/// speaks sits under the keyboard.
/// Nothing moves. Everything a person needs while typing is above the room
/// the keyboard takes (`KeyboardAllowance`; docs/LESSONS.md, "Lay out
/// against a measured keyboard"). Phrases, Emergency and Settings leave
/// typing; the message being typed is kept (`DraftStore`). The categories
/// are nearest the keyboard because a slip onto one is harmless. No
/// control's label breaks a word: each one fits itself (`FittedLabel`). The
/// grid scrolls only where its tiles would otherwise be shorter than the
/// floor their width sets (`HomeLayout.TileFloor`): where the window has
/// too little room for the starter library at every control's floor
/// (docs/DECISIONS.md, "The layout engine", *Where the starter library
/// fits*), for a library larger than the starter one, or where a library
/// warning takes its room.
///
/// The rest board (docs/DECISIONS.md, "The late-stage profile"): where
/// Family Setup's second step chose one category, Home shows only its
/// phrases and Emergency's, and dims the other categories in their
/// places. It asks for the late stage's sizes, as
/// large as the window holds, and Yes, No, Emergency, Again and Get
/// Attention grow toward 4 degrees of the person's view. Every control
/// keeps its place relative to the others, and nothing moves between the
/// board's phrases and Emergency's.
///
/// Each region is an accessibility container, and assistive technologies
/// reach them in a fixed order that differs from the one on screen: Yes,
/// No, Emergency and Get Attention first, then Again, the message with
/// Phrases and Type, Stop when it shows, the categories and Settings, and
/// the phrases (`HomeRegion`). Voice Control and Full Keyboard Access know
/// the fixed controls by the names in `HomeControlNames`, their visible
/// words first.
struct HomeView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.legibilityWeight) private var legibilityWeight
    /// The sizes and the rest board Family Setup's choices asked for when
    /// Settings last closed (`BricksonApp`).
    @Environment(\.homeRequest) private var homeRequest
    @Query private var categories: [PhraseCategory]
    /// Every phrase. The grid and the rows' room are read from these, not
    /// through the categories, so a phrase whose words or place change in
    /// the Library shows changed (`CategorySelection.phrases(of:in:)`).
    @Query private var phrases: [Phrase]
    @State private var selectedCategoryID: UUID?
    /// Whether Home is typing. Type turns it on; Phrases, Emergency and
    /// opening Settings turn it off. Lowering the keyboard does not.
    @State private var isTyping = false
    @FocusState private var fieldIsFocused: Bool
    /// Whether Settings covers Home. Its button sets it; Settings' Back to
    /// Talking clears it (`settingsCover`).
    @Binding var showsSettings: Bool

    init(showsSettings: Binding<Bool>) {
        _showsSettings = showsSettings
    }

    var body: some View {
        let ordered = PhraseCategory.orderedForDisplay(categories)
        let emergency = CategorySelection.emergency(in: ordered)
        // The rest board's category, where it is still an everyday one of
        // the library: only it and Emergency show, so the grid's rows come
        // from the larger of the two (docs/DECISIONS.md, "The late-stage
        // profile").
        let board = homeRequest.restBoard.flatMap { chosen in
            ordered.first { $0.uuid == chosen.category && !$0.isEmergency }
        }
        let counts = CategorySelection.phraseCounts(phrases)
        let selected = CategorySelection.resolve(
            ordered,
            selectedID: selectedCategoryID,
            restBoard: board?.uuid,
            phraseCounts: counts
        )
        let largestCategoryCount = ordered
            .filter { board == nil || $0 === board || $0 === emergency }
            .map { counts[$0.uuid] ?? 0 }.max() ?? 0
        let text = HomeLayout.Text.measured(at: dynamicTypeSize, boldText: legibilityWeight == .bold)

        GeometryReader { proxy in
            // The sizes Family Setup's choices ask for, as large as this
            // window holds, with the rest board where one is chosen
            // (`ProfileChoice.Request`).
            let layout = homeRequest.layout(
                space: HomeLayout.Space(proxy),
                text: text,
                largestCategory: largestCategoryCount,
                modes: .phrasesAndTyping
            )

            // The regions are declared in the order assistive technologies
            // reach them (`HomeRegion`), each under the regions and gaps
            // above it on screen: until SwiftUI has applied their sort
            // priorities, the accessibility tree lists them as declared.
            ZStack(alignment: .topLeading) {
                ForEach(HomeRegion.allCases, id: \.self) { region in
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(Self.heights(above: region, in: layout).enumerated()), id: \.offset) { _, height in
                            Spacer(minLength: 0).frame(height: height)
                        }
                        switch region {
                        case .safety:
                            SafetyRow(
                                layout: layout,
                                isTyping: isTyping,
                                emergencyIsAvailable: emergency != nil,
                                isShowingEmergency: !isTyping && selected?.isEmergency == true,
                                showEmergency: {
                                    leaveTyping()
                                    selectedCategoryID = emergency?.uuid
                                }
                            )
                            .frame(height: layout.allocationHeight(of: HomeLayout.Slot.safetyRow))
                            .homeRegion(.safety)
                        case .message:
                            MessageRegion(
                                layout: layout,
                                messageLine: text.messageLine,
                                isTyping: isTyping,
                                isCovered: showsSettings,
                                fieldIsFocused: $fieldIsFocused,
                                showPhrases: { leaveTyping() },
                                startTyping: { startTyping() }
                            )
                            .frame(height: layout.allocationHeight(of: [.message, .statusLine]), alignment: .top)
                            .homeRegion(.message)
                        case .categories:
                            CategoriesAndSettings(
                                layout: layout,
                                categories: CategorySelection.shownInCategoryRow(ordered),
                                selectedID: isTyping ? nil : selected?.uuid,
                                restBoard: board?.uuid,
                                phraseCounts: counts,
                                typingCells: isTyping ? layout.typingCells : nil,
                                select: { selectedCategoryID = $0 },
                                showsSettings: $showsSettings
                            )
                            .frame(height: layout.allocationHeight(of: HomeLayout.Slot.categoriesRegion))
                            .homeRegion(.categories)
                        case .phrases:
                            HStack(spacing: 0) {
                                Spacer(minLength: 0).frame(width: layout.grid.frame.minX - layout.content.minX)
                                PhraseGrid(
                                    phrases: CategorySelection.phrases(of: selected?.uuid, in: phrases),
                                    isEmergency: selected?.isEmergency == true,
                                    isTyping: isTyping,
                                    layout: layout.grid,
                                    largestCategoryCount: largestCategoryCount,
                                    tileFont: layout.isRegular ? .regularTile : .compactTile
                                )
                                .frame(width: layout.grid.frame.width)
                                Spacer(minLength: 0).frame(width: layout.content.maxX - layout.grid.frame.maxX)
                            }
                            .frame(maxHeight: .infinity)
                            LibraryWarnings(topSpacing: layout.regionGap)
                        }
                    }
                }
            }
            .padding(.horizontal, HomeLayout.margins.horizontal)
            .padding(.vertical, HomeLayout.margins.vertical)
            // Where the room above the keyboard goes while typing, the
            // keyboard goes away; typing, and the message, stay.
            .onChange(of: layout.offersTyping) { _, offers in
                if !offers {
                    fieldIsFocused = false
                }
            }
        }
        // The keyboard overlays the bottom of Home instead of pushing it up,
        // so no control moves when it appears (invariant 11), and the
        // engine is given the window, not what the keyboard leaves of it.
        .ignoresSafeArea(.keyboard)
        // Settings closes onto the phrases: its Back to Talking sits over
        // Phrases, which does nothing while they show.
        .onChange(of: showsSettings) { _, isShown in
            if isShown {
                leaveTyping()
            }
        }
    }

    /// Type: starts typing, or, while typing with the keyboard lowered,
    /// brings the keyboard back. The field takes the cursor once it appears
    /// (`MessageField`).
    private func startTyping() {
        if isTyping {
            fieldIsFocused = true
        } else {
            isTyping = true
        }
    }

    /// Back to the phrases. The message being typed stays for the next
    /// Type.
    private func leaveTyping() {
        fieldIsFocused = false
        isTyping = false
    }

    /// What stands above `region` on screen, top to bottom: the inset
    /// above the first region, then each region and the gap under it, as
    /// the layout engine sizes them. Stacked above a region, they put it
    /// where it stands in Home's column of regions.
    private static func heights(above region: HomeRegion, in layout: HomeLayout) -> [CGFloat] {
        let column = [
            layout.firstRegionTopInset,
            layout.allocationHeight(of: [.message, .statusLine]),
            layout.regionGaps.aToC,
            layout.allocationHeight(of: HomeLayout.Slot.safetyRow),
            layout.regionGaps.cToB,
            layout.allocationHeight(of: HomeLayout.Slot.categoriesRegion),
            layout.regionGaps.bToD,
        ]
        let count = switch region {
        case .message: 1
        case .safety: 3
        case .categories: 5
        case .phrases: 7
        }
        return Array(column.prefix(count))
    }
}

extension HomeLayout.Space {
    /// The space a window gives a screen laid out by the engine: its size,
    /// and what the system keeps at each edge. The reader fills the window's
    /// safe area, so the window is the reader with its safe areas added
    /// back. Home and Settings' bar both read it this way, so Back to
    /// Talking lands on Phrases' frame.
    init(_ proxy: GeometryProxy) {
        let insets = proxy.safeAreaInsets
        let regions: [HomeLayout.ReservedRegion]
        if #available(iOS 27.1, *) {
            // Both queries include inactive regions so switching an input
            // method on cannot move a target. Apple returns reader-local
            // frames with margins included; translate to window coordinates
            // once, using the same safe-area origin as Home and Settings.
            regions = proxy.reservedRegions(kind: .division, options: .includeInactive, layoutDirectionBehavior: .mirrors).map {
                HomeLayout.ReservedRegion(kind: .division, frame: $0.frame.offsetBy(dx: insets.leading, dy: insets.top), isActive: $0.isActive)
            } + proxy.reservedRegions(kind: .occlusion, options: .includeInactive, layoutDirectionBehavior: .mirrors).map {
                HomeLayout.ReservedRegion(kind: .occlusion, frame: $0.frame.offsetBy(dx: insets.leading, dy: insets.top), isActive: $0.isActive)
            }
        } else {
            regions = []
        }
        self.init(
            size: CGSize(
                width: proxy.size.width + insets.leading + insets.trailing,
                height: proxy.size.height + insets.top + insets.bottom
            ),
            safeArea: HomeLayout.Insets(top: insets.top, leading: insets.leading, bottom: insets.bottom, trailing: insets.trailing),
            regions: regions
        )
        #if DEBUG
        // Both Home and Settings use this reader, so the test reservation
        // reaches their real views in the same available coordinate space.
        self = LaunchOptions.current.applyingLayoutFixture(to: self)
        #endif
    }
}

// MARK: - Message

/// Region A: the message with its status line under it, and beside them
/// Phrases above Type, which pick Home's mode like the two segments of a
/// segmented control: each only picks its own mode and shows selected
/// while it is on, so a repeat meets the same control and changes nothing
/// (docs/DECISIONS.md, "Home's slot plan"). While typing, the field takes
/// the message's frame. Settings' Back to Talking sits over Phrases
/// (`SettingsSafetyBar`), so closing Settings lands on a control that does
/// nothing while the phrases show.
///
/// Type is offered only where the whole safety row ends above the room
/// kept for the keyboard (`HomeLayout.offersTyping`), because typing never
/// hides the call for help. Elsewhere it stays in its place, dimmed, and
/// tells VoiceOver why; where the room goes while typing (the window
/// turns or shrinks, or the text grows), the keyboard is put away and the
/// field is dimmed too, so nothing that speaks is revealed under a resting
/// look and Phrases still leaves typing (docs/DECISIONS.md, "Typing on Home", *The
/// keyboard's room, measured*).
private struct MessageRegion: View {
    let layout: HomeLayout
    /// One line of the message font at the person's text size.
    let messageLine: CGFloat
    let isTyping: Bool
    /// Whether Settings covers Home.
    let isCovered: Bool
    let fieldIsFocused: FocusState<Bool>.Binding
    let showPhrases: () -> Void
    let startTyping: () -> Void

    var body: some View {
        let message = layout.frame(.message)
        HStack(alignment: .top, spacing: layout.horizontalGap(from: .message, to: .phrases)) {
            VStack(alignment: .leading, spacing: HomeLayout.statusSpacing) {
                Group {
                    if isTyping {
                        MessageField(
                            lines: max(1, Int((message.height - 2 * MessageField.inset) / max(1, messageLine))),
                            isAvailable: layout.offersTyping,
                            isFocused: fieldIsFocused
                        )
                    } else {
                        MessageText()
                    }
                }
                .frame(height: message.height, alignment: .top)
                StatusLines(width: layout.frame(.statusLine).width, isCovered: isCovered, isTyping: isTyping)
            }
            .frame(width: message.width, alignment: .leading)
            .homeAllocation(of: [.message, .statusLine], in: layout)
            VStack(spacing: layout.spacing) {
                ModeButton(names: HomeControlNames.phrases, systemImage: "square.grid.2x2.fill", isSelected: !isTyping, action: showPhrases)
                    .sized(as: .phrases, in: layout)
                    .accessibilityIdentifier("phrases")
                ModeButton(names: HomeControlNames.type, systemImage: "keyboard.fill", isSelected: isTyping, action: startTyping)
                    .sized(as: .type, in: layout)
                    .disabled(!layout.offersTyping)
                    .accessibilityHint(
                        layout.offersTyping
                            ? Text(verbatim: "")
                            : Text(
                                "Not available at this text size in this window: the keyboard would cover Emergency, Yes, No and Get Attention.",
                                comment: "VoiceOver hint on Home's Type while it is dimmed, because the window has no room for the safety buttons above the keyboard."
                            )
                    )
                    .accessibilityIdentifier("type")
            }
        }
    }
}

/// Phrases or Type: a standard `Button` that picks its mode. While its
/// mode is on it shows selected the way a category does (a check mark, a
/// ring and the Selected trait), so the choice never depends on colour, and
/// its words keep their place either way (`HomeLayout.selectableSideInset`).
private struct ModeButton: View {
    let names: ControlNames
    let systemImage: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            FittedLabel(names.visible, systemImage: isSelected ? "checkmark.circle.fill" : systemImage, font: .quickControl)
        }
        .buttonStyle(HomeButtonStyle(fill: Palette.controlFill, isSelected: isSelected, sideInset: HomeLayout.selectableSideInset))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityInputLabels(names.inputLabels)
    }
}

/// The message being typed, in the message's frame: Apple's own text field
/// and keyboard (docs/DECISIONS.md, "Typing uses Apple's keyboard"), with
/// the settings every typing field shares (`typingFieldTraits()`).
///
/// The words are the draft's (`DraftStore`), which keeps them across
/// launches and saves every change; the field only shows them. Return
/// arrives as a line break, which the draft turns into Speak
/// (docs/DECISIONS.md, "Return speaks"). Clear and Put Back change the
/// draft, and the field follows.
///
/// It has no placeholder: the system's placeholder grey measures under
/// 4.5:1 (invariant 6). Its edge is the control fill, which stands out
/// from the screen at 3:1 or better (`PaletteTests`), and its words are
/// primary ink. It takes the cursor just after it appears, which opens the
/// keyboard, and is dimmed while the window has no room for the safety row
/// above the keyboard (`HomeLayout.offersTyping`).
private struct MessageField: View {
    @Environment(DraftStore.self) private var drafts
    @Environment(SpeechService.self) private var speech
    /// How many lines show before the field scrolls: as many as the
    /// message's frame holds.
    let lines: Int
    /// Whether the keyboard may open: false where it would cover the
    /// safety row.
    let isAvailable: Bool
    let isFocused: FocusState<Bool>.Binding
    @State private var text = ""

    /// The room between the field's edge and its words.
    static let inset = Spacing.xSmall

    var body: some View {
        TextField(text: $text, prompt: Text(verbatim: ""), axis: .vertical) {
            Text("Message", comment: "What VoiceOver calls the field on Home where a message is typed.")
        }
        .typingFieldTraits()
        .font(LabelFont.message.font)
        .foregroundStyle(.primary)
        .lineLimit(lines)
        .focused(isFocused)
        .disabled(!isAvailable)
        .accessibilityIdentifier("messageField")
        .padding(Self.inset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay {
            RoundedRectangle(cornerRadius: HomeButtonStyle.cornerRadius, style: .continuous)
                .strokeBorder(Palette.controlFill, lineWidth: 2)
        }
        .onAppear {
            text = drafts.text
        }
        // The cursor, and with it the keyboard, a moment after the field
        // appears: set as it appears, a new field may not be ready to take
        // it yet.
        .task {
            if isAvailable {
                isFocused.wrappedValue = true
            }
        }
        .onChange(of: text) { _, proposed in
            let outcome = drafts.perform(.propose(proposed))
            if let words = outcome.textToSpeak {
                speech.speak(words)
            }
            if outcome.fieldNeedsUpdate {
                text = drafts.text
            }
        }
        .onChange(of: drafts.text) { _, draft in
            if text != draft {
                text = draft
            }
        }
    }
}

/// The message itself. Two lines of the message font at the person's text
/// size are always reserved, by an invisible placeholder, so nothing below
/// moves when a message appears or changes. A longer message scrolls inside
/// them. It shrinks only as far as its widest word needs to fit the width,
/// never below the default size, set in lines and drawn at the person's own
/// size, scaled down to fit (`MessageFit`). Every phrase start, Again
/// included, shows the message from the top. Before anything is spoken it
/// shows a placeholder, or, until Family Setup has been opened once, the
/// line that tells a family where setup is (`FirstRunHint`).
private struct MessageText: View {
    @Environment(SpeechService.self) private var speech
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.legibilityWeight) private var legibilityWeight
    @Environment(\.showsSetupHint) private var showsSetupHint

    var body: some View {
        let font = LabelFont.message
        let completeText = speech.lastSpokenText ?? (showsSetupHint ? FirstRunHint.text : String(
            localized: "Choose a phrase to speak it.",
            comment: "Shown where the spoken message appears, before anything has been spoken."
        ))
        let text = HomePhraseLabel.visibleText(completeText)

        Text(verbatim: " ")
            .font(font.font)
            .lineLimit(2, reservesSpace: true)
            .frame(maxWidth: .infinity)
            .hidden()
            .accessibilityHidden(true)
            .overlay(alignment: .topLeading) {
                GeometryReader { proxy in
                    let passages = HomePhraseLabel.passages(in: text)
                    ScrollView {
                        Group {
                            if passages.count <= 1 {
                                passage(text, width: proxy.size.width)
                            } else {
                                LazyVStack(alignment: .leading, spacing: 0) {
                                    ForEach(passages.indices, id: \.self) { index in
                                        // The original unbroken word already exceeds the
                                        // message width. Keep the same fallback size across
                                        // all passages, as for one word that will not fit.
                                        Text(verbatim: passages[index])
                                            .font(font.font)
                                            .textSize(min(dynamicTypeSize, .large))
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                }
                                .accessibilityElement(children: .ignore)
                                .accessibilityAddTraits(.isStaticText)
                            }
                        }
                        .accessibilityLabel(Text(verbatim: HomePhraseLabel.accessibleText(completeText, visible: text)))
                        .accessibilityHint(
                            text == completeText
                                ? Text(verbatim: "")
                                : Text("The display shows part of the phrase. Again uses the full phrase.")
                        )
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    // A new view, so a new scroll position, on every phrase
                    // start: Again and the same phrase chosen again show the
                    // first words too, not where the last reader left it.
                    .id(speech.phraseStartCount)
                }
            }
    }

    /// Primary ink and the same Text view at every size, including when
    /// a word is wider than the message and has to wrap.
    private func passage(_ text: String, width: CGFloat) -> some View {
        let font = LabelFont.message
        let fit = font.legible(legibilityWeight).messageFit(for: text, at: dynamicTypeSize, width: width)
        return Text(verbatim: fit.lines.map { $0.joined(separator: "\n") } ?? text)
            .font(font.font)
            .lineLimit(fit.lines.map { max($0.count, 1) })
            .minimumScaleFactor(fit.smallestScale)
            .textSize(fit.cap)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Status lines

/// What the person cannot hear: audio that failed or a very low volume
/// (invariant 4), the alarm sounding, and speech in progress; and a typed
/// message that cannot be kept (invariant 5). Passive text only, never a
/// control.
///
/// They sit under the message, in the part of Home the software keyboard
/// never covers, so they stay visible while typing. They share one line
/// that is always laid out: it holds invisible copies of "Speaking",
/// "Sounding", every audio warning and both of the draft's and keeps the
/// tallest one's height, so nothing moves when one appears. A warning takes
/// the line over: when something cannot be heard, that is what the person
/// needs to know. Then the alarm, which sounds until someone chooses Stop,
/// then speech, then the draft's problem, which lasts until the next save
/// (`HomeStatusLine`). To keep the line short, it shows each warning's
/// compact text and gives VoiceOver the full sentence, as the reference app
/// did. The library warnings sit under the phrase grid instead
/// (`LibraryWarnings`).
private struct StatusLines: View {
    @Environment(SpeechService.self) private var speech
    @Environment(AudioSafetyMonitor.self) private var audioSafety
    @Environment(AttentionAlertPlayer.self) private var attention
    @Environment(DraftStore.self) private var drafts
    let width: CGFloat
    /// Whether Settings covers Home. Its cover shows these problems on its
    /// own line, but VoiceOver hears them from here, so while it is open
    /// the words name Back first: neither Again nor Get Attention is on
    /// Settings (`SpeechRecoveryAction.dismissThenRepeat`).
    let isCovered: Bool
    /// Whether Home is typing. Speak is in Again's place then, so a phrase
    /// cut off names Phrases first (`SpeechRecoveryAction.showPhrasesThenRepeat`).
    let isTyping: Bool

    private var recovery: SpeechRecoveryAction {
        isCovered ? .dismissThenRepeat : isTyping ? .showPhrasesThenRepeat : .repeatLast
    }

    private var audioSafetyPolicy: AudioSafetyPolicy {
        AudioSafetyPolicy(
            attentionState: attention.state,
            speechInterruptionState: speech.speechInterruptionState,
            speechRecoveryAction: recovery,
            audioSessionHealthy: audioSafety.audioSessionHealthy,
            outputVolume: audioSafety.outputVolume
        )
    }

    private var audioIssue: HomeAudioIssue? { audioSafetyPolicy.issue }

    private static let speaking = String(
        localized: "Speaking",
        comment: "Shown under the message while a phrase is being spoken."
    )
    private static let speakingImage = "speaker.wave.2.fill"
    private static let sounding = String(
        localized: "Sounding",
        comment: "Shown under the message while the Get Attention alarm sounds."
    )
    private static let soundingSentence = String(
        localized: "Get Attention is sounding.",
        comment: "What VoiceOver reads for the status line while the Get Attention alarm sounds."
    )
    private static let soundingImage = "bell.and.waves.left.and.right.fill"

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            ZStack(alignment: .topLeading) {
                FittedLine(text: Self.speaking, systemImage: Self.speakingImage, font: .status, width: width)
                    .hidden()
                    .accessibilityHidden(true)
                FittedLine(text: Self.sounding, systemImage: Self.soundingImage, font: .status, width: width)
                    .hidden()
                    .accessibilityHidden(true)
                ForEach(HomeAudioIssue.allCases, id: \.self) { candidate in
                    FittedLine(text: candidate.compactMessage, systemImage: candidate.systemImage, font: .status, width: width)
                        .hidden()
                        .accessibilityHidden(true)
                }
                ForEach(DraftIssue.allCases, id: \.self) { candidate in
                    FittedLine(text: candidate.compactMessage, systemImage: candidate.systemImage, font: .status, width: width)
                        .hidden()
                        .accessibilityHidden(true)
                }
                switch HomeStatusLine(
                    issue: audioIssue, alarmIsSounding: attention.isSounding, isSpeaking: speech.isSpeaking, draftIssue: drafts.issue
                ) {
                case .issue(let issue):
                    FittedLine(text: issue.compactMessage, systemImage: issue.systemImage, font: .status, width: width)
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel(issue.message)
                case .sounding:
                    FittedLine(text: Self.sounding, systemImage: Self.soundingImage, font: .status, width: width)
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel(Self.soundingSentence)
                case .speaking:
                    FittedLine(text: Self.speaking, systemImage: Self.speakingImage, font: .status, width: width)
                        .accessibilityElement(children: .combine)
                case .draft(let issue):
                    FittedLine(text: issue.compactMessage, systemImage: issue.systemImage, font: .status, width: width)
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel(issue.message)
                case nil:
                    EmptyView()
                }
            }
        }
        .font(LabelFont.status.font)
        .frame(maxWidth: .infinity, alignment: .leading)
        .allowsHitTesting(false)
        // Text appearing on screen is not announced, so VoiceOver users are
        // told each audio problem as it happens (invariant 4). Ambient
        // problems are announced when they appear, including one present at
        // launch, even while the line shows an alarm or speech warning
        // first. A cut-off phrase is announced on every cut-off, even when
        // the warning is already showing, because each one is a new event.
        .onChange(of: audioSafetyPolicy.ambientIssue, initial: true) { _, newIssue in
            guard let issue = AudioAnnouncementPolicy.ambientIssueToAnnounce(newIssue) else {
                return
            }
            announce(issue)
        }
        // Every failed or cut-off alarm is announced, a retry that fails
        // again included, because each is a new event
        // (`AttentionAlertPlayer.failureSequence`).
        .onChange(of: attention.failureSequence) {
            guard let issue = AudioAnnouncementPolicy.attentionIssueToAnnounce(attention.state, recoveryAction: recovery) else {
                return
            }
            announce(issue)
        }
        // A typed message that cannot be kept, or was not restored, is told
        // to VoiceOver when it happens, like a sound problem (invariant 5),
        // and a change refused at the length limit on every refusal, a
        // second in a row included (`DraftIssue.isAnnouncedWhenItShows`),
        // and while a failed save holds the status line too, so a keystroke
        // that did nothing is never silent.
        .onChange(of: drafts.issue, initial: true) { _, issue in
            if let issue, issue.isAnnouncedWhenItShows {
                AccessibilityNotification.Announcement(issue.message).post()
            }
        }
        .onChange(of: drafts.refusals) {
            AccessibilityNotification.Announcement(DraftIssue.reachedLimit.message).post()
        }
        .onChange(of: speech.speechInterruptionSequence) {
            guard let issue = AudioAnnouncementPolicy.speechIssueToAnnounce(
                speech.speechInterruptionState,
                recoveryAction: recovery
            ) else {
                return
            }
            announce(issue)
        }
    }

    private func announce(_ issue: HomeAudioIssue) {
        AccessibilityNotification.Announcement(
            AudioAnnouncementPolicy.announcement(for: issue)
        ).post()
    }

}

// MARK: - Library warnings

/// A library that could not be saved, or could not be filled (invariant 5).
/// Passive text only, never a control. Both are decided once at launch and
/// never change while the app runs.
///
/// They sit under the phrase grid, which gives up the height they need: a
/// long warning at a large text size shortens the grid (which then scrolls)
/// and never pushes Yes, No or Emergency off the screen.
private struct LibraryWarnings: View {
    @Environment(\.isVolatileStore) private var isVolatileStore
    @Environment(\.phraseLibraryIssue) private var phraseLibraryIssue
    let topSpacing: CGFloat

    var body: some View {
        if isVolatileStore || phraseLibraryIssue != nil {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                if isVolatileStore {
                    warning(
                        String(localized: "Phrases can't be saved right now. Changes will be lost when the app closes."),
                        systemImage: "externaldrive.badge.exclamationmark"
                    )
                }
                if let phraseLibraryIssue {
                    warning(phraseLibraryIssue.message, systemImage: "exclamationmark.bubble.fill")
                }
            }
            .font(LabelFont.status.font)
            .frame(maxWidth: .infinity, alignment: .leading)
            .allowsHitTesting(false)
            .padding(.top, topSpacing)
        }
    }

    private func warning(_ message: String, systemImage: String) -> some View {
        Label(message, systemImage: systemImage)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
    }
}

// MARK: - Safety row

/// Controls that stay in the same place in every state. On compact widths,
/// two rows: Yes, No and Emergency, then Again and Get Attention, Get
/// Attention directly under Emergency, both as wide as Phrases and Type
/// above them; on regular widths, the slot plan's one row, Emergency, Yes,
/// No, Again and Get Attention, with Stop's well under Emergency
/// (`HomeLayout`).
///
/// Yes and No speak at once, and Again repeats the last message; Emergency
/// only switches to the emergency phrases, so a stray look on it never says
/// anything, and it leaves typing. While the emergency phrases show,
/// Emergency is marked selected the same way a category is (a check mark,
/// a ring and the Selected trait), because the emergency category has no
/// button of its own. Get Attention starts the alarm on its first
/// activation and only starts it: Stop is in its own well among the
/// categories (`StopWell`), so a look held on Get Attention never stops
/// what it started (invariant 10; docs/DECISIONS.md, "Get Attention and
/// Stop on Home"). While typing, Speak takes Again's place: it says the
/// message being typed, and both speak, so neither is the other's
/// opposite.
///
/// Assistive technologies reach Yes, No, Emergency and Get Attention, then
/// Again or Speak, wherever each stands (`HomeRegion`).
///
/// Yes, No, Again and Speak carry no icon. Beside the word, No's
/// thumbs-down was read as part of it ("g)No") by the text recognizer in
/// `LaunchTests`, and PR #13 had dropped these icons for the same reason.
private struct SafetyRow: View {
    @Environment(SpeechService.self) private var speech
    @Environment(AttentionAlertPlayer.self) private var attention
    @Environment(DraftStore.self) private var drafts
    let layout: HomeLayout
    let isTyping: Bool
    let emergencyIsAvailable: Bool
    let isShowingEmergency: Bool
    let showEmergency: () -> Void

    /// The controls are declared in the order they are reached
    /// (`HomeRegion.safetyRowOrder`), the order the accessibility tree
    /// lists them in until SwiftUI has applied their sort priorities, and
    /// each stands at its own frame
    /// from the engine: in one row on regular widths, Emergency first, and
    /// in two on compact ones.
    var body: some View {
        SafetyRowLayout(layout: layout, slots: HomeRegion.safetyRowOrder) {
            ForEach(HomeRegion.safetyRowOrder, id: \.self) { slot in
                control(slot)
                    .accessibilitySortPriority(HomeRegion.sortPriority(inSafetyRow: slot))
            }
        }
    }

    @ViewBuilder
    private func control(_ slot: HomeLayout.Slot) -> some View {
        switch slot {
        case .emergency: emergencyButton
        case .yes: yes
        case .no: no
        case .again: againOrSpeak
        case .getAttention: getAttention
        default: EmptyView()
        }
    }

    @ViewBuilder
    private var againOrSpeak: some View {
        if isTyping {
            speak
        } else {
            again
        }
    }

    private var yes: some View {
        Button {
            speech.speak(String(localized: "Yes.", comment: "Spoken when the Yes control is chosen."))
        } label: {
            FittedLabel(HomeControlNames.yes.visible, font: .quickControl)
        }
        .buttonStyle(HomeButtonStyle(fill: Palette.controlFill))
        .sized(as: .yes, in: layout)
        .accessibilityInputLabels(HomeControlNames.yes.inputLabels)
    }

    private var no: some View {
        Button {
            speech.speak(String(localized: "No.", comment: "Spoken when the No control is chosen."))
        } label: {
            FittedLabel(HomeControlNames.no.visible, font: .quickControl)
        }
        .buttonStyle(HomeButtonStyle(fill: Palette.controlFill))
        .sized(as: .no, in: layout)
        .accessibilityInputLabels(HomeControlNames.no.inputLabels)
    }

    private var again: some View {
        Button {
            speech.repeatLast()
        } label: {
            FittedLabel(HomeControlNames.again.visible, font: .quickControl)
        }
        .buttonStyle(HomeButtonStyle(fill: Palette.controlFill))
        .sized(as: .again, in: layout)
        .disabled(speech.lastSpokenText == nil)
        .accessibilityInputLabels(HomeControlNames.again.inputLabels)
    }

    /// Says the whole message being typed and keeps it (docs/DECISIONS.md,
    /// "The typed message"). Disabled while there is nothing to say, as
    /// Again is before anything has been spoken.
    private var speak: some View {
        Button {
            if let words = drafts.perform(.speak).textToSpeak {
                speech.speak(words)
            }
        } label: {
            FittedLabel(HomeControlNames.speak.visible, font: .quickControl)
        }
        .buttonStyle(HomeButtonStyle(fill: Palette.controlFill))
        .sized(as: .again, in: layout)
        .disabled(!drafts.composer.canSpeak)
        .accessibilityInputLabels(HomeControlNames.speak.inputLabels)
    }

    private var emergencyButton: some View {
        Button {
            showEmergency()
        } label: {
            FittedLabel(
                HomeControlNames.emergency.visible,
                systemImage: isShowingEmergency ? "checkmark.circle.fill" : "exclamationmark.triangle.fill",
                font: .quickControl
            )
        }
        .buttonStyle(HomeButtonStyle(
            fill: Palette.emergencyFill,
            isSelected: isShowingEmergency,
            sideInset: HomeLayout.selectableSideInset
        ))
        .sized(as: .emergency, in: layout)
        .disabled(!emergencyIsAvailable)
        .accessibilityAddTraits(isShowingEmergency ? .isSelected : [])
        .accessibilityInputLabels(HomeControlNames.emergency.inputLabels)
    }

    /// Never disabled: choosing it again while the alarm sounds never
    /// silences it (`AttentionAlertPlayer.start()`), and a control that
    /// greys out while the alarm sounds would look broken to the person
    /// calling.
    /// It tells VoiceOver it makes its own sound (`playsSound`).
    private var getAttention: some View {
        Button {
            attention.start()
        } label: {
            FittedLabel(HomeControlNames.getAttention.visible, systemImage: "bell.fill", font: .quickControl)
        }
        .buttonStyle(HomeButtonStyle(fill: Palette.attentionFill))
        .sized(as: .getAttention, in: layout)
        .accessibilityAddTraits(.playsSound)
        .accessibilityInputLabels(HomeControlNames.getAttention.inputLabels)
        .accessibilityIdentifier("getAttention")
    }
}

// MARK: - Categories, Stop and Settings

/// Stop's well, the category buttons and Settings, in one of three fixed
/// arrangements chosen from the width (`HomeLayout.CategoryArrangement`):
/// wide windows take a band, with Stop above the first category and the
/// other three and Settings at the band's full height; narrower ones take
/// three columns, or two. In each, Stop is at the leading top with a
/// category directly under it, so a look still resting where Stop was
/// meets a category, which only changes which phrases show (invariant 10).
///
/// Settings is for the family. It opens a cover with its own safety bar
/// (`settingsCover`), and is reached after the categories by assistive
/// technologies (`HomeRegion.lastInRegion`). Each category has a cell of
/// its own; a library with more than four keeps the rest in the last cell,
/// which scrolls (`CategorySelection.inCell`). Nothing else here scrolls,
/// and nothing moves when Stop appears or goes.
private struct CategoriesAndSettings: View {
    @Environment(DraftStore.self) private var drafts
    let layout: HomeLayout
    let categories: [PhraseCategory]
    let selectedID: UUID?
    /// The rest board's category: every other one is dimmed in its place.
    /// Nil where Home shows every category.
    let restBoard: UUID?
    /// How many phrases each category holds: one with too few is dimmed
    /// in its place (`CategorySelection.isDimmed`).
    let phraseCounts: [UUID: Int]
    /// While typing, the cells that show Clear and Put Back; the other
    /// categories are dimmed then. Nil while the phrases show.
    let typingCells: HomeLayout.TypingCells?
    let select: (UUID) -> Void
    @Binding var showsSettings: Bool

    var body: some View {
        switch layout.categoryArrangement {
        case .band:
            HomeControlRow(layout: layout, slots: [.stop, .category(1), .category(2), .category(3), .settings]) { slot in
                if slot == .stop {
                    VStack(spacing: layout.categoryRowGaps[0]) {
                        stop
                        cell(0)
                    }
                } else {
                    control(slot)
                }
            }
        case .threeColumns:
            VStack(alignment: .leading, spacing: layout.categoryRowGaps[0]) {
                HomeControlRow(layout: layout, slots: [.stop, .category(0), .category(1)], control: control)
                HomeControlRow(layout: layout, slots: [.category(2), .category(3), .settings], control: control)
            }
        case .twoColumns:
            VStack(alignment: .leading, spacing: 0) {
                HomeControlRow(layout: layout, slots: [.stop, .category(0)], control: control)
                Spacer(minLength: 0).frame(height: layout.categoryRowGaps[0])
                HomeControlRow(layout: layout, slots: [.category(1), .category(2)], control: control)
                Spacer(minLength: 0).frame(height: layout.categoryRowGaps[1])
                HomeControlRow(layout: layout, slots: [.category(3), .settings], control: control)
            }
        }
    }

    @ViewBuilder
    private func control(_ slot: HomeLayout.Slot) -> some View {
        switch slot {
        case .stop: stop
        case .category(let index): cell(index)
        case .settings: settings
        default: EmptyView()
        }
    }

    private var stop: some View {
        StopWell()
            .sized(as: .stop, in: layout)
            .accessibilitySortPriority(HomeRegion.firstInRegion)
    }

    private var settings: some View {
        SettingsButton(isPresented: $showsSettings, showsName: layout.settingsShowsName)
            .sized(as: .settings, in: layout)
            .accessibilitySortPriority(HomeRegion.lastInRegion)
    }

    /// The category cell at `index`. In the band, the first cell is under
    /// Stop and the others take the band's full height. The first is
    /// reached straight after Stop, wherever it stands (`HomeRegion`).
    /// While typing, two cells show Clear and Put Back instead
    /// (`HomeLayout.typingCells`), and the others' categories are dimmed:
    /// choosing one would leave typing and turn the dimmed phrases under a
    /// look resting there into phrases that speak (docs/DECISIONS.md,
    /// "Typing on Home"). On the rest board, every category but the
    /// board's is dimmed in its place, and elsewhere a category with too
    /// few phrases (docs/DECISIONS.md, "Four phrases in every category"),
    /// so nothing moves (invariant 8).
    @ViewBuilder
    private func cell(_ index: Int) -> some View {
        Group {
            if let typingCells, index == typingCells.clear {
                DraftButton(
                    names: HomeControlNames.clear, systemImage: "xmark.circle.fill", identifier: "clear",
                    isAvailable: drafts.composer.canClear, edit: .clear
                )
            } else if let typingCells, index == typingCells.putBack {
                DraftButton(
                    names: HomeControlNames.putBack, systemImage: "arrow.uturn.backward.circle.fill", identifier: "putBack",
                    isAvailable: drafts.composer.canRestore, edit: .restoreCleared
                )
            } else {
                CategoryCell(
                    categories: CategorySelection.inCell(index, of: categories, cells: HomeLayout.categoryCapacity),
                    buttonHeight: layout.categoryHeight,
                    spacing: layout.spacing,
                    selectedID: selectedID,
                    restBoard: restBoard,
                    phraseCounts: phraseCounts,
                    select: select
                )
                .disabled(typingCells != nil)
            }
        }
        .sized(as: .category(index), in: layout)
        .accessibilitySortPriority(index == 0 ? HomeRegion.secondInRegion : 0)
    }
}

/// Clear or Put Back, in a category's cell while typing. Clear empties the
/// message being typed; Put Back brings back what Clear just took, once
/// (docs/DECISIONS.md, "The typed message"). Each is disabled while it
/// cannot act, and nothing else ever takes the other's place, so a held
/// look never meets an undo where it chose Clear.
private struct DraftButton: View {
    @Environment(DraftStore.self) private var drafts
    let names: ControlNames
    let systemImage: String
    let identifier: String
    let isAvailable: Bool
    let edit: MessageComposer.Edit

    var body: some View {
        Button {
            drafts.perform(edit)
        } label: {
            FittedLabel(names.visible, systemImage: systemImage, font: .category)
        }
        .buttonStyle(HomeButtonStyle(fill: Palette.controlFill, sideInset: HomeLayout.selectableSideInset))
        .disabled(!isAvailable)
        .accessibilityInputLabels(names.inputLabels)
        .accessibilityIdentifier(identifier)
    }
}

/// Stop, in a well of its own that shows it only while the alarm sounds.
/// The well keeps its frame whether it is empty or not, so nothing moves
/// when Stop appears or goes (invariant 8), and an empty well is hidden
/// from assistive technologies. Stop only stops: Get Attention, which
/// starts the alarm, is elsewhere, so no control turns into its opposite
/// in place (invariant 10).
private struct StopWell: View {
    @Environment(AttentionAlertPlayer.self) private var attention

    var body: some View {
        if attention.isSounding {
            Button {
                attention.stop()
            } label: {
                FittedLabel(HomeControlNames.stop.visible, systemImage: "bell.slash.fill", font: .category)
            }
            .buttonStyle(HomeButtonStyle(fill: Palette.stopFill))
            .accessibilityInputLabels(HomeControlNames.stop.inputLabels)
            .accessibilityIdentifier("stopAlert")
        } else {
            Color.clear
                .accessibilityHidden(true)
        }
    }
}

/// One category cell: a button for its category, filling the cell, or,
/// in a library with more categories than cells, the rest of them in a
/// list that scrolls inside the last cell. The starter library never
/// scrolls here. The selected category is filled with the phrase colour
/// and shows a check mark and a ring (so the choice never depends on
/// colour alone), and carries the Selected trait for VoiceOver and Voice
/// Control. Every category has the side inset of a control that shows
/// selected, which the ring never reaches, so its words keep their place
/// whether it is selected or not (`HomeLayout.selectableSideInset`). An
/// empty cell shows nothing and is hidden from assistive technologies. On
/// the rest board, a category other than the board's is dimmed, and
/// elsewhere one with too few phrases, which says why to VoiceOver
/// (`CategorySelection.isDimmed`).
private struct CategoryCell: View {
    let categories: ArraySlice<PhraseCategory>
    let buttonHeight: CGFloat
    let spacing: CGFloat
    let selectedID: UUID?
    let restBoard: UUID?
    let phraseCounts: [UUID: Int]
    let select: (UUID) -> Void

    var body: some View {
        if categories.count > 1 {
            ScrollView {
                VStack(spacing: spacing) {
                    ForEach(categories) { category in
                        button(category)
                            .frame(height: buttonHeight)
                    }
                }
            }
        } else if let category = categories.first {
            button(category)
        } else {
            Color.clear
                .accessibilityHidden(true)
        }
    }

    private func button(_ category: PhraseCategory) -> some View {
        let isSelected = category.uuid == selectedID
        return Button {
            select(category.uuid)
        } label: {
            FittedLabel(
                category.name,
                systemImage: isSelected ? "checkmark.circle.fill" : category.symbolName,
                font: .category
            )
        }
        .buttonStyle(HomeButtonStyle(
            fill: isSelected ? Palette.phraseFill : Palette.controlFill,
            isSelected: isSelected,
            sideInset: HomeLayout.selectableSideInset
        ))
        .disabled(CategorySelection.isDimmed(category, restBoard: restBoard, phraseCounts: phraseCounts))
        .accessibilityHint(
            restBoard == nil && !CategorySelection.isOffered(category, phraseCounts: phraseCounts)
                ? Text(
                    "Shown once it has four phrases. Phrases are added in Settings.",
                    comment: "VoiceOver hint on a dimmed category button on Home, because the category has fewer than four phrases."
                )
                : Text(verbatim: "")
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Phrases

/// The scrolling message includes every character a person can type.
/// Older stores can still contain longer words. Keep their previews
/// within today's limits without splitting a character or changing speech.
nonisolated enum HomePhraseLabel {
    static func visibleText(_ text: String) -> String {
        let byteLimit = MessageComposer.maximumUTF8Bytes
        // Include one complete scalar beyond the byte limit so an unfinished
        // character crossing it can be discarded, even for a very long run
        // of combining marks. Never segment the entire oversized field.
        let sample = text.utf8.count > byteLimit
            ? String(decoding: text.utf8.prefix(byteLimit + 4), as: UTF8.self)
            : text
        var prefix = sample.prefix(MessageComposer.maximumLength)
        while prefix.utf8.count > byteLimit {
            prefix = prefix.dropLast()
        }
        return prefix.utf8.count == text.utf8.count ? text : String(prefix) + "…"
    }

    /// Long, unbroken runs of flags or joined characters take much longer
    /// for Text to shape than ordinary words. A 512-flag run took about
    /// 130 ms at AX5 on the Mac simulator, and 768 flags took 300 ms.
    /// A run of 1,024 family emoji took about 125 ms. Keep smaller runs
    /// and ordinary paragraphs together, and defer layout of larger runs.
    static func passages(in text: String) -> [String] {
        guard WordFit.words(in: text).contains(where: needsDeferredLayout) else { return [text] }
        var remaining = text[...]
        var result: [String] = []
        while !remaining.isEmpty {
            let next = remaining.prefix(128)
            if next.endIndex == remaining.endIndex {
                result.append(String(remaining))
                break
            }
            let end = next.lastIndex(where: \.isWhitespace).map { next.index(after: $0) } ?? next.endIndex
            result.append(String(remaining[..<end]))
            remaining = remaining[end...]
        }
        return result
    }

    private static func needsDeferredLayout(_ word: Substring) -> Bool {
        var regionalIndicators = 0
        var joiners = 0
        for scalar in word.unicodeScalars {
            switch scalar.value {
            case 0x1F1E6...0x1F1FF:
                regionalIndicators += 1
                if regionalIndicators > 1_024 { return true }
            case 0x200D:
                joiners += 1
                if joiners > 3_072 { return true }
            default:
                break
            }
        }
        return false
    }

    /// Preserve distinguishable endings for assistive technologies within
    /// the byte limit. A legacy field of several megabytes stays out of the
    /// accessibility tree as well as the visual layout.
    static func accessibleText(_ text: String, visible: String) -> String {
        text.utf8.count <= MessageComposer.maximumUTF8Bytes ? text : visible
    }
}

/// The selected category's phrases in a fixed grid, dimmed while typing.
/// Position never depends on use (invariant 8): the order is the stored order, the columns come
/// from the width, and the rows from the largest category, so a tile keeps
/// its place whichever category is showing. Tiles share the height the
/// grid has (the engine's, less any library warning under it); only where
/// that would make them shorter than the floor their width sets
/// (`HomeLayout.TileFloor`) does the grid scroll instead.
private struct PhraseGrid: View {
    @Environment(SpeechService.self) private var speech
    @Environment(\.phraseLibraryIssue) private var phraseLibraryIssue
    /// The showing category's phrases, in order; nil for no category.
    let phrases: [LibrarySnapshot.Phrase]?
    /// Whether they are Emergency's, drawn in its colour.
    let isEmergency: Bool
    /// While typing the tiles stay in place, dimmed, as the categories are:
    /// nothing that speaks sits under the keyboard, and lowering it reveals
    /// nothing that speaks. By nearest edge, a look resting on the grid
    /// rests on a tile that does nothing, not in empty space nearest Clear
    /// or Put Back; by nearest centre, the top of the top row is still
    /// nearer them (docs/DECISIONS.md, "Typing on Home", *Open: by centre,
    /// dimmed phrases border Clear and Put Back*).
    let isTyping: Bool
    /// The engine's grid: its columns and its tiles' floor.
    let layout: HomeLayout.Grid
    let largestCategoryCount: Int
    let tileFont: LabelFont

    var body: some View {
        GeometryReader { proxy in
            // A warning can reduce D's height, but never its resolved
            // column lanes or its fixed camera/fold exclusion.
            let sizing = layout.reflow(in: CGRect(origin: .zero, size: proxy.size), phraseCount: largestCategoryCount)
            if let phrases {
                let grid = FixedColumns(phrases, layout: sizing) { phrase in
                    let visibleText = HomePhraseLabel.visibleText(phrase.text)
                    Button {
                        speech.speak(phrase.text)
                    } label: {
                        FittedLabel(visibleText, font: tileFont)
                    }
                    .buttonStyle(HomeButtonStyle(
                        fill: isEmergency ? Palette.emergencyFill : Palette.phraseFill
                    ))
                    .frame(height: sizing.tileSize.height)
                    // Lets the UI tests tell phrase tiles from controls
                    // (LaunchTests' accessibility audit). Not spoken.
                    .accessibilityIdentifier("phraseTile")
                    .accessibilityLabel(Text(verbatim: HomePhraseLabel.accessibleText(phrase.text, visible: visibleText)))
                    .accessibilityHint(
                        visibleText == phrase.text
                            ? Text(verbatim: "")
                            : Text("The full phrase is spoken when this is chosen.")
                    )
                }

                // Keep native pan cancellation even when every tile fits:
                // a scroll attempt must not become a Button activation.
                // A deliberate touch drag may bounce the phrase content;
                // its settled frames and the fixed Home controls stay put.
                // docs/DECISIONS.md, "Phrase-grid drag cancellation".
                ScrollView { grid }
                    .scrollBounceBehavior(.always)
                    .disabled(isTyping)
                    // The scroll view itself ends at the fixed camera
                    // boundary. Capping tile sizing alone would still let
                    // scrolled content paint through the excluded strip.
                    .frame(width: sizing.frame.width, height: sizing.frame.height, alignment: .topLeading)
                    .homeRegion(.phrases)
            } else if phraseLibraryIssue == nil {
                Text("No phrases yet.")
                    .font(.title2)
                    .homeRegion(.phrases)
            }
        }
    }
}

// MARK: - Fixed columns

/// Items in the engine's ordered column lanes, with its gaps between them.
/// A fold can separate two pairs of differently sized lanes. A short last
/// row keeps its cells at the same widths and places as the rows above, so
/// a slot is in the same place whatever fills it (invariant 8).
///
/// It is built from plain stacks rather than a lazy grid: lazy rows disappear
/// while Apple's accessibility audit increases the text size, so the audit
/// cannot compare them (docs/log/2026-10-21-ui-test-diagnosis.md).
private struct FixedColumns<Item: Identifiable, Cell: View>: View {
    let items: [Item]
    let layout: HomeLayout.Grid
    let cell: (Item) -> Cell

    init(_ items: [Item], layout: HomeLayout.Grid, @ViewBuilder cell: @escaping (Item) -> Cell) {
        self.items = items
        self.layout = layout
        self.cell = cell
    }

    var body: some View {
        let columns = layout.columns
        VStack(spacing: layout.spacing) {
            ForEach(Array(stride(from: 0, to: items.count, by: columns)), id: \.self) { start in
                HStack(spacing: 0) {
                    ForEach(items[start..<min(start + columns, items.count)].enumerated(), id: \.element.id) { column, item in
                        HStack(spacing: 0) {
                            if column > 0 {
                                Spacer(minLength: 0).frame(width: layout.columnFrames[column].minX - layout.columnFrames[column - 1].maxX)
                            }
                            cell(item)
                                .frame(width: layout.columnFrames[column].width)
                        }
                    }
                    // Empty cells keep a short row's tiles at the full rows'
                    // width and place.
                    ForEach(min(columns, items.count - start)..<columns, id: \.self) { column in
                        HStack(spacing: 0) {
                            if column > 0 {
                                Spacer(minLength: 0).frame(width: layout.columnFrames[column].minX - layout.columnFrames[column - 1].maxX)
                            }
                            Color.clear
                                .frame(width: layout.columnFrames[column].width, height: 0)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Regions

/// A fixed logical row. Its cells and the gaps between them come from the
/// engine; a division widens a gap without changing the control order.
private struct HomeControlRow<Control: View>: View {
    let layout: HomeLayout
    let slots: [HomeLayout.Slot]
    @ViewBuilder let control: (HomeLayout.Slot) -> Control

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(slots.enumerated(), id: \.element) { index, slot in
                HStack(alignment: .top, spacing: 0) {
                    if index > 0 {
                        Spacer(minLength: 0).frame(width: layout.horizontalGap(from: slots[index - 1], to: slot))
                    }
                    control(slot)
                }
            }
        }
    }
}

/// Places the safety row's controls, declared in the order assistive
/// technologies reach them (`slots`), each at its slot's frame from the
/// layout engine, wherever it stands in the row; as
/// `LibraryQuestionLayout` places its views in the order VoiceOver reads
/// them. Each control sizes itself to its slot (`sized(as:in:)`).
private nonisolated struct SafetyRowLayout: Layout {
    let layout: HomeLayout
    /// The controls' slots, in the order the controls are declared.
    let slots: [HomeLayout.Slot]

    func sizeThatFits(proposal _: ProposedViewSize, subviews _: Subviews, cache _: inout ()) -> CGSize {
        layout.allocationBounds(of: slots).size
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let row = layout.allocationBounds(of: slots)
        for (subview, slot) in zip(subviews, slots) {
            let frame = layout.allocation(slot)
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX - row.minX, y: bounds.minY + frame.minY - row.minY),
                proposal: ProposedViewSize(width: frame.width, height: frame.height)
            )
        }
    }
}

/// Spare room belongs to the surrounding stack, outside the target. A
/// camera can shorten a control inside its fixed cell without padding the
/// Button's accessibility frame back across the excluded rectangle.
private struct HomeAllocation<Content: View>: View {
    let occupied: CGRect
    let allocation: CGRect
    let content: Content

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0).frame(height: occupied.minY - allocation.minY)
            HStack(spacing: 0) {
                Spacer(minLength: 0).frame(width: occupied.minX - allocation.minX)
                content.frame(width: occupied.width, height: occupied.height)
                Spacer(minLength: 0).frame(width: allocation.maxX - occupied.maxX)
            }
            Spacer(minLength: 0).frame(height: allocation.maxY - occupied.maxY)
        }
        .frame(width: allocation.width, height: allocation.height)
    }
}

private extension View {
    /// Sizes this view to `slot`'s frame in `layout`. The stacks around it
    /// place it, in the engine's order, so its frame is the engine's.
    func sized(as slot: HomeLayout.Slot, in layout: HomeLayout) -> some View {
        homeAllocation(slot, in: layout)
    }

    func homeAllocation(_ slot: HomeLayout.Slot, in layout: HomeLayout) -> some View {
        HomeAllocation(occupied: layout.frame(slot), allocation: layout.allocation(slot), content: self)
    }

    func homeAllocation(of slots: [HomeLayout.Slot], in layout: HomeLayout) -> some View {
        HomeAllocation(occupied: layout.bounds(of: slots), allocation: layout.allocationBounds(of: slots), content: self)
    }

    /// Makes this view one of Home's regions: an accessibility container, so
    /// its controls are reached together and Switch Control can offer them as
    /// a group, at the region's fixed place in the order (`HomeRegion`). The
    /// container is applied after the region's frame, so its edges are the
    /// region's.
    func homeRegion(_ region: HomeRegion) -> some View {
        accessibilityElement(children: .contain)
            .accessibilitySortPriority(region.sortPriority)
            .accessibilityIdentifier(region.identifier)
    }
}
