import Accessibility
import AVFoundation
import SwiftUI

/// Voice Settings: which voice Brickson speaks with, Personal Voice
/// guidance, and the speaking speed.
///
/// Hearing a voice and choosing it are separate buttons, so listening never
/// changes anything. Each sample is absorbed while it is still playing, so a
/// held look cannot restart it (`SpokenUtteranceTracker`). Speeds are fixed
/// choices, so a repeated activation never walks the speed (`SpeedChoice`).
/// Choosing a voice or a speed changes words on the screen, but never the
/// size of anything, so no control moves under the one just chosen.
///
/// Family Setup's Voice Settings row opens it. Under AssistiveTouch Dwell,
/// head tracking, Eye Tracking or Switch Control's auto-select, a look held
/// after choosing the row rests where the row showed, so Back to Family
/// Setup takes that place, at least as tall, and everything else follows
/// below it as one block, where no point of the way back or the gap around
/// the row is nearer a control than the way back
/// (`SettingsLanding.voiceRow`, `LibraryQuestionPlace`). A repeated
/// activation goes back to Family Setup, which keeps its scroll, so the
/// look meets the Voice Settings row again and only goes back and forth
/// between two screens (AGENTS.md, invariant 10; docs/DECISIONS.md, "Voice
/// Settings, reached with a held look").
struct VoiceSettingsView: View {
    @Binding var path: [SettingsRoute]

    var body: some View {
        SettingsScreen(title: "Voice Settings") {
            VoiceSettingsPlaced(path: $path)
        }
    }
}

/// Voice Settings' content, placed from Family Setup's row. It sits inside
/// `SettingsScreen`, which gives the screen's frames only to what it holds,
/// so the way back is kept within what shows where the row showed only in
/// part (`LibraryQuestionPlace`).
private struct VoiceSettingsPlaced: View {
    @Binding var path: [SettingsRoute]

    @Environment(SettingsLanding.self) private var landing: SettingsLanding?
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    @Environment(\.settingsScreenFrames) private var frames

    var body: some View {
        LibraryQuestionLayout(
            row: landing?.voiceRow,
            rowIsLast: false,
            // Nil until the screen knows where it sits (`LibraryQuestionPlace`).
            visibleHeight: frames?.content.height,
            spacing: SettingsMetrics.rowSpacing,
            rowHeight: SettingsMetrics.rowHeight
        ) {
            // No words of its own between the way back and the rest:
            // the screen's words stay with the controls they explain.
            Color.clear
                .frame(height: 0)
                .accessibilityHidden(true)
            Button {
                activity?.recordActivity()
                if path.last == .voice {
                    path.removeLast()
                }
            } label: {
                // As tall as the place it is given.
                SettingsRowLabel(title: "Back to Family Setup", systemImage: "arrow.uturn.backward")
                    .frame(maxHeight: .infinity)
            }
            .settingsRowStyle()
            .accessibilityIdentifier("voiceSettingsWayBack")
            VStack(alignment: .leading, spacing: SettingsMetrics.rowSpacing) {
                VoiceContent()
            }
        }
    }
}

/// The screen's content, shared with step 3 of Set Up Step by Step, which
/// shows it as it is, under its heading.
///
/// The voices can change while it is open: a voice downloaded or deleted,
/// or Personal Voice turned on or off in the Settings app while Brickson
/// waits (`SpeechService.refreshPersonalVoiceAvailability()`). So the voice
/// list keeps the places it had when the screen opened, with each voice that
/// arrives added after them as it first appears (`VoiceList.keepingPlaces`,
/// `VoiceList.addingArrivals`), and the words above it keep the tallest
/// height they have had at the text size and width they have now, so no
/// Hear, Use or speed button moves under a resting pointer.
struct VoiceContent: View {
    @Environment(SpeechService.self) private var speech
    /// The voice list as it was when the screen opened, with the voices
    /// that have arrived since, and whether the missing-voice note was
    /// needed when it opened. Both hold until the screen closes.
    @State private var opened: OpenedVoiceList?

    var body: some View {
        let rows = VoiceList.rows(
            for: speech.availableVoices,
            selectedID: speech.selectedVoiceID,
            languageCode: Bundle.main.preferredLocalizations.first ?? "en",
            describeLanguage: { Locale.current.localizedString(forIdentifier: $0) ?? $0 }
        )
        let voiceIsMissing = VoiceList.chosenVoiceIsMissing(selectedID: speech.selectedVoiceID, from: speech.availableVoices)
        let personalVoiceAllowed = speech.personalVoiceStatus == .authorized

        // Which voice speaks now, from the service itself, so a kept
        // Personal Voice is named the same way speech chooses it. Reserved
        // over every voice on the device when the screen opened, and laid
        // out even while no voice speaks, so the line never grows; a voice
        // that has appeared since is not named (`VoiceList.speakingName`).
        let knownNames = opened?.speakingNames ?? Set(speech.availableVoices.map(\.name))
        let current = speech.currentVoice
        SettingsReservedParagraph(
            text: Self.speakingSentence(for: current, knownNames: knownNames),
            alternatives: knownNames.sorted().map { Text("Speaking with \($0).") }
                + [Text("Speaking with a newly available voice.")]
        )
        .opacity(current == nil ? 0 : 1)
        .accessibilityHidden(current == nil)

        PersonalVoiceSection()
            .settingsKeepsItsTallestHeight()

        SettingsHeading("Speed")
        let chosenSpeed = SpeedChoice.matching(speech.speechRate, normal: AVSpeechUtteranceDefaultSpeechRate)
        SettingsReservedParagraph(
            text: Self.speedSentence(for: speech.speechRate),
            alternatives: SpeedChoice.all.map { Self.speedSentence(for: $0.rate(normal: AVSpeechUtteranceDefaultSpeechRate)) }
        )
        ForEach(SpeedChoice.all) { choice in
            SpeedChoiceButton(choice: choice, isChosen: choice == chosenSpeed)
        }

        SettingsHeading("Voice")
            .onAppear {
                if opened == nil {
                    opened = OpenedVoiceList(
                        rows: rows,
                        voiceWasMissing: voiceIsMissing,
                        speakingNames: Set(speech.availableVoices.map(\.name))
                    )
                }
            }
            .onChange(of: rows) { _, current in
                opened?.rows = VoiceList.addingArrivals(to: opened?.rows ?? [], from: current)
            }
        // Only when the chosen voice was already missing as the screen
        // opened: its place is then kept, so choosing a voice pulls no row
        // up. A voice that goes while the screen is open says so in its
        // own row instead, so no note is pushed in above the rows.
        // Its words depend on whether Personal Voice is allowed, which can
        // change while the screen is open, so both versions are laid out.
        if opened?.voiceWasMissing ?? voiceIsMissing {
            SettingsReservedParagraph(
                text: Text(verbatim: VoiceList.missingVoiceNote(personalVoiceAllowed: personalVoiceAllowed)),
                alternatives: [true, false].map { Text(verbatim: VoiceList.missingVoiceNote(personalVoiceAllowed: $0)) }
            )
            .opacity(voiceIsMissing ? 1 : 0)
            .accessibilityHidden(!voiceIsMissing)
        }
        ForEach(VoiceList.keepingPlaces(of: opened?.rows ?? rows, in: rows)) { place in
            switch place {
            case .voice(let row):
                VoiceRowView(row: row)
            case .gone(let row):
                VoiceRowView(
                    row: row,
                    goneNote: VoiceList.goneVoiceNote(for: row, personalVoiceAllowed: personalVoiceAllowed)
                )
            }
        }
    }
}

/// What Voice Settings looked like when it opened (`VoiceContent`), with
/// the voices that have arrived since.
private struct OpenedVoiceList {
    var rows: [VoiceRow]
    let voiceWasMissing: Bool
    /// Every voice on the device when the screen opened: the names the
    /// "Speaking with …" line keeps room for.
    let speakingNames: Set<String>
}

extension VoiceContent {
    /// The "Speaking with …" line (`VoiceList.speakingName`).
    static func speakingSentence(for current: VoiceDescriptor?, knownNames: Set<String>) -> Text {
        guard let current else { return Text(verbatim: "") }
        guard let name = VoiceList.speakingName(current.name, knownAtOpening: knownNames) else {
            return Text("Speaking with a newly available voice.")
        }
        return Text("Speaking with \(name).")
    }

    /// The speed line: normal, or the share of normal as a localized
    /// percent.
    static func speedSentence(for rate: Float) -> Text {
        if SpeedChoice.matching(rate, normal: AVSpeechUtteranceDefaultSpeechRate)?.isNormal == true {
            return Text("Speaking at normal speed.")
        }
        let share = SpeedChoice.fraction(of: rate, normal: AVSpeechUtteranceDefaultSpeechRate)
        return Text("Speaking at \(share, format: .percent) of normal speed.")
    }
}

/// One fixed speed. Choosing it sets that speed and plays the sample at
/// it; choosing it again changes nothing (`SpeedChoice`).
private struct SpeedChoiceButton: View {
    let choice: SpeedChoice
    let isChosen: Bool
    @Environment(SpeechService.self) private var speech
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?

    var body: some View {
        Button {
            activity?.recordActivity()
            speech.stepRate(choice.step(normal: AVSpeechUtteranceDefaultSpeechRate), from: choice.previewControl)
        } label: {
            SettingsRowLabel(text: title, systemImage: isChosen ? "checkmark.circle.fill" : "circle")
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(SettingsRowButtonStyle.shape)
        .tint(isChosen ? Palette.phraseFill : Palette.controlFill)
        .accessibilityLabel(spokenTitle)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private var title: Text {
        if choice.isNormal {
            return Text("Normal")
        }
        return Text(choice.fraction, format: .percent)
    }

    private var spokenTitle: Text {
        if choice.isNormal {
            return Text("Normal speed")
        }
        return Text("\(choice.fraction, format: .percent) of normal speed")
    }
}

/// One voice: its name, a line under it, and Hear and Use.
///
/// A voice listed when the screen opened that is no longer offered
/// (deleted, or a Personal Voice whose access was turned off) keeps its
/// row until the screen closes (`VoiceList.keepingPlaces`): its name stays,
/// `goneNote` takes the line under it, and its buttons are hidden, so
/// nothing is left to activate there. Every row lays out each version of
/// that line (`VoiceList.secondLines`), so a voice leaving changes no
/// row's height and moves no button below it.
private struct VoiceRowView: View {
    let row: VoiceRow
    /// Set when the voice has left the list while the screen is open.
    var goneNote: String? = nil
    @Environment(SpeechService.self) private var speech
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?

    private var isChosen: Bool { row.isSelected && goneNote == nil }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                // Always laid out, so the name keeps its width and the
                // row its height whichever voice is chosen.
                Image(systemName: "checkmark.circle.fill")
                    .opacity(isChosen ? 1 : 0)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.xxxSmall) {
                    // A voice's name is its own, never translated.
                    Text(verbatim: row.name)
                        .font(.title3.weight(.semibold))
                    ZStack(alignment: .topLeading) {
                        ForEach(VoiceList.secondLines(for: row), id: \.self) { line in
                            Text(verbatim: line)
                                .hidden()
                                .accessibilityHidden(true)
                        }
                        Text(verbatim: goneNote ?? row.detail)
                    }
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .foregroundStyle(.primary)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isChosen ? .isSelected : [])

            HStack(spacing: SettingsMetrics.rowSpacing) {
                Button {
                    activity?.recordActivity()
                    speech.preview(from: .voice(id: row.voiceID))
                } label: {
                    SettingsPairLabel(title: "Hear", systemImage: "play.fill")
                }
                .settingsRowStyle()
                .accessibilityLabel(Text(verbatim: row.hearLabel))
                .accessibilityInputLabels([Text(verbatim: row.hearLabel)])

                Button {
                    activity?.recordActivity()
                    speech.selectedVoiceID = row.voiceID
                } label: {
                    // Both versions are laid out, so choosing a voice never
                    // changes the button's size.
                    ZStack {
                        SettingsPairLabel(title: "Use", systemImage: "checkmark.circle")
                            .hidden()
                        SettingsPairLabel(title: "In Use", systemImage: "checkmark")
                            .hidden()
                        SettingsPairLabel(
                            title: row.isSelected ? "In Use" : "Use",
                            systemImage: row.isSelected ? "checkmark" : "checkmark.circle"
                        )
                    }
                }
                .settingsRowStyle()
                .accessibilityLabel(Text(verbatim: row.useLabel))
                .accessibilityInputLabels([Text(verbatim: row.useLabel)])
                .accessibilityValue(row.isSelected ? Text("In Use") : Text(verbatim: ""))
            }
            // A gone voice's buttons keep their room but cannot be seen,
            // reached or activated.
            .opacity(goneNote == nil ? 1 : 0)
            .disabled(goneNote != nil)
            .accessibilityHidden(goneNote != nil)
            .allowsHitTesting(goneNote == nil)
        }
        .padding(.bottom, Spacing.small)
    }
}

/// What Personal Voice needs next, from `PersonalVoiceGuidance`.
///
/// Under `PersonalVoiceAskPolicy.fromSettings` the card offers Ask to Use
/// Personal Voice, explained in the words above it. iOS's question then
/// covers the screen, Settings holds its idle reset until the answer lands
/// (`SettingsView`), and a second press meanwhile asks nothing more
/// (`SpeechService.requestPersonalVoiceAuthorization()`). The answer moves
/// nothing: while the button shows, the words above it keep room for every
/// answer's words (`PersonalVoiceGuidance.outcomesOfAsking()`); once it has
/// been used, its place holds passive words until the screen closes, and
/// no new button appears in the card on this visit (`askedOnThisVisit`), so
/// nothing that leaves the app lands beside the spot just activated
/// (AGENTS.md, invariant 10).
private struct PersonalVoiceSection: View {
    @Environment(SpeechService.self) private var speech
    @Environment(SettingsActivity.self) private var activity: SettingsActivity?
    /// Inside Assistive Access the card gives only the written path
    /// (`SettingsAppLink`).
    @Environment(\.accessibilityAssistiveAccessEnabled) private var insideAssistiveAccess
    @State private var couldNotOpenSettings = false
    /// The Ask button was used since the screen opened.
    @State private var asked = false

    var body: some View {
        let guidance = PersonalVoiceGuidance.make(
            access: PersonalVoiceAccess(speech.personalVoiceStatus),
            hasPersonalVoice: speech.hasPersonalVoice,
            // Brickson asks by itself when it opens, for now
            // (docs/DECISIONS.md, "Personal Voice permission is asked at
            // launch, for now"), so the button shows only under the policy
            // that leaves the question to this screen.
            canAsk: speech.personalVoiceAskPolicy == .fromSettings,
            canOpenSettings: SettingsAppLink.offersButton(
                insideAssistiveAccess: insideAssistiveAccess,
                systemCanOpen: Self.canOpenPersonalVoiceSettings
            ),
            askedOnThisVisit: asked
        )
        let offersAsking = guidance.action == .askPermission

        SettingsCard {
            ZStack(alignment: .topLeading) {
                if offersAsking {
                    ForEach(Array(PersonalVoiceGuidance.outcomesOfAsking().enumerated()), id: \.offset) { _, outcome in
                        PersonalVoiceWords(guidance: outcome)
                            .hidden()
                            .accessibilityHidden(true)
                    }
                }
                PersonalVoiceWords(guidance: guidance)
            }
            .settingsKeepsItsTallestHeight()

            if offersAsking || asked {
                PersonalVoiceAskPlace(offersAsking: offersAsking) {
                    activity?.recordActivity()
                    asked = true
                    Task {
                        await speech.requestPersonalVoiceAuthorization()
                    }
                }
            }
            if guidance.action == .openPersonalVoiceSettings {
                Button {
                    activity?.recordActivity()
                    Task {
                        do {
                            try await AccessibilitySettings.openSettings(for: .personalVoiceAllowAppsToRequestToUse)
                            couldNotOpenSettings = false
                        } catch {
                            couldNotOpenSettings = true
                        }
                    }
                } label: {
                    SettingsRowLabel(title: "Open Personal Voice Settings", systemImage: "gear")
                }
                .settingsRowStyle()
                // Its place is kept, so a failure moves nothing below it.
                SettingsParagraph("Settings could not be opened. Follow the steps above in the Settings app.")
                    .opacity(couldNotOpenSettings ? 1 : 0)
                    .accessibilityHidden(!couldNotOpenSettings)
            }
        }
    }

    private static var canOpenPersonalVoiceSettings: Bool {
        if #available(iOS 26.4, *) {
            return AccessibilitySettings.canOpenSettings(for: .personalVoiceAllowAppsToRequestToUse)
        }
        // Before iOS 26.4 there is no way to ask; the button tries, and the
        // written path covers a failure.
        return true
    }
}

/// The card's words for one Personal Voice state: what it is, what to do,
/// and where in the Settings app.
private struct PersonalVoiceWords: View {
    let guidance: PersonalVoiceGuidance

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            SettingsHeading(verbatim: guidance.title)
            SettingsParagraph(verbatim: guidance.message)
            if let path = guidance.settingsPath {
                Text(verbatim: path)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if guidance.suggestsMakingOne {
                SettingsParagraph("Making a Personal Voice means reading phrases aloud, so it is easiest while speaking is comfortable. Apple keeps it encrypted on this device. If Share Across Devices is on, Apple also keeps an end-to-end encrypted copy in iCloud. \(AppName.display) never receives the voice or its recordings.")
            }
        }
    }
}

/// The Ask button's place in the Personal Voice card. The button and the
/// words that replace it are both laid out, so the place keeps one size
/// before and after the answer, and once the button has been used its
/// place holds passive words, never another control, until the screen
/// closes.
private struct PersonalVoiceAskPlace: View {
    let offersAsking: Bool
    let ask: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            askButton
                .hidden()
                .accessibilityHidden(true)
            askedWords
                .hidden()
                .accessibilityHidden(true)
            if offersAsking {
                askButton
                    .accessibilityIdentifier("askPersonalVoice")
            } else {
                askedWords
                    .accessibilityIdentifier("personalVoiceAsked")
            }
        }
    }

    private var askButton: some View {
        Button(action: ask) {
            SettingsRowLabel(title: "Ask to Use Personal Voice", systemImage: "person.wave.2")
        }
        .settingsRowStyle()
    }

    private var askedWords: some View {
        SettingsParagraph("Answered. iOS asks only once, so any change is made in the Settings app.")
    }
}

extension PersonalVoiceAccess {
    init(_ status: AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus) {
        switch status {
        case .notDetermined: self = .notDetermined
        case .denied: self = .denied
        case .authorized: self = .authorized
        case .unsupported: self = .unsupported
        @unknown default: self = .notDetermined
        }
    }
}
