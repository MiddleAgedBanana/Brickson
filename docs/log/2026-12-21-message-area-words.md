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
  measured (below); the wording is unchanged.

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
- The commit that tests a spoken message's lines on Home and widens the
  unit test to the folding phone and a sweep of windows, after the
  report-only check before opening (the verifier).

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
  tightest leave 3 points (three lines in 73). These are measurements
  outside Xcode: predictions until CI and a Mac run show them.
- The unit test's new code compiled and ran with Swift 6.4.2 on Linux
  (debug, with stand-ins for UIKit's text measure and the test's
  helpers): about 3 seconds for each Bold Text setting there, nearly all
  of it laying out the sweep's windows. Nothing else here was compiled.

New tests, and what would make each fail:

- `HomeLayoutEngineFontTests.homesOwnWordsFitTheMessageWhole` fits both
  sentences in the message's frame at all twelve text sizes, Bold Text
  off and on: on every window `HomeLayoutEngineTests` lists and the
  folding phone's recorded spaces (`HomeReservedRegionTests`) for every
  request, by `LabelFont`'s measure and as SwiftUI draws them; and on
  every window from 320 to 1,432 points wide for touch, by `LabelFont`'s
  measure. It fails if Home's own words are drawn in the message's style
  again (on a 375 by 667 phone at the default size), or if the engine's
  message frame shrinks under them.
- `HomeLayoutTests.testASpokenMessageShowsEveryLineItsFrameHolds` speaks
  "Please ask me yes or no questions." at the default size and reads the
  words drawn in the message area. On CI's iPhone the phrase takes three
  lines of the message's width; with the old two-line window,
  "questions." is not drawn and the test is expected to fail there (a
  prediction). On the iPad the phrase takes fewer lines, so it passes
  either way.
- `HomeSizesTests.testTheLargerSizesPassTheAuditAndDrawTheirWordsWhole`
  now also reads the words drawn in the message area on a first launch
  (`RenderedWords`) and fails unless every word of the hint shows. With
  the old two-line window it is expected to fail on CI's iPhone at the
  default size, and on CI's iPad at AX5: a prediction.

## Not verified

- Nothing was built or run here: CI on the pull request is the build.
- That the UI tests fail on the old code: needs a run of the new tests
  against `main` on a Mac.
- How long the widened unit test takes on CI: read from the run.
- How the hint and the placeholder look in the headline style, light and
  dark, at the default size and AX5, on the smallest and largest iPhone
  and an iPad: needs screenshots from the owner's Mac.
- `LaunchTests.testTheTextSizeSettingTakesEffect` still measures the
  hint's height and expects it to grow by more than half at AX5; by
  measure it grows about 2.8 times on a phone and more on an iPad.
- That the String Catalog does not change: the placeholder keeps its
  key and comment, moved to `EmptyMessage`.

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
