import Foundation
import OSLog
import SwiftData

/// What a test asked the app to do differently when it launched.
///
/// UI tests launch the real app. Without these options they would run
/// against whatever library and settings the simulator kept from earlier
/// runs, and one test that deleted a phrase would break every later run.
/// A test passes them as launch arguments (`XCUIApplication.launchArguments`),
/// each `--name` or `--name=value`:
///
/// - `--test-storage`: everything the app saves (the phrase library,
///   settings, files) goes to a test-only folder and settings suite, never
///   to the person's own. A later launch with the same argument finds what
///   an earlier one saved, so a test can relaunch to check that something
///   was kept.
/// - `--fresh-test-storage`: the same, erased first, so the app starts as
///   if newly installed: the starter phrases and no saved settings.
/// - `--short-timeouts`: idle limits use their short test values
///   (`AppTimeouts`), so tests don't wait minutes.
/// - `--long-timeouts`: every idle limit is a day (`AppTimeouts.long`), so
///   a test slower than the short limits never meets one part way. Given
///   with `--short-timeouts`, the short limits win, in whichever order.
/// - `--screen=keyboard-probe`: start on the typing work's keyboard probe
///   instead of Home.
/// - `--screen=design-review`: start on the design review sheet
///   (`DesignReviewScreen`) instead of Home.
/// - `--screen=settings`: open Settings over Home at launch.
/// - `--appearance=light|dark`: request the app's colour scheme for this
///   test launch. Without it, the app follows the system appearance.
/// - `--personal-voice=ask-from-settings`: ask for Personal Voice only from
///   Voice Settings' Ask button, never at launch, with the device's own
///   permission: the build device check D1 needs (docs/HANDOFF.md, "Checks
///   that need a real device"). Added to the scheme's arguments in Xcode,
///   it needs no change to the code.
/// - `--personal-voice=stand-in-refuses`: the same, with a stand-in
///   permission that has not been asked and refuses when asked
///   (`StandInPersonalVoice`), so UI tests reach the button and its answer.
/// - `--attention-tone=silent`: Get Attention plays a silent stand-in tone
///   (`SilentAttentionTonePlayback`) instead of the real one, so UI tests
///   sound and stop the alarm without sound and without depending on the
///   simulator's audio.
/// - `--layout-fixture=top-division`: with test storage only, replace the
///   reported reservations with a synthetic horizontal band through the
///   first Home row. This checks the real renderer against the allocator.
/// - `--home-profile=touch|switch-control|head-tracking|eye-tracking`:
///   with test storage only, Home asks for these sizes whatever Family
///   Setup's answer, so tests written for touch's sizes keep them
///   (`ProfileChoice`). `--home-profile=from-answer` has Home follow the
///   answer even where the owner's switch holds the sizes. Without either,
///   Home is as everyone gets it: following the answer while the switch
///   is on (`ProfileChoice.followsTheAnswer`).
///
/// - `--restore-sample-backup`: with test storage only, the Library's
///   Restore from a Backup opens a sample backup (`sampleBackup(from:)`)
///   instead of the system's file picker, which UI tests cannot drive.
/// - `--restore-recovery-backup`: with test storage only, read a three-part
///   JSON backup whose last phrase exceeds the editor limit.
/// - `--restore-largest-backup`: with test storage only, read the largest
///   backup that restores in one step (`largestBackup(from:)`): every
///   category full of phrases as long as a phrase can be, the slowest
///   to draw first.
/// - `--restore-one-past-a-page`: with test storage only, read a backup
///   whose first everyday category holds one phrase more than a page
///   (`onePastAPageBackup(from:)`), so its last page shows one row.
/// - `--check-in-due`: with test storage only, the setup record is made
///   due for a check-in at launch (`CheckInPolicy.makeDue`), so UI tests
///   reach Family Setup's check-in card without waiting three months.
/// - `--uikit-animations=off`: with test storage only, UIKit's animations
///   are turned off for the whole launch (`applyUIKitAnimations()`), the
///   keyboard's and presentations' among them. XCTest waits after every
///   action until each UIKit animation it saw start has finished, and on
///   an iPad its count can lose one as the keyboard goes; every later wait
///   in that launch then runs a full minute (docs/DECISIONS.md, "Tests").
/// - `--text-size-redraw=first`: with test storage only, the app draws
///   each change of text size first thing when the run loop next turns
///   (`applyTextSizeRedraw(in:)`) instead of on the screen's next refresh.
///   Apple's text-size checks set twelve sizes in a row, wait a fixed
///   fifth of a second at each and then measure whatever is drawn; on a
///   busy Mac the refresh can come later than that (docs/DECISIONS.md,
///   "Tests").
///
/// Text size still uses UIKit's `-UIPreferredContentSizeCategoryName`
/// argument. Appearance needs an app-local option because command-line
/// simulator runs can report `XCUIDevice.appearance == .dark` while the
/// app stays light. The UI tests verify the rendered colours separately.
///
/// Only debug builds read launch arguments. A release build, the one people
/// install, always runs with `.standard`, so nothing here can change what
/// the app does for a person.
nonisolated struct LaunchOptions: Equatable, Sendable {
    nonisolated enum Storage: Equatable, Sendable {
        /// The person's own library and settings.
        case standard
        /// The test-only place, keeping what earlier test launches saved.
        case test
        /// The test-only place, erased at launch.
        case freshTest
    }

    nonisolated enum StartScreen: String, Equatable, Sendable {
        case home
        case keyboardProbe = "keyboard-probe"
        case settings
        case designReview = "design-review"
    }

    nonisolated enum Appearance: String, Equatable, Sendable {
        case light
        case dark
    }

    /// A launch that asks for Personal Voice from Voice Settings instead of
    /// at launch (`AppAudio.personalVoiceAskPolicy(for:)`).
    nonisolated enum PersonalVoiceTrial: String, Equatable, Sendable {
        /// The device's own permission: for device check D1.
        case askFromSettings = "ask-from-settings"
        /// A stand-in that refuses when asked: for UI tests.
        case standInRefuses = "stand-in-refuses"
    }

    /// A launch that plays a stand-in for the Get Attention tone
    /// (`AppAudio.attentionTone(for:)`).
    nonisolated enum AttentionTone: String, Equatable, Sendable {
        /// Says it is playing and makes no sound: for UI tests.
        case silent
    }

    /// A launch that turns UIKit's animations off
    /// (`applyUIKitAnimations()`).
    nonisolated enum UIKitAnimations: String, Equatable, Sendable {
        /// No UIKit animation runs: for UI tests.
        case off
    }

    /// A launch that draws each change of text size before anything else
    /// the run loop has to do (`applyTextSizeRedraw(in:)`).
    nonisolated enum TextSizeRedraw: String, Equatable, Sendable {
        /// Drawn first, before the screen's next refresh: for UI tests.
        case first
    }

    nonisolated enum LayoutFixture: String, Equatable, Sendable {
        case topDivision = "top-division"
    }

    /// The `--home-profile` values, each a profile's sizes.
    static let homeProfiles: [String: HomeLayout.Profile] = [
        "touch": .touch, "switch-control": .switchControl, "head-tracking": .headTracking, "eye-tracking": .eyeTracking,
    ]
    /// The `--home-profile` value that has Home follow Family Setup's
    /// answer even where the owner's switch holds the sizes
    /// (`ProfileChoice.followsTheAnswer`).
    static let homeSizesFromTheAnswer = "from-answer"

    var storage = Storage.standard
    /// Idle limits for this launch.
    var timeouts = AppTimeouts.standard
    var startScreen = StartScreen.home
    /// Nil leaves the system in control. This is never a saved setting.
    var appearance: Appearance?
    /// Nil is the app's own: the device's permission, asked when the app
    /// starts.
    var personalVoice: PersonalVoiceTrial?
    /// Nil is the app's own: the real tone.
    var attentionTone: AttentionTone?
    /// Never applied to ordinary storage or in a release build.
    var layoutFixture: LayoutFixture?
    /// Never applied to ordinary storage or in a release build.
    var homeProfile: HomeLayout.Profile?
    /// Never applied to ordinary storage or in a release build.
    var homeFollowsAnswer = false
    /// Never applied to ordinary storage or in a release build.
    var restoreFixture: RestoreFixture?
    /// Never applied to ordinary storage or in a release build.
    var checkInDue = false
    /// Nil is the app's own: UIKit animates as it always does. Never
    /// applied to ordinary storage or in a release build.
    var uikitAnimations: UIKitAnimations?
    /// Nil is the app's own: a new text size is drawn on the screen's next
    /// refresh, as in every app. Never applied to ordinary storage or in a
    /// release build.
    var textSizeRedraw: TextSizeRedraw?
    /// Arguments written like these options but not understood: a misspelt
    /// name, an unknown value. They are logged at launch, so a typo in a
    /// test shows up instead of quietly running with the defaults.
    var unrecognized: [String] = []

    /// How the app runs for everyone who installs it.
    static let standard = LaunchOptions()

    /// True in debug builds, the only ones that read launch arguments.
    /// Tests run debug builds; `LaunchOptionsTests` checks this is true
    /// there, so UI tests never run against a person's real data.
    static var readsLaunchArguments: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }

    /// This launch's options.
    static var current: LaunchOptions {
        guard readsLaunchArguments else { return .standard }
        let options = parse(ProcessInfo.processInfo.arguments)
        if !options.unrecognized.isEmpty {
            Logger(subsystem: AppLog.subsystem, category: "launch")
                .error("Launch arguments not understood: \(options.unrecognized.joined(separator: " "), privacy: .public)")
        }
        return options
    }

    /// Reads the options from launch arguments. Arguments that don't start
    /// with `--` belong to the system (`-UIPreferredContentSizeCategoryName`,
    /// `-AppleLanguages`, the app's own path) and are left alone.
    static func parse(_ arguments: [String]) -> LaunchOptions {
        var options = LaunchOptions()
        for argument in arguments where argument.hasPrefix("--") {
            let parts = argument.dropFirst(2).split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            let name = String(parts[0])
            let value = parts.count > 1 ? String(parts[1]) : nil
            switch (name, value) {
            case ("test-storage", nil):
                // Fresh wins, in whichever order the two are given.
                if options.storage != .freshTest {
                    options.storage = .test
                }
            case ("fresh-test-storage", nil):
                options.storage = .freshTest
            case ("short-timeouts", nil):
                options.timeouts = .short
            case ("long-timeouts", nil):
                // Short wins, in whichever order the two are given.
                if options.timeouts != .short {
                    options.timeouts = .long
                }
            case ("screen", let value?) where StartScreen(rawValue: value) != nil:
                options.startScreen = StartScreen(rawValue: value) ?? .home
            case ("appearance", let value?) where Appearance(rawValue: value) != nil:
                options.appearance = Appearance(rawValue: value)
            case ("personal-voice", let value?) where PersonalVoiceTrial(rawValue: value) != nil:
                options.personalVoice = PersonalVoiceTrial(rawValue: value)
            case ("attention-tone", let value?) where AttentionTone(rawValue: value) != nil:
                options.attentionTone = AttentionTone(rawValue: value)
            case ("layout-fixture", let value?) where LayoutFixture(rawValue: value) != nil:
                options.layoutFixture = LayoutFixture(rawValue: value)
            case ("home-profile", let value?) where homeProfiles[value] != nil:
                options.homeProfile = homeProfiles[value]
            case ("home-profile", let value?) where value == homeSizesFromTheAnswer:
                options.homeFollowsAnswer = true
            case (_, nil) where RestoreFixture(rawValue: name) != nil:
                options.restoreFixture = RestoreFixture(rawValue: name)
            case ("check-in-due", nil):
                options.checkInDue = true
            case ("uikit-animations", let value?) where UIKitAnimations(rawValue: value) != nil:
                options.uikitAnimations = UIKitAnimations(rawValue: value)
            case ("text-size-redraw", let value?) where TextSizeRedraw(rawValue: value) != nil:
                options.textSizeRedraw = TextSizeRedraw(rawValue: value)
            default:
                options.unrecognized.append(argument)
            }
        }
        return options
    }

    var activeLayoutFixture: LayoutFixture? {
        guard Self.readsLaunchArguments, storage != .standard else { return nil }
        return layoutFixture
    }

    /// The sizes a test asked Home for, only with test storage in a debug
    /// build: never for the person's own answer.
    var activeHomeProfile: HomeLayout.Profile? {
        guard Self.readsLaunchArguments, storage != .standard else { return nil }
        return homeProfile
    }

    /// Whether a test asked Home to follow Family Setup's answer while the
    /// owner's switch is off, only with test storage in a debug build.
    var activeHomeFollowsAnswer: Bool {
        guard Self.readsLaunchArguments, storage != .standard else { return false }
        return homeFollowsAnswer
    }

    /// Whether a test asked Restore from a Backup to open the sample backup
    /// instead of the file picker, only with test storage in a debug build.
    var activeRestoreFixture: RestoreFixture? {
        guard Self.readsLaunchArguments, storage != .standard else { return nil }
        return restoreFixture
    }

    /// Whether a test asked for a check-in to be due at launch, only with
    /// test storage in a debug build: never for the person's own record.
    var activeCheckInDue: Bool {
        guard Self.readsLaunchArguments, storage != .standard else { return false }
        return checkInDue
    }

    /// How a test asked UIKit to animate, only with test storage in a debug
    /// build: never for a person's launch, which always animates.
    var activeUIKitAnimations: UIKitAnimations? {
        guard Self.readsLaunchArguments, storage != .standard else { return nil }
        return uikitAnimations
    }

    /// When a test asked for a new text size to be drawn, only with test
    /// storage in a debug build: never for a person's launch.
    var activeTextSizeRedraw: TextSizeRedraw? {
        guard Self.readsLaunchArguments, storage != .standard else { return nil }
        return textSizeRedraw
    }

    nonisolated enum RestoreFixture: String, CaseIterable, Sendable {
        case sample = "restore-sample-backup"
        case recovery = "restore-recovery-backup"
        case largest = "restore-largest-backup"
        case onePastAPage = "restore-one-past-a-page"

        /// Only the file picker is replaced. The recovery, largest and
        /// one-past-a-page samples go through the same classifier and
        /// planner as a selected file.
        @concurrent
        func read(from starter: LibrarySnapshot) async -> Result<BackupContents, BackupDecodeError> {
            switch self {
            case .sample:
                return .success(.ordinary(LaunchOptions.sampleBackup(from: starter)))
            case .largest:
                return LaunchOptions.contents(of: LaunchOptions.largestBackup(from: starter))
            case .onePastAPage:
                return LaunchOptions.contents(of: LaunchOptions.onePastAPageBackup(from: starter))
            case .recovery:
                let limit = MessageComposer.maximumLength
                let whole = String(String(repeating: "Read ", count: limit).prefix(limit - 1)) + "."
                let texts = [LaunchOptions.samplePhrase, whole, whole + "!"]
                let everyday = starter.categories.filter { !$0.isEmergency }
                let categories: [[String: Any]] = zip(everyday, texts).map { category, text in
                    [
                        "uuid": category.id.uuidString, "name": category.name,
                        "symbolName": category.symbolName, "isEmergency": false,
                        "phrases": [["uuid": UUID().uuidString, "text": text]],
                    ]
                }
                // The last phrase makes this a file Brickson cannot export.
                let document: [String: Any] = [
                    "format": BackupCodec.format, "formatVersion": BackupCodec.formatVersion,
                    "categories": categories,
                ]
                guard let data = try? JSONSerialization.data(withJSONObject: document) else {
                    return .failure(.damaged)
                }
                do {
                    return .success(try BackupCodec.contents(data))
                } catch {
                    return .failure(error)
                }
            }
        }
    }

    /// The phrase the sample backup brings that the starter library does
    /// not have: neutral and practical, like every starter phrase
    /// (AGENTS.md, invariant 7).
    static let samplePhrase = "Please open the window."

    /// What `--restore-largest-backup` restores: the most a backup can
    /// bring in one step. Every category, Emergency included, keeps its
    /// starter phrases first, in their places, and is filled to
    /// `LibraryRules.mostPhrasesInACategory` with phrases as long as a
    /// phrase can be, so Add brings every phrase but the starter ones and
    /// Home's tiles keep their places. The first phrases after the starter
    /// ones are the slowest a tile can draw (`slowestPhrase`), so Home
    /// shows them as soon as it opens a category (docs/DECISIONS.md,
    /// "Large libraries stay responsive").
    static func largestBackup(from starter: LibrarySnapshot) -> LibrarySnapshot {
        var backup = starter
        for index in backup.categories.indices {
            let kept = backup.categories[index].phrases.count
            for number in kept..<LibraryRules.mostPhrasesInACategory {
                let label = "\(index + 1).\(number + 1)"
                let text = slowestPhrase(number - kept, label: label) ?? longestPhrase(label)
                backup.categories[index].phrases.append(LibrarySnapshot.Phrase(id: UUID(), text: text))
            }
        }
        return backup
    }

    /// What `--restore-one-past-a-page` restores: the starter library with
    /// its first everyday category filled to one phrase more than a page
    /// shows (`LibraryRules.mostEagerRows`), so its screen and its Move
    /// question have two pages, the second of one row: the shortest page
    /// there can be under Previous and Next (docs/DECISIONS.md, "Long lists
    /// show a page at a time"). The phrases it adds are short and
    /// numbered, so every row is as short as a row can be.
    static func onePastAPageBackup(from starter: LibrarySnapshot) -> LibrarySnapshot {
        var backup = starter
        if let index = backup.categories.firstIndex(where: { !$0.isEmergency }) {
            let kept = backup.categories[index].phrases.count
            for number in kept..<(LibraryRules.mostEagerRows + 1) {
                backup.categories[index].phrases.append(LibrarySnapshot.Phrase(id: UUID(), text: "Phrase \(number + 1)."))
            }
        }
        return backup
    }

    /// A different phrase for each place, starting with its `label`,
    /// exactly `MessageComposer.maximumLength` characters of short words,
    /// so none is a duplicate and none has a word too wide for Home.
    static func longestPhrase(_ label: String) -> String {
        let limit = MessageComposer.maximumLength
        let words = label + " " + String(repeating: "Read ", count: limit / 5)
        return String(words.prefix(limit - 1)) + "."
    }

    /// The `kind`th of the phrases slowest for a tile to measure and draw,
    /// starting with `label`, or `nil` past the last. Each is exactly
    /// `MessageComposer.maximumLength` characters and keeps every limit a
    /// phrase has (`MessageComposer.fits`): one unbroken word of flags; a
    /// short word and then one unbroken word of family emoji; and family
    /// emoji in words just longer than `WordFit.longestDrawnWord`, each
    /// set on a line of its own.
    static func slowestPhrase(_ kind: Int, label: String) -> String? {
        let limit = MessageComposer.maximumLength
        let family = "\u{1F469}\u{200D}\u{1F469}\u{200D}\u{1F467}\u{200D}\u{1F466}"
        switch kind {
        case 0:
            return label + String(repeating: "\u{1F1E8}\u{1F1E6}", count: limit - label.count)
        case 1:
            return label + " " + String(repeating: family, count: limit - label.count - 1)
        case 2:
            let word = String(repeating: family, count: WordFit.longestDrawnWord + 1) + " "
            let words = label + " " + String(repeating: word, count: limit / word.count + 1)
            return String(words.prefix(limit - 1)) + "."
        default:
            return nil
        }
    }

    /// The backup file `library` would be, read back through the same
    /// classifier as a file the family chose. Compact JSON, so the
    /// classifier's own size check decides whether it is one step.
    static func contents(of library: LibrarySnapshot) -> Result<BackupContents, BackupDecodeError> {
        let categories: [[String: Any]] = library.categories.map { category in
            [
                "uuid": category.id.uuidString, "name": category.name,
                "symbolName": category.symbolName, "isEmergency": category.isEmergency,
                "phrases": category.phrases.map { ["uuid": $0.id.uuidString, "text": $0.text] },
            ]
        }
        let document: [String: Any] = [
            "format": BackupCodec.format, "formatVersion": BackupCodec.formatVersion,
            "categories": categories,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: document) else {
            return .failure(.damaged)
        }
        do {
            return .success(try BackupCodec.contents(data))
        } catch {
            return .failure(error)
        }
    }

    /// What `--restore-sample-backup` restores: the starter library with
    /// `samplePhrase` added at the end of its first everyday category, so
    /// Add brings exactly one phrase and Replace removes nothing the
    /// person wrote on a fresh library.
    static func sampleBackup(from starter: LibrarySnapshot) -> LibrarySnapshot {
        var backup = starter
        if let index = backup.categories.firstIndex(where: { !$0.isEmergency }) {
            // A fixed identity, so every run restores the same phrase.
            let id = UUID(uuid: (0x5A, 0x4D, 0x50, 0x4C, 0x45, 0x00, 0x40, 0x00, 0x80, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01))
            backup.categories[index].phrases.append(LibrarySnapshot.Phrase(id: id, text: samplePhrase))
        }
        return backup
    }

    /// A synthetic reservation relative to this window's available space,
    /// never to a device identity. The ordinary allocator is unchanged.
    func applyingLayoutFixture(to space: HomeLayout.Space) -> HomeLayout.Space {
        guard activeLayoutFixture == .topDivision else { return space }
        var fixture = space
        fixture.regions = [.init(
            kind: .division,
            frame: CGRect(
                x: 0, y: space.safeArea.top + HomeLayout.margins.vertical + 12,
                width: space.size.width, height: 10
            ),
            isActive: false
        )]
        return fixture
    }

    // MARK: - Where things are saved

    /// The test-only folder and settings suite are both called this. The
    /// folder is inside the app's own temporary folder, well away from the
    /// person's library in Application Support.
    static let testStorageName = "BricksonTestStorage"

    static var testDirectory: URL {
        URL.temporaryDirectory.appending(path: testStorageName, directoryHint: .isDirectory)
    }

    /// Where the app keeps files of its own (a typed draft, say).
    var filesDirectory: URL {
        storage == .standard ? .applicationSupportDirectory : Self.testDirectory
    }

    /// Where settings are saved. `LaunchOptionsTests` checks that the test
    /// suite can be created, so the fallback to `.standard` is never taken.
    var settings: UserDefaults {
        guard storage != .standard, let suite = UserDefaults(suiteName: Self.testStorageName) else {
            return .standard
        }
        return suite
    }

    /// Erases the test storage when this launch asked to start fresh. Runs
    /// first in `BricksonApp.init`, before anything reads a setting or
    /// opens the library.
    func prepareStorage(
        directory: URL = LaunchOptions.testDirectory,
        settingsSuite: String = LaunchOptions.testStorageName
    ) {
        guard storage == .freshTest else { return }
        do {
            try Self.eraseTestStorage(directory: directory, settingsSuite: settingsSuite)
        } catch {
            // Only a test launch gets here. Carrying on would run the test
            // against an earlier test's library and settings, so it could
            // pass or fail for the wrong reason: stop it at once instead.
            fatalError("UI-test storage could not be erased: \(error)")
        }
    }

    static func eraseTestStorage(directory: URL, settingsSuite: String) throws {
        if FileManager.default.fileExists(atPath: directory.path(percentEncoded: false)) {
            try FileManager.default.removeItem(at: directory)
        }
        UserDefaults(suiteName: settingsSuite)?.removePersistentDomain(forName: settingsSuite)
    }

    /// The phrase library for this launch: the person's own
    /// (`PhraseLibraryStore.openForApp()`), or the test-only one. If the
    /// test library cannot be opened, the app runs from memory and Home says
    /// changes won't be kept, which `launchedApp` in the UI tests checks for.
    func openLibrary(in directory: URL = LaunchOptions.testDirectory) -> PhraseLibraryStore.Opened {
        guard storage != .standard else {
            return PhraseLibraryStore.openForApp()
        }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let configuration = ModelConfiguration(
                schema: PhraseLibraryStore.schema,
                url: directory.appending(path: "PhraseLibrary.store"),
                cloudKitDatabase: .none
            )
            return PhraseLibraryStore.Opened(
                container: try PhraseLibraryStore.makeContainer(configuration),
                isVolatile: false,
                issue: nil
            )
        } catch {
            Logger(subsystem: AppLog.subsystem, category: "launch")
                .error("UI-test library failed to open, using memory: \(error)")
            do {
                return PhraseLibraryStore.Opened(
                    container: try PhraseLibraryStore.makeInMemoryContainer(),
                    isVolatile: true,
                    issue: nil
                )
            } catch {
                fatalError("Unable to create any phrase library: \(error)")
            }
        }
    }
}
