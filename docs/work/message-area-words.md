# Home's message area shows its words whole

*Roadmap: R0, a fix to Home's message area (no item of its own). Owner:
the thread "Fix the cut-off hint on Home". Status: in review (pull request #156).*

## Intent

- **Problem:** on a first launch on an iPhone, the line that tells a
  family where setup is ("Family: help with setting up is in
  Settings.", `FirstRunHint`) shows without its last word. A check on
  the owner's Mac on 2026-12-21 (iPhone 17 simulator, the default text
  size) found it; the family is not told where to go, and the person
  sees a sentence cut short. The same fault hides words elsewhere in the
  message area (below).
- **Proposed outcome:** whatever the message area shows before anything
  is spoken is drawn whole, on every supported window, profile, text
  size and Bold Text setting; a spoken message shows as many lines as
  its place holds before it scrolls.
- **Who and what it affects:** everyone on Home, most of all on a phone
  and at the larger text sizes; families on a first launch. Only the
  message area's drawing changes: no frame, place or order moves.
- **Constraints:** invariant 8 and *Home's slot plan* (frames come from
  the window, profile and text size, never from state, so the hint
  cannot ask for a taller frame); *Words never break* (never below the
  default text size); invariant 6 (no new colour pair); the hint's
  wording is the owner's and does not change.

## The cause, from the code

`MessageText` (`Brickson/Home/HomeView.swift`) shows the message in a
scroll view sized by an invisible two-line placeholder
(`Text(" ").lineLimit(2, reservesSpace: true)`), at the top of the frame
the layout engine gives the message. Two things together hide words:

1. **The window is two lines, the frame is taller.** Since Phrases and
   Type stand beside the message, the engine makes the message's region
   at least as tall as the two of them (`HomeLayout`,
   `messageRegionFloor` and `modeTarget`), so the frame holds more than
   two lines. On iPhone 17 at the default size the frame is 228 by 113
   points; the window shows about 68 of them. The hint, set in the
   message font (title 1, semibold, 28 points) in 228 points, takes
   three lines: "Family: help with" / "setting up is in" / "Settings.".
   The third sits under the window, scrolled out of sight. The typing
   field in the same frame already shows as many lines as it holds
   (`MessageField`); the placeholder kept "two lines" from before the
   frame grew.
2. **Home's own words are drawn like a spoken message.** The hint and
   the placeholder ("Choose a phrase to speak it.") shrink only for
   their widest word and then scroll, as a person's long message does.
   Where the frame itself is too short for them at the default size
   they cannot show whole, whatever the window: on a 375 by 667 phone
   (the smallest iPhone iOS 26 runs on) the frame at the default size
   is 201 by 73 points, two lines of the message font, and both take
   three.

Measured on Linux with the engine's own code (Swift 6.4.2, the files of
`Brickson/Layout` the engine needs) for the frames, and SF Pro's shapes
(HarfBuzz, the variable font at weight 600, and at 1000 for Bold Text,
as `LabelFont` measures it at `.black`) for the lines, with
`LabelFont`'s rules for line heights (`mostLines`). These are predictions
until CI's tests and a Mac run show them.

## What else shows the same fault

- **The placeholder**, hidden on a 375 by 667 phone at the default size
  and on every phone above xLarge: the same cause; fixed here.
- **Spoken messages of three lines or more** on phones where the frame
  holds three (iPhone 17 at the default size: "Please ask me yes or no
  questions." takes three lines and showed two): cause 1; fixed here.
  A message longer than its frame still scrolls inside it, as decided
  (docs/DECISIONS.md, "Home version 0 is a stand-in", *Messages shrink
  only for their widest word*).
- **The status line** (`StatusLines`, `FittedLine`) keeps its height
  for its tallest text and fits its words to its width, so it hides no
  words: not this fault. One different fault was found beside it, and is
  not fixed here (follow-up below).
- **The library warnings** under the grid (`LibraryWarnings`) take the
  height their words need: not this fault.
- **Controls' labels** fit their frames through `FittedLabel`, which
  `StarterLabelFitTests` and `HomeLayoutEngineFontTests` check: not this
  fault.

## Follow-up, not fixed here

- **A status sentence can need two lines on the narrowest window.** On a
  375 by 667 phone with Display Zoom (320 points wide) the message, and
  the status line under it, are 156 points wide (150 with Bold Text) at
  every text size. "Message not restored" needs about 156 points at the
  default size (169 with Bold Text) and "Character not added" about 160
  with Bold Text, so `FittedLine` wraps them, as it is written to do
  when even the default size is too wide. Since `StatusLines` keeps the
  height of its tallest sentence, the status line there is always two
  lines tall, one more than the engine keeps for it
  (`HomeLayout.Text.statusLine`), and reaches into the gap under it.
  Every word still shows; the cause is a one-line place for a sentence
  wider than it, not a window shorter than its frame, so it is its own
  change: either the engine keeps two status lines where a sentence
  needs them, or a test pins every status sentence to one line on every
  window. Measured the same way as above, so a prediction until a test
  or a Mac run shows it. `theMessageAndStatusLinesFitTheirRegion`
  checks the status line's height for "Speaking" only, which is why no
  test catches it today.

## Decisions, each with its reason

- **The message fills its frame.** Chose a scroll window as tall as the
  engine's frame over the two-line window, because the frame is what the
  engine keeps for the message at that window, profile and text size,
  and the typing field already fills it. Nothing below moves: the frame,
  not the placeholder, now keeps the space, and it never changes with
  what is shown. Updates *Messages shrink only for their widest word*
  ("reserves two lines" becomes "at least two lines, and shows as many
  as its frame holds").
- **Home's own words are fitted like a label, not scrolled like a
  message.** The hint and the placeholder are drawn by `FittedLabel`
  in the whole frame: the person's text size, stepping down only as far
  as needed, never below the default, top-leading where a message
  starts. Chose this over a scroll view because they are Home's own
  short sentences, not a person's message of any length, and a hidden
  part of them is never what anyone wants.
- **Home's own words use the headline style (17 points, semibold, at the
  default size).** Measured for both sentences on every window the
  engine tests (`HomeLayoutEngineTests.windows`, 19 of them), for every
  request Home can make there (touch, Switch Control, head tracking and
  Eye Tracking, the late stage, and the late stage with a rest board of
  six and of eight phrases), at every text size from the default to
  AX5, Bold Text off and on (4,788 cases), at the default size in each
  frame:

  | Style (default size) | Cases where a sentence cannot show whole |
  |---|---|
  | Title 1, the message's (28) | 802 |
  | Title 2 (22) | 126 |
  | Title 3, the quick controls' (20) | 84, all the hint on a 375 by 667 phone, zoomed or not |
  | Headline, the categories' (17) | 0 |

  Measured the same way for the headline on the folding phone's six
  recorded spaces and on every window from 320 to 1,432 points wide,
  every 4 points, at six heights from 568 to 1,376, for every request,
  at all twelve text sizes, Bold Text off and on: no case fails, and the
  tightest leave 3 points.

  The tightest listed case is the hint on a 375 by 667 phone at the default
  size with Bold Text: three lines need 70 of 73 points. Below the
  default size every case has at least 9 points to spare. Chose the
  largest style that holds them everywhere over keeping the message's
  style, which would mean rewording the hint (the owner's) or a taller
  frame for one state (*Home's slot plan* forbids it); over choosing a
  style by the frame (next decision); and over a smaller or lighter
  style, which nothing needs. It is a style Home already
  uses, in Home's weight and primary ink, so there is no new colour
  pair. A person's spoken message keeps the message's style.
- **One style in every window, after the owner's Mac check.** The check
  (2026-12-21, report only, at `47c6a1d`) raised two things: on a
  13-inch iPad at the default size the message's style already showed
  the hint whole on one line, and the headline makes it smaller there;
  and on a 375 by 667 phone at AX5 the hint's letters are about half as
  tall as those of Yes and No. Measured the obvious alternative, the
  message's style wherever one of its sizes holds the words and the
  headline elsewhere, on the same 4,788 cases: it never fails, keeps the
  message's style in 3,986 of them, and keeps main's size in every case
  where main already fit, but in 101 cases the hint gets smaller as the
  person raises the text size, by up to 9 points. The worst is the most
  common: on iPhone 17, 17 Pro Max, Air and 16e the frame is 113 points
  tall at the default size, just three lines of the message's style,
  and 110 one size up, so the hint would go from 28 points to the
  headline's 19. The headline alone has 2 such cases (33 to 28 points,
  one late-stage request on the largest iPhone). Taking the largest of
  four styles that fits (title 1, 2, 3 or the headline) gives 194 such
  cases and changes style as the text size rises (title 1, title 2,
  title 1, headline on iPhone 17). Apple's *Typography* guidance asks to
  "maintain the relative hierarchy and visual distinction of text
  elements when people adjust text sizes", and a person who asks for
  larger text should not get a smaller hint. Chose one style over both:
  an objective call. Showing the message's style only in windows that
  hold it at every text size (the 13-inch iPads, of those measured)
  avoids the shrinking but gives one sentence two looks and changes
  when an iPad window is resized: a choice of look, left to the owner.
  The second finding breaks no floor (the hint is not a control, and it
  never draws below the headline's default size), and no style can do
  much better there: in that frame (201 by 142 points) no size much
  above 29 points holds the hint at all (26 with Bold Text), against the
  headline's 28 (23). Recorded in docs/DECISIONS.md, "Home's own words
  in the message area".
- **Where Home's own words start is checked in a running app.** Chose
  a check of the hint's frame against the message area's in
  `HomeSizesTests` (top and leading edges within 2 points, since CI's
  iPhone draws the line 0.7 points low at AX5) over a unit test,
  because the placement is SwiftUI's drawing, which only a running app
  shows; centred, the line would start 8 to 70 points lower on CI's two
  simulators. The placeholder gets the same check (`assertDrawnWhole`).
- **The placeholder is read drawn after a launch at AX5 that keeps the
  setup test's storage.** Codex's review on the owner's Mac found that
  nothing read it drawn. Chose to extend the setup test in
  `HomeSizesTests`, which already opens Family Setup, with one launch at
  AX5 that keeps its storage, over a new test, which would walk Settings
  again, or a launch argument marking Family Setup opened, which would
  add a path to the app that only tests take. AX5 because there the old
  two-line window drew two of the placeholder's four lines on CI's
  iPhone; at the default size it takes two lines there and showed whole.

- **The proof that the UI test fails on the old code comes from the
  owner's Mac.** Chose a report-only run of the new test against `main`
  there, beside the screenshots before and after, over pushing a second
  branch holding only the test for CI to run, which would add a branch
  and a pull request's worth of CI for one fact the Mac shows anyway.
- **The unit test checks every listed window and the folding phone for
  every request, and a sweep of windows for touch.** The independent
  check before opening found that "every message frame Home can have"
  was more than the first test covered (the 19 listed windows). Chose to
  widen the test over narrowing the words: it now also fits both
  sentences on the folding phone's recorded spaces
  (`HomeReservedRegionTests.recordedSpaces`, with the fold and camera)
  and on every window from 320 to 1,432 points wide, every 4 points, at
  the six heights the engine's own sweep uses, at all twelve text sizes.
  The sweep asks for touch only: every request there would multiply its
  layouts several times (a larger profile lays out each smaller one
  too), for windows the Linux measurement already found safe; touch
  keeps it near the engine's own sweep in time. SwiftUI's drawing is
  checked on the listed windows and spaces only: once per frame size on
  the sweep would be thousands of hosting controllers, and
  `StarterLabelFitTests.expectFits` already pins SwiftUI's words to
  `LabelFont`'s measure, which the sweep uses. The words of the records
  say exactly this coverage.
- **A spoken message's lines get a UI test of their own.** The same
  check found that the change to a spoken message (the whole frame, not
  two lines) had no test. Chose a UI test in `HomeLayoutTests` (CI's
  last part, which runs every class not named) that speaks "Please ask
  me yes or no questions." at the default size and reads the drawn words
  (`RenderedWords`), over a unit test of frames, because the fault was
  in what is drawn, not in the frames. The reading of the message area
  moved from `HomeSizesTests` to `LaunchHelpers.swift` so both tests use
  one helper. It costs one launch and one phrase on each of CI's two
  simulators.
- **The status line's fault is left for its own change.** It hides no
  words and has its own cause (above); fixing it means choosing between
  a taller status line and shorter status sentences, a decision about
  Home's layout this change does not need.

## Plan

- **Files that change:** `Brickson/Home/HomeView.swift` (`MessageText`),
  `Brickson/Home/EmptyMessage.swift` (new: the two sentences, so the
  view and the tests read the same words),
  `Brickson/Layout/FittedLabel.swift` (a vertical placement, default
  centre as today), `Brickson/Layout/LabelFont.swift` (the style for
  Home's own words), the tests below, and the records.
- **Proof:**
  - `HomeLayoutEngineFontTests.homesOwnWordsFitTheMessageWhole`: at
    all twelve text sizes, Bold Text off and on, the hint and the
    placeholder fit the engine's message frame at the default size: on
    every listed window and the folding phone's spaces for every
    request, by `LabelFont`'s measure and as SwiftUI draws them; on
    every window from 320 to 1,432 points wide for touch, by
    `LabelFont`'s measure. Fails if they are drawn in the message's
    style again (on iPhone 17 from one size above the default, and on a
    375 by 667 phone at the default size: shown on the owner's Mac), or
    the engine's frame shrinks under them.
  - `HomeLayoutTests.testASpokenMessageShowsEveryLineItsFrameHolds`:
    speaks a phrase that takes three lines on CI's iPhone and fails
    unless every word of it is drawn in the message area. Expected to
    fail there with the old two-line window.
  - `HomeSizesTests.testTheLargerSizesPassTheAuditAndDrawTheirWordsWhole`
    also reads the words drawn in the message area on a first launch,
    at the default size and AX5, light and dark (`RenderedWords`), and
    fails unless every word of the hint is there and the line starts at
    the area's top leading corner. On `main` it fails on the iPhone at
    the default size ("Settings." is not drawn) and at AX5 (only
    "Family: help with"), and on the iPad at AX5 (the owner's Mac).
  - `HomeSizesTests.testHomeIsLargestUntilAnsweredAndTouchsOnceTouchIsChosen`
    also launches again at AX5 once Family Setup has been opened and
    fails unless the placeholder starts at the area's top leading corner
    with every word drawn. On `main` it fails on the iPhone (only
    "Choose" and "a phrase"; the owner's Mac).
- **Checks on the owner's Mac** (report only): screenshots of Home on a
  first launch, before and after, on the smallest and the largest
  iPhone and on an iPad, at the default size and AX5, light and dark,
  with Bold Text once.
- **Overlap:** pull request #137 (marking the spoken word) rewrites
  `MessageText` around the same two-line window; whichever merges
  second takes the other's change in.
