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
  Apple's styles that holds both sentences in every message frame Home
  can have; the wording is unchanged.

Follows docs/DECISIONS.md, "Home's own words in the message area" (new)
and the updated *Messages shrink only for their widest word* in "Home
version 0 is a stand-in". The work file is
[`docs/work/message-area-words.md`](../work/message-area-words.md).

## Commits

- `320b60f` Plan how Home's message area shows its words whole (the work
  file).
- `d0df41d` Show Home's own words whole in the message area (the fix and
  its tests).
- The commit that adds this record, the decision and the handoff's lines.

## Verified

- In this cloud session: `scripts/test-docs.py`, `test-hooks.py`,
  `test-privacy.py`, `test-forbidden-code.py`, `test-runner.py`,
  `test-site.py` and `test-select-xcode.py` pass, and so do
  `scripts/forbidden-code.py` and `scripts/privacy-check.py --outgoing
  --no-list` (no private list here). `test-agent-bridge.py` fails three
  parts of `test_a_codex_job_runs_a_clean_copy_of_the_guard`, the same
  three on `main` (`0cf04d1`) in this session: it checks that the
  guard's copy cannot be written, and this session runs as root, which
  can write any file. CI runs it as an ordinary user.
- The frames: the layout engine's own Swift files (Swift 6.4.2 on Linux)
  gave the message frame for every window in `HomeLayoutEngineTests`,
  every request Home can make there, every text size and Bold Text off
  and on (4,788 cases). The lines: SF Pro's shapes through HarfBuzz, at
  the weights `LabelFont` measures, with `LabelFont`'s line heights.
  Title 1 fails 802 cases, title 2 126, title 3 84 and headline none.
  These are measurements outside Xcode: predictions until CI and a Mac
  run show them.
- The new unit test's list of requests type-checked with Swift 6.4.2 on
  Linux. Nothing else here was compiled.

New tests, and what would make each fail:

- `HomeLayoutEngineFontTests.homesOwnWordsFitTheMessageWhole` fails if
  Home's own words are drawn in the message's style again (on a 375 by
  667 phone at the default size), or if the engine's message frame
  shrinks under them.
- `HomeSizesTests.testTheLargerSizesPassTheAuditAndDrawTheirWordsWhole`
  now also reads the words drawn in the message area on a first launch
  (`RenderedWords`) and fails unless every word of the hint shows. With
  the old two-line window it is expected to fail on CI's iPhone at the
  default size, and on CI's iPad at AX5: a prediction.

## Not verified

- Nothing was built or run here: CI on the pull request is the build.
- That the UI test fails on the old code: needs a run of the new test
  against `main` on a Mac.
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
