import OSLog
import SwiftData
import SwiftUI
import UIKit

/// The app's entry point. It opens the phrase library, creates the one
/// speech engine, the Get Attention alarm and the typed draft, and hands
/// them to every screen through the environment.
@main
struct BricksonApp: App {
    /// Refuses keyboards from other apps (`BricksonAppDelegate`).
    @UIApplicationDelegateAdaptor(BricksonAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var audioSafety: AudioSafetyMonitor
    @State private var speech: SpeechService
    @State private var attention: AttentionAlertPlayer
    @State private var setup: SetupStore
    /// The message being typed on Home, kept across launches
    /// (Application Support/Typing; test storage under UI tests).
    @State private var drafts: DraftStore
    /// Whether Settings covers Home. Home's Settings button opens it; UI
    /// tests can open it at launch (`--screen=settings`).
    @State private var showsSettings: Bool
    /// What Home asks for: the sizes and the rest board Family Setup's
    /// choices asked for when Settings last closed, while the owner's
    /// switch has Home follow them, so a choice changed there moves nothing
    /// under Settings, whose places come from Home's frames
    /// (`ProfileChoice.Request`); a UI test's own sizes in a debug build
    /// with test storage (`LaunchOptions`).
    @State private var homeRequest: ProfileChoice.Request
    private let container: ModelContainer
    private let isVolatileStore: Bool
    private let phraseLibraryIssue: PhraseLibraryIssue?
    /// What a UI test asked for at launch; always `.standard` in a release
    /// build (`LaunchOptions`).
    private let launch: LaunchOptions
    /// Keeps a UI test's launch drawing each new text size first; nil in a
    /// person's launch (`LaunchOptions.applyTextSizeRedraw(in:)`).
    private let textSizeRedraw: NotificationCenter.ObservationToken?

    init() {
        // First, before anything reads a setting or opens the library.
        let launch = LaunchOptions.current
        launch.prepareStorage()
        // Before any view, for a UI test that asked: a person's launch
        // always animates (`LaunchOptions.applyUIKitAnimations()`).
        launch.applyUIKitAnimations()
        textSizeRedraw = launch.applyTextSizeRedraw()
        self.launch = launch

        let audio = AppAudio.makeForApp(
            settings: launch.settings,
            personalVoiceTrial: launch.personalVoice,
            attentionTone: launch.attentionTone
        )
        _audioSafety = State(initialValue: audio.safety)
        _speech = State(initialValue: audio.speech)
        _attention = State(initialValue: audio.attention)
        let setup = SetupStore(defaults: launch.settings)
        if launch.activeCheckInDue {
            // A UI test's check-in card, on test storage only. A failed save
            // shows in Family Setup like any other (`SetupStore.issue`).
            setup.update { CheckInPolicy.makeDue(&$0, now: .now, calendar: .current) }
        }
        _setup = State(initialValue: setup)
        _drafts = State(initialValue: DraftStore(directory: DraftFile.directory(in: launch.filesDirectory)))
        _showsSettings = State(initialValue: launch.startScreen == .settings)

        let opened = launch.openLibrary()
        let library = PhraseLibraryLaunch.prepare(
            container: opened.container,
            isVolatile: opened.isVolatile,
            issue: opened.issue
        )
        container = library.container
        isVolatileStore = library.isVolatile
        phraseLibraryIssue = library.issue
        // After the library opens: the rest board is one of its categories.
        _homeRequest = State(initialValue: Self.homeRequest(record: setup.record, container: library.container, launch: launch))
    }

    var body: some Scene {
        WindowGroup {
            HomeView(showsSettings: $showsSettings)
                .replacedByKeyboardProbe(when: launch.startScreen == .keyboardProbe)
                .replacedByDesignReview(when: launch.startScreen == .designReview)
                // Before the environment below, so Settings receives it too.
                .settingsCover(isPresented: $showsSettings)
                .environment(audioSafety)
                .environment(speech)
                .environment(attention)
                .environment(setup)
                .environment(drafts)
                .environment(\.showsSetupHint, FirstRunHint.isShown(for: setup.record))
                .environment(\.isVolatileStore, isVolatileStore)
                .environment(\.phraseLibraryIssue, phraseLibraryIssue)
                .environment(\.appTimeouts, launch.timeouts)
                .environment(\.homeRequest, homeRequest)
                .environment(\.restoreFixture, launch.activeRestoreFixture)
                // The owner's switch, not a test's fixed sizes, decides,
                // so Settings' UI tests draw the first step as people see it.
                .environment(\.homeSizesFollowTheAnswer, ProfileChoice.followsTheAnswer || launch.activeHomeFollowsAnswer)
                .preferredColorScheme(testColorScheme)
                .onChange(of: showsSettings) { _, shows in
                    // Settings has closed: Home takes the sizes and the
                    // rest board Family Setup's choices now ask for.
                    if !shows {
                        homeRequest = Self.homeRequest(record: setup.record, container: container, launch: launch)
                    }
                }
        }
        .modelContainer(container)
        .onChange(of: scenePhase, initial: true) { _, phase in
            UIApplication.shared.isIdleTimerDisabled = ScreenWakePolicy.keepsScreenAwake(in: phase)
            if phase == .active {
                // Back in the foreground: read again what may have changed
                // while away, the volume, an alarm that went quiet, and
                // whether a Personal Voice may be used.
                audioSafety.refreshOutputVolume()
                attention.checkHealth()
                speech.refreshPersonalVoiceAvailability()
            } else if phase == .background {
                // A save that failed while typing gets one more try before
                // the app may be closed (`DraftStore`).
                drafts.retrySave()
            }
        }
    }

    private static func homeRequest(record: SetupRecord, container: ModelContainer, launch: LaunchOptions) -> ProfileChoice.Request {
        ProfileChoice.request(
            for: record,
            library: restBoardLibrary(in: container),
            followsAnswer: followsAnswer(launch),
            fixed: launch.activeHomeProfile
        )
    }

    /// The library as the rest board needs it, in Home's order
    /// (`CategorySelection.restBoardLibrary`). Where it cannot be read,
    /// Home recovers by showing every category, as with no board, at the
    /// sizes the first step's answer asks for, and the choice stays saved
    /// for the next time Settings closes.
    private static func restBoardLibrary(in container: ModelContainer) -> [RestBoard.Category] {
        do {
            let categories = try container.mainContext.fetch(FetchDescriptor<PhraseCategory>())
            return CategorySelection.restBoardLibrary(PhraseCategory.orderedForDisplay(categories))
        } catch {
            // The error is not logged as text: it may carry a category's name.
            Logger(subsystem: AppLog.subsystem, category: "library")
                .error("The rest board could not read the library; Home shows every category")
            return []
        }
    }

    /// Whether Home's sizes follow Family Setup's answer: while the owner's
    /// switch is on (`ProfileChoice.followsTheAnswer`), or for a UI test
    /// that asks, never while a test has fixed the sizes.
    private static func followsAnswer(_ launch: LaunchOptions) -> Bool {
        launch.activeHomeProfile == nil && (ProfileChoice.followsTheAnswer || launch.activeHomeFollowsAnswer)
    }

    /// Release launches always use .standard, whose appearance is nil.
    /// A UI test's preference affects this presentation, not saved settings
    /// or the simulator's global appearance.
    private var testColorScheme: ColorScheme? {
        switch launch.appearance {
        case .some(.light): .light
        case .some(.dark): .dark
        case .none: nil
        }
    }
}

extension EnvironmentValues {
    /// True when the library is running in memory because the store on disk
    /// could not be opened: nothing changed now will be kept.
    @Entry var isVolatileStore: Bool = false
    /// Set when the starter phrases could not be prepared at launch.
    @Entry var phraseLibraryIssue: PhraseLibraryIssue? = nil
    /// What Home and Settings lay Home out for (`ProfileChoice.Request`):
    /// touch's sizes with every category, Home as it has always been,
    /// unless the app sets it.
    @Entry var homeRequest: ProfileChoice.Request = .touch
    /// Whether the first step says what its answers do to Home's sizes:
    /// while the owner's switch has them follow the answer
    /// (`ProfileChoice.followsTheAnswer`), even where a UI test fixes them.
    @Entry var homeSizesFollowTheAnswer = false
    /// The ordinary or paged recovery backup used in place of the system
    /// file picker, available only with test storage in a debug build.
    @Entry var restoreFixture: LaunchOptions.RestoreFixture? = nil
}
