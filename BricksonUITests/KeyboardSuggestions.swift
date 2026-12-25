import XCTest

// Apple's keyboard shows a bar of word suggestions above its keys, three
// buttons on a phone. On a simulator whose keyboard has never shown, those
// buttons can stay without words, and so without accessibility labels,
// for as long as that first showing lasts: two minutes and more on the
// Mac, and every audit of the screen then reports each empty button as an
// element with no description. Waiting changes nothing; the next showing
// of the keyboard has its words at once (docs/DECISIONS.md, "Tests",
// 2026-11-17). The bar is Apple's, not Brickson's.

extension XCTestCase {
    /// The words on the keyboard's suggestion buttons, leading to
    /// trailing, or nil when no suggestion bar shows. The bar is the
    /// element Apple labels "Typing Predictions" (in English, which every
    /// UI test runs in); an empty string is a button with no word.
    @MainActor
    func keyboardSuggestions(in app: XCUIApplication) throws -> [String]? {
        let bar = app.otherElements.matching(NSPredicate(format: "label == %@", "Typing Predictions")).firstMatch
        guard bar.exists else { return nil }
        return Self.buttonLabels(in: try bar.snapshot())
    }

    /// Waits until the keyboard's suggestion bar shows a word on every
    /// button, so that an audit of the screen meets the bar as people see
    /// it. If the bar has no words within `UIWait.response`, calls `showAgain`,
    /// which must put the keyboard away and bring it back on the same
    /// screen, then waits as long again. Fails, keeping a capture of the
    /// screen, if the bar still has no words: an audit then could report
    /// Apple's empty buttons, not Brickson's screen. Returns the
    /// words it saw, or no words when the keyboard shows no suggestion
    /// buttons for `observation` (Predictive Text turned off, say), where
    /// an audit meets none. `context` names the screen in the failure.
    @MainActor
    @discardableResult
    func waitForKeyboardSuggestions(
        in app: XCUIApplication,
        context: String,
        file: StaticString = #filePath,
        line: UInt = #line,
        showAgain: () -> Void
    ) -> [String] {
        for showing in ["first", "second"] {
            if showing == "second" {
                showAgain()
            }
            switch lookForKeyboardSuggestions(in: app) {
            case .words(let words):
                noteKeyboardSuggestions("\(context): \(words) on the \(showing) showing")
                return words
            case .noButtons(let seen):
                noteKeyboardSuggestions("\(context): \(seen) on the \(showing) showing, so none for an audit to meet")
                return []
            case .empty(let seen, let report):
                guard showing == "second" else {
                    noteKeyboardSuggestions("\(context): \(seen), so showing the keyboard again; \(report.description)")
                    continue
                }
                attachCapture(app, name: "Keyboard suggestions still empty, \(context)")
                XCTFail(
                    "The keyboard's suggestion bar on \(context) still had no words after the keyboard was shown "
                        + "again (last seen: \(seen)), so an audit could report Apple's empty suggestion buttons "
                        + "rather than this screen (docs/DECISIONS.md, \"Tests\", 2026-11-17); \(report.description)",
                    file: file, line: line
                )
            }
        }
        return []
    }

    /// Prints `line` as `KEYBOARD-SUGGESTIONS <line>` and keeps it in the
    /// test's results, so a passing run on CI also says which showing had
    /// the words.
    @MainActor
    private func noteKeyboardSuggestions(_ line: String) {
        print("KEYBOARD-SUGGESTIONS \(line)")
        let attachment = XCTAttachment(string: line)
        attachment.name = "KEYBOARD-SUGGESTIONS"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Looks at the suggestion bar for up to `response`: `.words` once every
    /// button has a word; `.noButtons` when a look that starts `observation`
    /// or more after the first still finds that none has shown, so one slow
    /// look never decides it; otherwise `.empty` with what the last look
    /// found.
    @MainActor
    private func lookForKeyboardSuggestions(in app: XCUIApplication) -> SuggestionLook {
        let clock = ContinuousClock()
        let start = clock.now
        let noneShown = Duration.seconds(UIWait.observation.limit(at: UIWait.scale))
        var buttonsShown = false
        var lastSeen = "nothing yet"
        var found: SuggestionLook?
        let report = look(.response) {
            let asked = clock.now
            do {
                let words = try keyboardSuggestions(in: app)
                if let words, !words.isEmpty {
                    buttonsShown = true
                    lastSeen = "\(words)"
                    if words.allSatisfy({ !$0.isEmpty }) { found = .words(words) }
                } else {
                    lastSeen = words == nil ? "no suggestion bar" : "a suggestion bar with no buttons"
                    if !buttonsShown, asked - start >= noneShown { found = .noButtons(lastSeen) }
                }
            } catch {
                lastSeen = "a suggestion bar that could not be read (\(error.localizedDescription))"
            }
            return found != nil
        }
        return found ?? .empty(lastSeen, report)
    }

    /// The labels of every button in `snapshot`, in the tree's order.
    @MainActor
    private static func buttonLabels(in snapshot: XCUIElementSnapshot) -> [String] {
        (snapshot.elementType == .button ? [snapshot.label] : []) + snapshot.children.flatMap { buttonLabels(in: $0) }
    }
}

/// What one look at the keyboard's suggestion bar found.
private enum SuggestionLook {
    /// Every suggestion button has a word.
    case words([String])
    /// No suggestion button showed: no bar, or a bar with no buttons.
    case noButtons(String)
    /// The time ran out before every button had a word, or before enough
    /// looks to say that none shows; and what the wait saw.
    case empty(String, UIWaitReport)
}
