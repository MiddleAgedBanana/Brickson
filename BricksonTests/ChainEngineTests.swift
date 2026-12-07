import Foundation
import Testing
@testable import Brickson

/// The chain engine itself (`ChainEngine`), on small made-up screens, so
/// each rule it follows is pinned before any real screen relies on it. Each
/// test names the change to the engine that would make it fail.
struct ChainEngineTests {
    private static let square = CGSize(width: 40, height: 40)

    private static func frame(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat = 40, _ height: CGFloat = 40) -> CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }

    // MARK: Nearest

    /// Fails if the two rules are swapped or either distance is wrong: a
    /// point inside a wide control's end is nearest that control by its
    /// edge, but nearer a small neighbour's centre.
    @Test func theNearestCentreAndTheNearestEdgeCanDiffer() {
        let wide = (name: "wide", frame: Self.frame(0, 0, 200, 40))
        let small = (name: "small", frame: Self.frame(208, 0, 40, 40))
        let point = CGPoint(x: 195, y: 20)
        #expect(ChainEngine.nearest(to: point, among: [wide, small], by: .centre, frame: \.frame).map(\.name) == ["small"])
        #expect(ChainEngine.nearest(to: point, among: [wide, small], by: .edge, frame: \.frame).map(\.name) == ["wide"])
        let both = ChainEngine.nearest(to: point, among: ["wide": wide.frame, "small": small.frame])
        #expect(both.byCentre == ["small"] && both.byEdge == ["wide"])
    }

    /// Fails if a tie within half a point is dropped, or the tie widens:
    /// two controls 0.4pt apart in distance are both met; 0.6pt apart, only
    /// the nearer.
    @Test func aTieWithinHalfAPointCountsBoth() {
        let left = (name: "left", frame: Self.frame(0, 0))
        let right = (name: "right", frame: Self.frame(80, 0))
        let near = ChainEngine.nearest(to: CGPoint(x: 59.8, y: 20), among: [left, right], by: .centre, frame: \.frame)
        #expect(near.map(\.name) == ["left", "right"])
        let apart = ChainEngine.nearest(to: CGPoint(x: 59.7, y: 20), among: [left, right], by: .centre, frame: \.frame)
        #expect(apart.map(\.name) == ["left"])
    }

    /// Fails if points leave the frame they are spread across, or the grid
    /// loses its corners or its centre.
    @Test func pointsAcrossAFrameStayInsideIt() {
        let frame = Self.frame(10, 20, 101, 41)
        let points = ChainEngine.points(across: frame, columns: 4, rows: 2)
        #expect(points.count == 15)
        #expect(points.allSatisfy { frame.contains($0) })
        #expect(points.contains(CGPoint(x: 10.5, y: 20.5)) && points.contains(CGPoint(x: 110.5, y: 60.5)))
        #expect(points.contains(CGPoint(x: frame.midX, y: frame.midY)))
    }

    // MARK: Chains

    /// Fails if a control that turns into its opposite in place is taken
    /// for a repeat of the one chosen: Start becomes Stop at the same frame,
    /// so a held look stops what it started, by both rules and both
    /// pointers (invariant 10).
    @Test func aControlThatTurnsIntoItsOppositeInPlaceIsAHazard() {
        let spot = Self.frame(0, 0)
        let start = ChainControl("start", spot, .alarms, leadsTo: "sounding")
        let map = ChainMap(states: [
            "quiet": [start],
            "sounding": [ChainControl("stop", spot, .alarms, leadsTo: "quiet")],
        ])
        let chains = map.chains(from: [.choosing(start, in: "quiet")])
        #expect(chains.count == 4)
        #expect(chains.allSatisfy { $0.end == .hazard && $0.hazard?.control.name == "stop" && $0.steps.count == 2 })
    }

    /// Fails if a toggle is taken for a repeat because its name, frame and
    /// effect stay the same: a second activation leads somewhere else, so
    /// it undoes the first.
    @Test func aToggleIsNotARepeat() {
        let spot = Self.frame(0, 0)
        let on = ChainControl("borders", spot, .changesData, leadsTo: "on")
        let map = ChainMap(states: [
            "off": [on],
            "on": [ChainControl("borders", spot, .changesData, leadsTo: "off")],
        ])
        let chains = map.chains(from: [.choosing(on, in: "off")], rules: [.edge], pointers: [.staysOnControl])
        #expect(chains.map(\.end) == [.hazard])
    }

    /// Fails if the person's own choice, met again unchanged, is scored as
    /// a hazard, or if the chain goes on past it: Yes said once is said
    /// again only by a look still held on Yes, and a repeat of the phrase
    /// still being spoken is absorbed (`SpokenUtteranceTracker`).
    @Test func theSameControlUnchangedIsTheOwnChoiceRepeated() {
        let spot = Self.frame(0, 0)
        let yes = ChainControl("Yes", spot, .speaks, leadsTo: "spoken")
        let map = ChainMap(states: ["quiet": [yes], "spoken": [yes]])
        let chains = map.chains(from: [.choosing(yes, in: "quiet")])
        #expect(chains.count == 4)
        #expect(chains.allSatisfy { $0.end == .repeats && $0.steps.count == 1 })
    }

    /// Fails if only the first hop is scored (docs/LESSONS.md, "Score
    /// chains, not single hops"): a screen opens, a row nearest the spot
    /// opens the next, and the row nearest there saves an answer, three
    /// activations after the one chosen. It is found at the engine's
    /// depth, and not when only three activations are followed.
    @Test func chainsAreFollowedPastTheFirstHop() {
        let spot = Self.frame(0, 0)
        let open = ChainControl("open", spot, .navigates, leadsTo: "first")
        let map = ChainMap(states: [
            "home": [open],
            "first": [ChainControl("row", spot, .navigates, leadsTo: "second")],
            "second": [ChainControl("next", Self.frame(0, 2), .navigates, leadsTo: "third")],
            "third": [ChainControl("answer", Self.frame(0, 4), .changesData)],
        ])
        let deep = map.chains(from: [.choosing(open, in: "home")], rules: [.centre], pointers: [.staysOnControl])
        #expect(deep.count == 1)
        #expect(deep.first?.end == .hazard)
        #expect(deep.first?.path == "choosing open → row (navigates) → next (navigates) → answer (changesData)")
        let shallow = map.chains(from: [.choosing(open, in: "home")], rules: [.centre], pointers: [.staysOnControl], depth: 3)
        #expect(shallow.map(\.end) == [.tooLong])
    }

    /// Fails if only one pointer is followed. The chosen control is wide;
    /// the person looked at its leading end. On the next screen a control
    /// that speaks sits under the chosen one's centre, and one that does
    /// nothing under the look: the pointer that stays meets the first, the
    /// one that goes back to the look the second. A second map swaps them.
    @Test func bothPointersAreFollowed() {
        let wide = ChainControl("open", Self.frame(0, 0, 200, 40), .navigates, leadsTo: "next")
        let look = CGPoint(x: 10, y: 20)
        let underCentre = Self.frame(80, 0)
        let underLook = Self.frame(0, 0)
        func ends(speakingAt speaking: CGRect, quietAt quiet: CGRect) -> [ChainPointer: [ChainEnd]] {
            let map = ChainMap(states: [
                "first": [wide],
                "next": [ChainControl("speak", speaking, .speaks), ChainControl("quiet", quiet, .nothing)],
            ])
            var ends: [ChainPointer: [ChainEnd]] = [:]
            for pointer in ChainPointer.allCases {
                ends[pointer] = map.follow(.choosing(wide, in: "first", lookingAt: look), rule: .edge, pointer: pointer).map(\.end)
            }
            return ends
        }
        let one = ends(speakingAt: underCentre, quietAt: underLook)
        #expect(one[.staysOnControl] == [.hazard])
        #expect(one[.returnsToLook] == [.settles])
        let other = ends(speakingAt: underLook, quietAt: underCentre)
        #expect(other[.staysOnControl] == [.settles])
        #expect(other[.returnsToLook] == [.hazard])
    }

    /// Fails if a look resting on words is treated as a choice: every
    /// activation from it is unasked, the first included, so a control
    /// that speaks beside the words is a hazard at once (reading is
    /// pointing).
    @Test func aRestingLookCountsItsFirstActivation() {
        let yes = ChainControl("Yes", Self.frame(0, 60), .speaks, leadsTo: "spoken")
        let map = ChainMap(states: ["home": [yes], "spoken": [yes]], resting: ["home": [("the message", Self.frame(0, 0, 200, 50))]])
        let starts = map.everyStart().filter { $0.restingOn != nil }
        #expect(starts.count == 9)
        let chains = map.chains(from: starts)
        #expect(!chains.isEmpty && chains.allSatisfy { $0.end == .hazard && $0.steps.count == 1 && !$0.steps[0].asked })
        #expect(ChainFinding.findings(in: chains).map(\.path) == ["resting on the message → Yes (speaks)"])
    }

    /// Fails if a chosen start is followed where its rule would have picked
    /// another control: looking at a wide control's end, the nearest centre
    /// is its small neighbour's, so under that rule nobody chose the wide
    /// one from there.
    @Test func aChosenStartExistsOnlyWhereItsRulePicksIt() {
        let wide = ChainControl("wide", Self.frame(0, 0, 200, 40), .navigates, leadsTo: "elsewhere")
        let small = ChainControl("small", Self.frame(208, 0), .nothing)
        let map = ChainMap(states: ["here": [wide, small]])
        let start = ChainStart.choosing(wide, in: "here", lookingAt: CGPoint(x: 195, y: 20))
        #expect(map.follow(start, rule: .centre, pointer: .returnsToLook).isEmpty)
        #expect(map.follow(start, rule: .edge, pointer: .returnsToLook).map(\.end) == [.leaves("elsewhere")])
    }

    /// Fails if a look the rule ties between two controls counts as
    /// choosing one of them: which one the pointer takes there is aiming,
    /// not a chain, so the start has no chains under that rule.
    @Test func aLookTiedBetweenTwoControlsChoosesNeither() {
        let left = ChainControl("left", Self.frame(0, 0), .navigates, leadsTo: "elsewhere")
        let right = ChainControl("right", Self.frame(80, 0), .speaks)
        let map = ChainMap(states: ["here": [left, right]])
        let start = ChainStart.choosing(left, in: "here", lookingAt: CGPoint(x: 59.8, y: 20))
        #expect(map.follow(start, rule: .centre, pointer: .returnsToLook).isEmpty)
        #expect(map.follow(.choosing(left, in: "here", lookingAt: CGPoint(x: 59.4, y: 20)), rule: .centre, pointer: .returnsToLook).map(\.end) == [.leaves("elsewhere")])
    }

    /// Fails if a tie hides a hazard: the spot left after an activation is
    /// as near a control that speaks as one that does nothing, and both are
    /// followed. The one that does nothing, met again unchanged, ends its
    /// branch.
    @Test func aTieBranchesTheChain() {
        let open = ChainControl("open", Self.frame(40, 0), .navigates, leadsTo: "next")
        let map = ChainMap(states: [
            "first": [open],
            "next": [ChainControl("quiet", Self.frame(0, 0), .nothing), ChainControl("speak", Self.frame(80, 0), .speaks)],
        ])
        let chains = map.follow(.choosing(open, in: "first"), rule: .centre, pointer: .staysOnControl)
        #expect(chains.map(\.end) == [.repeats, .hazard])
    }

    /// Fails if a chain into a state the map does not hold is dropped
    /// instead of reported, so a screen nobody scored never reads as safe.
    @Test func leavingTheMapIsReported() {
        let open = ChainControl("open", Self.frame(0, 0), .navigates, leadsTo: "Voice Settings")
        let map = ChainMap(states: ["here": [open]])
        #expect(map.follow(.choosing(open, in: "here"), rule: .edge, pointer: .staysOnControl).map(\.end) == [.leaves("Voice Settings")])
    }

    /// Fails if a chain that comes back to a state and spot it has met a
    /// control at runs on until its depth instead of settling: Back and
    /// Forward under the same spot only take the look between two screens.
    @Test func aLoopSettles() {
        let spot = Self.frame(0, 0)
        let forward = ChainControl("forward", spot, .navigates, leadsTo: "two")
        let map = ChainMap(states: [
            "one": [forward],
            "two": [ChainControl("back", spot, .navigates, leadsTo: "one")],
        ])
        let chains = map.chains(from: [.choosing(forward, in: "one")], rules: [.centre], pointers: [.staysOnControl])
        #expect(chains.map(\.end) == [.settles])
        #expect(chains.first?.steps.map(\.control.name) == ["forward", "back"])
    }

    /// Fails if a control that does nothing in the state it leaves stops a
    /// chain from settling, or is counted as a hazard.
    @Test func aControlThatDoesNothingSettles() {
        let category = ChainControl("Needs", Self.frame(0, 0), .navigates, leadsTo: "Needs showing")
        let map = ChainMap(states: [
            "Basics showing": [category],
            "Needs showing": [ChainControl("Needs", Self.frame(0, 0), .nothing)],
        ])
        let chains = map.chains(from: [.choosing(category, in: "Basics showing")])
        #expect(chains.count == 4)
        #expect(chains.allSatisfy { $0.end == .settles && $0.hazard == nil })
    }

    /// Fails if every control and resting place does not get its starts:
    /// the centre and the points across each.
    @Test func everyStartCoversEveryControlAndRestingPlace() {
        let one = ChainControl("one", Self.frame(0, 0), .nothing)
        let two = ChainControl("two", Self.frame(60, 0), .nothing)
        let map = ChainMap(states: ["a": [one], "b": [two]], resting: ["b": [("words", Self.frame(0, 60))]])
        let starts = map.everyStart()
        #expect(starts.count == 9 + 9 + 9)
        #expect(starts.filter { $0.chosen == one }.count == 9)
        #expect(starts.filter { $0.restingOn == "words" && $0.state == "b" }.count == 9)
    }

    /// Fails if `everyStart()`, or one state's starts, stop being what the
    /// plain way lists, in the same order: each state in name order, its
    /// controls chosen with the look at the centre and then across, then
    /// its resting places. A sweep that scores a few states of a large map
    /// builds only theirs, and must score what the whole map would.
    @Test func oneStatesStartsAreEveryStartsForIt() {
        let one = ChainControl("one", Self.frame(0, 0), .nothing)
        let two = ChainControl("two", Self.frame(60, 0), .speaks)
        let map = ChainMap(
            states: ["b": [two, one], "a": [one], "c": []],
            resting: ["b": [("words", Self.frame(0, 60))], "c": [("well", Self.frame(60, 60))]]
        )
        // The plain way, as `everyStart()` was written before it was built
        // from `starts(in:)`.
        let plain = map.states.keys.sorted().flatMap { state in
            let chosen = (map.states[state] ?? []).flatMap { control in
                [ChainStart.choosing(control, in: state)]
                    + ChainEngine.points(across: control.frame, columns: 2, rows: 2).filter { $0 != control.centre }
                    .map { ChainStart.choosing(control, in: state, lookingAt: $0) }
            }
            let resting = (map.resting[state] ?? []).flatMap { region in
                ChainEngine.points(across: region.frame, columns: 2, rows: 2).map { ChainStart.resting(at: $0, on: region.name, in: state) }
            }
            return chosen + resting
        }
        #expect(map.everyStart() == plain)
        for state in ["a", "b", "c", "missing"] {
            #expect(map.starts(in: state) == plain.filter { $0.state == state })
        }
        #expect(map.starts(in: "b").count == 9 + 9 + 9)
    }

    /// Fails if the chains from a run of starts differ from each start's
    /// own: the engine finds a run of starts' control once, and must find
    /// it again for another control of the same name (the next phrase
    /// tile) and for the same control in the next state.
    @Test func chainsFromARunOfStartsAreEachStartsOwn() {
        let first = ChainControl("tile", Self.frame(0, 0), .speaks)
        let second = ChainControl("tile", Self.frame(120, 0), .nothing)
        let onward = ChainControl("onward", Self.frame(60, 0), .navigates, leadsTo: "b")
        let map = ChainMap(states: ["a": [first, second, onward], "b": [onward, first]])
        let starts = map.everyStart()
        let chains = map.chains(from: starts)
        #expect(chains == starts.flatMap { map.chains(from: [$0]) })
        #expect(chains.contains { $0.start.chosen == second })
        #expect(chains.contains { $0.start.state == "b" && $0.start.chosen == onward })
    }

    /// Fails if findings stop grouping one path's chains, or lose a rule or
    /// pointer that found it.
    @Test func findingsGroupChainsByPath() {
        let message = ChainMap(
            states: ["home": [ChainControl("Yes", Self.frame(0, 60), .speaks)]],
            resting: ["home": [("the message", Self.frame(0, 0, 40, 50))]]
        )
        let findings = ChainFinding.findings(in: message.chains(from: message.everyStart()))
        #expect(findings.count == 1)
        #expect(findings.first?.under == [
            "centre, returnsToLook", "centre, staysOnControl", "edge, returnsToLook", "edge, staysOnControl",
        ])
    }
}

/// Home's states for the engine (`HomeChains`): what each control does in
/// each, as Home's code does it.
struct HomeChainsTests {
    private static let frames = HomeChains.Frames(
        yes: CGRect(x: 0, y: 0, width: 40, height: 40),
        no: CGRect(x: 48, y: 0, width: 40, height: 40),
        emergency: CGRect(x: 96, y: 0, width: 88, height: 40),
        again: CGRect(x: 0, y: 48, width: 88, height: 40),
        getAttention: CGRect(x: 96, y: 48, width: 88, height: 40),
        stop: CGRect(x: 0, y: 100, width: 40, height: 40),
        settings: CGRect(x: 144, y: 100, width: 40, height: 40),
        categories: [("Basics", CGRect(x: 48, y: 100, width: 40, height: 40)), ("Needs", CGRect(x: 96, y: 100, width: 40, height: 40))]
    )

    private static func controls(_ state: HomeChains.State) -> [String: ChainControl] {
        let map = HomeChains.map(frames)
        let name = HomeChains.name(of: state, categories: ["Basics", "Needs"])
        return Dictionary((map.states[name] ?? []).map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// Fails if a state goes missing: spoken or not, each category or the
    /// emergency phrases showing, the alarm sounding or quiet.
    @Test func everyStateIsInTheMap() {
        #expect(HomeChains.map(Self.frames).states.count == 2 * 3 * 2)
        #expect(HomeChains.states(categoryCount: 0).count == 4)
    }

    /// Fails if keeping only the hazards loses one, or keeps a chain that
    /// ended otherwise: the sweeps score windows by `hazards(from:)` alone.
    @Test func hazardsAreTheChainsThatEndInOne() {
        let map = HomeChains.map(Self.frames)
        let starts = map.everyStart()
        let hazards = map.hazards(from: starts)
        #expect(!hazards.isEmpty)
        #expect(hazards == map.chains(from: starts).filter { $0.end == .hazard })
    }

    /// Fails if Again speaks before anything has been spoken (it is
    /// disabled then), or stops speaking after.
    @Test func againSpeaksOnlyOnceSomethingHasBeenSpoken() {
        #expect(Self.controls(HomeChains.State())[HomeChains.again]?.effect == .nothing)
        #expect(Self.controls(HomeChains.State(hasSpoken: true))[HomeChains.again]?.effect == .speaks)
    }

    /// Fails if Get Attention does anything while the alarm sounds (it never
    /// stops it), if Stop shows while it is quiet, or if Stop's empty well
    /// stops being a resting place.
    @Test func getAttentionOnlyStartsAndStopOnlyShowsWhileSounding() {
        let quiet = Self.controls(HomeChains.State())
        #expect(quiet[HomeChains.getAttention]?.effect == .alarms)
        #expect(quiet[HomeChains.stop] == nil)
        let sounding = Self.controls(HomeChains.State(sounding: true))
        #expect(sounding[HomeChains.getAttention]?.effect == .nothing)
        #expect(sounding[HomeChains.stop]?.effect == .alarms)
        let map = HomeChains.map(Self.frames)
        let quietName = HomeChains.name(of: HomeChains.State(), categories: ["Basics", "Needs"])
        let soundingName = HomeChains.name(of: HomeChains.State(sounding: true), categories: ["Basics", "Needs"])
        #expect(map.resting[quietName]?.map(\.name) == [HomeChains.emptyWell])
        #expect(map.resting[soundingName]?.isEmpty == true)
    }

    /// Fails if choosing what already shows does anything, or choosing
    /// another category or Emergency does more than navigate.
    @Test func choosingWhatShowsDoesNothing() {
        let basics = Self.controls(HomeChains.State(showing: 0))
        #expect(basics["Basics"]?.effect == .nothing)
        #expect(basics["Needs"]?.effect == .navigates)
        #expect(basics[HomeChains.emergency]?.effect == .navigates)
        let emergency = Self.controls(HomeChains.State(showing: nil))
        #expect(emergency[HomeChains.emergency]?.effect == .nothing)
        #expect(emergency["Basics"]?.effect == .navigates)
        #expect(emergency[HomeChains.settings]?.leadsTo == HomeChains.settingsRoot)
    }
}

extension HomeChainsTests {
    /// A category Home dims for too few phrases (docs/DECISIONS.md, "Four
    /// phrases in every category"). Fails if a state shows it, if choosing
    /// it does anything in any state, if Home starts on it rather than the
    /// first category it offers, or if the rest board's rule stops winning
    /// on the rest board, where the board's category shows whatever it
    /// holds.
    @Test func aDimmedCategoryDoesNothingAndNeverShows() {
        var frames = Self.frames
        frames.dimmed = [0]
        let map = HomeChains.map(frames)
        let names = ["Basics", "Needs"]
        #expect(map.states.count == 2 * 2 * 2)
        #expect(!map.states.keys.contains { $0.contains("Basics showing") })
        #expect(map.states.values.allSatisfy { controls in controls.first { $0.name == "Basics" }?.effect == .nothing })
        #expect(HomeChains.atRest(categoryCount: 2, dimmed: [0]).showing == 1)
        #expect(HomeChains.atRest(categoryCount: 2, dimmed: [0, 1]).showing == nil)
        #expect(HomeChains.atRest(categoryCount: 2, restBoard: 0, dimmed: [0]).showing == 0)

        frames.restBoard = 0
        let board = HomeChains.map(frames)
        let showingBoard = HomeChains.name(of: HomeChains.State(showing: 0), categories: names)
        #expect(board.states[showingBoard] != nil)
        #expect(board.states[showingBoard]?.first { $0.name == "Needs" }?.effect == .nothing)
    }

    /// A category with fewer phrases than the grid has columns. Fails if
    /// it shows more tiles than it holds, if the top row's cells it leaves
    /// empty stop being places a look rests on, if a lower row's are
    /// counted, or if any other category loses a tile.
    @Test func aShortCategoryShowsOnlyItsTilesAndLeavesItsTopRowEmptyCells() {
        var frames = Self.frames
        frames.tiles = [
            CGRect(x: 0, y: 148, width: 40, height: 40), CGRect(x: 48, y: 148, width: 40, height: 40),
            CGRect(x: 96, y: 148, width: 40, height: 40), CGRect(x: 0, y: 196, width: 40, height: 40),
        ]
        frames.phraseCounts = [nil: 1, 1: 3]
        let map = HomeChains.map(frames)
        let names = ["Basics", "Needs"]
        func tiles(_ state: HomeChains.State) -> Int {
            map.states[HomeChains.name(of: state, categories: names)]?.filter { $0.name == HomeChains.phraseTile }.count ?? -1
        }
        func empty(_ state: HomeChains.State) -> [CGRect] {
            (map.resting[HomeChains.name(of: state, categories: names)] ?? []).filter { $0.name == HomeChains.emptyCell }.map(\.frame)
        }
        #expect(tiles(HomeChains.State(showing: nil)) == 1)
        #expect(empty(HomeChains.State(showing: nil)) == [frames.tiles[1], frames.tiles[2]])
        #expect(tiles(HomeChains.State(showing: 1)) == 3)
        #expect(empty(HomeChains.State(showing: 1)).isEmpty)
        #expect(tiles(HomeChains.State(showing: 0)) == 4)
        #expect(empty(HomeChains.State(showing: 0)).isEmpty)
    }

    /// Fails if Home's frames read off the running app lose a control, keep
    /// a phrase tile out, or invent Stop's well when the screen has no Stop:
    /// the UI tests build Home's map this way (`SettingsOnHomeTests`).
    @Test func framesComeFromTheRunningAppsControls() throws {
        let read: [(name: String, frame: CGRect)] = [
            (HomeChains.yes, Self.frames.yes), (HomeChains.no, Self.frames.no),
            (HomeChains.emergency, Self.frames.emergency), (HomeChains.again, Self.frames.again),
            (HomeChains.getAttention, Self.frames.getAttention), (HomeChains.settings, Self.frames.settings),
            ("Basics", CGRect(x: 48, y: 100, width: 40, height: 40)), ("Needs", CGRect(x: 96, y: 100, width: 40, height: 40)),
            (HomeChains.phraseTile, CGRect(x: 0, y: 148, width: 88, height: 60)),
            (HomeChains.phraseTile, CGRect(x: 96, y: 148, width: 88, height: 60)),
        ]
        let frames = try #require(HomeChains.frames(from: read, categories: ["Basics", "Needs"]))
        #expect(frames.stop == nil)
        #expect(frames.categories.map(\.name) == ["Basics", "Needs"])
        #expect(frames.tiles.count == 2)
        #expect(HomeChains.frames(from: read, categories: ["Basics", "Needs", "Feelings"]) == nil)

        let map = HomeChains.map(frames)
        let sounding = HomeChains.name(of: HomeChains.State(sounding: true), categories: ["Basics", "Needs"])
        let quiet = HomeChains.name(of: HomeChains.State(), categories: ["Basics", "Needs"])
        #expect(map.states[sounding]?.contains { $0.name == HomeChains.stop } == false)
        #expect(map.resting[quiet]?.isEmpty == true)
        #expect(map.states[quiet]?.filter { $0.name == HomeChains.phraseTile }.allSatisfy { $0.effect == .speaks } == true)
    }
}

/// Typing on Home for the engine (`HomeChains`, docs/DECISIONS.md, "Typing
/// on Home"): what each control does while typing and while browsing with a
/// draft, as Home's code does it.
struct HomeChainsTypingTests {
    private static let names = ["Basics", "Needs", "Feelings", "Conversation"]
    private static let frames = HomeChains.Frames(
        yes: CGRect(x: 0, y: 100, width: 40, height: 40),
        no: CGRect(x: 48, y: 100, width: 40, height: 40),
        emergency: CGRect(x: 96, y: 100, width: 88, height: 40),
        again: CGRect(x: 0, y: 148, width: 88, height: 40),
        getAttention: CGRect(x: 96, y: 148, width: 88, height: 40),
        stop: CGRect(x: 0, y: 200, width: 40, height: 40),
        settings: CGRect(x: 144, y: 248, width: 40, height: 40),
        categories: [
            ("Basics", CGRect(x: 48, y: 200, width: 40, height: 40)), ("Needs", CGRect(x: 96, y: 200, width: 88, height: 40)),
            ("Feelings", CGRect(x: 0, y: 248, width: 40, height: 40)), ("Conversation", CGRect(x: 48, y: 248, width: 88, height: 40)),
        ],
        tiles: [CGRect(x: 0, y: 300, width: 88, height: 60)],
        phrases: CGRect(x: 96, y: 0, width: 88, height: 40),
        type: CGRect(x: 96, y: 48, width: 88, height: 40),
        typing: HomeChains.Typing(field: CGRect(x: 0, y: 0, width: 88, height: 88), clearCell: 1, putBackCell: 3)
    )

    private static func controls(_ state: HomeChains.State) -> [String: ChainControl] {
        let map = HomeChains.map(frames)
        let name = HomeChains.name(of: state, categories: names)
        return Dictionary((map.states[name] ?? []).map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private static func typing(_ draft: HomeChains.Draft = .empty, showing: Int? = 0, hasSpoken: Bool = false) -> HomeChains.State {
        HomeChains.State(hasSpoken: hasSpoken, showing: showing, sounding: false, typing: true, draft: draft)
    }

    /// Fails if a typing state goes missing, or a map without typing's
    /// frames gains states: typing or not, with each draft, on top of
    /// spoken or not, each category or Emergency, and the alarm.
    @Test func typingStatesAreInTheMapOnlyWithTypingsFrames() {
        #expect(HomeChains.map(Self.frames).states.count == 2 * 5 * 2 * 2 * 3)
        var browsing = Self.frames
        browsing.typing = nil
        #expect(HomeChains.map(browsing).states.count == 2 * 5 * 2)
    }

    /// Fails if Speak speaks with nothing to say (it is disabled then), if
    /// it stops speaking a written draft, or if the field does anything.
    @Test func speakSpeaksOnlyAWrittenDraft() {
        #expect(Self.controls(Self.typing(.empty))[HomeChains.speak]?.effect == .nothing)
        #expect(Self.controls(Self.typing(.cleared))[HomeChains.speak]?.effect == .nothing)
        #expect(Self.controls(Self.typing(.written))[HomeChains.speak]?.effect == .speaks)
        #expect(Self.controls(Self.typing(.written))[HomeChains.again] == nil)
        #expect(Self.controls(Self.typing(.written))[HomeChains.field]?.effect == .nothing)
    }

    /// Fails if Clear or Put Back acts when it cannot (each is disabled
    /// then), if either stops changing the draft when it can, or if they
    /// leave their cells.
    @Test func clearAndPutBackActOnlyWhenTheyCan() {
        let written = Self.controls(Self.typing(.written))
        #expect(written[HomeChains.clear]?.effect == .changesData)
        #expect(written[HomeChains.clear]?.leadsTo == HomeChains.name(of: Self.typing(.cleared), categories: Self.names))
        #expect(written[HomeChains.putBack]?.effect == .nothing)
        #expect(written[HomeChains.clear]?.frame == Self.frames.categories[1].frame)
        #expect(written[HomeChains.putBack]?.frame == Self.frames.categories[3].frame)
        let cleared = Self.controls(Self.typing(.cleared))
        #expect(cleared[HomeChains.clear]?.effect == .nothing)
        #expect(cleared[HomeChains.putBack]?.effect == .changesData)
        #expect(cleared[HomeChains.putBack]?.leadsTo == HomeChains.name(of: Self.typing(.written), categories: Self.names))
        let empty = Self.controls(Self.typing(.empty))
        #expect(empty[HomeChains.clear]?.effect == .nothing && empty[HomeChains.putBack]?.effect == .nothing)
    }

    /// Fails if a category does anything while typing (dimmed: choosing one
    /// would turn the dimmed tiles under a look resting there into phrases
    /// that speak), or if Emergency stops leaving typing for the emergency
    /// phrases.
    @Test func whileTypingTheCategoriesAreDimmedAndEmergencyLeaves() {
        let typing = Self.controls(Self.typing(.written))
        #expect(typing["Basics"]?.effect == .nothing && typing["Feelings"]?.effect == .nothing)
        #expect(typing["Needs"] == nil && typing["Conversation"] == nil)
        var leaving = Self.typing(.written)
        leaving.typing = false
        leaving.showing = nil
        #expect(typing[HomeChains.emergency]?.leadsTo == HomeChains.name(of: leaving, categories: Self.names))
        // Even with the emergency phrases showing before typing.
        let fromEmergency = Self.controls(Self.typing(.written, showing: nil))
        #expect(fromEmergency[HomeChains.emergency]?.effect == .navigates)
        #expect(typing[HomeChains.settings]?.leadsTo == HomeChains.settingsRoot)
    }

    /// Fails if Phrases or Type stop working like a segmented control's
    /// segments: each only picks its own mode, keeps the draft, and does
    /// nothing while its mode is on.
    @Test func phrasesAndTypeEachPickTheirOwnMode() {
        var browsing = Self.typing(.written)
        browsing.typing = false
        let typing = Self.controls(Self.typing(.written))
        #expect(typing[HomeChains.type]?.effect == .nothing)
        #expect(typing[HomeChains.phrases]?.leadsTo == HomeChains.name(of: browsing, categories: Self.names))
        let browse = Self.controls(browsing)
        #expect(browse[HomeChains.phrases]?.effect == .nothing)
        #expect(browse[HomeChains.type]?.leadsTo == HomeChains.name(of: Self.typing(.written), categories: Self.names))
        #expect(browse[HomeChains.again] != nil && browse[HomeChains.speak] == nil)
        #expect(browse["Needs"]?.effect == .navigates && browse[HomeChains.phraseTile]?.effect == .speaks)
    }

    /// Fails if a phrase tile goes while typing, leaving empty space a look
    /// rests on beside Clear and Put Back, or does anything while typing
    /// (docs/DECISIONS.md, "Typing on Home"); or if a tile stops
    /// speaking while the phrases show. Only Stop's well is a resting place
    /// either way.
    @Test func whileTypingThePhraseTilesStayDimmedInPlace() {
        let map = HomeChains.map(Self.frames)
        let typing = HomeChains.name(of: Self.typing(), categories: Self.names)
        var browsing = Self.typing()
        browsing.typing = false
        let browse = HomeChains.name(of: browsing, categories: Self.names)
        func tiles(_ state: String) -> [ChainControl] {
            (map.states[state] ?? []).filter { $0.name == HomeChains.phraseTile }
        }
        #expect(tiles(typing).map(\.frame) == Self.frames.tiles)
        #expect(tiles(typing).allSatisfy { $0.effect == .nothing })
        #expect(tiles(browse).map(\.frame) == Self.frames.tiles)
        #expect(tiles(browse).allSatisfy { $0.effect == .speaks })
        #expect(map.resting[typing]?.map(\.name) == [HomeChains.emptyWell])
        #expect(map.resting[browse]?.map(\.name) == [HomeChains.emptyWell])
        // Browsing with an empty draft keeps the name it had before typing.
        #expect(browse == "Home, nothing spoken, Basics showing, quiet")
    }
}

/// Settings' first screens for the engine (`SettingsChains`): what each
/// control does, and the two kinds of hazard found through them.
struct SettingsChainsTests {
    private static let home = "Home"
    private static let backToTalking = CGRect(x: 209, y: 70, width: 177, height: 78)
    private static let back = CGRect(x: 16, y: 166, width: 44, height: 44)

    private static func row(_ y: CGFloat) -> CGRect {
        CGRect(x: 16, y: y, width: 370, height: 78)
    }

    private static let screens = SettingsChains.Screens(
        root: [(SettingsChains.backToTalking, backToTalking), (SettingsChains.familySetupRow, CGRect(x: 16, y: 236, width: 370, height: 110))],
        familySetup: [
            (SettingsChains.backToTalking, backToTalking), (SettingsChains.back, back),
            (SettingsChains.guidedSetupRow, row(362)), (SettingsChains.checkInGoThrough, row(550)),
            (SettingsChains.checkInNotNow, row(644)), (SettingsChains.checkInStopAsking, row(738)), ("voiceSettings", row(832)),
        ],
        firstStep: [
            (SettingsChains.backToTalking, backToTalking), (SettingsChains.back, back),
            (SettingsChains.learnAboutEachWay, row(362)), ("Touch", row(572)), ("Voice Control", row(666)),
            (SettingsChains.firstStepNext, CGRect(x: 0, y: 694.3, width: 402, height: 110)),
        ],
        eachWay: [(SettingsChains.eachWayDone, backToTalking)],
        secondStep: [
            (SettingsChains.backToTalking, backToTalking), (SettingsChains.back, back),
            ("restBoardEveryCategory", row(362)), ("restBoardCategory", row(456)), ("restBoardCategory", row(550)),
            (SettingsChains.firstStepNext, CGRect(x: 0, y: 694.3, width: 402, height: 110)),
        ],
        firstStepFromCheckIn: [
            (SettingsChains.backToTalking, backToTalking), (SettingsChains.back, back),
            (SettingsChains.learnAboutEachWay, row(550)), ("Touch", row(760)),
            (SettingsChains.firstStepNext, CGRect(x: 0, y: 694.3, width: 402, height: 110)),
        ],
        firstStepAfterCheckIn: [
            (SettingsChains.backToTalking, backToTalking), (SettingsChains.back, back),
            (SettingsChains.learnAboutEachWay, row(362)), ("Touch", row(850)),
            (SettingsChains.firstStepNext, CGRect(x: 0, y: 694.3, width: 402, height: 110)),
        ]
    )

    private static func controls(_ map: ChainMap, _ state: String) -> [String: ChainControl] {
        Dictionary((map.states[state] ?? []).map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// Fails if Back to Talking stops closing Settings onto Home from any
    /// screen, a row opens the wrong screen, anything on the first step but
    /// Back, Learn About Each Way and Next stops counting as saving an
    /// answer, the guide's Done stops returning to the first step, or, on
    /// the second step, Back stops returning to the first step, Next stops
    /// leading on to the third, or a choice of which phrases Home shows
    /// stops counting as saving one; or if a row of the check-in card stops
    /// counting as saving an answer to it, Go Through Setup Again stops
    /// opening the first step from the card, Not Now or Stop Asking stops
    /// leaving Family Setup with the card's rows gone and the rest in their
    /// places, Set Up Step by Step there stops opening the first step after
    /// the check-in, Back there stops returning to a first screen whose row
    /// reopens Family Setup without the card, which is not read (where the
    /// first screen's own row would show the card's rows again, answered
    /// already), or the first step from the card or after it, its guide
    /// and its second step stop leading back to each other and to Family
    /// Setup with the check-in answered, and on to the voice step opened
    /// the same way (`LaterSetupStepsChainsTests`).
    @Test func eachControlDoesWhatSettingsDoes() {
        let built = SettingsChains.map(Self.screens, closingOnto: Self.home)
        #expect(built.unknown.isEmpty)
        let root = Self.controls(built.map, SettingsChains.root)
        let familySetup = Self.controls(built.map, SettingsChains.familySetup)
        let firstStep = Self.controls(built.map, SettingsChains.firstStep)
        let eachWay = Self.controls(built.map, SettingsChains.eachWay)
        let secondStep = Self.controls(built.map, SettingsChains.secondStep)
        for screen in [root, familySetup, firstStep, secondStep] {
            #expect(screen[SettingsChains.backToTalking]?.leadsTo == Self.home)
            #expect(screen[SettingsChains.backToTalking]?.effect == .navigates)
        }
        #expect(root[SettingsChains.familySetupRow]?.leadsTo == SettingsChains.familySetup)
        #expect(familySetup[SettingsChains.back]?.leadsTo == SettingsChains.root)
        #expect(familySetup[SettingsChains.guidedSetupRow]?.leadsTo == SettingsChains.firstStep)
        #expect(familySetup[SettingsChains.voiceSettingsRow]?.leadsTo == SettingsChains.voiceSettings)
        #expect(familySetup[SettingsChains.voiceSettingsRow]?.effect == .navigates)
        #expect(firstStep[SettingsChains.back]?.leadsTo == SettingsChains.familySetup)
        #expect(firstStep[SettingsChains.learnAboutEachWay]?.leadsTo == SettingsChains.eachWay)
        #expect(firstStep[SettingsChains.learnAboutEachWay]?.effect == .navigates)
        #expect(firstStep["Touch"]?.effect == .changesData)
        #expect(firstStep[SettingsChains.firstStepNext]?.effect == .navigates)
        #expect(firstStep[SettingsChains.firstStepNext]?.leadsTo == SettingsChains.secondStep)
        #expect(eachWay.count == 1)
        #expect(eachWay[SettingsChains.eachWayDone]?.leadsTo == SettingsChains.firstStep)
        #expect(eachWay[SettingsChains.eachWayDone]?.effect == .navigates)
        #expect(secondStep[SettingsChains.back]?.leadsTo == SettingsChains.firstStep)
        #expect(secondStep[SettingsChains.back]?.effect == .navigates)
        #expect(secondStep[SettingsChains.firstStepNext]?.leadsTo == SettingsChains.thirdStep)
        #expect(secondStep[SettingsChains.firstStepNext]?.effect == .navigates)
        let choices = (built.map.states[SettingsChains.secondStep] ?? []).filter { $0.name.hasPrefix("restBoard") }
        #expect(choices.count == 3)
        #expect(choices.allSatisfy { $0.effect == .changesData && $0.leadsTo == nil })

        #expect(familySetup[SettingsChains.checkInGoThrough]?.effect == .changesData)
        #expect(familySetup[SettingsChains.checkInGoThrough]?.leadsTo == SettingsChains.firstStepFromCheckIn)
        for row in [SettingsChains.checkInNotNow, SettingsChains.checkInStopAsking] {
            #expect(familySetup[row]?.effect == .changesData)
            #expect(familySetup[row]?.leadsTo == SettingsChains.familySetupAfterCheckIn)
        }
        let answered = Self.controls(built.map, SettingsChains.familySetupAfterCheckIn)
        let kept = (built.map.states[SettingsChains.familySetup] ?? []).filter { !SettingsChains.checkInRows.contains($0.name) }
        #expect((built.map.states[SettingsChains.familySetupAfterCheckIn] ?? []).map(\.name) == kept.map(\.name))
        #expect((built.map.states[SettingsChains.familySetupAfterCheckIn] ?? []).map(\.frame) == kept.map(\.frame))
        #expect(answered.count == 4)
        #expect(answered[SettingsChains.guidedSetupRow]?.leadsTo == SettingsChains.firstStepAfterCheckIn)
        #expect(answered[SettingsChains.back]?.leadsTo == SettingsChains.rootAfterCheckIn)
        let rootAfterCheckIn = built.map.states[SettingsChains.rootAfterCheckIn] ?? []
        #expect(rootAfterCheckIn.map(\.name) == (built.map.states[SettingsChains.root] ?? []).map(\.name))
        #expect(rootAfterCheckIn.map(\.frame) == (built.map.states[SettingsChains.root] ?? []).map(\.frame))
        let reopens = Self.controls(built.map, SettingsChains.rootAfterCheckIn)
        #expect(reopens[SettingsChains.familySetupRow]?.leadsTo == SettingsChains.familySetupReopened)
        #expect(reopens[SettingsChains.familySetupRow]?.effect == .navigates)
        #expect(reopens[SettingsChains.backToTalking]?.leadsTo == Self.home)
        #expect(built.map.states[SettingsChains.familySetupReopened] == nil)
        #expect(answered[SettingsChains.voiceSettingsRow]?.leadsTo == SettingsChains.voiceSettingsAfterCheckIn)
        for (step, guide, second, third) in [
            (
                SettingsChains.firstStepFromCheckIn, SettingsChains.eachWayFromCheckIn, SettingsChains.secondStepFromCheckIn,
                SettingsChains.laterStepsFromCheckIn[0]
            ),
            (
                SettingsChains.firstStepAfterCheckIn, SettingsChains.eachWayAfterCheckIn, SettingsChains.secondStepAfterCheckIn,
                SettingsChains.laterStepsAfterCheckIn[0]
            ),
        ] {
            let first = Self.controls(built.map, step)
            #expect(first[SettingsChains.backToTalking]?.leadsTo == Self.home, "\(step)")
            #expect(first[SettingsChains.back]?.leadsTo == SettingsChains.familySetupAfterCheckIn, "\(step)")
            #expect(first[SettingsChains.learnAboutEachWay]?.leadsTo == guide, "\(step)")
            #expect(first[SettingsChains.learnAboutEachWay]?.effect == .navigates, "\(step)")
            #expect(first["Touch"]?.effect == .changesData, "\(step)")
            #expect(first[SettingsChains.firstStepNext]?.leadsTo == second, "\(step)")
            let cover = Self.controls(built.map, guide)
            #expect(cover.count == 1, "\(guide)")
            #expect(cover[SettingsChains.eachWayDone]?.leadsTo == step, "\(guide)")
            let next = Self.controls(built.map, second)
            #expect(next[SettingsChains.back]?.leadsTo == step, "\(second)")
            #expect(next[SettingsChains.firstStepNext]?.leadsTo == third, "\(second)")
            #expect(
                (built.map.states[second] ?? []).map(\.frame) == (built.map.states[SettingsChains.secondStep] ?? []).map(\.frame),
                "\(second)"
            )
        }

        // Without the card or the steps from it and after it, none is in
        // the map.
        var withoutTheCard = Self.screens
        withoutTheCard.familySetup = withoutTheCard.familySetup?.filter { !SettingsChains.checkInRows.contains($0.name) }
        withoutTheCard.firstStepFromCheckIn = nil
        withoutTheCard.firstStepAfterCheckIn = nil
        let plain = SettingsChains.map(withoutTheCard, closingOnto: Self.home).map
        for state in [
            SettingsChains.familySetupAfterCheckIn, SettingsChains.rootAfterCheckIn,
            SettingsChains.firstStepFromCheckIn, SettingsChains.eachWayFromCheckIn,
            SettingsChains.secondStepFromCheckIn, SettingsChains.firstStepAfterCheckIn, SettingsChains.eachWayAfterCheckIn,
            SettingsChains.secondStepAfterCheckIn,
        ] {
            #expect(plain.states[state] == nil, "\(state)")
        }
    }

    /// Fails if the starts through Settings stop being what filtering every
    /// start of the merged map gives: Home's Settings button chosen in the
    /// state Settings closes onto, and every start on Settings' screens, in
    /// the same order. They are built for those states alone, so a sweep
    /// skips the many Home states it merges in.
    @Test func startsThroughSettingsAreEveryStartOnItsScreens() {
        let settings = ChainControl(
            HomeChains.settings, CGRect(x: 268, y: 376, width: 118, height: 48), .navigates, leadsTo: SettingsChains.root
        )
        let yes = ChainControl(HomeChains.yes, CGRect(x: 16, y: 172, width: 86, height: 64), .speaks)
        let home = ChainMap(
            states: [Self.home: [yes, settings], "Elsewhere": [yes, settings]],
            resting: [Self.home: [("the message", CGRect(x: 16, y: 60, width: 370, height: 100))]]
        )
        // With Voice Settings and the later steps read, so every screen of
        // Settings has starts.
        var read = Self.screens
        read.voiceSettings = [
            (SettingsChains.backToTalking, Self.backToTalking), (SettingsChains.back, Self.back),
            (SettingsChains.voiceWayBack, Self.row(832)), ("60% of normal speed", Self.row(1004)),
        ]
        let bar: [(name: String, frame: CGRect)] = [
            (SettingsChains.backToTalking, Self.backToTalking), (SettingsChains.back, Self.back),
            (SettingsChains.firstStepNext, CGRect(x: 0, y: 694.3, width: 402, height: 110)),
        ]
        read.voiceStep = bar + [("60% of normal speed", Self.row(362))]
        read.turnOnStep = bar
        read.keepOpenStep = bar
        read.readyStep = bar
        let map = home.merging(SettingsChains.map(read, closingOnto: Self.home).map)
        let screens = Set([
            SettingsChains.root, SettingsChains.familySetup, SettingsChains.firstStep, SettingsChains.eachWay, SettingsChains.secondStep,
            SettingsChains.familySetupAfterCheckIn, SettingsChains.firstStepFromCheckIn, SettingsChains.eachWayFromCheckIn,
            SettingsChains.secondStepFromCheckIn, SettingsChains.firstStepAfterCheckIn, SettingsChains.eachWayAfterCheckIn,
            SettingsChains.secondStepAfterCheckIn, SettingsChains.voiceSettings, SettingsChains.voiceSettingsAfterCheckIn,
            SettingsChains.rootAfterCheckIn,
        ]).union(SettingsChains.laterSteps + SettingsChains.laterStepsFromCheckIn + SettingsChains.laterStepsAfterCheckIn)
        #expect(SettingsChains.screens == screens)
        let starts = SettingsChains.starts(in: map, home: Self.home)
        #expect(starts == map.everyStart().filter { start in
            screens.contains(start.state) || (start.state == Self.home && start.chosen?.name == HomeChains.settings)
        })
        #expect(starts.contains { $0.state == Self.home })
        #expect(Set(starts.map(\.state)) == screens.union([Self.home]))
    }

    /// Fails if a control the chains do not know is scored as harmless
    /// instead of reported, or a screen not read gets into the map. The
    /// guide's Open Dwell Control Settings, far down its page, is one: it
    /// opens the Settings app.
    @Test func aControlItDoesNotKnowIsReported() {
        var screens = Self.screens
        screens.root.append(("somethingNew", Self.row(400)))
        screens.familySetup?.append(("anotherNew", Self.row(550)))
        screens.firstStep = nil
        screens.firstStepFromCheckIn = nil
        screens.firstStepAfterCheckIn = nil
        screens.eachWay?.append(("Open Dwell Control Settings", Self.row(600)))
        screens.secondStep?.append(("somethingElse", Self.row(644)))
        let built = SettingsChains.map(screens, closingOnto: Self.home)
        #expect(built.unknown == ["somethingNew on Settings", "anotherNew on Family Setup", "Open Dwell Control Settings on Each Way"])
        #expect(Self.controls(built.map, SettingsChains.root)["somethingNew"] == nil)
        #expect(Self.controls(built.map, SettingsChains.eachWay)["Open Dwell Control Settings"] == nil)
        #expect(built.map.states[SettingsChains.firstStep] == nil)
        // On the second step, as on the first, anything new is taken to
        // save, which can only add hazards.
        #expect(Self.controls(built.map, SettingsChains.secondStep)["somethingElse"]?.effect == .changesData)
        screens.eachWay = nil
        screens.secondStep = nil
        let unread = SettingsChains.map(screens, closingOnto: Self.home).map
        #expect(unread.states[SettingsChains.eachWay] == nil)
        #expect(unread.states[SettingsChains.secondStep] == nil)
    }

    /// Fails if a hazard is put in the wrong kind: one on the first or the
    /// second step saves an answer; one on Home is Settings closing under
    /// the look only while the pointer goes back to the look; anything
    /// else, the guide's cover included, is new.
    @Test func hazardsAreSortedIntoTheirKinds() {
        let tile = ChainControl("phraseTile", Self.row(400), .speaks)
        let answer = ChainControl("Touch", Self.row(335), .changesData)
        let backToTalking = ChainControl(SettingsChains.backToTalking, Self.backToTalking, .navigates, leadsTo: Self.home)
        func chain(_ state: String, _ control: ChainControl, _ pointer: ChainPointer, _ end: ChainEnd = .hazard) -> Chain {
            Chain(
                start: .choosing(backToTalking, in: SettingsChains.root), rule: .centre, pointer: pointer,
                steps: [
                    ChainStep(state: SettingsChains.root, control: backToTalking, asked: true),
                    ChainStep(state: state, control: control, asked: false),
                ],
                end: end
            )
        }
        #expect(SettingsChains.kind(of: chain(SettingsChains.firstStep, answer, .staysOnControl)) == .savesAnAnswer)
        #expect(SettingsChains.kind(of: chain(SettingsChains.firstStepFromCheckIn, answer, .staysOnControl)) == .savesAnAnswer)
        #expect(SettingsChains.kind(of: chain(SettingsChains.firstStepAfterCheckIn, answer, .staysOnControl)) == .savesAnAnswer)
        let choice = ChainControl("restBoardCategory", Self.row(456), .changesData)
        #expect(SettingsChains.kind(of: chain(SettingsChains.secondStep, choice, .returnsToLook)) == .savesAnAnswer)
        #expect(SettingsChains.kind(of: chain(SettingsChains.secondStepFromCheckIn, choice, .returnsToLook)) == .savesAnAnswer)
        #expect(SettingsChains.kind(of: chain(SettingsChains.secondStepAfterCheckIn, choice, .returnsToLook)) == .savesAnAnswer)
        // A check-in answered unasked is new.
        let notNow = ChainControl(SettingsChains.checkInNotNow, Self.row(644), .changesData)
        #expect(SettingsChains.kind(of: chain(SettingsChains.familySetup, notNow, .returnsToLook)) == .unexpected)
        #expect(SettingsChains.kind(of: chain(Self.home, tile, .returnsToLook)) == .closesUnderTheLook)
        #expect(SettingsChains.kind(of: chain(Self.home, tile, .staysOnControl)) == .unexpected)
        #expect(SettingsChains.kind(of: chain(Self.home, tile, .returnsToLook, .settles)) == nil)
        #expect(SettingsChains.kind(of: chain(SettingsChains.eachWay, answer, .returnsToLook)) == .unexpected)
    }

    /// Main's CI frames for an iPhone at the default text size before typing
    /// came to Home (Home as it launched, Settings' first screen and Family
    /// Setup as they first showed; the first step's rows placed as Step 2's
    /// are, since CI had not captured it). Fails if the chains through them
    /// meet a hazard of a new kind, or stop finding the two kinds known
    /// then: Home's Settings, Family Setup and Set Up Step by Step lead a
    /// held look to save Touch (docs/HANDOFF.md, *Known gaps*), and Back to
    /// Talking's corner closes Settings over No.
    @Test func aPhoneAsCIReadsItHasOnlyTheKnownKinds() throws {
        let categories = ["Basics", "Needs", "Conversation", "Feelings"]
        var read: [(name: String, frame: CGRect)] = [
            (HomeChains.yes, CGRect(x: 16, y: 172.7, width: 86.7, height: 64)),
            (HomeChains.no, CGRect(x: 110.7, y: 172.7, width: 86.3, height: 64)),
            (HomeChains.emergency, CGRect(x: 205, y: 172.7, width: 181, height: 64)),
            (HomeChains.getAttention, CGRect(x: 205, y: 244.7, width: 181, height: 64)),
            (HomeChains.again, CGRect(x: 16, y: 244.7, width: 181, height: 64)),
            ("Basics", CGRect(x: 142, y: 320.7, width: 118, height: 48)),
            ("Needs", CGRect(x: 268, y: 320.7, width: 118, height: 48)),
            ("Conversation", CGRect(x: 16, y: 376.7, width: 118, height: 48)),
            ("Feelings", CGRect(x: 142, y: 376.7, width: 118, height: 48)),
            (HomeChains.settings, CGRect(x: 268, y: 376.7, width: 118, height: 48)),
        ]
        for (column, row) in [(0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (0, 2), (1, 2)] {
            read.append((HomeChains.phraseTile, CGRect(x: 16 + 126 * CGFloat(column), y: 436.7 + 134 * CGFloat(row), width: 118, height: 126)))
        }
        let atRest = HomeChains.name(of: HomeChains.State(), categories: categories)
        let home = HomeChains.map(try #require(HomeChains.frames(from: read, categories: categories)))
        var screens = Self.screens
        screens.familySetup = [
            (SettingsChains.backToTalking, Self.backToTalking), (SettingsChains.back, Self.back),
            (SettingsChains.guidedSetupRow, Self.row(362)), ("voiceSettings", Self.row(456)),
            ("reachingTheScreen", Self.row(550)), ("keepOpen", Self.row(644)),
            ("callsSiriAndShortcuts", Self.row(738)), ("moreAccessibility", Self.row(832)),
        ]
        screens.firstStep = [
            (SettingsChains.backToTalking, Self.backToTalking), (SettingsChains.back, Self.back),
            ("Touch", Self.row(335)), ("Voice Control", Self.row(429)), ("Switch Control", Self.row(523)),
            ("Eye Tracking", Self.row(617)), ("Head Tracking", Self.row(711)), ("Someone else helps", Self.row(805)),
            (SettingsChains.firstStepNext, CGRect(x: 0, y: 694.3, width: 402, height: 110)),
        ]
        screens.eachWay = nil
        screens.firstStepFromCheckIn = nil
        screens.firstStepAfterCheckIn = nil
        let settings = SettingsChains.map(screens, closingOnto: atRest)
        #expect(settings.unknown.isEmpty)
        let map = home.merging(settings.map)
        let hazards = map.hazards(from: SettingsChains.starts(in: map, home: atRest))
        func paths(_ kind: SettingsChains.Kind) -> [String] {
            ChainFinding.findings(in: hazards.filter { SettingsChains.kind(of: $0) == kind }).map(\.path)
        }
        #expect(paths(.unexpected) == [])
        #expect(paths(.savesAnAnswer).contains("choosing settings → familySetup (navigates) → guidedSetup (navigates) → Touch (changesData)"))
        #expect(paths(.closesUnderTheLook).contains("choosing backToTalking → No (speaks)"))
    }

    /// A window CI runs, as PR #53's and PR #56's runs drew Settings in it,
    /// for the chains through Settings laid out as the app now lays it out.
    struct ModelledWindow {
        let name: String
        let size: CGSize
        let safeArea: HomeLayout.Insets
        let text: HomeLayout.Text
        /// The root's row with its words on one line, and its height at a
        /// width: one line where it is that wide, wrapped below.
        let rowIdealWidth: CGFloat
        let rowHeights: (oneLine: CGFloat, wrapped: CGFloat)
        /// Set Up Step by Step with its words on one line, and its height at
        /// a width: one line where it is that wide, wrapped below. Modelled
        /// from the Family Setup row CI measured, since PR #53 was the first
        /// to draw it narrower than the content: its words are about half
        /// as wide again (9.82 ems to 6.66, `SweptFamilySetup`), and two
        /// lines of them fit within the row's 64-point least height at the
        /// default text size. On the phone at the largest size CI drew it
        /// three lines tall, across the content. The first step's Learn
        /// About Each Way, whose words are about as wide, takes its frame.
        let guidedIdealWidth: CGFloat
        let guidedHeights: (oneLine: CGFloat, wrapped: CGFloat)
        /// The standard Back button on the screens below the root.
        let back: CGRect
        /// Family Setup's opening words: their height across the content
        /// where CI measured it, otherwise the 110 points CI drew the block
        /// at, which they fit within. Narrower, they keep their area.
        let words: CGFloat
        /// Family Setup's rows: how tall, and how far apart.
        let familyRow: (height: CGFloat, step: CGFloat)
        /// The first step's question and its sentence across the content,
        /// as CI measured them above the answers on main. Narrower, they
        /// keep their area.
        let question: CGFloat
        /// The first step's answers: the first's height, Touch's, which is
        /// shorter where the others' words take two lines, and the others'.
        /// Clear My Choices is as tall as the others, 24 points further
        /// down.
        let answerHeights: (first: CGFloat, others: CGFloat)
        /// Next, at the foot of every step, as CI measured it.
        let next: CGRect

        static let phone = ModelledWindow(
            name: "iPhone 17", size: CGSize(width: 402, height: 874), safeArea: .init(top: 62, leading: 0, bottom: 34, trailing: 0),
            text: HomeLayoutEngineTests.defaultText, rowIdealWidth: 185, rowHeights: (78, 110),
            guidedIdealWidth: 245, guidedHeights: (78, 78),
            back: CGRect(x: 16, y: 152, width: 44, height: 44), words: 110, familyRow: (78, 94),
            question: 84.67, answerHeights: (78, 78), next: CGRect(x: 0, y: 694.33, width: 402, height: 110)
        )
        static let phoneLargest = ModelledWindow(
            name: "iPhone 17, AX5", size: CGSize(width: 402, height: 874), safeArea: .init(top: 62, leading: 0, bottom: 34, trailing: 0),
            text: HomeLayoutEngineTests.largestText, rowIdealWidth: 442, rowHeights: (80, 144.67),
            guidedIdealWidth: 604, guidedHeights: (80, 209.67),
            back: CGRect(x: 16, y: 187, width: 44, height: 44), words: 745.33, familyRow: (144.67, 160.67),
            question: 588.33, answerHeights: (79.67, 144.67), next: CGRect(x: 0, y: 593.33, width: 402, height: 111.67)
        )
        static let padPortrait = ModelledWindow(
            name: "iPad portrait", size: CGSize(width: 1032, height: 1376), safeArea: .init(top: 32, leading: 0, bottom: 20, trailing: 0),
            text: HomeLayoutEngineTests.defaultText, rowIdealWidth: 185, rowHeights: (78, 110),
            guidedIdealWidth: 245, guidedHeights: (78, 78),
            back: CGRect(x: 10, y: 146, width: 44, height: 44), words: 110, familyRow: (78, 94),
            question: 63, answerHeights: (78, 78), next: CGRect(x: 0, y: 1210, width: 1032, height: 110)
        )
        static let padPortraitLargest = ModelledWindow(
            name: "iPad portrait, AX5", size: CGSize(width: 1032, height: 1376), safeArea: .init(top: 32, leading: 0, bottom: 20, trailing: 0),
            text: HomeLayoutEngineTests.largestText, rowIdealWidth: 442, rowHeights: (80, 144.67),
            guidedIdealWidth: 604, guidedHeights: (80, 144.67),
            back: CGRect(x: 10, y: 157, width: 44, height: 44), words: 249.5, familyRow: (80, 96),
            question: 208.5, answerHeights: (80, 80), next: CGRect(x: 0, y: 1164, width: 1032, height: 112)
        )
        static let padLandscape = ModelledWindow(
            name: "iPad landscape", size: CGSize(width: 1376, height: 1032), safeArea: .init(top: 32, leading: 0, bottom: 20, trailing: 0),
            text: HomeLayoutEngineTests.defaultText, rowIdealWidth: 185, rowHeights: (78, 110),
            guidedIdealWidth: 245, guidedHeights: (78, 78),
            back: CGRect(x: 10, y: 146, width: 44, height: 44), words: 110, familyRow: (78, 94),
            question: 63, answerHeights: (78, 78), next: CGRect(x: 0, y: 866, width: 1376, height: 110)
        )

        static let all = [phone, phoneLargest, padPortrait, padPortraitLargest, padLandscape]
        static let answerNames = ["Touch", "Voice Control", "Switch Control", "Eye Tracking", "Head Tracking", "Someone else helps"]
    }

    /// The first step's answers and Clear My Choices from `top`, `gap`
    /// apart, as `SetupAccessQuestion` stacks them.
    static func answers(
        x: CGFloat, width: CGFloat, top: CGFloat, heights: (first: CGFloat, others: CGFloat), gap: CGFloat = 16
    ) -> [(name: String, frame: CGRect)] {
        var y = top
        var list: [(name: String, frame: CGRect)] = []
        for (index, name) in ModelledWindow.answerNames.enumerated() {
            let height = index == 0 ? heights.first : heights.others
            list.append((name, CGRect(x: x, y: y, width: width, height: height)))
            y += height + gap
        }
        return list + [("Clear My Choices", CGRect(x: x, y: y + 24, width: width, height: heights.others))]
    }

    /// The guide Learn About Each Way opens: a cover of its own, with Done
    /// in Back to Talking's frame, as the app draws it (`EachWayCover`), or
    /// pushed onto Settings' stack like Family Setup's other guides, with
    /// only Back and Back to Talking near the look.
    enum Guide {
        case cover, pushed
    }

    /// Whether a check-in is due, and how the first steps its card leads
    /// to are laid out: the one its Go Through Setup Again opens, and the
    /// one Set Up Step by Step opens once the card is answered.
    enum CheckIn {
        case notDue
        /// As the app lays them out: from the card, Learn About Each Way in
        /// Go Through Setup Again's place, at least as tall, with the
        /// answers below it; after it, the answers also clear of where the
        /// card's rows were.
        case due
        /// Both as Set Up Step by Step's first step was laid out before the
        /// card was answered, as main laid them out before.
        case dueWithTheStepsAsBefore
        /// As `due`, but with Learn About Each Way in Go Through Setup
        /// Again's place in Family Setup's content, as the first version of
        /// this layout put it, rather than where it showed.
        case dueFromTheContent
        /// As `due`, but with the second step after the card is answered
        /// placing its choices from Next alone, as every second step did
        /// before.
        case dueWithTheSecondStepAsBefore
    }

    struct Model {
        let map: ChainMap
        let starts: [ChainStart]
        let row: CGRect
        let guided: CGRect
        let firstStep: [(name: String, frame: CGRect)]
        /// The check-in card's Go Through Setup Again, while a check-in is
        /// due, the first step it opens and the first step Set Up Step by
        /// Step opens once the card is answered, as drawn.
        var goThrough: CGRect? = nil
        var firstStepFromCheckIn: [(name: String, frame: CGRect)] = []
        var firstStepAfterCheckIn: [(name: String, frame: CGRect)] = []
    }

    static let checkInHeading = "Time for a check-in"
    static let checkInSentence = "Needs can change. Is the screen still reached the same way? Going through setup again takes a few minutes."

    /// The check-in card's words, in its outline across `width`: the
    /// heading and the sentence modelled as the first step's question and
    /// sentence are (`SweptFamilySetup`), 12 points apart, with 16 points
    /// of padding around them.
    static func checkInWordsHeight(_ width: CGFloat, body: CGFloat) -> CGFloat {
        let room = width - 32
        return 16 + SweptFamilySetup.lines(checkInHeading, room: room, size: 1.25 * body) * 1.2 * 1.25 * body + 12
            + SweptFamilySetup.lines(checkInSentence, room: room, size: body) * 1.2 * body + 16
    }

    /// Home's frames from the layout engine in `window`, typing states
    /// included, with Settings over it laid out as the app lays it out:
    /// the navigation stack starts 8 points under Back to Talking and ends
    /// above the 40-point sound line, and its bar keeps 64 points, as CI
    /// drew them (`SettingsScreenFrames`); the root's row sits where
    /// `SettingsRowPlace` puts it; on Family Setup, Set Up Step by Step
    /// takes its frame, at least as tall, with the opening words beside it,
    /// above it or under it, and the other rows after them
    /// (`SettingsLeadIn`); on the first step, Learn About Each Way takes Set
    /// Up Step by Step's frame, with the question beside it, above it or
    /// under it, and the answers start below both and where
    /// `SetupAnswersPlace` puts them, from Home's Settings, the root's row
    /// and Set Up Step by Step. Only what shows in the window is kept, as
    /// the UI test reads it.
    ///
    /// While a check-in is due, the card sits under Set Up Step by Step and
    /// its words, 16 points down: its words (`checkInWordsHeight`), then Go
    /// Through Setup Again, Not Now and Stop Asking across the content,
    /// each as tall as Family Setup's rows, 16 points apart, with Family
    /// Setup's other rows 16 points under it. The first step it opens puts
    /// Learn About Each Way in Go Through Setup Again's place, at least as
    /// tall, with the question beside it, above it or under it, and the
    /// answers below both and where `SetupAnswersPlace` puts them from Go
    /// Through Setup Again alone. Once the card is answered, Set Up Step by
    /// Step's first step has its answers where `SetupAnswersPlace` puts
    /// them from the card's three rows too, and the second step it leads
    /// to its choices where `SetupChoicesPlace` puts them from those rows
    /// as well as Next.
    ///
    /// The second step, from every first step: its words, choices, Back
    /// and Next as the sweep models them (`SweptFamilySetup`), with Next
    /// where CI measured it and each choice as tall as Family Setup's rows.
    ///
    /// With `scroll`, Family Setup has scrolled that far down before a row
    /// is chosen: its rows move up by as much, and a look reaches only what
    /// shows of each, between the navigation bar and the foot of the stack.
    /// Go Through Setup Again's step takes the place the button showed in
    /// (`SetupAnswersPlace.shown`); every other screen opens at its top.
    static func modelled(_ window: ModelledWindow, guide: Guide = .cover, checkIn: CheckIn = .notDue, scroll: CGFloat = 0) -> Model {
        let layout = HomeLayout(space: .init(size: window.size, safeArea: window.safeArea), text: window.text, modes: .phrasesAndTyping)
        let backToTalking = layout.backToTalking
        let stackTop = backToTalking.maxY + 8
        let screen = SettingsScreenFrames(
            stack: CGRect(
                x: window.safeArea.leading, y: stackTop, width: window.size.width - window.safeArea.leading - window.safeArea.trailing,
                height: window.size.height - window.safeArea.bottom - 40 - stackTop
            ),
            safeArea: .init(top: 64, leading: 0, bottom: 0, trailing: 0), gutter: 16
        )
        let rootRow = SettingsRowPlace(
            home: layout, rowIdealWidth: window.rowIdealWidth,
            rowHeight: { $0 >= window.rowIdealWidth ? window.rowHeights.oneLine : window.rowHeights.wrapped },
            content: screen.content, navigationBar: screen.navigationBar
        ).row
        let content = screen.content
        let guidedHeight = { (width: CGFloat) in width >= window.guidedIdealWidth ? window.guidedHeights.oneLine : window.guidedHeights.wrapped }
        let leadIn = SettingsLeadIn(
            width: content.width, spacing: 16,
            control: SettingsLeadIn.control(
                inPlaceOf: rootRow.offsetBy(dx: -content.minX, dy: -content.minY), width: content.width, height: guidedHeight
            ),
            besideWidth: window.guidedIdealWidth,
            wordsHeight: { window.words * max(1, content.width / $0) }
        )
        let guided = leadIn.control.offsetBy(dx: content.minX, dy: content.minY)
        let body = 17 + (50 - 17) * (window.text.categoryLine - 22) / (65 - 22)
        var card: [(name: String, frame: CGRect)] = []
        var cardHeight: CGFloat = 0
        if checkIn != .notDue {
            var y = content.minY + leadIn.size.height + 16 + Self.checkInWordsHeight(content.width, body: body) + 16
            for name in [SettingsChains.checkInGoThrough, SettingsChains.checkInNotNow, SettingsChains.checkInStopAsking] {
                card.append((name, CGRect(x: content.minX, y: y, width: content.width, height: window.familyRow.height)))
                y += window.familyRow.height + 16
            }
            cardHeight = y - (content.minY + leadIn.size.height + 16)
        }
        let familyRows = ["library", "voiceSettings", "reachingTheScreen", "keepOpen", "callsSiriAndShortcuts", "moreAccessibility", "privacyPolicy", "about"]
            .enumerated().map { index, name in
                (name, CGRect(
                    x: content.minX, y: content.minY + leadIn.size.height + 16 + cardHeight + window.familyRow.step * CGFloat(index),
                    width: content.width, height: window.familyRow.height
                ))
            }
        let question = SettingsLeadIn(
            width: content.width, spacing: 16,
            control: SettingsLeadIn.control(
                inPlaceOf: guided.offsetBy(dx: -content.minX, dy: -content.minY), width: content.width, height: guidedHeight
            ),
            besideWidth: window.guidedIdealWidth,
            // CI measured the question and its first sentence before the
            // sentence on sizes came; that one is modelled as the sweep
            // models it (`SweptFamilySetup.sizesHeight`).
            wordsHeight: {
                window.question * max(1, content.width / $0)
                    + SweptFamilySetup.sizesHeight($0, body: 17 + (50 - 17) * (window.text.categoryLine - 22) / (65 - 22))
            }
        )
        let link = question.control.offsetBy(dx: content.minX, dy: content.minY)
        let place = SetupAnswersPlace(
            arrivals: [layout.frame(.settings), rootRow, guided], link: link,
            answersMinX: content.minX, answersWidth: content.width, answerHeight: 64, earliest: link.maxY + 16
        )
        let firstStep = [(SettingsChains.learnAboutEachWay, link)]
            + Self.answers(
                x: content.minX, width: content.width, top: max(content.minY + question.size.height + 16, place.top),
                heights: window.answerHeights
            )
            + [(SettingsChains.firstStepNext, window.next)]
        let shown = CGRect(origin: .zero, size: window.size)
        func onScreen(_ controls: [(name: String, frame: CGRect)]) -> [(name: String, frame: CGRect)] {
            controls.filter { $0.frame.intersects(shown) }
        }
        let goThrough = card.first?.frame
        var fromCheckIn: [(name: String, frame: CGRect)] = []
        var afterCheckIn: [(name: String, frame: CGRect)] = []
        // Where Go Through Setup Again showed as it was chosen, in the
        // window as the step it opens first shows.
        let goThroughShown = goThrough.map {
            SetupAnswersPlace.shown($0.offsetBy(dx: -content.minX, dy: -content.minY), scrolledBy: checkIn == .dueFromTheContent ? 0 : scroll)
                .offsetBy(dx: content.minX, dy: content.minY)
        }
        let secondStepControls = { (choices: [(name: String, frame: CGRect)]) in
            [(SettingsChains.backToTalking, backToTalking), (SettingsChains.back, window.back)] + choices
                + [(SettingsChains.firstStepNext, window.next)]
        }
        let secondStep = secondStepControls(
            SweptFamilySetup.restBoardChoices(content: content, next: window.next, body: body, rowHeight: window.familyRow.height)
        )
        var secondAfterCheckIn = secondStep
        if let goThrough, let goThroughShown, let stopAsking = card.last?.frame,
           checkIn == .due || checkIn == .dueFromTheContent || checkIn == .dueWithTheSecondStepAsBefore {
            let rows = goThrough.union(stopAsking)
            if checkIn != .dueWithTheSecondStepAsBefore {
                secondAfterCheckIn = secondStepControls(
                    SweptFamilySetup.restBoardChoices(
                        content: content, next: window.next,
                        arrivals: SetupChoicesPlace.arrivals(from: .setUpStepByStepAfterTheCheckIn, checkInRows: rows),
                        body: body, rowHeight: window.familyRow.height
                    )
                )
            }
            let afterCard = SetupAnswersPlace(
                arrivals: SetupAnswersPlace.arrivals(
                    from: .setUpStepByStepAfterTheCheckIn, homesSettings: layout.frame(.settings), rootRow: rootRow, opener: guided,
                    checkInRows: rows
                ),
                link: link, answersMinX: content.minX, answersWidth: content.width, answerHeight: 64, earliest: link.maxY + 16
            )
            afterCheckIn = [(SettingsChains.learnAboutEachWay, link)]
                + Self.answers(
                    x: content.minX, width: content.width, top: max(content.minY + question.size.height + 16, afterCard.top),
                    heights: window.answerHeights
                )
                + [(SettingsChains.firstStepNext, window.next)]
            let lead = SettingsLeadIn(
                width: content.width, spacing: 16,
                control: SettingsLeadIn.control(
                    inPlaceOf: goThroughShown.offsetBy(dx: -content.minX, dy: -content.minY), width: content.width, height: guidedHeight
                ),
                besideWidth: window.guidedIdealWidth,
                wordsHeight: {
                    window.question * max(1, content.width / $0) + SweptFamilySetup.sizesHeight($0, body: body)
                }
            )
            let learn = lead.control.offsetBy(dx: content.minX, dy: content.minY)
            let fromCard = SetupAnswersPlace(
                arrivals: SetupAnswersPlace.arrivals(
                    from: .checkIn, homesSettings: layout.frame(.settings), rootRow: rootRow, opener: goThroughShown, checkInRows: rows
                ),
                link: goThroughShown, answersMinX: content.minX, answersWidth: content.width, answerHeight: 64,
                earliest: goThroughShown.maxY + 16
            )
            fromCheckIn = [(SettingsChains.learnAboutEachWay, learn)]
                + Self.answers(
                    x: content.minX, width: content.width, top: max(content.minY + lead.size.height + 16, fromCard.top),
                    heights: window.answerHeights
                )
                + [(SettingsChains.firstStepNext, window.next)]
        } else if goThrough != nil {
            fromCheckIn = firstStep
            afterCheckIn = firstStep
        }
        // Family Setup's rows, scrolled: what shows of each, between the
        // bar and the foot of the stack, where a look can reach it.
        let viewport = CGRect(
            x: 0, y: screen.navigationBar.maxY, width: window.size.width, height: content.maxY + 16 - screen.navigationBar.maxY
        )
        let familyContent = [(name: SettingsChains.guidedSetupRow, frame: guided)] + card + familyRows
        let familyShown = scroll == 0
            ? familyContent
            : familyContent.compactMap { control -> (name: String, frame: CGRect)? in
                let part = control.frame.offsetBy(dx: 0, dy: -scroll).intersection(viewport)
                return part.isNull || part.isEmpty ? nil : (control.name, part)
            }
        let cardShows = scroll == 0
            ? goThrough.map { shown.intersects($0) } == true
            : familyShown.contains { $0.name == SettingsChains.checkInGoThrough }
        let screens = SettingsChains.Screens(
            root: [(SettingsChains.backToTalking, backToTalking), (SettingsChains.familySetupRow, rootRow)],
            familySetup: onScreen([(SettingsChains.backToTalking, backToTalking), (SettingsChains.back, window.back)] + familyShown),
            firstStep: onScreen([(SettingsChains.backToTalking, backToTalking), (SettingsChains.back, window.back)] + firstStep),
            eachWay: guide == .cover
                ? [(SettingsChains.eachWayDone, backToTalking)]
                : [(SettingsChains.backToTalking, backToTalking), (SettingsChains.back, window.back)],
            secondStep: onScreen(secondStep),
            // Read only where Go Through Setup Again shows, as the UI test
            // reads it.
            firstStepFromCheckIn: cardShows
                ? onScreen([(SettingsChains.backToTalking, backToTalking), (SettingsChains.back, window.back)] + fromCheckIn)
                : nil,
            firstStepAfterCheckIn: cardShows
                ? onScreen([(SettingsChains.backToTalking, backToTalking), (SettingsChains.back, window.back)] + afterCheckIn)
                : nil,
            secondStepAfterCheckIn: onScreen(secondAfterCheckIn)
        )
        let categories = (1...HomeLayout.categoryCapacity).map { "category \($0)" }
        let atRest = HomeChains.name(of: HomeChains.State(), categories: categories)
        var settings = SettingsChains.map(screens, closingOnto: atRest).map
        if guide == .pushed {
            // The chains know only the cover's Done there: pushed, the
            // guide's Back returns to the first step.
            settings.states[SettingsChains.eachWay] = settings.states[SettingsChains.eachWay]?.map { control in
                control.name == SettingsChains.back
                    ? ChainControl(control.name, control.frame, .navigates, leadsTo: SettingsChains.firstStep) : control
            }
        }
        let map = HomeLayoutEngineTests.chainMap(layout, typing: true).merging(settings)
        return Model(
            map: map, starts: SettingsChains.starts(in: map, home: atRest), row: rootRow, guided: guided,
            firstStep: screens.firstStep ?? [], goThrough: goThrough, firstStepFromCheckIn: screens.firstStepFromCheckIn ?? [],
            firstStepAfterCheckIn: screens.firstStepAfterCheckIn ?? []
        )
    }

    private static func paths(_ kind: SettingsChains.Kind, in model: Model) -> [String] {
        let hazards = model.map.hazards(from: model.starts)
        return ChainFinding.findings(in: hazards.filter { SettingsChains.kind(of: $0) == kind }).map(\.path)
    }

    /// On CI's iPhone and 13-inch iPad, in portrait at the default and the
    /// largest text sizes and in landscape, with the root's row where
    /// `SettingsRowPlace` puts it, Set Up Step by Step in its place on
    /// Family Setup and the first step drawn as the app draws it: fails if
    /// any chain closes Settings under the look, meets anything new, or
    /// saves an answer (docs/DECISIONS.md, "Settings' first row, placed
    /// from Home's frames", "The first step's own rows"). With the first
    /// step's answers where main drew them, across the top of the content,
    /// Home's Settings, Family Setup and Set Up Step by Step led a held
    /// look to save Touch on every window, and on the phone at the largest
    /// size a held look through the first step closed Settings onto No and
    /// Get Attention. With Next saving the answers, as it did, a look at
    /// the lower edge of Home's Settings on the phone at the largest size
    /// met Next and saved them unchanged.
    @Test func theFirstStepsOwnRowsCloseNothingAndSaveNothingUnderTheLook() {
        for window in ModelledWindow.all {
            let model = Self.modelled(window)
            let context = "\(window.name), row \(model.row), Set Up Step by Step \(model.guided)"
            #expect(Self.paths(.unexpected, in: model) == [], "\(context)")
            #expect(Self.paths(.closesUnderTheLook, in: model) == [], "\(context)")
            #expect(Self.paths(.savesAnAnswer, in: model) == [], "\(context), first step \(model.firstStep)")
        }
    }

    /// Why the guide is a cover of its own (docs/DECISIONS.md, "The first
    /// step's own rows"): pushed like Family Setup's other guides, it has
    /// only Back and Back to Talking near the look, so a held look on
    /// Learn About Each Way closes Settings, and the closed Settings leaves
    /// the look over Home's Get Attention on the phone: the alarm sounds
    /// unasked. Fails once a pushed guide no longer sounds it, so a pushed
    /// guide can be scored to come back.
    @Test func aPushedGuideWouldSoundTheAlarm() {
        let phone = Self.modelled(.phone, guide: .pushed)
        #expect(Self.paths(.closesUnderTheLook, in: phone).contains("choosing learnAboutEachWay → backToTalking (navigates) → getAttention (alarms)"))
        #expect(Self.paths(.closesUnderTheLook, in: Self.modelled(.phone)) == [])
    }

    /// With a check-in due, on the same windows: fails if any chain through
    /// Settings, the check-in card's rows and the first steps they lead to
    /// included, closes Settings under the look, meets anything new, a
    /// check-in answered unasked among them, or saves an answer
    /// (docs/DECISIONS.md, "The first step's own rows"); if Learn About
    /// Each Way stops taking Go Through Setup Again's place on the step it
    /// opens; or if Go Through Setup Again stops showing, so those steps go
    /// unscored, on the windows where it shows without scrolling: the
    /// iPhone 17 and the iPad at the default size.
    @Test func theCheckInCardsRowsCloseNothingAndSaveNothingUnderTheLook() {
        var scored: [String] = []
        for window in ModelledWindow.all {
            let model = Self.modelled(window, checkIn: .due)
            let context = "\(window.name), Go Through Setup Again \(String(describing: model.goThrough)), "
                + "from it \(model.firstStepFromCheckIn), after it \(model.firstStepAfterCheckIn)"
            #expect(model.goThrough != nil, "\(context)")
            #expect(Self.paths(.unexpected, in: model) == [], "\(context)")
            #expect(Self.paths(.closesUnderTheLook, in: model) == [], "\(context)")
            #expect(Self.paths(.savesAnAnswer, in: model) == [], "\(context)")
            if !model.firstStepFromCheckIn.isEmpty {
                scored.append(window.name)
                let learn = model.firstStepFromCheckIn.first { $0.name == SettingsChains.learnAboutEachWay }?.frame
                #expect(learn.map { $0.minX == model.goThrough?.minX && $0.minY == model.goThrough?.minY } == true, "\(context)")
                #expect(learn.map { $0.height >= (model.goThrough?.height ?? .infinity) } == true, "\(context)")
                #expect(!model.firstStepAfterCheckIn.isEmpty, "\(context)")
            }
        }
        #expect(Set(["iPhone 17", "iPad portrait", "iPad landscape"]).isSubset(of: scored), "\(scored)")
    }

    /// Why the first steps the check-in card leads to are laid out as they
    /// are (docs/DECISIONS.md, "The first step's own rows"). Laid out as
    /// Set Up Step by Step's first step was before the card was answered,
    /// a held look on the phone saves an answer two ways: one that chose Go
    /// Through Setup Again rests over an answer of the step it opens; and
    /// one that chose Not Now rests over the words that keep the card's
    /// place, meets Set Up Step by Step, the nearest row, and then an
    /// answer. Fails once that layout no longer saves one either way, so it
    /// can be scored to come back.
    @Test func theStepsLaidOutAsBeforeWouldSaveAnAnswer() {
        let saved = Self.paths(.savesAnAnswer, in: Self.modelled(.phone, checkIn: .dueWithTheStepsAsBefore))
        #expect(saved.contains { $0.hasPrefix("choosing \(SettingsChains.checkInGoThrough) → ") }, "\(saved)")
        #expect(saved.contains { $0.hasPrefix("choosing \(SettingsChains.checkInNotNow) → \(SettingsChains.guidedSetupRow) ") }, "\(saved)")
        #expect(Self.paths(.savesAnAnswer, in: Self.modelled(.phone, checkIn: .due)) == [])
    }

    /// Why the second step Set Up Step by Step leads to once the check-in
    /// card is answered keeps its choices clear of where the card's rows
    /// were (docs/DECISIONS.md, "The late-stage profile", *Where the second
    /// step's choices start*). With them placed from Next alone, as every
    /// second step placed them before, a held look that chose Not Now or
    /// Stop Asking low on the card rests over the words that keep its
    /// place, meets Set Up Step by Step, then the first step's Next, since
    /// that step's answers start below the place, and then a choice the
    /// family scrolls to, under the bar and the sound line: on the iPhone
    /// 17 at the default size and the 13-inch iPad at the largest, as CI's
    /// UI run on pull request #103 found. Fails once that layout no longer
    /// saves a choice there, so it can be scored to come back.
    @Test func theSecondStepLaidOutAsBeforeWouldSaveAChoice() {
        for window in [ModelledWindow.phone, .padPortraitLargest] {
            let saved = Self.paths(.savesAnAnswer, in: Self.modelled(window, checkIn: .dueWithTheSecondStepAsBefore))
            #expect(saved.contains {
                ($0.hasPrefix("choosing \(SettingsChains.checkInNotNow) → ") || $0.hasPrefix("choosing \(SettingsChains.checkInStopAsking) → "))
                    && $0.contains("\(SettingsChains.firstStepNext) (navigates) → restBoard")
            }, "\(window.name): \(saved)")
            #expect(Self.paths(.savesAnAnswer, in: Self.modelled(window, checkIn: .due)) == [], "\(window.name)")
        }
    }

    /// The chains from Go Through Setup Again, with Family Setup scrolled
    /// down 0 to 2,400 points, 40 at a time, wherever some of the button
    /// shows: fails on any hazard, of any kind, on CI's windows, or if
    /// fewer scrolls than these are scored, the phone at the largest size
    /// included, where the card shows only once Family Setup has scrolled
    /// (docs/DECISIONS.md, "The first step's own rows", *From the check-in
    /// card*).
    @Test func goThroughSetupAgainOpensItsStepUnderTheLookHoweverFamilySetupScrolled() {
        var scored: [String: Int] = [:]
        for window in ModelledWindow.all {
            for scroll in stride(from: CGFloat(0), through: 2400, by: 40) {
                let model = Self.modelled(window, checkIn: .due, scroll: scroll)
                guard !model.firstStepFromCheckIn.isEmpty else { continue }
                scored[window.name, default: 0] += 1
                #expect(Self.paths(fromGoThrough: model) == [], "\(window.name), scrolled \(scroll)")
            }
        }
        #expect(scored.count == ModelledWindow.all.count, "\(scored)")
        #expect(scored.values.allSatisfy { $0 >= 10 }, "\(scored)")
    }

    /// Why the step Go Through Setup Again opens takes the place the button
    /// showed in: placed from where it was in Family Setup's content, as
    /// the first version of this layout put it, Learn About Each Way lies
    /// lower than a look on a button Family Setup had scrolled up, and a
    /// held look there meets Back to Talking, which closes Settings onto
    /// Home's Get Attention, on the iPhone 17 and the iPad at the default
    /// size. Fails once that placement no longer sounds the alarm, so it
    /// can be scored to come back.
    @Test func goThroughSetupAgainPlacedFromTheContentWouldSoundTheAlarm() {
        for window in [ModelledWindow.phone, .padPortrait] {
            let model = Self.modelled(window, checkIn: .dueFromTheContent, scroll: 400)
            #expect(Self.paths(fromGoThrough: model).contains {
                $0.hasPrefix("choosing \(SettingsChains.checkInGoThrough) → \(SettingsChains.backToTalking) (navigates) → getAttention (alarms)")
            }, "\(window.name)")
            #expect(Self.paths(fromGoThrough: Self.modelled(window, checkIn: .due, scroll: 400)) == [], "\(window.name)")
        }
    }

    /// The chains that start with choosing Go Through Setup Again.
    private static func paths(fromGoThrough model: Model) -> [String] {
        let starts = model.starts.filter { $0.chosen?.name == SettingsChains.checkInGoThrough }
        return ChainFinding.findings(in: model.map.hazards(from: starts)).map(\.path)
    }

    /// Family Setup and the first step as the sweep draws them over a
    /// window of `SettingsRowPlaceTests.everyWindow`, with the root's row
    /// where `SettingsRowPlace` puts it. The words are modelled, since CI
    /// draws only its own windows:
    /// - A row's words at a text size: Family Setup's row with its words on
    ///   one line, as `SettingsRowPlaceTests` models it from CI, less the
    ///   icon, its gap and the button's insets (`overhead`), is 6.66 ems of
    ///   SF Pro Semibold; Set Up Step by Step's words are 9.82 ems, wrapped
    ///   between words, and each line is a category line tall over the
    ///   row's least height of 64 points, with 14 points of insets. Learn
    ///   About Each Way's words are about as wide, so it takes Set Up Step
    ///   by Step's frame.
    /// - Family Setup's opening words (190 characters, rounded up from the
    ///   sentence's 179 with the app's name): each character 0.4
    ///   of the body size wide and each line 1.25 of it tall, with the body
    ///   size from 17 points at the default size to 50 at AX5 in proportion
    ///   to the category line; at AX5 across CI's iPad they are 250 points
    ///   tall, where CI measured 249.5.
    /// - The first step's question and its sentences: each word half its
    ///   letters' size wide per letter, wrapped between words, each line 1.2
    ///   of the size tall, the question at 1.25 of the body size and 16
    ///   points above each sentence. Across CI's phone and iPad at the
    ///   default size and AX5 the question and its first sentence are 82,
    ///   601, 62 and 211 points tall, where CI measured 84.67, 588.33, 63
    ///   and 208.5. The sentence on sizes, shown only once Home's sizes
    ///   follow the answer, is modelled the same way and not yet measured.
    /// - Back is 44 points square, 16 points in and 10 down from the bar's
    ///   top, and Family Setup's other rows are as tall as the root's row
    ///   across the content, 16 points apart. Only what shows above the
    ///   sound line is kept.
    /// - The first step's answers: Touch on one line, the others as tall as
    ///   the root's row across the content, 16 points apart, and Clear My
    ///   Choices 24 points further down. Next is one line, with 16 points
    ///   around it, across the stack, above the sound line: one line of the
    ///   subheadline size (15 points at the default size to 49 at AX5, in
    ///   proportion to the category line) 1.3 of it tall, or two where its
    ///   longest message, 12.5 of that size wide, is wider than the content,
    ///   with 8 points above and below. CI measured the line 35.67, 80 and
    ///   135 points tall on the phone and the iPad at the default size and
    ///   the phone at AX5, where this gives 35.5, 79.7 and 143.4. Everything
    ///   in the window is kept, as the UI test reads it.
    /// - The guide's cover: Done, in Back to Talking's frame.
    /// - The second step: its question and its sentence, modelled as the
    ///   first step's are, 16 points apart, then Every Category and the
    ///   four everyday categories Home holds at most, each as tall as the
    ///   root's row across the content, where `SetupChoicesPlace` places
    ///   them, with Back and Next where the first step has them.
    ///   Everything in the window is kept.
    struct SweptFamilySetup {
        let guided: CGRect
        let screens: SettingsChains.Screens

        static let guidedWords: [CGFloat] = [1.74, 1.16, 2.32, 1.16, 2.32]
        static let question = "How is the screen reached?"
        static let sentence = "Choose every way that is used now. Each answer is saved as soon as it is chosen."
        static let sizes = "Home's buttons take the size the answers need, as large as this screen has room for, and are largest until something is chosen. The new size shows when Settings closes."
        static let restBoardQuestion = "Which phrases does Home show?"
        static let restBoardSentence = "Home can show one category's phrases or Emergency's, with Yes, No, Emergency, Again and Get Attention as large as this screen has room for. The other categories stay where they are, dimmed, so nothing moves. The change shows when Settings closes."
        /// The second step's choices, by the names the UI test reads:
        /// Every Category, then the most everyday categories Home holds.
        static let restBoardChoiceNames = ["restBoardEveryCategory"]
            + Array(repeating: "restBoardCategory", count: HomeLayout.categoryCapacity)

        /// How many lines `text` takes in `room` at `size`, wrapped between
        /// words.
        static func lines(_ text: String, room: CGFloat, size: CGFloat) -> CGFloat {
            var lines: CGFloat = 1
            var current: CGFloat = 0
            for word in text.split(separator: " ") {
                let width = CGFloat(word.count) * 0.5 * size
                let next = current == 0 ? width : current + 0.28 * size + width
                if next > room, current > 0 {
                    lines += 1
                    current = width
                } else {
                    current = next
                }
            }
            return lines
        }

        /// The question and its two sentences at `width`.
        static func questionHeight(_ width: CGFloat, body: CGFloat) -> CGFloat {
            lines(question, room: width, size: 1.25 * body) * 1.2 * 1.25 * body + 16 + lines(sentence, room: width, size: body) * 1.2 * body
                + sizesHeight(width, body: body)
        }

        /// The second step's question and its sentence at `width`, 16
        /// points apart.
        static func restBoardWordsHeight(_ width: CGFloat, body: CGFloat) -> CGFloat {
            lines(restBoardQuestion, room: width, size: 1.25 * body) * 1.2 * 1.25 * body + 16
                + lines(restBoardSentence, room: width, size: body) * 1.2 * body
        }

        /// The second step's choices across `content`, under its words or
        /// below the bar, where `SetupChoicesPlace` places them from
        /// `next`.
        static func restBoardChoices(
            content: CGRect, next: CGRect, arrivals: [CGRect] = [], body: CGFloat, rowHeight: CGFloat
        ) -> [(name: String, frame: CGRect)] {
            let heights = restBoardChoiceNames.map { _ in rowHeight }
            let place = SetupChoicesPlace(
                next: next, arrivals: arrivals, choicesMinX: content.minX, choicesWidth: content.width, heights: heights, spacing: 16,
                earliest: content.minY + restBoardWordsHeight(content.width, body: body) + 16
            )
            return zip(restBoardChoiceNames, place.tops).map { name, top in
                (name, CGRect(x: content.minX, y: top, width: content.width, height: rowHeight))
            }
        }

        /// The sentence on Home's sizes, 16 points under the first, shown
        /// only where Home's sizes follow the answer
        /// (`ProfileChoice.followsTheAnswer`), so the sweep scores the
        /// first step as everyone gets it: with the sentence while the
        /// owner's switch is on, without it if a build holds the sizes.
        static func sizesHeight(_ width: CGFloat, body: CGFloat) -> CGFloat {
            guard ProfileChoice.followsTheAnswer else { return 0 }
            return 16 + lines(sizes, room: width, size: body) * 1.2 * body
        }

        init(_ window: SettingsRowPlaceTests.Window, text: HomeLayout.Text, row: CGRect) {
            let line = text.categoryLine
            let overhead = 36 + line
            let em = (window.rowIdealWidth(text: text) - overhead) / 6.66
            let guidedIdeal = overhead + em * (Self.guidedWords.reduce(0, +) + 0.28 * CGFloat(Self.guidedWords.count - 1))
            func guidedHeight(_ width: CGFloat) -> CGFloat {
                let room = (width - overhead) / em
                var lines: CGFloat = 1
                var current: CGFloat = 0
                for word in Self.guidedWords {
                    let next = current == 0 ? word : current + 0.28 + word
                    if next > room, current > 0 {
                        lines += 1
                        current = word
                    } else {
                        current = next
                    }
                }
                return max(64, lines * line) + 14
            }
            let body = 17 + (50 - 17) * (line - 22) / (65 - 22)
            let content = window.content
            let leadIn = SettingsLeadIn(
                width: content.width, spacing: 16,
                control: SettingsLeadIn.control(
                    inPlaceOf: row.offsetBy(dx: -content.minX, dy: -content.minY), width: content.width, height: guidedHeight
                ),
                besideWidth: guidedIdeal,
                wordsHeight: { ceil(190 / max(1, $0 / (0.4 * body))) * 1.25 * body }
            )
            guided = leadIn.control.offsetBy(dx: content.minX, dy: content.minY)
            let back = CGRect(x: window.navigationBar.minX + 16, y: window.navigationBar.minY + 10, width: 44, height: 44)
            let rowHeight = window.rowHeight(text: text, width: content.width)
            let rows = ["library", "voiceSettings", "reachingTheScreen", "keepOpen", "callsSiriAndShortcuts", "moreAccessibility", "privacyPolicy", "about"]
                .enumerated().map { index, name in
                    (name, CGRect(
                        x: content.minX, y: content.minY + leadIn.size.height + 16 + (rowHeight + 16) * CGFloat(index),
                        width: content.width, height: rowHeight
                    ))
                }
            let shown = CGRect(x: 0, y: 0, width: window.size.width, height: content.maxY + 16)
            let backToTalking = window.home.backToTalking

            let question = SettingsLeadIn(
                width: content.width, spacing: 16,
                control: SettingsLeadIn.control(
                    inPlaceOf: guided.offsetBy(dx: -content.minX, dy: -content.minY), width: content.width, height: guidedHeight
                ),
                besideWidth: guidedIdeal,
                wordsHeight: { Self.questionHeight($0, body: body) }
            )
            let link = question.control.offsetBy(dx: content.minX, dy: content.minY)
            let place = SetupAnswersPlace(
                arrivals: [window.home.frame(.settings), row, guided], link: link,
                answersMinX: content.minX, answersWidth: content.width, answerHeight: 64, earliest: link.maxY + 16
            )
            let subheadline = 15 + (49 - 15) * (line - 22) / (65 - 22)
            let soundLine = 16 + ceil(12.5 * subheadline / content.width) * 1.3 * subheadline
            let nextHeight = max(64, line) + 14 + 32
            // The stack's foot, over this sound line rather than the 40
            // points the content is cut at.
            let next = CGRect(
                x: window.navigationBar.minX, y: content.maxY + 16 + 40 - soundLine - nextHeight,
                width: window.navigationBar.width, height: nextHeight
            )
            let answers = SettingsChainsTests.answers(
                x: content.minX, width: content.width, top: max(content.minY + question.size.height + 16, place.top),
                heights: (max(64, line) + 14, rowHeight)
            )
            let inWindow = CGRect(origin: .zero, size: window.size)
            screens = SettingsChains.Screens(
                root: [(SettingsChains.backToTalking, backToTalking), (SettingsChains.familySetupRow, row)],
                familySetup: ([(SettingsChains.backToTalking, backToTalking), (SettingsChains.back, back), (SettingsChains.guidedSetupRow, guided)] + rows)
                    .filter { $0.1.intersects(shown) },
                firstStep: ([(SettingsChains.backToTalking, backToTalking), (SettingsChains.back, back), (SettingsChains.learnAboutEachWay, link)]
                    + answers + [(SettingsChains.firstStepNext, next)])
                    .filter { $0.1.intersects(inWindow) },
                eachWay: [(SettingsChains.eachWayDone, backToTalking)],
                secondStep: ([(SettingsChains.backToTalking, backToTalking), (SettingsChains.back, back)]
                    + Self.restBoardChoices(content: content, next: next, body: body, rowHeight: rowHeight)
                    + [(SettingsChains.firstStepNext, next)])
                    .filter { $0.1.intersects(inWindow) }
            )
        }
    }

    /// Across `SettingsRowPlaceTests.everyWindow` at the default size, AX3
    /// and AX5, Bold Text off, every 32 points of width: fails if any chain
    /// through Settings' first screen, Family Setup, the first step, the
    /// guide's cover and the second step closes Settings under the look,
    /// meets anything new or saves an answer (docs/DECISIONS.md, "Settings'
    /// first row, placed from Home's frames", "The first step's own rows",
    /// "The late-stage profile"), with the words modelled as
    /// `SweptFamilySetup` says. With the second step's choices right under
    /// its words, as it was first built, a held look that chose Next and
    /// stayed on Next's top edge saved a choice on 203 of the windows (53
    /// at the default size, 99 at AX3, 51 at AX5). With Next saving the answers,
    /// as it did, a held look saved them through Next on 212 of the
    /// windows (135 at AX5, 75 at AX3 and two 568 points tall at the
    /// default size), where Home's Settings lies low enough that a look at
    /// its lower part is nearer Next than Learn About Each Way. With Set Up
    /// Step by Step across the width at the row's top instead, 90 of the
    /// 630 windows close Settings under the look; with the opening words
    /// over it, as before PR #53, 213 do, onto Home's Get Attention or No.
    @Test func noSweptWindowClosesSettingsOrSavesAnAnswerUnderTheLook() {
        let categories = (1...HomeLayout.categoryCapacity).map { "category \($0)" }
        let atRest = HomeChains.name(of: HomeChains.State(), categories: categories)
        let lines = Set(HomeLayoutEngineTests.textSizes.filter { ["default", "AX3", "AX5"].contains($0.name) }.map(\.text.categoryLine))
        var scored = 0
        for (window, text, place) in SettingsRowPlaceTests.everyWindow
        where !text.boldText && lines.contains(text.categoryLine) && Int(window.size.width - 320) % 32 == 0 {
            scored += 1
            let swept = SweptFamilySetup(window, text: text, row: place.row)
            let map = HomeLayoutEngineTests.chainMap(window.home, typing: true)
                .merging(SettingsChains.map(swept.screens, closingOnto: atRest).map)
            let hazards = map.hazards(from: SettingsChains.starts(in: map, home: atRest))
            let found = ChainFinding.findings(in: hazards)
            #expect(found.map(\.path) == [], "\(window.context): row \(place.row), Set Up Step by Step \(swept.guided)")
        }
        #expect(scored == 630)
    }

    /// `ChainEngine` edge cases, `CustomStringConvertible` descriptions,
    /// `HomeChains` fallbacks, and `SettingsChains.kind(of:)` on Settings' own
    /// screens.
    @Test func chainEngineEdgeCasesDescriptionsAndChainHelpersHold() {
        let emptyControls: [String: CGRect] = [:]
        let nearestEmpty = ChainEngine.nearest(to: CGPoint(x: 10, y: 10), among: emptyControls)
        #expect(nearestEmpty.byCentre.isEmpty && nearestEmpty.byEdge.isEmpty)

        // Empty state produces `.nothingNear` from a resting start, and an
        // unmapped state produces `.leaves(state)`.
        let emptyStateMap = ChainMap(
            states: ["empty": []],
            resting: ["empty": [(name: "blank", frame: CGRect(x: 0, y: 0, width: 40, height: 40))]]
        )
        let fromRestingInEmpty = emptyStateMap.chains(
            from: [ChainStart(state: "empty", look: CGPoint(x: 10, y: 10), chosen: nil, restingOn: nil)]
        )
        #expect(fromRestingInEmpty.allSatisfy { $0.end == .nothingNear })
        #expect(fromRestingInEmpty.first?.start.description == "resting on the screen in empty, looking at (10.0, 10.0)")

        let unmappedStart = ChainStart(state: "outside", look: CGPoint(x: 5, y: 5), chosen: nil, restingOn: "margin")
        let fromUnmapped = emptyStateMap.chains(from: [unmappedStart])
        #expect(fromUnmapped.count == 4)
        #expect(fromUnmapped.allSatisfy { $0.end == .leaves("outside") })
        #expect(fromUnmapped.first?.end.description == "leaves for outside")
        #expect(emptyStateMap.hazards(from: [unmappedStart]).isEmpty)

        // Control navigating into an empty state ends at `.nothingNear`.
        let navToEmpty = ChainControl("goEmpty", CGRect(x: 0, y: 0, width: 44, height: 44), .navigates, leadsTo: "empty")
        let mapToEmpty = ChainMap(states: ["start": [navToEmpty], "empty": []])
        let chainsToEmpty = mapToEmpty.chains(from: [.choosing(navToEmpty, in: "start")])
        #expect(chainsToEmpty.allSatisfy { $0.end == .nothingNear })
        #expect(chainsToEmpty.first?.end.description == "meets nothing")

        // `ChainEffect.movesThings` is a hazard, and `CustomStringConvertible`
        // formats controls, starts, ends, chains, and findings.
        #expect(ChainEffect.movesThings.isHazard)
        let moving = ChainControl("reorder", CGRect(x: 0, y: 0, width: 44, height: 44), .movesThings)
        #expect(moving.description == "reorder (movesThings)")
        #expect(ChainEnd.hazard.description == "hazard")
        #expect(ChainEnd.repeats.description == "repeats")
        #expect(ChainEnd.settles.description == "settles")
        #expect(ChainEnd.tooLong.description == "too long")

        // `ChainMap.merging(_:)` overwrites shared keys with the other map's entries.
        let merged = emptyStateMap.merging(ChainMap(
            states: ["empty": [moving]],
            resting: ["empty": [(name: "replaced", frame: CGRect(x: 0, y: 0, width: 20, height: 20))]]
        ))
        #expect(merged.states["empty"] == [moving])
        #expect(merged.resting["empty"]?.map(\.name) == ["replaced"])

        // `HomeChains.atRest(categoryCount:)`, `HomeChains.name(of:categories:)`
        // fallback for out-of-range category index and `.cleared` draft, and
        // `HomeChains.frames(from:categories:)` returning `nil` when a fixed
        // control is missing.
        #expect(HomeChains.atRest(categoryCount: 4) == HomeChains.State(hasSpoken: false, showing: 0, sounding: false))
        #expect(HomeChains.atRest(categoryCount: 0) == HomeChains.State(hasSpoken: false, showing: nil, sounding: false))
        let outOfRange = HomeChains.State(hasSpoken: true, showing: 9, sounding: true, typing: true, draft: .cleared)
        #expect(HomeChains.name(of: outOfRange, categories: ["Basics"]) == "Home, spoken, category 10 showing, sounding, typing, draft cleared")
        #expect(HomeChains.frames(from: [], categories: ["Basics"]) == nil)

        // `SettingsChains.kind(of:)` returns `.unexpected` when a hazard occurs
        // on `SettingsChains.root` or `SettingsChains.familySetup`.
        let rootHazard = ChainControl("surprise", Self.row(300), .speaks)
        let back = ChainControl(SettingsChains.back, Self.back, .navigates, leadsTo: SettingsChains.root)
        let chainOnRoot = Chain(
            start: .choosing(back, in: SettingsChains.familySetup),
            rule: .centre,
            pointer: .staysOnControl,
            steps: [
                ChainStep(state: SettingsChains.familySetup, control: back, asked: true),
                ChainStep(state: SettingsChains.root, control: rootHazard, asked: false),
            ],
            end: .hazard
        )
        #expect(SettingsChains.kind(of: chainOnRoot) == .unexpected)
        #expect(chainOnRoot.description.contains("surprise (speaks)"))
        let findings = ChainFinding.findings(in: [chainOnRoot])
        #expect(findings.count == 1)
        #expect(findings.first?.description.contains("surprise (speaks)") == true)
    }
}
