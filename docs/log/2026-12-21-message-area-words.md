# Home's message area shows its words whole

*2026-12-21. Pull request #156 (`claude/project-thread-y01q4m`). The
thread "Fix the cut-off hint on Home", a cloud session that cannot build
or run the app.*

## What changed and why

On a first launch on an iPhone, the line that tells a family where setup
is ("Family: help with setting up is in Settings.") showed without its
last word, so the family was not told where to go. A check on the
owner's Mac on 2026-12-21 (iPhone 17 simulator, default text size) found
it.

The cause, from the code (`MessageText` in `Brickson/Home/HomeView.swift`):
the message area showed its words in a window two lines tall, at the top
of the frame the layout engine keeps for the message. Phrases and Type
beside the message make that frame taller than two lines (228 by 113
points on iPhone 17 at the default size), and the hint, in the message's
style, takes three lines there, so "Settings." sat under the window,
scrolled out of sight. A spoken message of three lines was cut the same
way. On a 375 by 667 phone the frame itself holds only two lines of the
message's style at the default size, and both of Home's own sentences
take three.

What a person now sees:

- **A spoken message fills its frame:** as many lines as the frame
  holds, then it scrolls, as the typing field already did. The frame
  still comes from the window, profile and text size, so nothing moves.
- **Home's own words are drawn whole, like a label:** the hint and the
  placeholder ("Choose a phrase to speak it.") are fitted by
  `FittedLabel` at the top of the message's frame, in the headline style
  (the categories' style, 17 points at the default size) instead of the
  message's title style (28 points). The headline is the largest of
  Apple's styles that holds both sentences in every message frame
  measured (below); the wording is unchanged. One style in every
  window, so the words grow with the person's text size in all but two
  of the cases measured (below): the message's style where it fits
  would make the hint smaller as the text size goes up on the
  commonest phones (docs/DECISIONS.md, "Home's own words in the message
  area").

Follows docs/DECISIONS.md, "Home's own words in the message area" (new)
and the updated *Messages shrink only for their widest word* in "Home
version 0 is a stand-in". The work file is
[`docs/work/message-area-words.md`](../work/message-area-words.md).

## Commits

- `320b60f` Plan how Home's message area shows its words whole (the work
  file).
- `d0df41d` Show Home's own words whole in the message area (the fix and
  its tests).
- `5326e28` Record why Home's own words are drawn whole in the message
  area (this record, the decision and the handoff's lines).
- `47c6a1d` Test a spoken message's lines and fit Home's own words on
  more windows (after the report-only check before opening, the
  verifier, found both gaps).
- `6db23ae` Check where Home's own words start and record the Mac
  check: the owner's Mac check of `47c6a1d` and CI's results for it;
  why one style, not the message's where it fits; the first review
  round (Copilot: nothing checked that the hint starts at the message
  area's top leading corner, so a check that it does; cubic: the
  status-line gap marked as a prediction in the decision, this list's
  hash; CodeRabbit and Codex found nothing); and the comments that said
  where the message's style fails.
- `811a383` Name the two cases where Home's own words step down, and
  say what ran: the second review round (cubic: the two cases where the
  headline steps down as the text size rises, named; what this session
  did not build or run, said exactly).
- `16f5e39` The merge of `main` at `5db62bd` (#155 and #153), whose
  state line in docs/HANDOFF.md conflicted with this pull request's:
  resolved with `main`'s wording, the two merges added to it, and the
  list of open pull requests corrected.
- `58a345c` Move the review history from the work file to the log
  (cubic, on `811a383`): the work file keeps only decisions.
- The commit that adds this line: Codex's review, run on the owner's
  Mac after the pull request opened, found that no test reads the
  placeholder drawn; the setup test in `HomeSizesTests` now does, at
  AX5, through one check shared with the hint's (`assertDrawnWhole`).

## Verified

- In this cloud session: `scripts/test-docs.py`, `test-hooks.py`,
  `test-privacy.py`, `test-forbidden-code.py`, `test-runner.py`,
  `test-site.py` and `test-select-xcode.py` pass, and so do
  `scripts/forbidden-code.py` and `scripts/privacy-check.py --outgoing
  --no-list` and, once pushed, `--commits origin/main..HEAD --no-list`
  (no private list here). `test-agent-bridge.py` fails three
  parts of `test_a_codex_job_runs_a_clean_copy_of_the_guard`, the same
  three on `main` (`0cf04d1`) in this session: it checks that the
  guard's copy cannot be written, and this session runs as root, which
  can write any file. CI runs it as an ordinary user.
- The frames: the layout engine's own Swift files (Swift 6.4.2 on Linux)
  gave the message frame for every window in `HomeLayoutEngineTests`,
  every request Home can make there, every text size from the default to
  AX5 and Bold Text off and on (4,788 cases). The lines: SF Pro's shapes
  through HarfBuzz, at the weights `LabelFont` measures, with
  `LabelFont`'s line heights.
  Title 1 fails 802 cases, title 2 126, title 3 84 and headline none.
  Measured the same way for the headline on the folding phone's six
  recorded spaces and on every window from 320 to 1,432 points wide,
  every 4 points, at six heights from 568 to 1,376, for every request, at
  all twelve text sizes, Bold Text off and on: no case fails, and the
  tightest leave 3 points (three lines in 73). The message's style where
  it fits and the headline elsewhere, measured on the same 4,788 cases,
  never fails but makes the hint smaller as the text size goes up in 101
  of them (28 points to 19 on iPhone 17 one size up). The headline alone
  does so in 2: on the largest iPhone, in one late-stage request, the
  hint without Bold Text and the placeholder with it are drawn at 33
  points at AX3 and step down to 28 at AX4, where the frame is
  shorter; never below the default size. These are measurements outside
  Xcode; the owner's Mac matched
  them wherever both measured the same frame (iPhone 17: 110 and 101
  points at xLarge and AX1; the small phone: 73 at the default size).
- The unit test's new code compiled and ran with Swift 6.4.2 on Linux
  (debug, with stand-ins for UIKit's text measure and the test's
  helpers): about 3 seconds for each Bold Text setting there, nearly all
  of it laying out the sweep's windows. Nothing else here was compiled.
- **The owner's Mac, 2026-12-21** (report only): `47c6a1d` against
  `main` (`0cf04d1`), in worktrees, Xcode 27.3, iOS 27.3 simulators (CI
  tests on iOS 27.2).
  - `HomeSizesTests.testTheLargerSizesPassTheAuditAndDrawTheirWordsWhole`
    and `HomeLayoutTests.testASpokenMessageShowsEveryLineItsFrameHolds`,
    with `main`'s app and the branch's three UI test files: on iPhone 17
    both fail on `main` ("Settings" not drawn at the default size, light
    and dark; at AX5 only "Family: help with"; "questions" not drawn
    after speaking); on iPad Pro 13-inch (M5) the first fails at AX5
    ("Settings" not drawn) and the second passes. On the branch all four
    runs pass, the accessibility audit included.
  - `homesOwnWordsFitTheMessageWhole(boldText:)` passes on the branch
    (4.5 seconds for each setting), and fails with `.title` in place of
    `.headline` in `LabelFont.emptyMessage`: 41 failures without Bold
    Text and 57 with it. The first is iPhone 17 at AX1 (SwiftUI draws
    the hint 101.5 points tall in a 101-point frame); by `LabelFont`'s
    measure the first is iPhone 17 at xLarge (113 points in 110); and it
    fails on a 375 by 667 phone at the default size for both sentences.
    The comments that named only the small phone now say both.
  - The whole unit suite on the branch: 1,286 tests, 0 failed, the
    known skip and 13 expected failures; the String Catalog unchanged.
  - Screenshots of a first launch on a 375 by 667 iPhone and the
    largest iPhone, default size and AX5, light and dark, and the small
    phone with Bold Text: every word of the hint shows on the branch;
    on `main` it is cut short in every one (on the small phone at AX5 a
    third line is cut through its letters). Between `main` and the
    branch only the hint's pixels change; every control is where it was.
- **The owner's Mac, 2026-12-22** (report only): the placeholder's check,
  as the commit that adds this line holds it apart from a comment, on
  `58a345c` against `main` (`5db62bd`), in worktrees, Xcode 27.3, iOS
  27.3 simulators.
  - `HomeSizesTests.testHomeIsLargestUntilAnsweredAndTouchsOnceTouchIsChosen`,
    with `main`'s app and the branch's three UI test files, fails on
    iPhone 17 at that check only: "to", "speak" and "it" are not drawn,
    "Choose", "a" and "phrase" are. On the branch it passes there (19.9
    seconds) and on iPad Pro 13-inch (M5) (24.0 seconds).
  - `testTheLargerSizesPassTheAuditAndDrawTheirWordsWhole`, whose checks
    moved into the shared `assertDrawnWhole`, passes on the branch on
    both.
  - Screenshots of the placeholder at AX5 on iPhone 17: "Choose" and "a
    phrase" on `main`; "Choose a", "phrase to" and "speak it." on the
    branch, in smaller letters, from the same top leading corner. Every
    control has the same frame in both.
- **CI on `47c6a1d`:** every job passed (all six UI test parts, the unit
  tests on iOS 27.2: 1,286 tests, 0 failed, the known skip and 13
  expected failures). `homesOwnWordsFitTheMessageWhole` took about 12
  seconds for each Bold Text setting there; the longest unit tests take
  30 to 75.
- **CI on `6db23ae`:** every job passed, the placement check included
  (`HomeSizesTests` in UI part 1 on the iPhone and the iPad). **On
  `811a383`:** every job passed.
- **CI on `58a345c`:** red, with no test failed. The unit tests, the
  iPhone's parts 1 and 2 and the iPad's parts 1 and 3 passed; two jobs
  did not finish:
  - The iPhone's part 3 ran no test: the check before the tests
    (`scripts/simulator-load.py`) could not confirm that the simulator's
    processes were back at normal priority, new ones still appearing
    after 5 passes, and stops the job by design.
  - The iPad's part 2 was stopped at its 90-minute limit with 23 tests
    passed, none failed and one running. One of them,
    `LibraryTests.testAPhraseIsAddedChangedMovedAndDeleted`, took 2,925
    seconds: from its tap on Back after typing and saving a phrase, 48
    of XCTest's waits for the app's animations ran out at 60 seconds
    ("App animations complete notification not received"), the stall
    [`2026-11-13-ipad-ui-test-stall.md`](2026-11-13-ipad-ui-test-stall.md)
    describes, here with UIKit's animations off. The app was idle
    meanwhile. In 15 earlier runs that passed (2026-12-19 to 12-22,
    three of them this branch's, with the same Home code), the test took
    38 to 66 seconds and no iPad part shows such a wait. This change adds
    no animation and does not touch the Library. A separate
    investigation the same day read the 529 UI test result bundles
    GitHub still kept from 2026-12-08 to 12-22 and found the wait in this
    one only. It points to XCTest, not the app: XCTest counts the
    animations under way inside the app, and the count stuck above zero
    after Back was tapped with the keyboard still up. That the
    keyboard's own closing animation is the one miscounted is likely,
    from the timing and from other projects' reports, and not seen in
    this app's build. Its fix, in the tests only, is a pull request of
    its own.
- **Codex's review** (gpt-6.2-sol at xhigh effort, read-only), run on
  the owner's Mac through `scripts/agent-bridge.py codex-review --base
  origin/main` at `58a345c`, `main` at `5db62bd`, after the pull request
  opened (this session has no Codex CLI): it finished, with one finding
  (P2): the placeholder Home shows once Family Setup has been opened had
  no check that its words are drawn, only that it is in the
  accessibility tree (`SettingsOnHomeTests`) and fits by measure (the
  unit test). Verified against the code and fixed in the commit that
  adds this line.

New tests, and what would make each fail:

- `HomeLayoutEngineFontTests.homesOwnWordsFitTheMessageWhole` fits both
  sentences in the message's frame at all twelve text sizes, Bold Text
  off and on: on every window `HomeLayoutEngineTests` lists and the
  folding phone's recorded spaces (`HomeReservedRegionTests`) for every
  request, by `LabelFont`'s measure and as SwiftUI draws them; and on
  every window from 320 to 1,432 points wide for touch, by `LabelFont`'s
  measure. It fails if Home's own words are drawn in the message's style
  again (on iPhone 17 from one size above the default, and on a 375 by
  667 phone at the default size), or if the engine's message frame
  shrinks under them.
- `HomeLayoutTests.testASpokenMessageShowsEveryLineItsFrameHolds` speaks
  "Please ask me yes or no questions." at the default size and reads the
  words drawn in the message area. On CI's iPhone the phrase takes three
  lines of the message's width; with the old two-line window,
  "questions." is not drawn and the test fails there (the owner's Mac).
  On the iPad the phrase takes fewer lines, so it passes either way.
- `HomeSizesTests.testTheLargerSizesPassTheAuditAndDrawTheirWordsWhole`
  now also reads the words drawn in the message area on a first launch
  (`RenderedWords`) and fails unless every word of the hint shows. With
  the old two-line window it fails on the iPhone at the default size and
  AX5, and on the iPad at AX5 (the owner's Mac). It also fails unless
  the hint's line starts at the message area's top leading corner,
  within 2 points: centred, it would start about 35 points lower on
  CI's iPhone and 70 on its iPad at the default size, and 11 and 8 at
  AX5 (from CI's frames for `47c6a1d`; the check passed on CI for
  `6db23ae`).
- `HomeSizesTests.testHomeIsLargestUntilAnsweredAndTouchsOnceTouchIsChosen`
  now also launches again at AX5, keeping the storage in which Family
  Setup was opened, and fails unless the placeholder ("Choose a phrase
  to speak it.") starts at the message area's top leading corner and
  every word of it is drawn there. With the old two-line window it fails
  on iPhone 17, where only "Choose" and "a phrase" are drawn (the
  owner's Mac). At the default size the placeholder takes two lines on
  CI's iPhone and the old window showed it whole, by measure, so the
  check is at AX5. It was not run with the old window on an iPad.

## Not verified

- The app was not built, and none of its tests ran, in this cloud
  session: only the unit test's new code, with stand-ins, on Linux
  (above). CI on the pull request and the owner's Mac (above) are the
  builds. The Mac ran `47c6a1d` and, on 2026-12-22, only the two tests
  above on `58a345c`, not the whole suites.
- How the hint looks in the headline style is the owner's to judge, from
  the screenshots: smaller than a spoken message everywhere, and on a
  13-inch iPad at the default size smaller than before, where the
  message's style already fitted.
- Nothing was checked on a real device: a simulator shows nothing about
  gaze comfort or dwell over the message area.

## Follow-ups

- **A status sentence wider than its line** (docs/HANDOFF.md, *Known
  gaps*): on a 375 by 667 phone with Display Zoom the status line is 156
  points wide (150 with Bold Text), narrower than "Message not restored"
  at the default size (156 points, 169 with Bold Text) and "Character
  not added" with Bold Text (160), so `FittedLine` wraps it and the line
  is drawn two lines tall where the engine keeps one. Every word still
  shows; a different cause from this change's. Owner: the next thread on
  Home's layout.
- Pull request #137 (marking the word being spoken) rewrites
  `MessageText` around the same two-line window; whichever merges second
  takes the other's change in.
