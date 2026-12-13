import SwiftData
import SwiftUI

/// Family Setup: everything a family member configures, one screen below
/// Settings' root. Its first row after the lead-in, Phrases and Categories,
/// opens the Library (docs/DECISIONS.md, "The Library in Settings").
///
/// Set Up Step by Step takes the place of the root's Family Setup row as
/// drawn (`SettingsLanding`), in its frame and at least as tall, so a look
/// still resting where that row was meets a row that only opens the next
/// screen, and not Back to Talking, which would close Settings onto Home
/// (AGENTS.md, invariant 10; docs/DECISIONS.md, "Settings' first row,
/// placed from Home's frames"). The opening words go beside it where the
/// room there holds its words on one line, as the root's note does, and
/// otherwise above it where they fit and under it where they do not
/// (`SettingsLeadIn`). Opening it once marks Family Setup as opened, which
/// ends Home's first-run hint.
struct FamilySetupView: View {
    @Binding var path: [SettingsRoute]

    @Environment(SetupStore.self) private var setup
    @Environment(SettingsLanding.self) private var landing: SettingsLanding?
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    @Environment(LibraryModel.self) private var library: LibraryModel?
    @Environment(\.modelContext) private var modelContext
    /// The check-in card was showing while this screen was open. Its place
    /// is then kept until the screen closes, so answering it moves nothing.
    @State private var checkInWasShown = false
    /// Phrases and Categories was chosen and waits for the library's read.
    @State private var isOpeningLibrary = false

    var body: some View {
        SettingsScreen(title: "Family Setup") {
            SettingsLeadInLayout(placement: placement, controlFirst: false, spacing: SettingsMetrics.rowSpacing) {
                SettingsParagraph("This is where a family member or carer sets up \(AppName.display): the voice it speaks with, help with reaching the screen, and how to keep it open. Nothing here is needed to start talking.")
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("familySetupOpening")

                NavigationLink(value: SettingsRoute.guidedSetup(.access, from: entry)) {
                    // As tall as the place it is given.
                    SettingsRowLabel(title: "Set Up Step by Step", systemImage: "list.number")
                        .frame(maxHeight: .infinity)
                }
                .settingsRowStyle()
                // The first step's Learn About Each Way takes this place.
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(SettingsMetrics.contentSpace)) } action: {
                    landing?.guidedRow = $0
                }
                .accessibilityIdentifier("guidedSetup")
            }

            // Under Set Up Step by Step, so a card that comes and goes never
            // moves it.
            CheckInCard(keepsItsPlace: checkInWasShown, path: $path)
            SetupIssueText()

            Button {
                activity?.recordActivity()
                openLibrary()
            } label: {
                SettingsRowLabel(title: "Phrases and Categories", systemImage: "square.grid.2x2.fill")
            }
            .settingsRowStyle()
            .holdsSettingsIdleReset(isOpeningLibrary)
            .accessibilityIdentifier("library")

            VoiceSettingsRow(path: $path)

            NavigationLink(value: SettingsRoute.reachingTheScreen) {
                SettingsRowLabel(title: "Reaching the Screen", systemImage: "hand.point.up.left.fill")
            }
            .settingsRowStyle()
            .accessibilityIdentifier("reachingTheScreen")

            NavigationLink(value: SettingsRoute.keepOpen) {
                SettingsRowLabel(title: "Keep \(AppName.display) Open", systemImage: "lock.fill")
            }
            .settingsRowStyle()
            .accessibilityIdentifier("keepOpen")

            NavigationLink(value: SettingsRoute.callsSiriAndShortcuts) {
                SettingsRowLabel(title: "Calls, Siri and Shortcuts", systemImage: "phone.fill")
            }
            .settingsRowStyle()
            .accessibilityIdentifier("callsSiriAndShortcuts")

            NavigationLink(value: SettingsRoute.moreAccessibility) {
                SettingsRowLabel(title: "More Accessibility Settings", systemImage: "accessibility")
            }
            .settingsRowStyle()
            .accessibilityIdentifier("moreAccessibility")

            NavigationLink(value: SettingsRoute.privacy) {
                SettingsRowLabel(title: "Privacy Policy", systemImage: "hand.raised.fill")
            }
            .settingsRowStyle()
            .accessibilityIdentifier("privacyPolicy")

            NavigationLink(value: SettingsRoute.about) {
                SettingsRowLabel(title: "About \(AppName.display)", systemImage: "info.circle.fill")
            }
            .settingsRowStyle()
            .accessibilityIdentifier("about")
        }
        .onAppear {
            if CheckInPolicy.isDue(setup.record, now: .now, calendar: .current) {
                checkInWasShown = true
            }
            setup.update { $0.familySetupOpened = true }
        }
    }

    private var placement: SettingsLeadInLayout.Placement {
        guard let row = landing?.rootRow else { return .atTheTop }
        return .inPlaceOf(row)
    }

    /// Opens the Library once its library is read, so its screen shows its
    /// rows from its first frame. The read runs away from the main thread
    /// and Settings starts it as it opens (`LibraryModel.load`), so it has
    /// almost always answered by now; if not, the screen opens when it
    /// does, and nothing holds the main thread meanwhile (docs/DECISIONS.md,
    /// "Large libraries stay responsive"). A second activation while it
    /// waits does nothing, and if the family went elsewhere meanwhile, the
    /// Library does not open over where they went.
    private func openLibrary() {
        guard let library, !library.isRead else {
            path.append(.library)
            return
        }
        guard !isOpeningLibrary else { return }
        isOpeningLibrary = true
        let container = modelContext.container
        let from = path
        Task {
            await library.load(container)
            isOpeningLibrary = false
            guard path == from else { return }
            path.append(.library)
        }
    }

    /// Set Up Step by Step's way into the steps: after the check-in card
    /// was answered in its place on this visit, the first step also keeps
    /// its answers clear of where the card's rows were.
    private var entry: GuidedSetupEntry {
        checkInWasShown && !CheckInPolicy.isDue(setup.record, now: .now, calendar: .current)
            ? .setUpStepByStepAfterTheCheckIn : .setUpStepByStep
    }
}

/// Every three months, a passive card asks whether how the person reaches
/// the screen has changed (`CheckInPolicy`). Its three buttons sit apart,
/// one under another across the content like every other Settings row, so
/// each keeps the room a row has for its words at every text size
/// (AGENTS.md, "Words never break"), and none of them changes how Brickson
/// speaks. Go Through Setup Again answers the check-in as it opens the
/// first step, with the answers as they are: going through setup again is
/// what the card asks for, and the first step's Next only moves on. The
/// step's Learn About Each Way takes the place Go Through Setup Again
/// showed in as it was chosen, however far Family Setup had scrolled
/// (`SettingsLanding.goThroughRow`, `SetupAnswersPlace.shown`), so a look
/// still resting there meets a control that only opens the guide
/// (docs/DECISIONS.md, "The first step's own rows"). A failed save keeps
/// the card and says so, and opens nothing.
///
/// Once it is answered, passive words take its place at the card's own size
/// until Family Setup closes. Otherwise the rows below would move up under
/// the button just chosen, where a held look or a switch's auto-select
/// could open one of them (AGENTS.md, invariant 10). A look held there can
/// still meet Set Up Step by Step, the nearest row, so its first step then
/// starts the answers clear of where the card's rows were
/// (`GuidedSetupEntry.setUpStepByStepAfterTheCheckIn`).
private struct CheckInCard: View {
    let keepsItsPlace: Bool
    @Binding var path: [SettingsRoute]
    @Environment(SetupStore.self) private var setup
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    @Environment(SettingsLanding.self) private var landing: SettingsLanding?
    @Environment(\.settingsScrollPosition) private var scroll
    /// Go Through Setup Again, in Family Setup's content.
    @State private var goThroughFrame: CGRect?

    var body: some View {
        if CheckInPolicy.isDue(setup.record, now: .now, calendar: .current) {
            card
        } else if keepsItsPlace {
            card
                .hidden()
                .accessibilityHidden(true)
                .overlay(alignment: .topLeading) {
                    SettingsParagraph(afterword)
                }
        }
    }

    private var afterword: LocalizedStringKey {
        switch CheckInPolicy.afterword(for: setup.record) {
        case .askAgainLater: "Family Setup will ask again in 30 days."
        case .stopped: "Check-ins are off. Set Up Step by Step is always here."
        case .answered: "Family Setup will ask again in about three months."
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: SettingsMetrics.rowSpacing) {
            SettingsCard {
                SettingsHeading("Time for a check-in")
                SettingsParagraph("Needs can change. Is the screen still reached the same way? Going through setup again takes a few minutes.")
            }
            VStack(alignment: .leading, spacing: SettingsMetrics.rowSpacing) {
                Button {
                    activity?.recordActivity()
                    // The first step's Learn About Each Way takes the place
                    // this shows in now, scrolled or not.
                    landing?.goThroughRow = goThroughFrame.map { SetupAnswersPlace.shown($0, scrolledBy: scroll?.offset ?? 0) }
                    setup.goThroughSetupAgain(path: &path, now: .now)
                } label: {
                    SettingsRowLabel(title: "Go Through Setup Again", systemImage: "list.number")
                }
                .settingsRowStyle()
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(SettingsMetrics.contentSpace)) } action: {
                    goThroughFrame = $0
                }
                .accessibilityIdentifier("checkInGoThrough")
                Button {
                    activity?.recordActivity()
                    setup.update { CheckInPolicy.notNow(&$0, now: .now, calendar: .current) }
                } label: {
                    SettingsRowLabel(title: "Not Now", systemImage: "clock")
                }
                .settingsRowStyle()
                .accessibilityIdentifier("checkInNotNow")
                Button {
                    activity?.recordActivity()
                    setup.update { CheckInPolicy.stopAsking(&$0) }
                } label: {
                    SettingsRowLabel(title: "Stop Asking", systemImage: "bell.slash")
                }
                .settingsRowStyle()
                .accessibilityIdentifier("checkInStopAsking")
            }
            // Where a look can be resting once the card is answered: Set Up
            // Step by Step's first step then starts its answers below it.
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(SettingsMetrics.contentSpace)) } action: {
                landing?.checkInRows = $0
            }
        }
    }
}

/// The row that opens Voice Settings. It says where it showed as it was
/// chosen, however far Family Setup had scrolled
/// (`SettingsLanding.voiceRow`, `SetupAnswersPlace.shown`), so Voice
/// Settings puts its way back there and its speeds and voices below, where
/// a look held on the row cannot meet them (docs/DECISIONS.md, "Voice
/// Settings, reached with a held look").
private struct VoiceSettingsRow: View {
    @Binding var path: [SettingsRoute]
    @Environment(SettingsLanding.self) private var landing: SettingsLanding?
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    @Environment(\.settingsScrollPosition) private var scroll
    /// The row, in Family Setup's content.
    @State private var frame: CGRect?

    var body: some View {
        Button {
            activity?.recordActivity()
            landing?.voiceRow = frame.map { SetupAnswersPlace.shown($0, scrolledBy: scroll?.offset ?? 0) }
            path.append(.voice)
        } label: {
            SettingsRowLabel(title: "Voice Settings", systemImage: "waveform")
        }
        .settingsRowStyle()
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(SettingsMetrics.contentSpace)) } action: { frame = $0 }
        .accessibilityIdentifier("voiceSettings")
    }
}

/// The store's warnings, as passive text that never replaces anything.
struct SetupIssueText: View {
    @Environment(SetupStore.self) private var setup

    var body: some View {
        switch setup.issue {
        case .unreadableRecordSetAside:
            SettingsParagraph("Earlier setup answers could not be read, so setup starts again. Nothing else was changed.")
        case .couldNotSave:
            SettingsParagraph("The last change could not be saved. Try again.")
        case nil:
            EmptyView()
        }
    }
}
