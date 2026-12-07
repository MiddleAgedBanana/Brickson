import Foundation
import Testing
@testable import Brickson

/// Set Up Step by Step's later steps for the chain engine
/// (`SettingsChains`): the voice, turning on what was chosen, keeping
/// Brickson open, and the summary. Next and Done sit in the same bar on
/// every step, so a look held on Next can walk through them all and back
/// into Family Setup (`GuidedSetupView`). On made-up frames in a phone's
/// window, as `SettingsChainsTests` draws it. Each test names the change
/// that would make it fail.
struct LaterSetupStepsChainsTests {
    private static let home = "Home"
    private static let backToTalking = CGRect(x: 209, y: 70, width: 177, height: 78)
    private static let back = CGRect(x: 16, y: 166, width: 44, height: 44)
    /// Next, in the bar at the foot of every step, as `SettingsChainsTests`
    /// draws it.
    private static let next = CGRect(x: 0, y: 694.3, width: 402, height: 110)

    private static func row(_ y: CGFloat) -> CGRect {
        CGRect(x: 16, y: y, width: 370, height: 78)
    }

    /// Every step's own way out and way back, with Next.
    private static let bar: [(name: String, frame: CGRect)] = [
        (SettingsChains.backToTalking, backToTalking), (SettingsChains.back, back), (SettingsChains.firstStepNext, next),
    ]

    /// Settings with the check-in due, the steps opened all three ways, and
    /// the later steps read, each control well clear of Next.
    private static let screens = SettingsChains.Screens(
        root: [(SettingsChains.backToTalking, backToTalking), (SettingsChains.familySetupRow, CGRect(x: 16, y: 236, width: 370, height: 110))],
        familySetup: [
            (SettingsChains.backToTalking, backToTalking), (SettingsChains.back, back),
            (SettingsChains.guidedSetupRow, row(362)), (SettingsChains.checkInGoThrough, row(456)),
            (SettingsChains.checkInNotNow, row(550)), (SettingsChains.checkInStopAsking, row(644)), ("keepOpen", row(738)),
        ],
        firstStep: bar + [(SettingsChains.learnAboutEachWay, row(362)), ("Touch", row(456))],
        eachWay: [(SettingsChains.eachWayDone, backToTalking)],
        secondStep: bar + [("restBoardEveryCategory", row(362)), ("restBoardCategory", row(456))],
        firstStepFromCheckIn: bar + [(SettingsChains.learnAboutEachWay, row(456)), ("Touch", row(550))],
        firstStepAfterCheckIn: bar + [(SettingsChains.learnAboutEachWay, row(362)), ("Touch", row(550))],
        voiceStep: bar + [
            ("Normal speed", CGRect(x: 16, y: 262, width: 118, height: 52)), ("70% of normal speed", CGRect(x: 142, y: 262, width: 118, height: 52)),
            ("Hear Samantha", CGRect(x: 16, y: 330, width: 177, height: 52)), ("Use Samantha", CGRect(x: 209, y: 330, width: 177, height: 52)),
            (SettingsChains.askPersonalVoice, row(398)), (SettingsChains.openPersonalVoiceSettings, row(492)),
        ],
        turnOnStep: bar + [
            (SettingsChains.openDwellControlSettings, row(300)), (SettingsChains.openDwellControlSettings, row(500)),
        ],
        keepOpenStep: bar,
        readyStep: bar
    )

    private static func controls(_ map: ChainMap, _ state: String) -> [String: ChainControl] {
        Dictionary((map.states[state] ?? []).map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// The later steps for each way the steps open: the second step they
    /// follow, and the Family Setup Done returns to.
    private static let ways = [
        (later: SettingsChains.laterSteps, second: SettingsChains.secondStep, done: SettingsChains.familySetup),
        (later: SettingsChains.laterStepsFromCheckIn, second: SettingsChains.secondStepFromCheckIn, done: SettingsChains.familySetupAfterCheckIn),
        (later: SettingsChains.laterStepsAfterCheckIn, second: SettingsChains.secondStepAfterCheckIn, done: SettingsChains.familySetupAfterCheckIn),
    ]

    /// Fails if, for any way the steps open, the second step's Next stops
    /// leading to the voice step, a later step's Next stops leading to the
    /// step after it, Done stops returning to Family Setup as the steps
    /// left it (with the check-in answered where they opened from the card
    /// or after it), Back stops returning to the step before, or Back to
    /// Talking stops closing Settings onto Home; or if a control of the
    /// voice step stops doing what it does on Voice Settings, or the turn-on
    /// step's Open Dwell Control Settings stops counting as leaving Brickson.
    @Test func eachLaterStepLeadsOnAndBack() {
        let built = SettingsChains.map(Self.screens, closingOnto: Self.home)
        #expect(built.unknown == [])
        #expect(SettingsChains.laterSteps == ["Step 3 of 6", "Step 4 of 6", "Step 5 of 6", "Step 6 of 6"])
        #expect(SettingsChains.thirdStep == SettingsChains.laterSteps[0])
        for way in Self.ways {
            let second = Self.controls(built.map, way.second)
            #expect(second[SettingsChains.firstStepNext]?.leadsTo == way.later[0], "\(way.second)")
            for (index, state) in way.later.enumerated() {
                let step = Self.controls(built.map, state)
                #expect(step[SettingsChains.backToTalking]?.leadsTo == Self.home, "\(state)")
                #expect(step[SettingsChains.backToTalking]?.effect == .navigates, "\(state)")
                #expect(step[SettingsChains.back]?.leadsTo == (index == 0 ? way.second : way.later[index - 1]), "\(state)")
                #expect(step[SettingsChains.back]?.effect == .navigates, "\(state)")
                #expect(step[SettingsChains.firstStepNext]?.leadsTo == (index == 3 ? way.done : way.later[index + 1]), "\(state)")
                #expect(step[SettingsChains.firstStepNext]?.effect == .navigates, "\(state)")
            }
            let voice = Self.controls(built.map, way.later[0])
            for (name, effect) in [
                ("Normal speed", ChainEffect.changesData), ("70% of normal speed", .changesData), ("Hear Samantha", .speaks),
                ("Use Samantha", .changesData), (SettingsChains.askPersonalVoice, .changesData),
                (SettingsChains.openPersonalVoiceSettings, .leavesBrickson),
            ] {
                #expect(voice[name]?.effect == effect, "\(name) on \(way.later[0])")
                #expect(voice[name] != nil && voice[name]?.leadsTo == nil, "\(name) on \(way.later[0])")
            }
            let links = (built.map.states[way.later[1]] ?? []).filter { $0.name == SettingsChains.openDwellControlSettings }
            #expect(links.count == 2, "\(way.later[1])")
            #expect(links.allSatisfy { $0.effect == .leavesBrickson && $0.leadsTo == nil }, "\(way.later[1])")
            #expect(built.map.states[way.later[2]]?.count == 3, "\(way.later[2])")
            #expect(built.map.states[way.later[3]]?.count == 3, "\(way.later[3])")
        }
        #expect(SettingsChains.screens.isSuperset(of: SettingsChains.laterStepStates))
        #expect(SettingsChains.laterStepStates.count == 12)
    }

    /// Fails if a control a later step's map does not know is scored as
    /// harmless instead of reported, or a later step not read gets into the
    /// map; a chain reaching one not read then ends there.
    @Test func aControlTheLaterStepsDoNotKnowIsReportedAndAStepNotReadEndsTheChain() throws {
        var screens = Self.screens
        screens.firstStepFromCheckIn = nil
        screens.firstStepAfterCheckIn = nil
        screens.voiceStep?.append(("somethingNew", Self.row(586)))
        screens.keepOpenStep?.append((SettingsChains.openDwellControlSettings, Self.row(300)))
        screens.readyStep = nil
        let built = SettingsChains.map(screens, closingOnto: Self.home)
        #expect(built.unknown == ["somethingNew on Step 3 of 6", "Open Dwell Control Settings on Step 5 of 6"])
        #expect(Self.controls(built.map, SettingsChains.laterSteps[0])["somethingNew"] == nil)
        #expect(Self.controls(built.map, SettingsChains.laterSteps[2])[SettingsChains.openDwellControlSettings] == nil)
        #expect(built.map.states[SettingsChains.laterSteps[3]] == nil)

        let next = try #require(Self.controls(built.map, SettingsChains.laterSteps[2])[SettingsChains.firstStepNext])
        let chains = built.map.follow(.choosing(next, in: SettingsChains.laterSteps[2]), rule: .centre, pointer: .staysOnControl)
        #expect(chains.map(\.end) == [.leaves(SettingsChains.laterSteps[3])])
    }

    /// Fails if a look held on the second step's Next stops walking on
    /// through every later step, with Next met in the same place on each and
    /// Done on the last, back into Family Setup, where it meets whatever
    /// lies under the bar: a row that opens a guide of its own is the
    /// sixth activation, as far as a chain is followed, and a row of the
    /// check-in card, due on the way in, answers it unasked, which is no
    /// kind the later steps account for.
    @Test func aLookHeldOnNextWalksThroughTheLaterStepsIntoFamilySetup() throws {
        var screens = Self.screens
        screens.familySetup = [
            (SettingsChains.backToTalking, Self.backToTalking), (SettingsChains.back, Self.back),
            (SettingsChains.guidedSetupRow, Self.row(362)), ("keepOpen", Self.row(738)),
        ]
        screens.firstStepFromCheckIn = nil
        screens.firstStepAfterCheckIn = nil
        let map = SettingsChains.map(screens, closingOnto: Self.home).map
        let next = try #require(Self.controls(map, SettingsChains.secondStep)[SettingsChains.firstStepNext])
        let start = ChainStart.choosing(next, in: SettingsChains.secondStep)
        let walked = map.follow(start, rule: .centre, pointer: .staysOnControl)
        #expect(walked.count == 1)
        let chain = try #require(walked.first)
        #expect(chain.steps.map(\.state) == [SettingsChains.secondStep] + SettingsChains.laterSteps + [SettingsChains.familySetup])
        #expect(chain.steps.map(\.control.name) == Array(repeating: SettingsChains.firstStepNext, count: 5) + ["keepOpen"])
        // Six activations, the most a chain is followed for: the row
        // navigates, and chains from it are followed from Family Setup's
        // own starts.
        #expect(chain.steps.count == ChainEngine.depth)
        #expect(chain.end == .tooLong)

        // With the check-in due, the card's Stop Asking lies under the bar.
        screens.familySetup?.append((SettingsChains.checkInStopAsking, Self.row(738)))
        screens.familySetup?.removeAll { $0.name == "keepOpen" }
        let due = SettingsChains.map(screens, closingOnto: Self.home).map
        let hazards = due.hazards(from: [start])
        #expect(!hazards.isEmpty)
        #expect(hazards.allSatisfy { $0.hazard?.control.name == SettingsChains.checkInStopAsking })
        #expect(hazards.allSatisfy { SettingsChains.kind(of: $0) == .unexpected })
    }

    /// Fails if a voice control or Open Dwell Control Settings that a look
    /// held on Next meets on a later step stops counting as a hazard, or
    /// such a hazard stops being sorted as one on a later step, for any way
    /// the steps open; or if the later steps laid out clear of Next start
    /// finding one.
    @Test func aControlNearNextOnALaterStepIsAHazardOfItsOwnKind() throws {
        let clear = SettingsChains.map(Self.screens, closingOnto: Self.home).map
        let clearStarts = SettingsChains.laterStepStates.sorted().flatMap { clear.starts(in: $0) }
            + Self.ways.flatMap { clear.starts(in: $0.second) }
        #expect(clear.hazards(from: clearStarts).filter { SettingsChains.kind(of: $0) == .actsOnALaterStep } == [])

        // Use Daniel just above the bar, and an Open Dwell Control
        // Settings link under it.
        var screens = Self.screens
        screens.voiceStep?.append(("Use Daniel", CGRect(x: 209, y: 630, width: 177, height: 52)))
        screens.turnOnStep?.append((SettingsChains.openDwellControlSettings, CGRect(x: 16, y: 700, width: 370, height: 52)))
        let map = SettingsChains.map(screens, closingOnto: Self.home).map
        for way in Self.ways {
            let next = try #require(Self.controls(map, way.second)[SettingsChains.firstStepNext])
            // The look on Next's centre, and on its top right corner, half
            // a point in.
            let corner = CGPoint(x: next.frame.maxX - 0.5, y: next.frame.minY + 0.5)
            let hazards = map.hazards(from: [.choosing(next, in: way.second), .choosing(next, in: way.second, lookingAt: corner)])
            let met = Set(hazards.compactMap { $0.hazard.map { "\($0.control.name) on \($0.state)" } })
            #expect(met.contains("Use Daniel on \(way.later[0])"), "\(way.second): \(met)")
            #expect(met.contains("\(SettingsChains.openDwellControlSettings) on \(way.later[1])"), "\(way.second): \(met)")
            // Past them, by the corner, Done meets the check-in card's Stop
            // Asking in Family Setup, which is not a later step's.
            let onLaterSteps = hazards.filter { SettingsChains.laterStepStates.contains($0.hazard?.state ?? "") }
            #expect(onLaterSteps.allSatisfy { SettingsChains.kind(of: $0) == .actsOnALaterStep }, "\(way.second)")
            #expect(
                hazards.filter { !onLaterSteps.contains($0) }.allSatisfy { SettingsChains.kind(of: $0) == .unexpected }, "\(way.second)"
            )
        }
    }

    /// Fails if Back in Family Setup, once the check-in was answered, stops
    /// leading to a first screen whose row reopens Family Setup without the
    /// card, as the app shows it, which is not read: a chain there would
    /// otherwise meet the card's rows again and count an answer already
    /// given as given unasked.
    @Test func onceTheCheckInIsAnsweredFamilySetupReopensWithoutTheCard() throws {
        let map = SettingsChains.map(Self.screens, closingOnto: Self.home).map
        let back = try #require(Self.controls(map, SettingsChains.familySetupAfterCheckIn)[SettingsChains.back])
        #expect(back.leadsTo == SettingsChains.rootAfterCheckIn)
        let chains = map.follow(.choosing(back, in: SettingsChains.familySetupAfterCheckIn), rule: .centre, pointer: .staysOnControl)
        #expect(chains.map(\.end) == [.leaves(SettingsChains.familySetupReopened)])
        #expect(chains.first?.steps.map(\.state) == [SettingsChains.familySetupAfterCheckIn, SettingsChains.rootAfterCheckIn])
        #expect(chains.first?.steps.map(\.control.name) == [SettingsChains.back, SettingsChains.familySetupRow])
    }

    // MARK: The hazards recorded as open

    /// CI's iPhone at the default text size, portrait, as
    /// `SettingsOnHomeTests` read it in the app with a check-in due: the
    /// window 402 by 874 points, every step's Back to Talking, Back and the
    /// bar's Next (Done on the summary), and only what intersects the
    /// window. The step that turns on what was chosen is as read with Eye
    /// Tracking alone chosen, where its Open Dwell Control Settings comes
    /// first; its other frames do not depend on the answers.
    private enum Measured {
        static let backToTalking = CGRect(x: 252, y: 70, width: 134, height: 64)
        static let back = CGRect(x: 16, y: 152, width: 44, height: 44)
        static let next = CGRect(x: 0, y: 694.33, width: 402, height: 110)
        static func row(_ y: CGFloat) -> CGRect { CGRect(x: 16, y: y, width: 370, height: 78) }
        static let bar: [(name: String, frame: CGRect)] = [
            (SettingsChains.backToTalking, backToTalking), (SettingsChains.back, back), (SettingsChains.firstStepNext, next),
        ]
        static let screens = SettingsChains.Screens(
            root: [(SettingsChains.backToTalking, backToTalking), (SettingsChains.familySetupRow, row(312))],
            familySetup: [
                (SettingsChains.backToTalking, backToTalking), (SettingsChains.back, back), (SettingsChains.guidedSetupRow, row(312)),
                (SettingsChains.checkInGoThrough, row(659)), (SettingsChains.checkInNotNow, row(753)),
                (SettingsChains.checkInStopAsking, row(847)),
            ],
            firstStep: bar + [
                (SettingsChains.learnAboutEachWay, row(312)), ("Touch", row(609)), ("Voice Control", row(703)),
                ("Switch Control", row(797)),
            ],
            secondStep: bar + [("restBoardEveryCategory", row(410.67)), ("restBoardCategory", row(504.67)), ("restBoardCategory", row(849.33))],
            voiceStep: bar + [
                ("60% of normal speed", row(558)), ("70% of normal speed", row(652)), ("80% of normal speed", row(746)),
                ("90% of normal speed", row(840)),
            ],
            turnOnStep: bar + [(SettingsChains.openDwellControlSettings, CGRect(x: 16, y: 690.67, width: 370.33, height: 78))],
            keepOpenStep: bar,
            readyStep: bar
        )
    }

    /// Fails if a hazard recorded as open stops being named as one
    /// (docs/DECISIONS.md, "The later setup steps, reached with a held
    /// look"), or the frames CI measured stop finding each: a look held on
    /// the second step's Next meets a speed on the voice step, one held on
    /// the voice step's Next meets Open Dwell Control Settings, and one
    /// held on Done meets the check-in card's rows in Family Setup. Every
    /// hazard these frames give is one of the three, as in the app. The
    /// pin is strict: should the map, the engine or the names stop finding
    /// one of them on these frames, this fails, so the record changes with
    /// it. The pull request that places the steps removes it with
    /// `SettingsChains.OpenHazard`.
    @Test func theHazardsRecordedAsOpenAreFoundOnTheFramesCIMeasured() {
        let map = SettingsChains.map(Measured.screens, closingOnto: Self.home)
        #expect(map.unknown == [])
        let hazards = map.map.hazards(from: SettingsChains.starts(in: map.map, home: Self.home))
        #expect(hazards.allSatisfy { SettingsChains.openHazard(of: $0) != nil }, "\(ChainFinding.findings(in: hazards))")
        let named = Set(hazards.compactMap { chain -> String? in
            guard let open = SettingsChains.openHazard(of: chain), let hazard = chain.hazard else { return nil }
            return "\(open.rawValue): \(hazard.control.name) in \(hazard.state)"
        })
        withKnownIssue("docs/DECISIONS.md, \"The later setup steps, reached with a held look\": open until the steps are placed") {
            #expect(named == [])
        }
        #expect(named == [
            "theVoiceUnderNext: 70% of normal speed in Step 3 of 6",
            "theVoiceUnderNext: 80% of normal speed in Step 3 of 6",
            "theDwellLinkUnderNext: Open Dwell Control Settings in Step 4 of 6",
            "theCheckInUnderDone: checkInGoThrough in Family Setup",
            "theCheckInUnderDone: checkInNotNow in Family Setup",
        ])
    }

    /// Fails if a hazard other than the three recorded as open is named as
    /// one, so it would no longer fail `SettingsOnHomeTests`: a control of
    /// the voice step CI did not find under Next (Personal Voice asked
    /// about, or opened in the Settings app), the same controls met
    /// another way (a speed through the voice step's own
    /// choice, a speed through Back on the step after it, Open Dwell
    /// Control Settings through Back on the step after it, a check-in row
    /// through Back on the first step or through Done on a summary that
    /// returns to Family Setup with the check-in answered) or a control on
    /// another step met through Next (a choice on the second step).
    @Test func noOtherHazardIsNamedAsOpen() {
        func chain(_ steps: [(state: String, name: String, effect: ChainEffect)]) -> Chain {
            let met = steps.enumerated().map { index, step in
                ChainStep(state: step.state, control: ChainControl(step.name, Measured.row(400), step.effect), asked: index == 0)
            }
            return Chain(start: .choosing(met[0].control, in: met[0].state), rule: .centre, pointer: .staysOnControl, steps: met, end: .hazard)
        }
        let next = SettingsChains.firstStepNext
        let named = [
            chain([(SettingsChains.secondStep, next, .navigates), (SettingsChains.thirdStep, "70% of normal speed", .changesData)]),
            chain([(SettingsChains.secondStepFromCheckIn, next, .navigates), (SettingsChains.laterStepsFromCheckIn[0], "Hear Daniel", .speaks)]),
            chain([(SettingsChains.secondStepAfterCheckIn, next, .navigates), (SettingsChains.laterStepsAfterCheckIn[0], "Use Daniel", .changesData)]),
            chain([
                (SettingsChains.laterStepsAfterCheckIn[0], next, .navigates),
                (SettingsChains.laterStepsAfterCheckIn[1], SettingsChains.openDwellControlSettings, .leavesBrickson),
            ]),
            chain([(SettingsChains.laterSteps[3], next, .navigates), (SettingsChains.familySetup, SettingsChains.checkInStopAsking, .changesData)]),
        ]
        #expect(named.map { SettingsChains.openHazard(of: $0) } == [.theVoiceUnderNext, .theVoiceUnderNext, .theVoiceUnderNext, .theDwellLinkUnderNext, .theCheckInUnderDone])

        let others = [
            chain([(SettingsChains.thirdStep, "60% of normal speed", .changesData), (SettingsChains.thirdStep, "70% of normal speed", .changesData)]),
            chain([(SettingsChains.laterSteps[1], SettingsChains.back, .navigates), (SettingsChains.thirdStep, "70% of normal speed", .changesData)]),
            chain([
                (SettingsChains.laterSteps[2], SettingsChains.back, .navigates),
                (SettingsChains.laterSteps[1], SettingsChains.openDwellControlSettings, .leavesBrickson),
            ]),
            chain([(SettingsChains.firstStep, SettingsChains.back, .navigates), (SettingsChains.familySetup, SettingsChains.checkInNotNow, .changesData)]),
            chain([
                (SettingsChains.laterStepsFromCheckIn[3], next, .navigates), (SettingsChains.familySetup, SettingsChains.checkInNotNow, .changesData),
            ]),
            chain([(SettingsChains.firstStep, next, .navigates), (SettingsChains.secondStep, "restBoardCategory", .changesData)]),
            chain([(SettingsChains.secondStep, next, .navigates), (SettingsChains.thirdStep, SettingsChains.askPersonalVoice, .changesData)]),
            chain([
                (SettingsChains.secondStep, next, .navigates),
                (SettingsChains.thirdStep, SettingsChains.openPersonalVoiceSettings, .leavesBrickson),
            ]),
            chain([(SettingsChains.laterSteps[1], next, .navigates), (SettingsChains.laterSteps[2], SettingsChains.openDwellControlSettings, .leavesBrickson)]),
        ]
        #expect(others.map { SettingsChains.openHazard(of: $0) } == Array(repeating: nil, count: others.count))
        // Not a hazard at all.
        let walked = Chain(
            start: named[0].start, rule: .centre, pointer: .staysOnControl, steps: named[0].steps, end: .tooLong
        )
        #expect(SettingsChains.openHazard(of: walked) == nil)
    }
}
