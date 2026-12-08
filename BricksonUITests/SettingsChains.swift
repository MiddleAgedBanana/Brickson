import Foundation

/// Settings' first screens for the chain engine (`ChainEngine`): the ones a
/// held look reaches from Home's Settings button within a few activations
/// (docs/HANDOFF.md, *Known gaps*), each with what its controls do. Settings
/// opens over Home as a cover, and Back to Talking, in the same place on
/// every screen, closes it onto Home as it was.
///
/// - Settings' first screen: Family Setup opens Family Setup.
/// - Family Setup: the standard Back button returns to the first screen;
///   Set Up Step by Step opens its first step; Voice Settings opens Voice
///   Settings; every other row opens a screen of its own, which only
///   navigates and is not followed further.
///   While a check-in is due, its card's three rows each save an answer to
///   it: Go Through Setup Again then opens the first step from the card,
///   and Not Now and Stop Asking leave Family Setup with the card's place
///   kept by passive words and its rows gone (`CheckInPolicy`). There, Set
///   Up Step by Step opens the first step after the check-in, which keeps
///   its answers clear of where the card's rows were, and Back returns to
///   the first screen, whose row reopens Family Setup without the card's
///   rows; that is not read, so chains end there.
/// - Set Up Step by Step's first step: Back returns to Family Setup; Learn
///   About Each Way opens the Reaching the Screen guide as a cover of its
///   own; Next opens the second step; every other control saves the
///   answers: the ways of reaching the screen and Clear My Choices.
/// - The guide's cover: Done, in Back to Talking's frame, returns to the
///   first step. It has no other control near the look (docs/DECISIONS.md,
///   "The first step's own rows").
/// - The second step, which phrases Home shows: Back returns to the first
///   step; Next, in the same bar as the first step's, opens the third
///   step; every other control saves the choice: Every Category and each
///   everyday category (docs/DECISIONS.md, "The late-stage profile").
/// - The later steps, in order: the voice, turning on what was chosen,
///   keeping Brickson open, and the summary. On each, Back returns to the
///   step before it, and Next, in the same bar as every step's, opens the
///   step after it; on the summary it reads Done and returns to Family
///   Setup as the steps left it: with the check-in answered where they
///   were opened from the card or after it. The voice step shows Voice
///   Settings' own content (`VoiceContent`), so each of its controls acts
///   on the voice as there; on the step that turns on what was chosen,
///   Open Dwell Control Settings leaves Brickson for the Settings app; the
///   last two show words alone. A held look on Next can walk through them
///   (`GuidedSetupView`), so they are followed for each way the steps open.
///   Three hazards a held look meets through them are open, not
///   accepted, until a placement removes them or the owner accepts them
///   (`OpenHazard`).
/// - The first step opened from the check-in card, read on its own since
///   its Learn About Each Way takes Go Through Setup Again's place, and the
///   first step Set Up Step by Step opens once the card is answered, read
///   on its own since its answers start lower: each as the first step, with
///   Back returning to Family Setup with the check-in answered, and the
///   guide and the second step it leads to as the others, each returning
///   to it. The second step after the card is answered is read on its own
///   too, since its choices keep clear of where the card's rows were.
/// - Voice Settings, opened from Family Setup's Voice Settings row: the
///   standard Back button and Back to Family Setup, which takes the row's
///   place, return to Family Setup as it was (docs/DECISIONS.md, "Voice
///   Settings, reached with a held look"). Every speed sets how Brickson
///   speaks and plays a sample; Hear plays a voice; Use changes it; Ask to
///   Use Personal Voice puts iOS's question, whose answer changes which
///   voices Brickson may use; and Open Personal Voice Settings leaves
///   Brickson for the Settings app. Reached from Family Setup once its
///   check-in was answered, it returns there.
///
/// A control on the first screen, Family Setup, the guide's cover, Voice
/// Settings or a later step that this does not know is returned as unknown
/// rather than guessed at, so a new one is described here before it is
/// scored. On the first and second steps, anything new is taken to save,
/// which can only add hazards.
///
/// Test infrastructure only, compiled into both test targets like
/// `ChainEngine`.
nonisolated enum SettingsChains {
    /// The states, by the titles the screens show.
    static let root = HomeChains.settingsRoot
    static let familySetup = "Family Setup"
    static let firstStep = "Step 1 of 6"
    /// The Reaching the Screen guide, opened from the first step.
    static let eachWay = "Each Way"
    /// Family Setup once its check-in card was answered: the card's place
    /// kept by passive words, its rows gone.
    static let familySetupAfterCheckIn = "Family Setup, check-in answered"
    /// Settings' first screen reached with Back from Family Setup once its
    /// check-in was answered, and Family Setup reopened from it, which the
    /// app shows without the card's rows: that is not read, so chains
    /// reaching it end there rather than meet the card's rows again as if
    /// the check-in were still due.
    static let rootAfterCheckIn = "Settings, check-in answered"
    static let familySetupReopened = "Family Setup, reopened once the check-in was answered"
    /// The first step opened with the check-in card's Go Through Setup
    /// Again, and the guide and the second step reached from it.
    static let firstStepFromCheckIn = "Step 1 of 6, from the check-in"
    static let eachWayFromCheckIn = "Each Way, from the check-in"
    static let secondStepFromCheckIn = "Step 2 of 6, from the check-in"
    /// The first step Set Up Step by Step opens once the check-in card was
    /// answered in its place, and the guide and the second step reached
    /// from it.
    static let firstStepAfterCheckIn = "Step 1 of 6, after the check-in"
    static let eachWayAfterCheckIn = "Each Way, after the check-in"
    static let secondStepAfterCheckIn = "Step 2 of 6, after the check-in"
    /// Voice Settings, opened from Family Setup, and opened from Family
    /// Setup once its check-in was answered.
    static let voiceSettings = "Voice Settings"
    static let voiceSettingsAfterCheckIn = "Voice Settings, check-in answered"

    /// Controls, by the names the UI tests read them by.
    static let backToTalking = "backToTalking"
    static let back = "BackButton"
    static let familySetupRow = "familySetup"
    static let guidedSetupRow = "guidedSetup"
    /// Next, on every step of Set Up Step by Step.
    static let firstStepNext = "guidedSetupNext"
    /// Where the first step's Next leads: which phrases Home shows.
    static let secondStep = "Step 2 of 6"
    /// The later steps Set Up Step by Step's second step leads on to, in
    /// order: the voice, turning on what was chosen, keeping Brickson open,
    /// and the summary, whose Next reads Done. The same steps opened from
    /// the check-in card, and opened once it was answered, are states of
    /// their own, since their Back and Done lead elsewhere; their frames do
    /// not depend on what opened the steps.
    static let laterSteps = ["Step 3 of 6", "Step 4 of 6", "Step 5 of 6", "Step 6 of 6"]
    static let laterStepsFromCheckIn = laterSteps.map { "\($0), from the check-in" }
    static let laterStepsAfterCheckIn = laterSteps.map { "\($0), after the check-in" }
    /// Where the second step's Next leads: the voice.
    static let thirdStep = laterSteps[0]
    /// The step that turns on what was chosen: its link to the Settings
    /// app's Dwell Control, by its label, shown under Eye Tracking and
    /// under Head Tracking where iOS offers the link.
    static let openDwellControlSettings = "Open Dwell Control Settings"
    /// The first step's way into the guide, and the guide's way out.
    static let learnAboutEachWay = "learnAboutEachWay"
    static let eachWayDone = "eachWayDone"
    /// Family Setup's Phrases and Categories, which opens the Library: its
    /// screens are a surface of their own (`LibraryChains`), so a map
    /// merged with theirs follows chains on into them.
    static let libraryRow = "library"
    /// Family Setup's Voice Settings row, and Voice Settings' way back to
    /// Family Setup, in the row's place.
    static let voiceSettingsRow = "voiceSettings"
    static let voiceWayBack = "voiceSettingsWayBack"
    /// Voice Settings' Personal Voice buttons: Ask to Use Personal Voice,
    /// by its identifier, and Open Personal Voice Settings, by its label.
    static let askPersonalVoice = "askPersonalVoice"
    static let openPersonalVoiceSettings = "Open Personal Voice Settings"
    /// Family Setup's rows that open guides and settings of their own,
    /// not followed further.
    static let familySetupGuides: Set = [
        "reachingTheScreen", "keepOpen", "callsSiriAndShortcuts", "moreAccessibility", "privacyPolicy", "about",
    ]
    /// The check-in card's rows, while a check-in is due.
    static let checkInGoThrough = "checkInGoThrough"
    static let checkInNotNow = "checkInNotNow"
    static let checkInStopAsking = "checkInStopAsking"
    static let checkInRows: Set = [checkInGoThrough, checkInNotNow, checkInStopAsking]

    /// The controls of each screen, as it first appears. A screen not
    /// read (nil) is left out of the map, and chains reaching it end there.
    struct Screens {
        var root: [(name: String, frame: CGRect)]
        var familySetup: [(name: String, frame: CGRect)]?
        var firstStep: [(name: String, frame: CGRect)]?
        var eachWay: [(name: String, frame: CGRect)]? = nil
        var secondStep: [(name: String, frame: CGRect)]? = nil
        /// The first step opened from the check-in card, and the one Set
        /// Up Step by Step opens once the card is answered. Their guides
        /// are `eachWay`, which does not depend on what opened the step.
        var firstStepFromCheckIn: [(name: String, frame: CGRect)]? = nil
        var firstStepAfterCheckIn: [(name: String, frame: CGRect)]? = nil
        /// The second step reached from the first step after the check-in,
        /// whose choices keep clear of where the card's rows were
        /// (`SetupChoicesPlace.arrivals(from:checkInRows:)`); where it was
        /// not read, `secondStep`. The second step from the card is
        /// `secondStep`: a look comes to it on Next alone.
        var secondStepAfterCheckIn: [(name: String, frame: CGRect)]? = nil
        /// Voice Settings, as it first appears when Family Setup's row
        /// opens it. Where it was not read, chains reaching it end there.
        var voiceSettings: [(name: String, frame: CGRect)]? = nil
        /// The later steps, each as it first appears when Next opens it:
        /// the voice, turning on what was chosen, keeping Brickson open,
        /// and the summary. Read once, since what opened the steps changes
        /// only where their Back and Done lead; where one was not read,
        /// chains reaching it end there.
        var voiceStep: [(name: String, frame: CGRect)]? = nil
        var turnOnStep: [(name: String, frame: CGRect)]? = nil
        var keepOpenStep: [(name: String, frame: CGRect)]? = nil
        var readyStep: [(name: String, frame: CGRect)]? = nil
    }

    /// The map of Settings' first screens, with Back to Talking leading to
    /// `home`, the Home state Settings was opened from; and the controls
    /// it does not know, each with its screen.
    static func map(_ screens: Screens, closingOnto home: String) -> (map: ChainMap, unknown: [String]) {
        var unknown: [String] = []
        func controls(
            _ list: [(name: String, frame: CGRect)], on screen: String, _ known: (String, CGRect) -> ChainControl?
        ) -> [ChainControl] {
            list.compactMap { name, frame in
                if name == backToTalking {
                    return ChainControl(name, frame, .navigates, leadsTo: home)
                }
                guard let control = known(name, frame) else {
                    unknown.append("\(name) on \(screen)")
                    return nil
                }
                return control
            }
        }
        var states: [String: [ChainControl]] = [:]
        states[root] = controls(screens.root, on: root) { name, frame in
            name == familySetupRow ? ChainControl(name, frame, .navigates, leadsTo: familySetup) : nil
        }
        if let list = screens.familySetup {
            let read = controls(list, on: familySetup) { name, frame in
                switch name {
                case back: ChainControl(name, frame, .navigates, leadsTo: root)
                case guidedSetupRow: ChainControl(name, frame, .navigates, leadsTo: firstStep)
                case libraryRow: ChainControl(name, frame, .navigates, leadsTo: LibraryChains.library)
                case voiceSettingsRow: ChainControl(name, frame, .navigates, leadsTo: voiceSettings)
                case _ where familySetupGuides.contains(name): ChainControl(name, frame, .navigates, leadsTo: name)
                // Each answers the check-in, so each is a hazard wherever
                // a held look meets it unasked.
                case checkInGoThrough: ChainControl(name, frame, .changesData, leadsTo: firstStepFromCheckIn)
                case checkInNotNow, checkInStopAsking: ChainControl(name, frame, .changesData, leadsTo: familySetupAfterCheckIn)
                default: nil
                }
            }
            states[familySetup] = read
            if read.contains(where: { checkInRows.contains($0.name) }) {
                states[familySetupAfterCheckIn] = read.filter { !checkInRows.contains($0.name) }.map { control in
                    switch control.name {
                    case back: ChainControl(control.name, control.frame, .navigates, leadsTo: rootAfterCheckIn)
                    case guidedSetupRow: ChainControl(control.name, control.frame, .navigates, leadsTo: firstStepAfterCheckIn)
                    case voiceSettingsRow: ChainControl(control.name, control.frame, .navigates, leadsTo: voiceSettingsAfterCheckIn)
                    default: control
                    }
                }
                states[rootAfterCheckIn] = (states[root] ?? []).map { control in
                    control.name == familySetupRow
                        ? ChainControl(control.name, control.frame, .navigates, leadsTo: familySetupReopened) : control
                }
            }
        }
        /// A first step, its guide, its second step and the later steps,
        /// `later` by their states' names, with Back from the first step
        /// and Done on the last leading to `familySetupState`, and the
        /// second step's controls `secondControls`.
        func steps(
            _ first: [(name: String, frame: CGRect)]?, named step: String, guide: String, second: String, later: [String],
            back familySetupState: String, secondControls: [(name: String, frame: CGRect)]?
        ) {
            if let list = first {
                states[step] = controls(list, on: step) { name, frame in
                    switch name {
                    case back: ChainControl(name, frame, .navigates, leadsTo: familySetupState)
                    case learnAboutEachWay: ChainControl(name, frame, .navigates, leadsTo: guide)
                    case firstStepNext: ChainControl(name, frame, .navigates, leadsTo: second)
                    default: ChainControl(name, frame, .changesData)
                    }
                }
            }
            if let list = screens.eachWay {
                states[guide] = controls(list, on: guide) { name, frame in
                    name == eachWayDone ? ChainControl(name, frame, .navigates, leadsTo: step) : nil
                }
            }
            if let list = secondControls {
                states[second] = controls(list, on: second) { name, frame in
                    switch name {
                    case back: ChainControl(name, frame, .navigates, leadsTo: step)
                    case firstStepNext: ChainControl(name, frame, .navigates, leadsTo: later[0])
                    default: ChainControl(name, frame, .changesData)
                    }
                }
            }
            // Each later step's Back leads to the step before it, and its
            // Next to the step after it; the summary's, Done, back to
            // Family Setup.
            let read = [screens.voiceStep, screens.turnOnStep, screens.keepOpenStep, screens.readyStep]
            for (index, state) in later.enumerated() {
                guard let list = read[index] else { continue }
                let before = index == 0 ? second : later[index - 1]
                let after = index + 1 < later.count ? later[index + 1] : familySetupState
                states[state] = controls(list, on: state) { name, frame in
                    switch name {
                    case back: ChainControl(name, frame, .navigates, leadsTo: before)
                    case firstStepNext: ChainControl(name, frame, .navigates, leadsTo: after)
                    case _ where index == 0: voiceControl(name, frame)
                    case openDwellControlSettings where index == 1: ChainControl(name, frame, .leavesBrickson)
                    default: nil
                    }
                }
            }
        }
        steps(
            screens.firstStep, named: firstStep, guide: eachWay, second: secondStep, later: laterSteps, back: familySetup,
            secondControls: screens.secondStep
        )
        if let fromCheckIn = screens.firstStepFromCheckIn {
            steps(
                fromCheckIn, named: firstStepFromCheckIn, guide: eachWayFromCheckIn, second: secondStepFromCheckIn,
                later: laterStepsFromCheckIn, back: familySetupAfterCheckIn, secondControls: screens.secondStep
            )
        }
        if let afterCheckIn = screens.firstStepAfterCheckIn {
            steps(
                afterCheckIn, named: firstStepAfterCheckIn, guide: eachWayAfterCheckIn, second: secondStepAfterCheckIn,
                later: laterStepsAfterCheckIn, back: familySetupAfterCheckIn,
                secondControls: screens.secondStepAfterCheckIn ?? screens.secondStep
            )
        }
        if let list = screens.voiceSettings {
            /// Voice Settings with both ways back leading to
            /// `familySetupState`.
            func voice(on state: String, back familySetupState: String) -> [ChainControl] {
                controls(list, on: state) { name, frame in
                    if name == back || name == voiceWayBack {
                        return ChainControl(name, frame, .navigates, leadsTo: familySetupState)
                    }
                    return voiceControl(name, frame)
                }
            }
            states[voiceSettings] = voice(on: voiceSettings, back: familySetup)
            if states[familySetupAfterCheckIn] != nil {
                states[voiceSettingsAfterCheckIn] = voice(on: voiceSettingsAfterCheckIn, back: familySetupAfterCheckIn)
            }
        }
        return (ChainMap(states: states), unknown)
    }

    /// What a control of the voice's content (`VoiceContent`) does, on
    /// Voice Settings and on the voice step alike; nil for one this does
    /// not know.
    private static func voiceControl(_ name: String, _ frame: CGRect) -> ChainControl? {
        if name == openPersonalVoiceSettings { return ChainControl(name, frame, .leavesBrickson) }
        // The question's answer changes which voices Brickson may use.
        if name == askPersonalVoice { return ChainControl(name, frame, .changesData) }
        // Each speed, by its spoken name ("Normal speed", "70% of normal
        // speed"): it sets the speed and plays a sample.
        if name.lowercased().hasSuffix("normal speed") { return ChainControl(name, frame, .changesData) }
        if name.hasPrefix("Hear ") { return ChainControl(name, frame, .speaks) }
        if name.hasPrefix("Use ") { return ChainControl(name, frame, .changesData) }
        return nil
    }

    /// The later steps' states, for each way the steps open.
    static let laterStepStates = Set(laterSteps + laterStepsFromCheckIn + laterStepsAfterCheckIn)

    /// Settings' screens in the map, as against Home's states.
    static let screens = Set([
        root, familySetup, firstStep, eachWay, secondStep,
        familySetupAfterCheckIn, rootAfterCheckIn, firstStepFromCheckIn, eachWayFromCheckIn, secondStepFromCheckIn,
        firstStepAfterCheckIn, eachWayAfterCheckIn, secondStepAfterCheckIn, voiceSettings, voiceSettingsAfterCheckIn,
    ]).union(laterStepStates)

    /// Where chains through Settings start in `map`: Home's Settings button
    /// chosen in `home`, and every control of Settings' first screens, the
    /// guide's cover, the second step and the later steps chosen, each with
    /// the look at its centre and across it. In state-name order, as `ChainMap.everyStart()`
    /// gives them, but built for these states alone rather than for all of
    /// Home's.
    static func starts(in map: ChainMap, home: String) -> [ChainStart] {
        return map.states.keys.sorted().flatMap { state in
            if screens.contains(state) {
                return map.starts(in: state)
            }
            if state == home {
                return map.starts(in: state).filter { $0.chosen?.name == HomeChains.settings }
            }
            return []
        }
    }

    /// The hazards open on the later steps, not accepted, until a
    /// placement removes them or the owner accepts them (docs/DECISIONS.md,
    /// "The later setup steps, reached with a held look"), each named by the activation that
    /// leads into it and what it meets there, so that the same control
    /// met any other way, and anything else, still fails.
    enum OpenHazard: String, CaseIterable, Sendable {
        /// A look held on the second step's Next meets a speed, or Hear or
        /// Use on a voice, on the voice step that Next opens: a speed or a
        /// voice chosen, or a sample played. Personal Voice's buttons
        /// there are not named.
        case theVoiceUnderNext
        /// A look held on the voice step's Next meets Open Dwell Control
        /// Settings on the step that Next opens, which leaves Brickson.
        case theDwellLinkUnderNext
        /// A look held on Done, on the summary opened from Set Up Step by
        /// Step with a check-in due, meets one of the check-in card's rows
        /// in Family Setup, which answers it.
        case theCheckInUnderDone
    }

    /// The hazard recorded as open that `chain` ended in; nil when it
    /// ended in another, or in none.
    static func openHazard(of chain: Chain) -> OpenHazard? {
        guard let hazard = chain.hazard, chain.steps.count > 1 else { return nil }
        let before = chain.steps[chain.steps.count - 2]
        guard before.control.name == firstStepNext else { return nil }
        let seconds = [secondStep, secondStepFromCheckIn, secondStepAfterCheckIn]
        let voiceSteps = [laterSteps[0], laterStepsFromCheckIn[0], laterStepsAfterCheckIn[0]]
        let turnOnSteps = [laterSteps[1], laterStepsFromCheckIn[1], laterStepsAfterCheckIn[1]]
        // A speed, or Hear or Use on a voice: what CI found there.
        let name = hazard.control.name
        let speedOrVoice = name.lowercased().hasSuffix("normal speed") || name.hasPrefix("Hear ") || name.hasPrefix("Use ")
        if seconds.contains(before.state), voiceSteps.contains(hazard.state), speedOrVoice { return .theVoiceUnderNext }
        if voiceSteps.contains(before.state), turnOnSteps.contains(hazard.state), hazard.control.name == openDwellControlSettings {
            return .theDwellLinkUnderNext
        }
        if before.state == laterSteps[3], hazard.state == familySetup, checkInRows.contains(hazard.control.name) {
            return .theCheckInUnderDone
        }
        return nil
    }

    /// The kinds of hazard found through Settings (docs/DECISIONS.md, "One
    /// chain engine for dwell safety"), and anything else.
    enum Kind: String, CaseIterable, Sendable {
        /// A held look follows Set Up Step by Step or Go Through Setup
        /// Again into the first step and saves an answer there, through an
        /// answer or Clear My Choices, or on into the second step and saves
        /// a choice of which phrases Home shows.
        case savesAnAnswer
        /// Settings closes under the look: once Back to Talking has closed
        /// it, a pointer gone back to where the person looks rests over
        /// Home, and near Back to Talking's edges, or wherever else a chain
        /// closed Settings from, Home has Yes, No or Get Attention.
        case closesUnderTheLook
        /// A held look follows Family Setup's Voice Settings row into Voice
        /// Settings and meets a control there that acts on the voice: a
        /// speed or a voice chosen, a sample played, Personal Voice asked
        /// about, or the Settings app opened.
        case actsOnTheVoice
        /// A held look meets a control that acts on a later step of Set Up
        /// Step by Step: on the voice step, a speed or a voice chosen, a
        /// sample played, or Personal Voice asked about or opened in the
        /// Settings app; on the step that turns on what was chosen, the
        /// Settings app opened.
        case actsOnALaterStep
        /// Anything else: a new hazard, a check-in answered unasked among
        /// them.
        case unexpected
    }

    /// The steps in which a hazard saves a setup answer.
    static let stepsWithAnswers: Set = [
        firstStep, secondStep, firstStepFromCheckIn, secondStepFromCheckIn, firstStepAfterCheckIn, secondStepAfterCheckIn,
    ]

    /// The kind of hazard `chain` ended in; nil when it ended in none.
    static func kind(of chain: Chain) -> Kind? {
        guard let hazard = chain.hazard else { return nil }
        if stepsWithAnswers.contains(hazard.state) { return .savesAnAnswer }
        if hazard.state == voiceSettings || hazard.state == voiceSettingsAfterCheckIn { return .actsOnTheVoice }
        if laterStepStates.contains(hazard.state) { return .actsOnALaterStep }
        let onHome = !screens.contains(hazard.state)
        return onHome && chain.pointer == .returnsToLook ? .closesUnderTheLook : .unexpected
    }
}
