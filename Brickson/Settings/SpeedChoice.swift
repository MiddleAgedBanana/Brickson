/// The speaking speeds Voice Settings offers, as fixed choices.
///
/// Each button sets one speed, even when a held look activates it again
/// (AGENTS.md, invariant 10). Declaration order is the order on screen.
/// Raw values are percentages. The stored preference remains a Float rate.
nonisolated enum SpeedChoice: Int, CaseIterable, Identifiable, Sendable {
    case percent60 = 60
    case percent70 = 70
    case percent80 = 80
    case percent90 = 90
    case normal = 100
    case percent110 = 110
    case percent120 = 120

    var id: Int { rawValue }

    /// The share of normal, for a localized percent format.
    var fraction: Double { Double(rawValue) / 100 }

    /// The synthesizer's rate for this speed, given its normal rate,
    /// rounded to the grid's precision.
    func rate(normal: Float) -> Float {
        (normal * Float(rawValue)).rounded() / 100
    }

    /// The choice the current rate is, if it is one of them.
    static func matching(_ rate: Float, normal: Float) -> SpeedChoice? {
        allCases.first { abs($0.rate(normal: normal) - rate) < 0.001 }
    }

    /// How fast the current rate is, as a share of normal, whatever it is.
    static func fraction(of rate: Float, normal: Float) -> Double {
        (Double(rate / normal) * 100).rounded() / 100
    }
}
