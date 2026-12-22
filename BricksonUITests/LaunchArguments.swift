// What `launchedApp` asks the app for, as plain values and one plain list
// of launch arguments. Compiled into the unit tests too, where
// `LaunchArgumentsTests` reads the list with the app's own parser
// (`LaunchOptions.parse`), so every option `launchedApp` itself passes is
// one the app understands.

/// Dynamic Type sizes the UI tests launch at, by UIKit's names for them.
nonisolated enum UITestTextSize: String, CaseIterable, Sendable {
    /// The system's default size.
    case large = "UICTContentSizeCategoryL"
    /// The largest size without Larger Accessibility Sizes turned on.
    case xxxLarge = "UICTContentSizeCategoryXXXL"
    case ax1 = "UICTContentSizeCategoryAccessibilityM"
    case ax3 = "UICTContentSizeCategoryAccessibilityXL"
    /// The largest size of all.
    case ax5 = "UICTContentSizeCategoryAccessibilityXXXL"

    /// How failure messages and capture names say it.
    var name: String {
        switch self {
        case .large: "default text"
        case .xxxLarge: "xxxLarge text"
        case .ax1: "AX1 text"
        case .ax3: "AX3 text"
        case .ax5: "AX5 text"
        }
    }
}

/// A debug launch preference, independently checked against rendered pixels.
nonisolated enum UITestAppearance: String, Sendable {
    case light
    case dark
}

/// Home's sizes (`ProfileChoice` in the app). Tests written for touch's
/// sizes ask for them; `fromTheAnswer` has Family Setup's answer decide,
/// the largest until anyone answers, even where the owner's switch holds
/// the sizes; `asShipped` asks for nothing, as a person's launch does.
nonisolated enum UITestSizes: String, Sendable {
    case touch
    case switchControl = "switch-control"
    case headTracking = "head-tracking"
    case eyeTracking = "eye-tracking"
    case fromTheAnswer = "from-answer"
    case asShipped
}

/// Where the launched app keeps what it saves (`LaunchOptions` in the app).
nonisolated enum UITestStorage: Sendable {
    /// Test-only storage, erased first: the starter phrases, no saved
    /// settings, no draft. Never the person's own data.
    case fresh
    /// The same test-only storage, keeping what an earlier launch in this
    /// test saved, to check that something survives a relaunch.
    case kept
}

/// Which idle limits the launched app uses (`AppTimeouts` in the app).
/// Settings' idle reset is right for people, but a test's pace is set by
/// the machine it runs on: on CI's busiest runs, XCTest's looks at one
/// screen have taken over a minute, and Settings went back to its first
/// screen part way through tests that were not about it
/// (docs/DECISIONS.md, "Tests").
nonisolated enum UITestIdleLimits: Sendable {
    /// Three seconds (`--short-timeouts`): for a test of an idle timer, and
    /// for a quick test that never stops in Settings.
    case short
    /// The limits people get, 90 seconds in Settings: for the one test
    /// that keeps them (docs/LESSONS.md, "Machine load causes false
    /// failures").
    case real
    /// A day (`--long-timeouts`): for a test slower than the short limits,
    /// so no idle reset lands part way through it, however slow the
    /// machine.
    case long
}

nonisolated enum UITestLaunch {
    /// The launch arguments for a UI test's launch of the app, in the
    /// app's own words (`LaunchOptions`), then the system's for text size
    /// and language, then the test's own `extra` arguments.
    ///
    /// UIKit's animations are off unless `keepsUIKitAnimations` is true:
    /// after each action XCTest waits for the app's UIKit animations to
    /// finish, and on GitHub's iPad simulators that wait stopped being
    /// answered as the keyboard went, after which every wait in the launch
    /// ran for a full minute (docs/DECISIONS.md, "Tests").
    ///
    /// Every launch draws a new text size first thing
    /// (`--text-size-redraw=first`): Apple's text-size checks wait a fixed
    /// time at each size and then measure what is drawn, and on a busy Mac
    /// the app was sometimes still waiting for its turn, so a size was
    /// skipped and every text reported (docs/DECISIONS.md, "Tests").
    static func arguments(
        textSize: UITestTextSize,
        appearance: UITestAppearance,
        storage: UITestStorage,
        sizes: UITestSizes,
        idleLimits: UITestIdleLimits,
        keepsUIKitAnimations: Bool,
        extra: [String]
    ) -> [String] {
        var arguments = [storage == .fresh ? "--fresh-test-storage" : "--test-storage"]
        switch idleLimits {
        case .short: arguments.append("--short-timeouts")
        case .real: break
        case .long: arguments.append("--long-timeouts")
        }
        if sizes != .asShipped {
            arguments.append("--home-profile=\(sizes.rawValue)")
        }
        if !keepsUIKitAnimations {
            arguments.append("--uikit-animations=off")
        }
        arguments.append("--text-size-redraw=first")
        arguments.append("--appearance=\(appearance.rawValue)")
        arguments += ["-UIPreferredContentSizeCategoryName", textSize.rawValue]
        // Tests find controls by their English labels.
        arguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        return arguments + extra
    }
}
