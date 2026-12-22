import Foundation
import SwiftData
import Testing
@testable import Brickson

/// UI tests start the app with launch arguments so each run begins from a
/// known library and settings, and never touches the person's own
/// (`LaunchOptions`). A release build ignores them.
struct LaunchOptionsTests {
    // MARK: Reading the arguments

    // Treating the app's own path, or any argument, as an option fails this.
    @Test func noOptionsMeansTheStandardApp() {
        #expect(LaunchOptions.parse(["/path/to/Brickson.app/Brickson"]) == .standard)
        #expect(LaunchOptions.parse([]) == .standard)
    }

    // Reading the system's single-dash arguments as ours fails this.
    @Test func theSystemsOwnArgumentsAreLeftToTheSystem() {
        let options = LaunchOptions.parse([
            "/path/to/Brickson",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
            "-AppleLanguages", "(en)",
        ])
        #expect(options == .standard)
    }

    // Dropping or misreading any one option fails this.
    @Test func everyOptionIsRead() {
        let options = LaunchOptions.parse([
            "/path/to/Brickson", "--test-storage", "--short-timeouts", "--screen=keyboard-probe",
        ])
        #expect(options.storage == .test)
        #expect(options.timeouts == .short)
        #expect(options.startScreen == .keyboardProbe)
        #expect(options.unrecognized.isEmpty)
        #expect(LaunchOptions.parse(["--fresh-test-storage"]).storage == .freshTest)
        #expect(LaunchOptions.parse(["--screen=settings"]).startScreen == .settings)
        #expect(LaunchOptions.parse(["--screen=design-review"]).startScreen == .designReview)
    }

    // Release launches use .standard. Giving that default an appearance
    // would override the person's system setting even without test flags.
    @Test func appearanceDefaultsToTheSystemAndOnlyChangesWhenRequested() {
        #expect(LaunchOptions.standard.appearance == nil)
        #expect(LaunchOptions.parse([]).appearance == nil)
        #expect(LaunchOptions.parse(["--appearance=light"]).appearance == .light)
        #expect(LaunchOptions.parse(["--appearance=dark"]).appearance == .dark)
        #expect(LaunchOptions.parse(["--appearance=dark"]).unrecognized.isEmpty)
    }

    // Release launches use .standard, which must ask at launch with the
    // device's own permission. Taking a typo for a trial, or misreading
    // one, fails this.
    @Test func thePersonalVoiceTrialIsReadOnlyWhenSpelledRight() {
        #expect(LaunchOptions.standard.personalVoice == nil)
        #expect(LaunchOptions.parse(["--personal-voice=ask-from-settings"]).personalVoice == .askFromSettings)
        #expect(LaunchOptions.parse(["--personal-voice=stand-in-refuses"]).personalVoice == .standInRefuses)
        #expect(LaunchOptions.parse(["--personal-voice=stand-in-refuses"]).unrecognized.isEmpty)

        let typos = ["--personal-voice", "--personal-voice=", "--personal-voice=refuses", "--personal-voice=Ask-From-Settings"]
        let options = LaunchOptions.parse(typos)
        #expect(options.personalVoice == nil)
        #expect(options.unrecognized == typos)
    }

    // Release launches use .standard, which plays the real tone. Taking a
    // typo for the silent stand-in, or missing it, fails this.
    @Test func theSilentToneIsReadOnlyWhenSpelledRight() {
        #expect(LaunchOptions.standard.attentionTone == nil)
        #expect(LaunchOptions.parse(["--attention-tone=silent"]).attentionTone == .silent)
        #expect(LaunchOptions.parse(["--attention-tone=silent"]).unrecognized.isEmpty)

        let typos = ["--attention-tone", "--attention-tone=", "--attention-tone=quiet", "--attention-tone=Silent"]
        let options = LaunchOptions.parse(typos)
        #expect(options.attentionTone == nil)
        #expect(options.unrecognized == typos)
    }

    // Accepting a typo, or enabling a synthetic reservation for the
    // person's ordinary storage, fails this fixture boundary.
    @Test func theLayoutFixtureRequiresDebugAndTestStorage() {
        #expect(LaunchOptions.standard.layoutFixture == nil)
        #expect(LaunchOptions.standard.activeLayoutFixture == nil)
        let ordinary = LaunchOptions.parse(["--layout-fixture=top-division"])
        #expect(ordinary.layoutFixture == .topDivision)
        #expect(ordinary.activeLayoutFixture == nil)
        #expect(ordinary.unrecognized.isEmpty)
        for storage in ["--test-storage", "--fresh-test-storage"] {
            let options = LaunchOptions.parse([storage, "--layout-fixture=top-division"])
            #expect(options.activeLayoutFixture == (LaunchOptions.readsLaunchArguments ? .topDivision : nil))
        }
        let typos = ["--layout-fixture", "--layout-fixture=", "--layout-fixture=Top-Division", "--layout-fixture=other"]
        let options = LaunchOptions.parse(typos)
        #expect(options.layoutFixture == nil)
        #expect(options.unrecognized == typos)
    }

    // Letting a test's sizes reach the person's own storage, or a typo
    // through, fails this: only test storage in a debug build takes them.
    // So does `from-answer` reaching a person's launch, which would follow
    // the answer even where the owner's switch holds the sizes
    // (`ProfileChoice.followsTheAnswer`).
    @Test func homeSizesFromATestRequireDebugAndTestStorage() {
        #expect(LaunchOptions.standard.homeProfile == nil)
        #expect(LaunchOptions.standard.activeHomeProfile == nil)
        #expect(LaunchOptions.standard.activeHomeFollowsAnswer == false)
        let ordinary = LaunchOptions.parse(["--home-profile=touch"])
        #expect(ordinary.homeProfile == .touch)
        #expect(ordinary.activeHomeProfile == nil)
        let ordinaryAnswer = LaunchOptions.parse(["--home-profile=from-answer"])
        #expect(ordinaryAnswer.homeFollowsAnswer)
        #expect(ordinaryAnswer.activeHomeFollowsAnswer == false)
        for storage in ["--test-storage", "--fresh-test-storage"] {
            let options = LaunchOptions.parse([storage, "--home-profile=from-answer"])
            #expect(options.activeHomeFollowsAnswer == LaunchOptions.readsLaunchArguments)
            #expect(options.activeHomeProfile == nil)
            #expect(options.unrecognized.isEmpty)
        }
        let values: [String: HomeLayout.Profile] = [
            "touch": .touch, "switch-control": .switchControl, "head-tracking": .headTracking, "eye-tracking": .eyeTracking,
        ]
        for (value, profile) in values {
            for storage in ["--test-storage", "--fresh-test-storage"] {
                let options = LaunchOptions.parse([storage, "--home-profile=\(value)"])
                #expect(options.activeHomeProfile == (LaunchOptions.readsLaunchArguments ? profile : nil))
                #expect(options.unrecognized.isEmpty)
            }
        }
        let typos = ["--home-profile", "--home-profile=", "--home-profile=Touch", "--home-profile=gaze", "--home-profile=answer"]
        let options = LaunchOptions.parse(["--test-storage"] + typos)
        #expect(options.homeProfile == nil)
        #expect(options.homeFollowsAnswer == false)
        #expect(options.unrecognized == typos)
    }

    /// Neither file-picker fixture may reach ordinary storage. Fails if
    /// a release build, misspelling or valued flag enables either one.
    @Test func theSampleBackupsRequireDebugAndTestStorage() {
        #expect(LaunchOptions.standard.activeRestoreFixture == nil)
        for fixture in LaunchOptions.RestoreFixture.allCases {
            let flag = "--" + fixture.rawValue
            let ordinary = LaunchOptions.parse([flag])
            #expect(ordinary.restoreFixture == fixture)
            #expect(ordinary.activeRestoreFixture == nil)
            for storage in ["--test-storage", "--fresh-test-storage"] {
                let options = LaunchOptions.parse([storage, flag])
                #expect(options.activeRestoreFixture == (LaunchOptions.readsLaunchArguments ? fixture : nil))
                #expect(options.unrecognized.isEmpty)
            }
        }
        let typos = [
            "--restore-sample-backup=yes", "--restore-sample", "--restore-recovery-backup=yes", "--restore-largest-backup=yes",
            "--restore-one-past-a-page=yes",
        ]
        let options = LaunchOptions.parse(["--test-storage"] + typos)
        #expect(options.restoreFixture == nil)
        #expect(options.unrecognized == typos)
    }

    /// Fails if the fixture skips file classification, cannot reach all
    /// three paging states or no longer adds exactly one phrase at the limit.
    @Test func theRecoverySampleAddsOneMaximumLengthPhrase() async throws {
        let starter = try StarterLibrary.bundled()
        let contents = try await LaunchOptions.RestoreFixture.recovery.read(from: starter).get()
        guard case .recovery(let backup) = contents else {
            Issue.record("Expected the recovery question")
            return
        }
        #expect(backup.partCount == 3)
        let session = await RecoveryRestore.prepare(id: UUID(), backup: backup, baseline: starter)
        let result = await RestoreChoices.planRecoveryPart(1, from: session, library: starter, restBoard: nil)
        let plan = try result.get()
        #expect(plan.changes.phrasesAdded == 1)
        #expect(plan.changes.categoriesAdded == 0)
        let needs = try #require(plan.after.categories.first { $0.name == "Needs" })
        #expect(needs.phrases.last?.text.count == MessageComposer.maximumLength)
    }

    /// Fails if the largest sample stops being a one-step restore, stops
    /// filling every category to the limit with phrases at the editor's
    /// limit, moves a starter phrase, or can no longer be added: the UI
    /// test that restores it would then check a smaller library than the
    /// largest one a family can restore (docs/DECISIONS.md, "Large
    /// libraries stay responsive").
    @Test func theLargestSampleFillsEveryCategoryInOneStep() async throws {
        let starter = try StarterLibrary.bundled()
        let contents = try await LaunchOptions.RestoreFixture.largest.read(from: starter).get()
        guard case .ordinary(let backup) = contents else {
            Issue.record("Expected a one-step restore")
            return
        }
        #expect(backup.categories.map(\.id) == starter.categories.map(\.id))
        for (category, before) in zip(backup.categories, starter.categories) {
            #expect(category.phrases.count == LibraryRules.mostPhrasesInACategory)
            #expect(Array(category.phrases.prefix(before.phrases.count)) == before.phrases)
            let added = category.phrases.dropFirst(before.phrases.count)
            #expect(added.allSatisfy { $0.text.count == MessageComposer.maximumLength && MessageComposer.fits($0.text) })
            // The slowest tiles come first, where Home shows them at once;
            // fails if one is missing or has no word past the drawn limit.
            let longestWords = added.map { WordFit.words(in: $0.text).map(\.count).max() ?? 0 }
            #expect(longestWords.prefix(3).allSatisfy { $0 > WordFit.longestDrawnWord })
            #expect(longestWords.dropFirst(3).allSatisfy { $0 <= WordFit.longestDrawnWord })
        }
        let choices = await RestoreChoices.prepare(backup: backup, library: starter, starter: starter, restBoard: nil)
        let plan = try await choices.plan(for: .add).get()
        let added = starter.categories.reduce(0) { $0 + LibraryRules.mostPhrasesInACategory - $1.phrases.count }
        #expect(plan.changes.phrasesAdded == added)
        #expect(plan.changes.categoriesAdded == 0)
        #expect(plan.after.categories.allSatisfy { $0.phrases.count == LibraryRules.mostPhrasesInACategory })
    }

    /// Fails if the one-past-a-page sample stops being a one-step restore,
    /// leaves Basics with other than one phrase on its last page, moves a
    /// starter phrase, adds a phrase Home could not show, or can no longer
    /// be added: the UI test that turns to that page would then check no
    /// short page at all (docs/DECISIONS.md, "Long lists show a page at a
    /// time").
    @Test func theOnePastAPageSampleLeavesOneRowOnTheLastPage() async throws {
        let starter = try StarterLibrary.bundled()
        let contents = try await LaunchOptions.RestoreFixture.onePastAPage.read(from: starter).get()
        guard case .ordinary(let backup) = contents else {
            Issue.record("Expected a one-step restore")
            return
        }
        #expect(backup.categories.map(\.id) == starter.categories.map(\.id))
        let first = try #require(starter.categories.firstIndex(where: { !$0.isEmergency }))
        for (index, (category, before)) in zip(backup.categories, starter.categories).enumerated() {
            #expect(Array(category.phrases.prefix(before.phrases.count)) == before.phrases)
            #expect(category.phrases.count == (index == first ? LibraryRules.mostEagerRows + 1 : before.phrases.count))
        }
        let filled = backup.categories[first].phrases
        #expect(Set(filled.map(\.text)).count == filled.count)
        #expect(filled.allSatisfy { MessageComposer.fits($0.text) })
        let pages = LibraryPages(rows: filled.count)
        #expect(pages.count == 2)
        #expect(pages.rows(of: 1).count == 1)
        let choices = await RestoreChoices.prepare(backup: backup, library: starter, starter: starter, restBoard: nil)
        let plan = try await choices.plan(for: .add).get()
        #expect(plan.changes.phrasesAdded == LibraryRules.mostEagerRows + 1 - starter.categories[first].phrases.count)
        #expect(plan.changes.categoriesAdded == 0)
    }

    // A check-in is made due only in a UI test: reaching a person's launch,
    // or one without test storage, fails this, and so does a misspelt or
    // valued option being taken for it.
    @Test func aCheckInIsMadeDueOnlyWithDebugAndTestStorage() {
        #expect(LaunchOptions.standard.activeCheckInDue == false)
        let ordinary = LaunchOptions.parse(["--check-in-due"])
        #expect(ordinary.checkInDue)
        #expect(ordinary.activeCheckInDue == false)
        for storage in ["--test-storage", "--fresh-test-storage"] {
            let options = LaunchOptions.parse([storage, "--check-in-due"])
            #expect(options.activeCheckInDue == LaunchOptions.readsLaunchArguments)
            #expect(options.unrecognized.isEmpty)
        }
        let typos = ["--check-in-due=yes", "--check-in", "--checkin-due"]
        let options = LaunchOptions.parse(["--test-storage"] + typos)
        #expect(options.checkInDue == false)
        #expect(options.unrecognized == typos)
    }

    // UIKit's animations are turned off only for a UI test: reaching a
    // person's launch, or one without test storage, fails this, and so does
    // a misspelt or other value being taken for it (docs/DECISIONS.md,
    // "Tests").
    @Test func uikitAnimationsAreTurnedOffOnlyWithDebugAndTestStorage() {
        #expect(LaunchOptions.standard.uikitAnimations == nil)
        #expect(LaunchOptions.standard.activeUIKitAnimations == nil)
        let ordinary = LaunchOptions.parse(["--uikit-animations=off"])
        #expect(ordinary.uikitAnimations == .off)
        #expect(ordinary.activeUIKitAnimations == nil)
        #expect(ordinary.unrecognized.isEmpty)
        for storage in ["--test-storage", "--fresh-test-storage"] {
            let options = LaunchOptions.parse([storage, "--uikit-animations=off"])
            #expect(options.activeUIKitAnimations == (LaunchOptions.readsLaunchArguments ? LaunchOptions.UIKitAnimations.off : nil))
            #expect(options.unrecognized.isEmpty)
        }
        let typos = ["--uikit-animations", "--uikit-animations=", "--uikit-animations=on", "--uikit-animations=Off", "--animations=off"]
        let options = LaunchOptions.parse(["--test-storage"] + typos)
        #expect(options.uikitAnimations == nil)
        #expect(options.activeUIKitAnimations == nil)
        #expect(options.unrecognized == typos)
    }

    // A new text size is drawn first only for a UI test: reaching a
    // person's launch, or one without test storage, fails this, and so does
    // a misspelt or other value being taken for it (docs/DECISIONS.md,
    // "Tests").
    @Test func aTextSizeIsDrawnFirstOnlyWithDebugAndTestStorage() {
        #expect(LaunchOptions.standard.textSizeRedraw == nil)
        #expect(LaunchOptions.standard.activeTextSizeRedraw == nil)
        let ordinary = LaunchOptions.parse(["--text-size-redraw=first"])
        #expect(ordinary.textSizeRedraw == .first)
        #expect(ordinary.activeTextSizeRedraw == nil)
        #expect(ordinary.unrecognized.isEmpty)
        for storage in ["--test-storage", "--fresh-test-storage"] {
            let options = LaunchOptions.parse([storage, "--text-size-redraw=first"])
            #expect(options.activeTextSizeRedraw == (LaunchOptions.readsLaunchArguments ? LaunchOptions.TextSizeRedraw.first : nil))
            #expect(options.unrecognized.isEmpty)
        }
        let typos = ["--text-size-redraw", "--text-size-redraw=", "--text-size-redraw=last", "--text-size-redraw=First", "--text-size=first"]
        let options = LaunchOptions.parse(["--test-storage"] + typos)
        #expect(options.textSizeRedraw == nil)
        #expect(options.activeTextSizeRedraw == nil)
        #expect(options.unrecognized == typos)
    }

    // The UI tests restore it to see one phrase arrive and nothing go. Fails
    // if it changes anything but adding that phrase, or if Add would bring
    // more than it or Replace would remove the person's words on a fresh
    // library.
    @Test func theSampleBackupAddsOnePhraseToTheStarterLibrary() throws {
        let starter = try StarterLibrary.bundled()
        let backup = LaunchOptions.sampleBackup(from: starter)
        let changes = LibraryChanges(from: starter, to: backup)
        #expect(changes.phrasesAdded == 1)
        #expect(changes.phrasesRemoved == 0 && changes.phrasesChanged == 0 && changes.phrasesMoved == 0)
        #expect(changes.categoriesAdded == 0 && changes.categoriesRemoved == 0)
        #expect(changes.categoriesChanged == 0 && changes.categoriesMoved == 0)
        let everyday = try #require(backup.categories.first { !$0.isEmergency })
        #expect(everyday.phrases.last?.text == LaunchOptions.samplePhrase)
        let choices = RestoreChoices(backup: backup, library: starter, starter: starter, restBoard: nil)
        #expect(try choices.planNow(for: .add).get().changes.phrasesAdded == 1)
        #expect(try choices.planNow(for: .replace).get().changes.phrasesRemoved == 0)
    }

    // A fixture must use the supplied window and safe area rather than a
    // device table. Moving the band outside the first row, or allowing it
    // into an ordinary launch, fails these independent 12/10pt bounds.
    @Test func theTopDivisionFixtureUsesOnlyTheAvailableSpace() {
        let source = HomeLayout.Space(
            size: CGSize(width: 500, height: 900),
            safeArea: .init(top: 30, leading: 12, bottom: 20, trailing: 18),
            regions: [.init(kind: .occlusion, frame: CGRect(x: 100, y: 400, width: 40, height: 30))]
        )
        #expect(LaunchOptions.standard.applyingLayoutFixture(to: source) == source)
        let ordinary = LaunchOptions.parse(["--layout-fixture=top-division"])
        #expect(ordinary.applyingLayoutFixture(to: source) == source)
        let options = LaunchOptions.parse(["--fresh-test-storage", "--layout-fixture=top-division"])
        let fixture = options.applyingLayoutFixture(to: source)
        #expect(fixture.size == source.size)
        #expect(fixture.safeArea == source.safeArea)
        #expect(fixture.regions == [.init(kind: .division, frame: CGRect(x: 0, y: 50, width: 500, height: 10), isActive: false)])
    }

    // A typo must be reported, not silently interpreted as light or dark.
    @Test func malformedAppearanceArgumentsAreReportedWithoutAnOverride() {
        let arguments = ["--appearance", "--appearance=", "--appearance=system", "--appearance=DARK"]
        let options = LaunchOptions.parse(arguments)

        #expect(options.appearance == nil)
        #expect(options.unrecognized == arguments)
        #expect(LaunchOptions.parse(["--appearance=dark", "--appearance=invalid"]).appearance == .dark)
    }

    // A test asking for fresh storage must get it, whatever the order.
    @Test func freshTestStorageWinsInEitherOrder() {
        #expect(LaunchOptions.parse(["--test-storage", "--fresh-test-storage"]).storage == .freshTest)
        #expect(LaunchOptions.parse(["--fresh-test-storage", "--test-storage"]).storage == .freshTest)
    }

    // Guessing at a misspelt option, or ignoring it silently, fails this.
    @Test func misspeltOrUnknownOptionsAreReportedAndChangeNothing() {
        let arguments = ["--test-storag", "--short-timeouts=yes", "--screen=no-such-screen", "--test-storage=1", "--"]
        let options = LaunchOptions.parse(arguments)
        #expect(options.storage == .standard)
        #expect(options.timeouts == .standard)
        #expect(options.startScreen == .home)
        #expect(options.unrecognized == arguments)
    }

    // If DEBUG stopped being defined for test builds, UI tests would run on
    // the person's real library and settings; this fails first.
    @Test func testBuildsReadLaunchArguments() {
        #expect(LaunchOptions.readsLaunchArguments)
    }

    // MARK: Where things are saved

    // Sending the person's app to the test folder fails this.
    @Test func theStandardAppUsesThePersonsOwnPlaces() {
        #expect(LaunchOptions.standard.settings === UserDefaults.standard)
        #expect(LaunchOptions.standard.filesDirectory == URL.applicationSupportDirectory)
    }

    // Letting test storage fall back to the person's settings or folder
    // fails this.
    @Test func testStorageStaysAwayFromThePersonsPlaces() {
        #expect(UserDefaults(suiteName: LaunchOptions.testStorageName) != nil)
        for storage in [LaunchOptions.Storage.test, .freshTest] {
            var options = LaunchOptions()
            options.storage = storage
            #expect(options.settings !== UserDefaults.standard)
            #expect(options.filesDirectory == LaunchOptions.testDirectory)
            #expect(!options.filesDirectory.path().hasPrefix(URL.applicationSupportDirectory.path()))
        }
    }

    // Erasing nothing, or only the files, fails this.
    @Test func freshTestStorageErasesFilesAndSettings() throws {
        let place = try ScratchPlace()
        defer { place.remove() }
        try Data("an unsent draft".utf8).write(to: place.directory.appending(path: "draft.txt"))
        place.settings.set(0.4, forKey: "speechRate")

        var options = LaunchOptions()
        options.storage = .freshTest
        options.prepareStorage(directory: place.directory, settingsSuite: place.suiteName)

        #expect(!FileManager.default.fileExists(atPath: place.directory.path(percentEncoded: false)))
        #expect(place.settings.object(forKey: "speechRate") == nil)
    }

    // Erasing kept test storage (or the person's own) fails this.
    @Test func onlyFreshTestStorageIsErased() throws {
        let place = try ScratchPlace()
        defer { place.remove() }
        let draft = place.directory.appending(path: "draft.txt")
        try Data("an unsent draft".utf8).write(to: draft)
        place.settings.set(0.4, forKey: "speechRate")

        for storage in [LaunchOptions.Storage.standard, .test] {
            var options = LaunchOptions()
            options.storage = storage
            options.prepareStorage(directory: place.directory, settingsSuite: place.suiteName)
        }

        #expect(FileManager.default.fileExists(atPath: draft.path(percentEncoded: false)))
        #expect(place.settings.double(forKey: "speechRate") == 0.4)
    }

    @Test func erasingWhatIsNotThereIsHarmless() throws {
        let place = try ScratchPlace()
        defer { place.remove() }
        try FileManager.default.removeItem(at: place.directory)
        try LaunchOptions.eraseTestStorage(directory: place.directory, settingsSuite: place.suiteName)
    }

    // A test library that forgot between launches, or survived a fresh
    // start, fails this.
    @Test func theTestLibraryIsKeptBetweenLaunchesUntilAFreshStart() throws {
        let place = try ScratchPlace()
        defer { place.remove() }
        var kept = LaunchOptions()
        kept.storage = .test
        var fresh = LaunchOptions()
        fresh.storage = .freshTest

        do {
            let opened = fresh.openLibrary(in: place.directory)
            #expect(!opened.isVolatile)
            opened.container.mainContext.insert(PhraseCategory(name: "Mine", symbolName: "star.fill", sortOrder: 0))
            try opened.container.mainContext.save()
        }
        do {
            let opened = kept.openLibrary(in: place.directory)
            #expect(try opened.container.mainContext.fetchCount(FetchDescriptor<PhraseCategory>()) == 1)
        }
        fresh.prepareStorage(directory: place.directory, settingsSuite: place.suiteName)
        do {
            let opened = fresh.openLibrary(in: place.directory)
            #expect(try opened.container.mainContext.fetchCount(FetchDescriptor<PhraseCategory>()) == 0)
        }
    }

    // MARK: Idle limits

    // Shortening real limits, or ignoring --short-timeouts, fails this.
    @Test func shortLimitsOnlyWhenATestAsks() {
        #expect(LaunchOptions.standard.timeouts == .standard)
        #expect(LaunchOptions.parse(["--short-timeouts"]).timeouts == .short)
        #expect(AppTimeouts.standard.limit(.seconds(120), short: .seconds(3)) == .seconds(120))
        #expect(AppTimeouts.short.limit(.seconds(120), short: .seconds(3)) == .seconds(3))
    }

    // Lengthening real limits, ignoring --long-timeouts, a long limit a UI
    // test could outlast, or a test of an idle timer made to wait a day
    // when it also asks for short limits, fails this.
    @Test func longLimitsOnlyWhenATestAsks() {
        let long = LaunchOptions.parse(["--long-timeouts"])
        #expect(long.timeouts == .long)
        #expect(long.unrecognized.isEmpty)
        #expect(AppTimeouts.long.limit(.seconds(120), short: .seconds(3)) == AppTimeouts.longLimit)
        #expect(AppTimeouts.longLimit >= .seconds(24 * 60 * 60))
        #expect(LaunchOptions.parse(["--long-timeouts", "--short-timeouts"]).timeouts == .short)
        #expect(LaunchOptions.parse(["--short-timeouts", "--long-timeouts"]).timeouts == .short)
        #expect(LaunchOptions.parse(["--long-timeouts=yes"]).timeouts == .standard)
    }
}

/// A folder and settings suite of a test's own, so tests running in
/// parallel never share one. Each test removes it with `defer`.
private struct ScratchPlace {
    let directory: URL
    let suiteName: String
    let settings: UserDefaults

    init() throws {
        let name = "LaunchOptionsTests-\(UUID().uuidString)"
        guard let settings = UserDefaults(suiteName: name) else {
            throw CocoaError(.featureUnsupported)
        }
        self.settings = settings
        suiteName = name
        directory = URL.temporaryDirectory.appending(path: name, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func remove() {
        try? FileManager.default.removeItem(at: directory)
        settings.removePersistentDomain(forName: suiteName)
    }
}
