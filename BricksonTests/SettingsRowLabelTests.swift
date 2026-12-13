import SwiftUI
import Testing
@testable import Brickson

/// The room a Settings row's words keep inside the row
/// (`SettingsMetrics.wordsRoom(at:)`): at the standard text sizes, enough
/// that an icon beside the first line of words that fill a row clears the
/// rows' one corner; at the accessibility sizes none, where the system
/// leaves room by itself, so no row there grows (docs/DECISIONS.md,
/// "Concentric corners"). `LibraryTests` measures the icons against the
/// corner on CI's simulators.
struct SettingsRowLabelTests {
    private static let standardSizes: [DynamicTypeSize] = [.xSmall, .small, .medium, .large, .xLarge, .xxLarge, .xxxLarge]
    private static let accessibilitySizes: [DynamicTypeSize] = [
        .accessibility1, .accessibility2, .accessibility3, .accessibility4, .accessibility5,
    ]

    /// Fails if a standard size loses the room or takes more than the
    /// corner needs, or an accessibility size gains it.
    @Test func wordsKeepRoomOnlyAtTheStandardSizes() {
        #expect(Set(Self.standardSizes + Self.accessibilitySizes) == Set(DynamicTypeSize.allCases))
        for size in Self.standardSizes {
            #expect(SettingsMetrics.wordsRoom(at: size) == Spacing.xxSmall, "\(size)")
        }
        for size in Self.accessibilitySizes {
            #expect(SettingsMetrics.wordsRoom(at: size) == 0, "\(size)")
        }
    }

    /// Fails if the room makes a row of one line taller than the least
    /// height at a standard size, at a phone's narrowest Settings width
    /// and a tablet's: such a row looks as it did, the system's capsule.
    @Test func aRowOfOneLineKeepsItsLeastHeight() {
        let label = SettingsRowLabel(text: Text(verbatim: "Leave It Here"), systemImage: "arrow.uturn.backward")
        for width in [288.0, 700] {
            for size in Self.standardSizes {
                let sized = label
                    .frame(width: width)
                    .fixedSize(horizontal: false, vertical: true)
                    .dynamicTypeSize(size)
                let height = UIHostingController(rootView: sized).sizeThatFits(in: CGSize(width: width, height: 100_000)).height
                #expect(abs(height - SettingsMetrics.rowHeight) <= 0.5, "\(width) wide at \(size): \(height)")
            }
        }
    }
}
