import Observation
import SwiftData
import SwiftUI

/// Settings: a full-screen cover over Home, for the family.
///
/// Because it covers Home's quick controls, every Settings screen sits under
/// one fixed safety bar: a large Back to Talking over the place of Home's
/// Phrases, at the same frame on every screen, with the place for a
/// start-only Get Attention kept empty at its leading side (docs/DECISIONS.md,
/// "Settings is a cover with a fixed safety bar", "Typing on Home"). The
/// settings themselves start a screen below the root, so a stray dwell that
/// opens Settings meets only the way back and the one Family Setup row,
/// which sits where Home's own frames say a look resting on it is safe
/// (`SettingsRowPlace`; docs/DECISIONS.md, "Settings' first row, placed
/// from Home's frames").
///
/// When nobody has used it for 90 seconds it goes back to its root and
/// stays open; only Back to Talking closes it. Until something in it is
/// used, it is already as a reset would leave it, and never resets
/// (docs/DECISIONS.md, "Settings resets when idle and never closes").
///
/// At the foot of the cover, a line kept for it shows any sound problem,
/// because the cover hides Home's: a sample that cannot be heard always
/// says why (AGENTS.md, invariant 4). It sits below the screens rather
/// than under the bar, so each screen starts right under the bar.
struct SettingsView: View {
    let close: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.legibilityWeight) private var legibilityWeight
    @Environment(\.homeRequest) private var homeRequest
    @Environment(AttentionAlertPlayer.self) private var attention
    @Environment(SpeechService.self) private var speech
    @Environment(\.modelContext) private var modelContext
    @State private var path: [SettingsRoute] = []
    @State private var activity: SettingsActivity
    @State private var landing = SettingsLanding()
    /// This visit's Library screens, over the app's one record of the
    /// library (`LibraryModel.Kept`), which a save from an earlier visit
    /// still reaches.
    @State private var library = LibraryModel(kept: .app)
    /// The navigation stack's height, once measured: the cover less the
    /// safety bar and the sound line.
    @State private var stackHeight: CGFloat?

    /// - Parameter idleLimit: `SettingsIdleClock.standardLimit`, or the
    ///   short limit UI tests ask for (`AppTimeouts`).
    init(idleLimit: Duration = SettingsIdleClock.standardLimit, close: @escaping () -> Void) {
        self.close = close
        _activity = State(initialValue: SettingsActivity(limit: idleLimit))
    }

    var body: some View {
        let text = HomeLayout.Text.measured(at: dynamicTypeSize, boldText: legibilityWeight == .bold)
        GeometryReader { proxy in
            // Home's own engine, given the same window and text size, so
            // Back to Talking lands where Home's Phrases is.
            let space = HomeLayout.Space(proxy)
            // Home's sizes and rest board as they were when Settings
            // opened, so a choice changed here moves nothing
            // (`ProfileChoice.Request`). Back to Talking is touch's with
            // every category in every profile and on the rest board
            // (`HomeLayout.backToTalking`).
            let home = homeRequest.layout(space: space, text: text, modes: .phrasesAndTyping)
            // The stack starts under the bar, in the window's coordinates;
            // until its height is measured, it is taken to reach the foot
            // of the cover.
            let stackTop = home.backToTalking.maxY + SettingsSafetyBar.gapBelow
            let stack = CGRect(
                x: space.safeArea.leading, y: stackTop, width: proxy.size.width,
                height: stackHeight ?? max(0, space.size.height - space.safeArea.bottom - stackTop)
            )
            VStack(spacing: 0) {
                SettingsSafetyBar(backToTalking: home.backToTalking, safeArea: space.safeArea) {
                    // First, so a change refused while Settings slides away
                    // is told on Home.
                    library.settingsClosed()
                    close()
                }
                NavigationStack(path: screens) {
                    SettingsRootView()
                        .navigationDestination(for: SettingsRoute.self) { route in
                            destination(for: route)
                        }
                }
                // A new identity after an idle reset rebuilds every screen
                // scrolled to the top, as if Settings had just opened.
                .id(activity.resetCount)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { stackHeight = $0 }
                .environment(\.settingsCover, SettingsCover(home: home, stack: stack))
                SettingsStatusLine()
            }
        }
        // As on Home, the window is the space, whatever a keyboard leaves of
        // it (Home's keyboard can still be going away as Settings opens,
        // and the Library's editors keep their field and Save at the top of
        // their screens), so Back to Talking and every screen's controls
        // never move.
        .ignoresSafeArea(.keyboard)
        .background(Palette.screen)
        .environment(activity)
        .environment(landing)
        .environment(library)
        .onChange(of: attention.isSounding, initial: true) { _, isSounding in
            // Never change the screen under someone answering the alarm.
            activity.setHold(.alarm, isSounding)
        }
        .onChange(of: speech.isAskingForPersonalVoice, initial: true) { _, isAsking in
            // Voice Settings' question is open over the screen: the screen
            // under it must still be there when it is answered.
            activity.setHold(.personalVoiceRequest, isAsking)
        }
        .task {
            // Read the library away from the main thread as Settings opens,
            // so the Library opens with its rows without waiting on it
            // (docs/DECISIONS.md, "Large libraries stay responsive").
            await library.load(modelContext.container)
        }
        .onChange(of: scenePhase) { _, phase in
            // Time in another app or with the screen off never counts.
            if phase == .active {
                activity.restartWait()
            }
        }
        .task(id: IdleWait(deadline: activity.clock.deadline, isActive: scenePhase == .active)) {
            guard scenePhase == .active, let deadline = activity.clock.deadline else { return }
            try? await Task.sleep(until: deadline, clock: .continuous)
            guard !Task.isCancelled else { return }
            if activity.resetIfDue() {
                path = []
                library.reset()
            }
        }
    }

    /// The screens as a person changes them, with the stack's Back or a
    /// screen's own controls: each change counts as use as it happens,
    /// before an idle wait can wake. The idle reset sets `path` itself,
    /// which is not use, so Settings is untouched after a reset.
    private var screens: Binding<[SettingsRoute]> {
        Binding {
            path
        } set: { newPath in
            if newPath != path {
                activity.recordActivity()
            }
            path = newPath
        }
    }

    @ViewBuilder
    private func destination(for route: SettingsRoute) -> some View {
        switch route {
        case .familySetup:
            FamilySetupView(path: screens)
        case .guidedSetup(let step, let entry):
            GuidedSetupView(step: step, entry: entry, path: screens)
        case .voice:
            VoiceSettingsView(path: screens)
        case .reachingTheScreen:
            ReachingTheScreenView()
        case .keepOpen:
            KeepOpenView()
        case .callsSiriAndShortcuts:
            CallsSiriAndShortcutsView()
        case .moreAccessibility:
            MoreAccessibilityView()
        case .privacy:
            PrivacyPolicyView()
        case .about:
            AboutView()
        case .library:
            LibraryView(path: screens)
        case .libraryCategory(let id):
            LibraryCategoryView(categoryID: id, path: screens)
        case .newCategory:
            LibraryNameEditor(categoryID: nil, path: screens)
        case .categoryName(let id):
            LibraryNameEditor(categoryID: id, path: screens)
        case .categoryPicture(let id):
            LibraryPictureQuestion(categoryID: id, path: screens)
        case .moveCategory(let id):
            LibraryMoveQuestion(item: .category(id), path: screens)
        case .deleteCategory(let id):
            LibraryDeleteQuestion(item: .category(id), path: screens)
        case .newPhrase(let category):
            LibraryPhraseEditor(phraseID: nil, categoryID: category, path: screens)
        case .phrase(let id):
            LibraryPhraseEditor(phraseID: id, categoryID: nil, path: screens)
        case .movePhrase(let id):
            LibraryMoveQuestion(item: .phrase(id), path: screens)
        case .deletePhrase(let id):
            LibraryDeleteQuestion(item: .phrase(id), path: screens)
        case .restoreBackup:
            LibraryRestoreQuestion(path: screens)
        }
    }

    /// What the idle task waits on: it restarts whenever the deadline moves
    /// or Brickson stops or starts being the active app.
    private struct IdleWait: Hashable {
        let deadline: ContinuousClock.Instant?
        let isActive: Bool
    }
}

/// The row above every Settings screen: Back to Talking, in the frame Home's
/// layout engine gives it over Phrases (`HomeLayout.backToTalking`), from
/// the same window and text size. Settings always closes onto the phrases,
/// so a look still resting on Back to Talking meets Phrases, which does
/// nothing while they show (docs/DECISIONS.md, "Typing on Home"). It looks
/// like Home's controls, in the categories' font: its words are on one
/// line where it is wide enough, on two where Phrases is tall enough for
/// them, and drop the icon before they shrink, never below their default
/// size (`FittedLabel`).
///
/// Its leading side is the place kept for a start-only Get Attention,
/// which the owner decides on (docs/DECISIONS.md, "Get Attention in
/// Settings' bar: the owner decides"). The bar ends a gap below Back to
/// Talking, so every screen starts at the same height.
///
/// The guide that the first step of Set Up Step by Step opens as a cover
/// of its own has the same bar with Done in Back to Talking's place
/// (`EachWayCover`; docs/DECISIONS.md, "The first step's own rows").
struct SettingsSafetyBar: View {
    /// The room between Back to Talking and the screen below it.
    static let gapBelow = Spacing.small

    /// What the bar's one control does.
    enum Way {
        /// Closes Settings onto Home.
        case backToTalking
        /// Closes the guide over Settings.
        case done
    }

    /// Back to Talking's frame, in the window's coordinates.
    let backToTalking: CGRect
    /// What the system keeps at the window's edges: the bar starts inside
    /// them, as the engine's frames do.
    let safeArea: HomeLayout.Insets
    var way: Way = .backToTalking
    let close: () -> Void

    var body: some View {
        Button(action: close) {
            switch way {
            case .backToTalking:
                FittedLabel(
                    String(localized: "Back to Talking"), systemImage: "bubble.left.and.text.bubble.right.fill", font: .category
                )
            case .done:
                FittedLabel(String(localized: "Done"), systemImage: "checkmark", font: .category)
            }
        }
        .buttonStyle(HomeButtonStyle(fill: Palette.phraseFill))
        .accessibilityIdentifier(way == .backToTalking ? "backToTalking" : "eachWayDone")
        .frame(width: backToTalking.width, height: backToTalking.height)
        // Leading, so the bar mirrors with the language, as Home does.
        .padding(.leading, backToTalking.minX - safeArea.leading)
        .padding(.top, backToTalking.minY - safeArea.top)
        .padding(.bottom, Self.gapBelow)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// What Home's status line would say of a problem while Settings covers
/// Home, as passive text in a line kept for it at the foot of the cover (and
/// of the guide that covers Settings, `EachWayCover`), so nothing moves when
/// one appears (AGENTS.md, invariant 4): a sound problem first, then a
/// change to the phrases refused after the family left the screen that
/// asked (`LibraryModel.tellRefusal`). The words for sound are
/// `AudioSafetyPolicy`'s for a screen over Home: they name Back, then Again
/// or Get Attention. Home's own warnings still announce each problem to
/// VoiceOver under the cover, in the same words, and a Library line in front
/// a refused change, so this line does not announce them again.
struct SettingsStatusLine: View {
    @Environment(SpeechService.self) private var speech
    @Environment(AudioSafetyMonitor.self) private var audioSafety
    @Environment(AttentionAlertPlayer.self) private var attention

    private var issue: HomeAudioIssue? {
        AudioSafetyPolicy(attention: attention, speech: speech, audioSafety: audioSafety, recovery: .dismissThenRepeat)
            .issue
    }

    private var changeNotSaved: some View {
        warning(LibraryMessages.changeNotSaved, systemImage: LibraryMessages.changeNotSavedImage)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(HomeAudioIssue.allCases, id: \.self) { candidate in
                warning(candidate.compactMessage, systemImage: candidate.systemImage)
                    .hidden()
                    .accessibilityHidden(true)
            }
            changeNotSaved
                .hidden()
                .accessibilityHidden(true)
            if let issue {
                warning(issue.compactMessage, systemImage: issue.systemImage)
                    .accessibilityLabel(issue.message)
            } else if LibraryModel.Kept.app.lateRefusals.stand {
                changeNotSaved
                    .accessibilityLabel(LibraryMessages.changeNotSavedSentence)
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.primary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, SettingsMetrics.gutter)
        .padding(.vertical, Spacing.small)
        .allowsHitTesting(false)
    }

    private func warning(_ words: String, systemImage: String) -> some View {
        Label(words, systemImage: systemImage)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
    }
}

/// The root's Family Setup row, Family Setup's Set Up Step by Step and the
/// check-in card's Go Through Setup Again as drawn, their button style's
/// insets included, each in its screen's content
/// (`SettingsMetrics.contentSpace`). Set Up Step by Step takes the root
/// row's place, at least as tall, and the first step's Learn About Each Way
/// takes the place of whichever of the other two opened it, so a look still
/// resting where a row was meets a control that only opens the next screen
/// (AGENTS.md, invariant 10; docs/DECISIONS.md, "Settings' first row,
/// placed from Home's frames", "The first step's own rows"). Voice
/// Settings' way back takes the place of Family Setup's Voice Settings row
/// the same way (docs/DECISIONS.md, "Voice Settings, reached with a held
/// look"). They are measured, because the style's insets are the system's,
/// not ours.
@Observable
final class SettingsLanding {
    var rootRow: CGRect?
    var guidedRow: CGRect?
    /// Go Through Setup Again where it showed as it was chosen, less what
    /// Family Setup had scrolled (`SetupAnswersPlace.shown`): the step it
    /// opens starts at its top, so this is where a look on it still rests.
    var goThroughRow: CGRect?
    /// The check-in card's three rows together, from Go Through Setup
    /// Again's top to Stop Asking's foot, while the card or the words that
    /// keep its place show.
    var checkInRows: CGRect?
    /// Family Setup's Voice Settings row where it showed as it was chosen,
    /// less what Family Setup had scrolled (`SetupAnswersPlace.shown`):
    /// Voice Settings puts Back to Family Setup there.
    var voiceRow: CGRect?

    /// Where the first step's Learn About Each Way goes when the steps were
    /// opened from `entry`; nil until that control has been drawn.
    func opener(_ entry: GuidedSetupEntry) -> CGRect? {
        switch entry {
        case .setUpStepByStep, .setUpStepByStepAfterTheCheckIn: guidedRow
        case .checkIn: goThroughRow
        }
    }
}

/// Settings' first screen: one large way into Family Setup, and a short
/// note on what lies there. Nothing here changes a setting.
///
/// The row sits where `SettingsRowPlace` puts it from Home's frames, so a
/// look resting where Home's Settings was meets it, and a look that reaches
/// Back to Talking from the screen it opens closes Settings onto a Home
/// control that only switches what Home shows (docs/DECISIONS.md,
/// "Settings' first row, placed from Home's frames"). The note goes beside
/// the row where the room there holds the row's words on one line, and
/// otherwise above it or under it (`SettingsLeadIn`).
struct SettingsRootView: View {
    var body: some View {
        SettingsScreen(title: "Settings") {
            SettingsRootLeadIn()
        }
    }
}

/// The root's row and note, placed from Home's frames once the screen knows
/// where it sits in the window; at the top of the content until then.
private struct SettingsRootLeadIn: View {
    @Environment(\.settingsCover) private var cover
    @Environment(\.settingsScreenFrames) private var frames
    @Environment(SettingsLanding.self) private var landing: SettingsLanding?

    var body: some View {
        SettingsLeadInLayout(placement: placement, controlFirst: true, spacing: SettingsMetrics.rowSpacing) {
            familySetup
            note
        }
    }

    private var placement: SettingsLeadInLayout.Placement {
        guard let cover, let frames else { return .atTheTop }
        return .fromHome(cover.home, frames)
    }

    private var familySetup: some View {
        NavigationLink(value: SettingsRoute.familySetup) {
            SettingsRowLabel(title: "Family Setup", systemImage: "person.2.fill")
        }
        .settingsRowStyle()
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(SettingsMetrics.contentSpace)) } action: { landing?.rootRow = $0 }
        .accessibilityIdentifier("familySetup")
    }

    private var note: some View {
        SettingsParagraph("Voices, help with reaching the screen, keeping \(AppName.display) open, and the privacy policy are in Family Setup.")
    }
}

// MARK: - Presenting Settings from Home

/// Home's way into Settings. Home places it, at the trailing end of its
/// categories (docs/DECISIONS.md, "Settings on Home"), and gives it its
/// frame; everything it opens lives here. It looks like Home's other
/// controls, and its gear drops before its word shrinks (`FittedLabel`).
/// Where Home has room beside the categories only for the gear
/// (`HomeLayout.settingsShowsName`), it shows the gear alone, named
/// "Settings" for VoiceOver, Voice Control and Switch Control, with a large
/// copy of its name for the large content viewer, rather than take a row
/// from the phrases.
struct SettingsButton: View {
    static let symbol = "gearshape.fill"
    /// The gear alone at the default text size. `StarterLabelFitTests`
    /// checks the narrowest gear-only Settings has room for it, and that it
    /// is no smaller than the gear beside the word.
    static let symbolSide: CGFloat = 24

    @Binding var isPresented: Bool
    var showsName = true
    /// The gear alone grows with the text, up to the room the button has.
    @ScaledMetric(relativeTo: .headline) private var gearSide = SettingsButton.symbolSide

    var body: some View {
        let button = Button {
            isPresented = true
        } label: {
            if showsName {
                FittedLabel(HomeControlNames.settings.visible, systemImage: Self.symbol, font: .category)
            } else {
                Image(systemName: Self.symbol)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: gearSide, maxHeight: gearSide)
                    .accessibilityLabel(Text(verbatim: HomeControlNames.settings.visible))
            }
        }
        .buttonStyle(HomeButtonStyle(fill: Palette.controlFill))
        .accessibilityInputLabels(HomeControlNames.settings.inputLabels)
        .accessibilityIdentifier("settings")

        if showsName {
            button
        } else {
            // The gear stops growing where the button's room ends.
            button.accessibilityShowsLargeContentViewer {
                Label(HomeControlNames.settings.visible, systemImage: Self.symbol)
            }
        }
    }
}

extension View {
    /// Presents Settings over this view as a full-screen cover.
    func settingsCover(isPresented: Binding<Bool>) -> some View {
        fullScreenCover(isPresented: isPresented) {
            SettingsCoverContent(isPresented: isPresented)
        }
    }
}

/// Reads this launch's idle limits, which only a view can, and opens
/// Settings with them.
private struct SettingsCoverContent: View {
    @Binding var isPresented: Bool
    @Environment(\.appTimeouts) private var timeouts

    var body: some View {
        SettingsView(idleLimit: timeouts.limit(SettingsIdleClock.standardLimit, short: .seconds(3))) {
            isPresented = false
        }
    }
}
