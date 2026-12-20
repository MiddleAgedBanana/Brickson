import Foundation
import Testing

/// `ColourEmojiContrast` lives with the UI tests and is compiled here too:
/// these tests drive no app, so they use Swift Testing rather than XCTest
/// (docs/DECISIONS.md, "Apple's current frameworks first").
struct ColourEmojiContrastTests {
    // Counting every character that can be an emoji (a digit, ©, a heart
    // with no variation selector) fails the text cases; missing flags,
    // keycaps, joined families or subdivision flags fails the others.
    @Test(arguments: [
        ("🇨🇦", true), ("👨‍👩‍👧‍👦", true), ("😀", true), ("❤️", true), ("1️⃣", true), ("🏴󠁧󠁢󠁥󠁮󠁧󠁿", true),
        ("1", false), ("©", false), ("❤", false), ("A", false), ("“", false), ("…", false), ("é", false),
    ] as [(Character, Bool)])
    func aCharacterIsInColourOnlyWhenDrawnAsEmoji(character: Character, inColour: Bool) {
        #expect(ColourEmojiContrast.drawsInColour(character) == inColour)
    }

    // Widening the names to any "libraryPhrase…" or "libraryMovePlace…"
    // control (the phrase field, a place with no number), to other
    // controls, or to digits other than 0 to 9 fails the false cases;
    // dropping one of the three kinds fails the true ones.
    @Test(arguments: [
        ("phraseTile", true), ("libraryPhrase0", true), ("libraryPhrase12", true), ("libraryMovePlace8", true),
        ("libraryPhrase", false), ("libraryMovePlace", false), ("libraryMovePlaceX", false),
        ("libraryPhraseField", false), ("libraryPhrase-1", false), ("libraryPhrase٣", false),
        ("phraseTile2", false), ("libraryWayBack", false), ("libraryCategory0", false), ("", false),
    ])
    func onlyThePersonsWordsControlsAreNamed(identifier: String, isPersonsWords: Bool) {
        #expect(ColourEmojiContrast.showsAPersonsWords(identifier) == isPersonsWords)
    }

    /// The Move question as CI's iPhone reported it on 2026-12-13: Apple
    /// named the flags place's words, an element with no identifier and
    /// the place's own frame.
    private static let flags = "Before “1.9🇨🇦🇨🇦🇨🇦…”"
    private static let flagsPlace = CGRect(x: 16, y: 486, width: 370, height: 296.3333)
    private static let screen: [(name: String, frame: CGRect)] = [
        ("libraryWayBack", CGRect(x: 16, y: 798.3333, width: 370, height: 60)),
        ("libraryMovePlace7", CGRect(x: 16, y: 173.6667, width: 370, height: 296.3333)),
        ("libraryMovePlace8", flagsPlace),
    ]

    // Matching by identifier alone (Apple gave none), by a frame further
    // than half a point off, or on any control fails the cases that must
    // find nothing; finding nothing at all fails the first.
    @Test func aFindingIsMatchedByItsFrameToAPlaceOfThePersonsWords() {
        #expect(ColourEmojiContrast.excusedControl(label: Self.flags, frame: Self.flagsPlace, among: Self.screen)
            == "libraryMovePlace8")
        let nearly = Self.flagsPlace.offsetBy(dx: 0, dy: 0.4)
        #expect(ColourEmojiContrast.excusedControl(label: Self.flags, frame: nearly, among: Self.screen)
            == "libraryMovePlace8")
        let off = Self.flagsPlace.offsetBy(dx: 0, dy: 1)
        #expect(ColourEmojiContrast.excusedControl(label: Self.flags, frame: off, among: Self.screen) == nil)
        // Each edge a point out on its own: a looser check of any one
        // edge fails its case.
        for edge in [
            CGRect(x: 15, y: 486, width: 371, height: 296.3333), CGRect(x: 16, y: 485, width: 370, height: 297.3333),
            CGRect(x: 16, y: 486, width: 371, height: 296.3333), CGRect(x: 16, y: 486, width: 370, height: 297.3333),
        ] {
            #expect(ColourEmojiContrast.excusedControl(label: Self.flags, frame: edge, among: Self.screen) == nil)
        }
        let wayBack = Self.screen[0].frame
        #expect(ColourEmojiContrast.excusedControl(label: Self.flags, frame: wayBack, among: Self.screen) == nil)
        #expect(ColourEmojiContrast.excusedControl(label: Self.flags, frame: nil, among: Self.screen) == nil)
        #expect(ColourEmojiContrast.excusedControl(label: Self.flags, frame: Self.flagsPlace, among: []) == nil)
    }

    /// The flags place as the Mac's iPad simulator reported it on
    /// 2026-12-13, with places 5 to 11 showing, beside the place above it
    /// 16 points higher, as on CI's iPad: the rule names no device.
    // A match only at the iPhone's width fails the first; excusing a place
    // of plain words fails the second.
    @Test func theFlagsPlaceIsMatchedOnAnIPadToo() {
        let flagsPlace = CGRect(x: 16, y: 714.5, width: 1000, height: 121.5)
        let screen: [(name: String, frame: CGRect)] = [
            ("libraryMovePlace7", CGRect(x: 16, y: 577, width: 1000, height: 121.5)),
            ("libraryMovePlace8", flagsPlace),
        ]
        #expect(ColourEmojiContrast.excusedControl(label: Self.flags, frame: flagsPlace, among: screen)
            == "libraryMovePlace8")
        let goodbye = "Before “Goodbye.”"
        #expect(ColourEmojiContrast.excusedControl(label: goodbye, frame: screen[0].frame, among: screen) == nil)
    }

    // Excusing a place whose words hold no colour emoji, or a finding with
    // no words, fails this.
    @Test func aFindingIsExcusedOnlyWhereThePersonsWordsHoldColourEmoji() {
        let plain = "Before “1.10 Read Read Read…”"
        #expect(ColourEmojiContrast.excusedControl(label: plain, frame: Self.flagsPlace, among: Self.screen) == nil)
        #expect(ColourEmojiContrast.excusedControl(label: "Before “1.10 1”", frame: Self.flagsPlace, among: Self.screen)
            == nil)
        #expect(ColourEmojiContrast.excusedControl(label: nil, frame: Self.flagsPlace, among: Self.screen) == nil)
        #expect(ColourEmojiContrast.excusedControl(label: "", frame: Self.flagsPlace, among: Self.screen) == nil)
        #expect(ColourEmojiContrast.excusedControl(label: "Hi 😀", frame: Self.flagsPlace, among: Self.screen)
            == "libraryMovePlace8")
    }
}
