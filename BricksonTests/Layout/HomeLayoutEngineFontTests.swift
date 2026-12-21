import SwiftUI
import Testing
@testable import Brickson

/// The layout engine against the real fonts: the text sizes
/// `HomeLayoutEngineTests` lays out with are the ones `LabelFont` measures,
/// and the widths and heights the engine never goes below hold the words
/// they are for, at the default text size, with Bold Text off and on
/// (AGENTS.md, *Words never break*). `StarterLabelFitTests` checks the
/// categories and the fixed controls at the narrowest widths.
struct HomeLayoutEngineFontTests {
    private let library: LibrarySnapshot

    init() throws {
        library = try StarterLibrary.bundled()
    }

    private var phrases: [String] {
        library.categories.flatMap(\.phrases).map(\.text)
    }

    private static let inset = HomeLayout.labelInset

    /// The Dynamic Type sizes `HomeLayoutEngineTests.textSizes` stands for,
    /// in its order.
    private static let dynamicTypeSizes: [DynamicTypeSize] = [.large, .xxxLarge, .accessibility1, .accessibility3, .accessibility5]

    /// Fails if a text size the pure tests lay out with is not one line of
    /// each label style as `LabelFont` measures it, so their windows,
    /// floors and keyboard checks would describe sizes no person uses.
    @Test(arguments: [false, true])
    func thePureTestsTextSizesAreTheRealOnes(boldText: Bool) {
        #expect(HomeLayoutEngineTests.textSizes.count == Self.dynamicTypeSizes.count)
        for ((name, plain), size) in zip(HomeLayoutEngineTests.textSizes, Self.dynamicTypeSizes) {
            var expected = plain
            expected.boldText = boldText
            #expect(HomeLayout.Text.measured(at: size, boldText: boldText) == expected, "\(name)")
        }
    }

    /// Fails if Phrases, Type or Again's slot (which shows Speak while
    /// typing) is too narrow for its word at the default size: the words
    /// the slot plan gives them (docs/DESIGN.md), in the quick controls'
    /// font, with the label inset.
    @Test(arguments: [false, true])
    func theNewControlsHoldTheirWords(boldText: Bool) {
        let minimum = HomeLayout.MinimumWidths.forBoldText(boldText)
        let words: [(String, CGFloat, CGFloat)] = [
            ("Phrases", minimum.phrases, HomeLayout.selectableSideInset),
            ("Type", minimum.type, HomeLayout.selectableSideInset),
            ("Again", minimum.again, Self.inset.horizontal),
            ("Speak", minimum.again, Self.inset.horizontal),
        ]
        for (word, width, sideInset) in words {
            let label = CGSize(width: width - 2 * sideInset, height: 10_000)
            StarterLabelFitTests.expectFits(word, .quickControl, in: label, "\(word)'s narrowest slot", boldText: boldText)
        }
    }

    /// Fails if camera fitting reports a valid layout but leaves a mode
    /// narrower than its real words at the actual selectable inset. A
    /// reserved input may instead report that it cannot fit; the fixture
    /// must not turn rejection into a requirement to shrink the words.
    @Test(arguments: [false, true])
    func cameraNarrowedModesHoldTheirWords(boldText: Bool) {
        let layout = HomeLayout(
            space: HomeReservedRegionTests.modeWordGapSpace(boldText: boldText),
            text: .measured(at: .large, boldText: boldText), modes: .phrasesAndTyping
        )
        if layout.controlsFit && layout.reservationIssues.isEmpty {
            for (slot, word) in [(HomeLayout.Slot.phrases, "Phrases"), (.type, "Type")] {
                let frame = layout.frame(slot)
                StarterLabelFitTests.expectFits(
                    word, .quickControl,
                    in: CGSize(
                        width: frame.width - 2 * HomeLayout.selectableSideInset,
                        height: frame.height - 2 * Self.inset.vertical
                    ),
                    "camera-narrowed mode", boldText: boldText
                )
            }
        }
    }

    /// Fails if `MinimumWidths.message` is too narrow for a starter phrase's
    /// widest word in the message font at the default size: the message
    /// would break the word.
    @Test(arguments: [false, true])
    func theMessageHoldsEveryStarterWord(boldText: Bool) {
        let width = HomeLayout.MinimumWidths.forBoldText(boldText).message
        for phrase in phrases {
            StarterLabelFitTests.expectFits(phrase, .message, in: CGSize(width: width, height: 10_000), "narrowest message", boldText: boldText)
        }
    }

    /// Fails if the message stops following the person's text size where
    /// its words fit, capped at a smaller size instead (Apple's audit
    /// reported that as "Dynamic Type font sizes are partially unsupported"
    /// on the first-run hint, in the narrower message Phrases and Type leave
    /// on a phone), may shrink below the default size, or sets a line wider
    /// than the message at the default size. Fails too if a word too wide
    /// even at the default size is no longer capped there. The hint, drawn
    /// as a message then and as a label now (`EmptyMessage`), stands in for
    /// a spoken message of its length.
    @Test(arguments: [false, true])
    func theMessageFollowsThePersonsTextSize(boldText: Bool) throws {
        let legibility: LegibilityWeight = boldText ? .bold : .regular
        let font = LabelFont.message.legible(legibility)
        // The message's width on CI's phone, with Phrases and Type beside it.
        let width: CGFloat = 217
        for size in DynamicTypeSize.allCases where size >= .large {
            let fit = font.messageFit(for: FirstRunHint.text, at: size, width: width)
            let lines = try #require(fit.lines, "\(size)")
            #expect(fit.cap == size, "\(size)")
            #expect(fit.smallestScale == font.pointSize(at: .large) / font.pointSize(at: size), "\(size)")
            #expect(lines.joined(separator: " ") == FirstRunHint.text, "\(size)")
            for line in lines {
                #expect(font.lineWidth(line, at: .large) <= width, "\(size): \(line)")
            }
        }
        #expect(font.messageFit(for: FirstRunHint.text, at: .accessibility5, width: width).smallestScale < 1)
        let tooWide = font.messageFit(for: "Supercalifragilisticexpialidocious", at: .accessibility3, width: width)
        #expect(tooWide == MessageFit(lines: nil, smallestScale: 1, cap: .large))
    }

    /// Fails if two lines of the message, the least its frame always holds,
    /// or the status line under them, draw taller than the engine keeps for
    /// them (two and one `LabelFont.lineHeight(at:)`), at any text size,
    /// with Bold Text off and on: they would spill into the gap above the
    /// safety row.
    @Test(arguments: [false, true])
    func theMessageAndStatusLinesFitTheirRegion(boldText: Bool) {
        let legibility: LegibilityWeight = boldText ? .bold : .regular
        for size in DynamicTypeSize.allCases where size >= .large {
            let text = HomeLayout.Text.measured(at: size, boldText: boldText)
            let message = Text(verbatim: " ")
                .font(LabelFont.message.legible(legibility).font)
                .lineLimit(2, reservesSpace: true)
                .dynamicTypeSize(size)
                .environment(\.legibilityWeight, legibility)
            let status = Text(verbatim: "Speaking")
                .font(LabelFont.status.legible(legibility).font)
                .dynamicTypeSize(size)
                .environment(\.legibilityWeight, legibility)
            let unbounded = CGSize(width: 10_000, height: 10_000)
            let messageHeight = UIHostingController(rootView: message).sizeThatFits(in: unbounded).height
            let statusHeight = UIHostingController(rootView: status).sizeThatFits(in: unbounded).height
            #expect(messageHeight <= 2 * text.messageLine, "message at \(size): draws \(messageHeight), has \(2 * text.messageLine)")
            #expect(statusHeight <= text.statusLine, "status line at \(size): draws \(statusHeight), has \(text.statusLine)")
        }
    }

    /// A request Home can make for its sizes: a profile and what its phrase
    /// area shows.
    private typealias Request = (profile: HomeLayout.Profile, phraseArea: HomeLayout.PhraseArea)

    /// Every request Home can make for its sizes: each profile with every
    /// category, and the late stage's with a rest board of six phrases
    /// and of eight (`ProfileChoice.requested`). A window that cannot hold
    /// the profile asked for takes a smaller one (`ProfileChoice.layout`).
    private static let requests: [Request] =
        HomeLayout.Profile.allCases.map { (profile: $0, phraseArea: HomeLayout.PhraseArea.everyCategory) }
            + [6, 8].map { (profile: HomeLayout.Profile.lateStage, phraseArea: HomeLayout.PhraseArea.restBoard(phrases: $0)) }

    /// A space Home's message can be in, the requests checked there, and
    /// whether it is one of the listed windows and spaces, whose cases are
    /// recorded and drawn by SwiftUI too.
    private typealias MessageSpace = (name: String, space: HomeLayout.Space, requests: [Request], listed: Bool)

    /// Where Home's message can be, with the requests checked there: every
    /// window people use (`HomeLayoutEngineTests.windows`) and the folding
    /// phone's recorded spaces, with its fold and camera
    /// (`HomeReservedRegionTests.recordedSpaces`), for every request; and
    /// every window from 320 to 1,432 points wide, every 4 points, at the
    /// heights `HomeLayoutEngineTests.everyLayout` sweeps, for touch, the
    /// profile every window can hold. The sweep asks for touch only, which
    /// keeps its 1,674 windows at twelve text sizes near the engine's own
    /// sweep in time; asking for every request there would take several
    /// times as long, since the larger profiles lay out each smaller one
    /// too (`ProfileChoice.layout`).
    private static var messageSpaces: [MessageSpace] {
        let listed: [MessageSpace] = HomeLayoutEngineTests.windows.map { (name: $0.name, space: $0.space, requests: Self.requests, listed: true) }
        let reserved: [MessageSpace] = HomeReservedRegionTests.recordedSpaces.map { (name: $0.name, space: $0.space, requests: Self.requests, listed: true) }
        var spaces = listed + reserved
        let touch: [Request] = [(profile: .touch, phraseArea: .everyCategory)]
        for height: CGFloat in [568, 667, 744, 874, 1032, 1376] {
            for width in stride(from: CGFloat(320), through: 1432, by: 4) {
                spaces.append((
                    name: "\(Int(width))×\(Int(height))",
                    space: HomeLayout.Space(size: CGSize(width: width, height: height)),
                    requests: touch, listed: false
                ))
            }
        }
        return spaces
    }

    /// Fails if a sentence Home shows in the message area before anything
    /// is spoken (`EmptyMessage`) cannot be drawn whole in the message's
    /// frame, in every space `messageSpaces` holds, at every text size,
    /// with Bold Text off and on. `FittedLabel` draws it at the person's
    /// size and steps down no further than the default, so at that
    /// smallest size its widest word must fit the width and its lines the
    /// height: by `LabelFont`'s measure everywhere, which is what
    /// `FittedLabel` fits by, and, in the listed windows and spaces at the
    /// default size, as SwiftUI draws it (`StarterLabelFitTests.expectFits`,
    /// which also pins SwiftUI's words to that measure). In the message's
    /// own style (`LabelFont.message`) it fails on iPhone 17 from one size
    /// above the default, where the frame (110 points at xLarge) is
    /// shorter than the hint's three lines (113), and on a 375 by 667
    /// phone already at the default size, where the frame holds two of
    /// its lines and each sentence takes three (both shown on the owner's
    /// Mac, 2026-12-21); so does a frame made shorter than they need.
    /// The cases of the listed windows and spaces are attached to the
    /// result, with the tightest case of all.
    @Test(arguments: [false, true])
    func homesOwnWordsFitTheMessageWhole(boldText: Bool) {
        let font = LabelFont.emptyMessage.legible(boldText ? .bold : .regular)
        let texts = DynamicTypeSize.allCases.map { (size: $0, text: HomeLayout.Text.measured(at: $0, boldText: boldText)) }
        // A sentence's lines and height depend only on the width and the
        // size, which many frames share: measured once for each.
        struct Measure { let lines: Int; let needs: CGFloat; let wordFits: Bool }
        var measured: [String: Measure] = [:]
        var faults: [String] = []
        var table = ["space\tasked for\tphrase area\ttext size\tmessage\tdrawn at\ttext\tlines\tneeds"]
        var tightest: (room: CGFloat, context: String)?
        var drawnChecked: Set<String> = []
        for place in Self.messageSpaces {
            for request in place.requests {
                for (size, text) in texts {
                    let layout = ProfileChoice.layout(
                        requested: request.profile, space: place.space, text: text,
                        modes: .phrasesAndTyping, phraseArea: request.phraseArea
                    )
                    let frame = layout.frame(.message)
                    let smallest = LabelFont.steps(downFrom: size).last ?? size
                    let context = "\(place.name), asked for \(request.profile), \(request.phraseArea), \(size), Bold Text \(boldText), message \(frame.size)"
                    for sentence in EmptyMessage.everyText {
                        let key = "\(sentence)|\(frame.width)|\(smallest)"
                        let measure: Measure
                        if let known = measured[key] {
                            measure = known
                        } else {
                            measure = Measure(
                                lines: font.lines(sentence, width: frame.width, at: smallest).count,
                                needs: font.textHeight(sentence, width: frame.width, at: smallest),
                                wordFits: font.widestWord(sentence, at: smallest) + WordFit.widthSlack <= frame.width
                            )
                            measured[key] = measure
                        }
                        if place.listed {
                            table.append(
                                "\(place.name)\t\(request.profile)\t\(request.phraseArea)\t\(size)\t\(frame.width)×\(frame.height)\t\(smallest)\t\(sentence)\t\(measure.lines)\t\(measure.needs)"
                            )
                        }
                        if !measure.wordFits {
                            faults.append("\"\(sentence)\" has a word wider than the message (\(context))")
                        }
                        let room = frame.height - measure.needs
                        if room < 0 {
                            faults.append("\"\(sentence)\" takes \(measure.lines) lines, \(measure.needs) points (\(context))")
                        }
                        if room < tightest?.room ?? .infinity {
                            tightest = (room, "\"\(sentence)\", \(measure.lines) lines, \(measure.needs) points (\(context))")
                        }
                        // SwiftUI's own drawing, once for each listed frame.
                        if place.listed, smallest == .large, drawnChecked.insert("\(frame.size) \(sentence)").inserted {
                            StarterLabelFitTests.expectFits(sentence, .emptyMessage, in: frame.size, context, boldText: boldText)
                        }
                    }
                }
            }
        }
        table.append("tightest\t\(tightest?.room ?? 0) points to spare\t\(tightest?.context ?? "")")
        Attachment.record(table.joined(separator: "\n"), named: "empty-message-fit-\(boldText ? "bold" : "regular").tsv")
        // Counts in the expectation: a failure prints what it compared.
        let count = faults.count
        #expect(count == 0, "first: \(faults.first ?? "")")
    }

    /// Fails if a starter phrase does not fit a tile at any of the floors
    /// the engine keeps (`HomeLayout.TileFloor`): at the narrowest width
    /// each floor applies to, in the lines its height holds, in the compact
    /// and the regular tile font. A wider tile at the same floor holds the
    /// same lines. Fails too if the narrowest tile of either font, the
    /// first floor's width, is too narrow for the widest word.
    @Test(arguments: [false, true])
    func everyStarterPhraseFitsEveryTileFloor(boldText: Bool) {
        #expect(HomeLayout.compactTile.minimumWidth == HomeLayout.TileFloor.compact.first?.width)
        #expect(HomeLayout.compactTile.boldMinimumWidth == HomeLayout.TileFloor.compact.first?.boldWidth)
        #expect(HomeLayout.regularTile.minimumWidth == HomeLayout.TileFloor.regular.first?.width)
        #expect(HomeLayout.regularTile.boldMinimumWidth == HomeLayout.TileFloor.regular.first?.boldWidth)
        let fonts: [(LabelFont, [HomeLayout.TileFloor], String)] = [
            (.compactTile, HomeLayout.TileFloor.compact, "compact"),
            (.regularTile, HomeLayout.TileFloor.regular, "regular"),
        ]
        for (font, floors, name) in fonts {
            for floor in floors {
                let width = boldText ? floor.boldWidth : floor.width
                let label = CGSize(width: width - 2 * Self.inset.horizontal, height: floor.height - 2 * Self.inset.vertical)
                for phrase in phrases {
                    StarterLabelFitTests.expectFits(phrase, font, in: label, "\(name) tile \(width) by \(floor.height)", boldText: boldText)
                }
            }
        }
    }

    /// Fails if "Get Attention" does not fit one line at its one-line
    /// width and the touch floor (two lines are too tall for it), or two
    /// lines at its narrowest width and the height the engine gives it
    /// there (`HomeLayout.twoLineQuickControlHeight`).
    @Test(arguments: [false, true])
    func getAttentionHoldsItsWordsOnOneLineOrTwo(boldText: Bool) {
        let minimum = HomeLayout.MinimumWidths.forBoldText(boldText)
        let words = HomeControlNames.getAttention.visible
        let floor = HomeLayout.Profile.touch.floor
        let oneLine = CGSize(width: minimum.getAttentionOneLine - 2 * Self.inset.horizontal, height: floor - 2 * Self.inset.vertical)
        StarterLabelFitTests.expectFits(words, .quickControl, in: oneLine, "Get Attention on one line", boldText: boldText)
        let twoLines = CGSize(
            width: minimum.getAttention - 2 * Self.inset.horizontal,
            height: HomeLayout.twoLineQuickControlHeight - 2 * Self.inset.vertical
        )
        StarterLabelFitTests.expectFits(words, .quickControl, in: twoLines, "Get Attention on two lines", boldText: boldText)
    }

    /// Fails if the controls stop being sized for the starter library's
    /// largest category, or the categories region for its everyday
    /// categories.
    @Test func theReferenceGridIsTheStarterLibrarysLargestCategory() {
        let largest = library.categories.map(\.phrases.count).max() ?? 0
        #expect(largest == HomeLayout.referencePhraseCount)
        #expect(library.categories.filter { !$0.isEmergency }.count == HomeLayout.categoryCapacity)
    }

    // MARK: LabelFont lineChoice, choice, Weight and TextStyle branches

    /// `LabelFont.lineChoice(for:systemImage:steps:width:)` keeps the icon when
    /// it fits at the first step, drops the decorative icon before shrinking
    /// words when the word fits without the icon at step 0, steps down to a
    /// smaller `DynamicTypeSize` when the word alone is too wide at step 0,
    /// and returns a sensible fallback when `steps` is empty.
    @Test func lineChoiceDropsIconBeforeShrinkingAndStepsDownWhenNeeded() {
        let font = LabelFont.category
        let steps = LabelFont.steps(downFrom: .accessibility3)
        let word = "Settings"
        let icon = "gearshape.fill"

        let wordAtTop = font.lineWidth(word, at: .accessibility3)
        let iconAtTop = font.iconAdvance(icon, at: .accessibility3)

        let wideEnoughForBoth = font.lineChoice(
            for: word, systemImage: icon, steps: steps, width: wordAtTop + iconAtTop + WordFit.widthSlack
        )
        #expect(wideEnoughForBoth == WordFit.Choice(step: 0, showsIcon: true))

        let wideEnoughForWordOnly = font.lineChoice(
            for: word, systemImage: icon, steps: steps, width: wordAtTop + WordFit.widthSlack
        )
        #expect(wideEnoughForWordOnly == WordFit.Choice(step: 0, showsIcon: false))

        let wordAtLarge = font.lineWidth(word, at: .large)
        let steppedDown = font.lineChoice(
            for: word, systemImage: icon, steps: steps, width: wordAtLarge + WordFit.widthSlack
        )
        #expect(steppedDown.step > 0)
        #expect(steppedDown.step < steps.count)
        #expect(!steppedDown.showsIcon)

        let tooNarrowEvenAtLarge = font.lineChoice(
            for: word, systemImage: icon, steps: steps, width: wordAtLarge - 5
        )
        #expect(tooNarrowEvenAtLarge == WordFit.Choice(step: steps.count - 1, showsIcon: false))

        let emptySteps = font.lineChoice(for: word, systemImage: icon, steps: [], width: 200)
        #expect(emptySteps == WordFit.Choice(step: 0, showsIcon: false))
    }

    /// `LabelFont.choice(for:systemImage:steps:size:)` drops the decorative
    /// icon at step 0 when keeping the icon forces an extra wrapped line that
    /// exceeds the available height, while the words without the icon fit on
    /// fewer lines at that same text size.
    @Test func choiceDropsIconBeforeShrinkingWhenIconWrappingExceedsHeight() {
        let font = LabelFont.category
        let steps = LabelFont.steps(downFrom: .accessibility2)
        let text = "Everyday Words"
        let icon = "star.fill"
        let topSize = DynamicTypeSize.accessibility2

        let oneLineWidth = font.lineWidth(text, at: topSize)
        let iconAdvance = font.iconAdvance(icon, at: topSize)
        let oneLineHeight = font.lineHeight(at: topSize)

        // Width holds `text` on 1 line without the icon, but with `iconAdvance`
        // subtracted it wraps to 2 lines, exceeding `oneLineHeight + 1`.
        let box = CGSize(width: oneLineWidth + WordFit.widthSlack, height: oneLineHeight + 1)
        #expect(oneLineWidth + iconAdvance > box.width)

        let chosen = font.choice(for: text, systemImage: icon, steps: steps, size: box)
        #expect(chosen == WordFit.Choice(step: 0, showsIcon: false))

        let emptySteps = font.choice(for: text, systemImage: icon, steps: [], size: box)
        #expect(emptySteps == WordFit.Choice(step: 0, showsIcon: false))
    }

    /// Every `Font.TextStyle` case and `LabelFont.Weight` case resolves a
    /// valid `UIFont` and SwiftUI `Font` with positive point size and line
    /// height across Bold Text off and on.
    @Test func everyTextStyleAndWeightResolvesPositiveMetrics() {
        let styles: [Font.TextStyle] = [
            .largeTitle, .title, .title2, .title3, .headline, .subheadline,
            .body, .callout, .footnote, .caption, .caption2,
        ]
        for style in styles {
            for weight in [LabelFont.Weight.regular, .semibold] {
                for bold in [false, true] {
                    let labelFont = LabelFont(textStyle: style, weight: weight, boldText: bold)
                    #expect(labelFont.pointSize(at: .large) > 0)
                    #expect(labelFont.lineHeight(at: .large) >= labelFont.pointSize(at: .large))
                }
            }
        }
    }
}
