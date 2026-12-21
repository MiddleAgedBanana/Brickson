import SwiftUI

/// How long the app waits before acting on idleness: edit mode ending
/// itself, Settings returning to its start. Each idle timer asks for its
/// limit here, giving its real value and a short one, and reads it from the
/// environment (`\.appTimeouts`):
///
///     timeouts.limit(.seconds(120), short: .seconds(3))
///
/// Every build people install has the real limits. UI tests launch with
/// one of two others (`LaunchOptions`, read only in debug builds):
///
/// - `--short-timeouts` gives the short value, so a test of an idle timer
///   doesn't wait minutes for it.
/// - `--long-timeouts` makes every limit a day, for a test slower than the
///   short limits. Its pace is set by the machine it runs on, not by a
///   person: on CI, XCTest's looks at one screen have taken over a
///   minute, and a real limit then ran out part way through a test that
///   was not about it (docs/DECISIONS.md, "Tests").
///
/// One UI test keeps the real limits (docs/LESSONS.md, "Machine load
/// causes false failures"). Elapsed time is measured with
/// `ContinuousClock` (docs/LESSONS.md, "Timers use ContinuousClock").
nonisolated struct AppTimeouts: Equatable, Sendable {
    private enum Limits: Equatable, Sendable {
        case real, short, long
    }

    private let limits: Limits

    /// The real limits, in every build people install.
    static let standard = AppTimeouts(limits: .real)
    /// UI tests' short limits (`LaunchOptions`, `--short-timeouts`).
    static let short = AppTimeouts(limits: .short)
    /// UI tests' long limits (`LaunchOptions`, `--long-timeouts`):
    /// `longLimit` for every timer.
    static let long = AppTimeouts(limits: .long)

    /// Every idle limit under `--long-timeouts`: a day, longer than any
    /// UI test runs (a CI job stops at 90 minutes).
    static let longLimit: Duration = .seconds(24 * 60 * 60)

    func limit(_ standard: Duration, short: Duration) -> Duration {
        switch limits {
        case .real: standard
        case .short: short
        case .long: Self.longLimit
        }
    }
}

extension EnvironmentValues {
    /// This launch's idle limits; the real ones unless a UI test asked.
    @Entry var appTimeouts: AppTimeouts = .standard
}
