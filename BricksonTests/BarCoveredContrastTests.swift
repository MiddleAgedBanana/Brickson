import Foundation
import Testing

/// `BarCoveredContrast` lives with the UI tests and is compiled here too:
/// these tests drive no app, so they use Swift Testing rather than XCTest
/// (docs/DECISIONS.md, "Apple's current frameworks first").
struct BarCoveredContrastTests {
    /// The Move question as CI's iPad reported it on 2026-12-13: the
    /// navigation bar's foot at 200 points, its first place starting above
    /// it with its words under the bar, and the next place whole below.
    private static let barBottom: CGFloat = 200
    private static let firstPlace = CGRect(x: 16, y: 82, width: 1000, height: 121)
    private static let screen: [(name: String, frame: CGRect)] = [
        ("BackButton", CGRect(x: 10, y: 146, width: 44, height: 44)),
        ("libraryWayBack", CGRect(x: 16, y: -182, width: 1000, height: 78)),
        ("libraryMovePlace0", firstPlace),
        ("libraryMovePlace1", CGRect(x: 16, y: 219, width: 1000, height: 121)),
    ]

    // Finding nothing fails the first two; excusing any control, one
    // whole below the bar, one a point off, or one with no bar declared
    // fails the rest.
    @Test func onlyAPlaceOfThePersonsWordsUnderTheBarIsExcused() {
        #expect(BarCoveredContrast.excusedControl(frame: Self.firstPlace, among: Self.screen, barBottom: Self.barBottom)
            == "libraryMovePlace0")
        let justUnder = CGRect(x: 16, y: 199, width: 1000, height: 121)
        let touching: [(name: String, frame: CGRect)] = [("libraryMovePlace3", justUnder)]
        #expect(BarCoveredContrast.excusedControl(frame: justUnder, among: touching, barBottom: Self.barBottom)
            == "libraryMovePlace3")
        let below = Self.screen[3].frame
        #expect(BarCoveredContrast.excusedControl(frame: below, among: Self.screen, barBottom: Self.barBottom) == nil)
        let atTheFoot = CGRect(x: 16, y: 200, width: 1000, height: 121)
        let whole: [(name: String, frame: CGRect)] = [("libraryMovePlace3", atTheFoot)]
        #expect(BarCoveredContrast.excusedControl(frame: atTheFoot, among: whole, barBottom: Self.barBottom) == nil)
        for control in [Self.screen[0], Self.screen[1]] {
            #expect(BarCoveredContrast.excusedControl(frame: control.frame, among: Self.screen, barBottom: Self.barBottom)
                == nil)
        }
        let off = Self.firstPlace.offsetBy(dx: 0, dy: 1)
        #expect(BarCoveredContrast.excusedControl(frame: off, among: Self.screen, barBottom: Self.barBottom) == nil)
        #expect(BarCoveredContrast.excusedControl(frame: nil, among: Self.screen, barBottom: Self.barBottom) == nil)
        #expect(BarCoveredContrast.excusedControl(frame: Self.firstPlace, among: Self.screen, barBottom: nil) == nil)
    }

    /// The Move question as the Mac's iPhone simulator reported it on
    /// 2026-12-13: place 7 from 54.67 points down, its words under a bar
    /// whose foot is about 206 points down, and the flags place whole below
    /// it, 16 points lower as on CI's iPhone: the rule names no device.
    // A match only at the iPad's width fails the first; excusing a place
    // whole below the bar fails the second.
    @Test func aPlaceUnderTheBarIsMatchedOnAnIPhoneToo() {
        let barBottom: CGFloat = 206
        let underTheBar = CGRect(x: 16, y: 54.6667, width: 370, height: 296.3333)
        let screen: [(name: String, frame: CGRect)] = [
            ("libraryMovePlace7", underTheBar),
            ("libraryMovePlace8", CGRect(x: 16, y: 367, width: 370, height: 296.3333)),
        ]
        #expect(BarCoveredContrast.excusedControl(frame: underTheBar, among: screen, barBottom: barBottom)
            == "libraryMovePlace7")
        #expect(BarCoveredContrast.excusedControl(frame: screen[1].frame, among: screen, barBottom: barBottom) == nil)
    }
}
