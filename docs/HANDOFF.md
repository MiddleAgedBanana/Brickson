# Handoff

The current state of Brickson and what to do next. **Start every session
here**, after `git status` and `git log --oneline -15`. Each pull request
edits this page in place and writes its record in [`docs/log/`](log/README.md);
nothing is appended here. Plan: [`docs/ROADMAP.md`](ROADMAP.md). How the
project runs: [`docs/SDLC.md`](SDLC.md).

**The design phase comes first: until the owner has chosen the new
design, no new screen or feature starts** (docs/DECISIONS.md, "Design
comes first"; *Next steps, in order*).

**State as of 2026-12-24: `main` is at `40be37a`, pull request #159,
which has the UI tests' app draw a new text size at once
([`log/2026-12-22-text-size-check-race.md`](log/2026-12-22-text-size-check-race.md)),
merged 2026-12-23, after #160 (`21b61ce`), which puts the design phase
first and marks today's screens as the old look
([`log/2026-12-23-design-comes-first.md`](log/2026-12-23-design-comes-first.md)),
#158 (`bc8c3db`), which stops a UI test from
waiting minutes after Back with the keyboard up
([`log/2026-12-22-keyboard-up-back.md`](log/2026-12-22-keyboard-up-back.md)),
and #157 (`8e22fbc`), which names every step Apple describes in the
setup guides
([`log/2026-12-22-settings-paths-recheck.md`](log/2026-12-22-settings-paths-recheck.md)),
all merged the same day, and #153 (`5db62bd`),
one script with which every agent asks for Copilot's review
([`log/2026-12-19-copilot-request-script.md`](log/2026-12-19-copilot-request-script.md)),
merged 2026-12-22, after #155 (`be362c5`), which reads the voice list
outside Swift concurrency's threads
([`log/2026-12-20-voice-read-outside-swift-concurrency.md`](log/2026-12-20-voice-read-outside-swift-concurrency.md)),
merged the same day, and #154 (`0cf04d1`),
idle limits slow UI tests cannot outlast and the record of four app
crashes at launch inside Apple's accessibility code (*Known gaps*;
[`log/2026-12-20-idle-reset-and-launch-crashes.md`](log/2026-12-20-idle-reset-and-launch-crashes.md)),
merged 2026-12-21, after #144 (`5ec638d`), bounded backup restores and
long lists shown a page at a time
([`log/2026-12-09-backup-resource-budget.md`](log/2026-12-09-backup-resource-budget.md)),
merged 2026-12-20, whose first CI run on `main` failed for those two
reasons, after #152 (`e3f2dcf`), the record of issue #149's Dynamic Type finding
([`log/2026-12-19-step-4-dynamic-type-audit.md`](log/2026-12-19-step-4-dynamic-type-audit.md)),
merged 2026-12-19, after #151 (`801dcde`), which records that agent
skills now live once on the owner's Mac
([`log/2026-12-18-agent-skills-one-home.md`](log/2026-12-18-agent-skills-one-home.md)),
merged the same day, and #150 (`ecb0bdd`), which records the move to
Xcode 27.3
([`log/2026-12-18-xcode-27-3.md`](log/2026-12-18-xcode-27-3.md)),
merged 2026-12-18, after #143 (`71b1a33`), which requires reviewed
commits before an agent's work is brought in
([`log/2026-12-09-review-agent-work-before-integration.md`](log/2026-12-09-review-agent-work-before-integration.md)),
merged 2026-12-15, after #148 (`51bd687`), which runs the Python checks
in a CI job of their own beside the unit tests
([`log/2026-12-13-script-checks-job.md`](log/2026-12-13-script-checks-job.md)),
merged 2026-12-14, and #145 (`7e73c56`), which checks which commits
the push destination holds before the privacy check skips any
([`log/2026-12-09-pre-push-remote-advertisement.md`](log/2026-12-09-pre-push-remote-advertisement.md)),
merged the same day, and #146 (`1998fa4`), which runs the guard of the
bridge's Codex jobs from a clean copy no job can write to
([`log/2026-12-11-guard-clean-copy.md`](log/2026-12-11-guard-clean-copy.md)),
merged 2026-12-13, after #142 (`331f9d7`), which closes the gaps #140
left in how the bridge stops a job
([`log/2026-12-08-bridge-stops.md`](log/2026-12-08-bridge-stops.md)),
merged 2026-12-09, and #141, which records the owner's choice to
remove SonarQube Cloud and Graphify
([`log/2026-12-08-remove-sonarqube-and-graphify.md`](log/2026-12-08-remove-sonarqube-and-graphify.md)),
#140, rebuilding the agent bridge and proving it with real Codex and
agy jobs
([`log/2026-12-07-bridge-every-time.md`](log/2026-12-07-bridge-every-time.md)),
and #139, following held-look chains through setup's later steps
([`log/2026-12-07-later-setup-steps.md`](log/2026-12-07-later-setup-steps.md)),
all three on 2026-12-08, and #138, Dependabot's update of the dependency
review action, on 2026-12-02.** Before those, #135 (the design review sheet's
README), #134 (`docs/DECISIONS-INDEX.md`, one line per decision), #133
(Settings resets only after use), #120, #132, #115 and #136 (when agents
ask each reviewer,
[`log/2026-11-26-reviewer-rules.md`](log/2026-11-26-reviewer-rules.md))
merged between 2026-11-23 and 2026-11-28, after #109 (the agent
bridge), #122 to #124 and #127 to #131 from 2026-11-20. Open pull
requests: #137, which marks the word being spoken in Home's message, and
#147, from Codex (a cleanup of speech and layout code, source checks
and reviewer settings). #156, which showed Home's own words whole in the
message area, was closed on 2026-12-23 without merging.
#143's pre-push hook keeps Python's isolated mode and #145's second
argument, the push address.
Device checks wait for the Team ID (*Next steps, in order*, step 4), and
those on an iPad also for a working iPad to test on.

## What the app does today

**These screens are the old look, not the target: do not extend them, do
not copy them.** A new design, drawn from the ground up, comes first
(owner, 2026-12-23; docs/DECISIONS.md, "Design comes first"). This
section says what today's code does until that design replaces it.

What it is written to do (*Verification* says how much has been seen). A
Home with the message and, beside it, Phrases above Type; a safety row
in one row on regular widths (Emergency, Yes, No, Again and Get
Attention) and two on compact ones (Yes, No and Emergency; Again and Get
Attention, Get Attention directly under Emergency); everyday categories
with Stop's well at their leading top and Settings at their trailing
end, and tiles from a neutral starter set, every frame from the layout
engine, from the space the window gives it (docs/DECISIONS.md, "The
layout engine", *Home on the engine*, and "Get Attention and Stop on
Home"). Its gaps, margins and insets, and Settings', are steps of one
spacing scale but for two named exceptions, the 15-point gap of Eye
Tracking and the late stage and a dimmed Settings row's 14-point inset
(`Spacing`; docs/DECISIONS.md, "One spacing scale"); the gaps between
the tiles and between the safety row's controls measure equal on the
engine's frames in every profile (`EqualGapsTests`) and in the running
app on CI's iPad and iPhone at the default and largest text sizes
(`HomeLayoutTests`). Its sizes follow Family Setup's answer to how the
screen is reached, switched on when the owner chose the largest sizes that fit
(2026-10-30; docs/DECISIONS.md, "Sizes that follow how the screen is
reached", *Switched on by the owner*): touch's for touch, Voice
Control and someone helping, larger ones for Switch Control, Head
Tracking and Eye Tracking, the largest any answer needs, and Eye
Tracking's until anyone answers, wherever the window holds them
without scrolling, else smaller ones, touch's last; nothing changes
place, and new sizes show as Settings closes. By the engine, every
phone tested keeps touch's sizes at every text size, and every iPad in
portrait takes Eye Tracking's (head tracking's on the 744-by-1133-point
iPad mini with Bold Text). `HomeSizesTests` checks a person's first launch at those
sizes, with Apple's audit and the drawn words (passed on CI's iPad and
iPhone simulators, #70); the other UI tests ask for touch's. A family
can choose a rest board in Set Up Step by Step's second step, "Which
phrases does Home show?": Home then shows only that category's phrases
and Emergency's, dims the other categories in their places, asks for
the late stage's sizes (proposed), and grows Yes, No, Emergency, Again
and Get Attention toward 4 degrees of the person's view while the
tiles stay as tall, as the window has room. By the engine, with the
starter library's boards of six and eight phrases, every iPad in
portrait but the iPad mini, and the 13-inch iPad in landscape, take
the late stage's sizes, and phones touch's (head tracking's on the Pro
Max with a board of six) (docs/DECISIONS.md, "The late-stage profile";
`HomeRestBoardTests` checks a board of six in the app, and Apple's
audit and the drawn words on a board of eight, on CI's iPad and iPhone
simulators, #74 and #75).
Four category buttons that never scroll sideways, and three
phrase columns on every iPhone at its standard Display Zoom (two on 375
and 390-point phones with Bold Text). A tile
speaks at once, in the person's Personal Voice when one exists and is
allowed (in the system's voice while the voice list is being read,
which nothing waits for: docs/DECISIONS.md, "The voice list never holds
up launch"); the sentence stays on screen in the message's reserved lines,
and a longer message scrolls inside them. A phrase the system's speech
service has not begun 15 seconds after it was chosen is stopped, and Home
shows "Stopped — Again" in place of "Speaking" (docs/DECISIONS.md, "A
phrase that does not start"). The phrase grid keeps native
pan cancellation even when its tiles fit, so a deliberate vertical drag
can bounce only its content rather than speak. Static Home controls stay
fixed, and fitting tiles must return to their frames when the drag
settles; a press that wobbles a few points still speaks, and a sideways
slide says the phrase it began on, as a slide on Yes says Yes
(docs/DECISIONS.md, "Phrase-grid drag cancellation", with why a drag
once spoke). Type opens Apple's keyboard
with the message being typed in the message's place: Speak, in Again's
place, or Return says the whole message and keeps it; Phrases goes back
to the phrases and keeps it too; Clear and Put Back take two category
cells while the other categories and the phrase tiles are dimmed in
place; Emergency leaves typing for the emergency phrases; nothing moves
when the keyboard shows. The message is kept on the device across
launches until it is cleared (docs/DECISIONS.md, "Typing on Home"). No label breaks a
word: each drops its icon first, then shrinks only as far as it must,
never below the default size, in lines of whole words. A phrase the system cuts off (a call, Siri, lost
headphones) shows "Stopped" with Again to repeat it. Emergency opens the
emergency phrases and says nothing. VoiceOver, Switch Control and Full
Keyboard Access reach Yes, No, Emergency and Get Attention first, then
Again, the message, Phrases and Type, Stop while it shows, the categories
and Settings, and the phrases, each region as a group, and Voice Control also takes
"Repeat" for Again and "Help" for Get Attention (docs/DECISIONS.md,
"Home's scan order and names" and "Settings on Home"). Get Attention
starts the alarm at once and only starts it; while it sounds, Stop shows
in its own well, never nearest Get Attention, and the status line says
"Sounding" (docs/DECISIONS.md, "Get Attention and Stop on Home").
Settings, for the family (a
full-screen cover with Back to Talking, Family Setup, Voice Settings,
guides to Apple's own features, the privacy policy and step-by-step
setup), opens from Home's Settings button. The guides cover reaching
the screen (touch, Voice Control, Switch Control with its switches and
timing, Eye Tracking, eye trackers for iPad, Head Tracking), keeping
Brickson open (Guided Access, Assistive Access, screen lock), calls,
Siri and shortcuts (Live Speech, also on Apple Watch, Vocal Shortcuts,
Listen for Atypical Speech, the Action button), and the Accessibility
Shortcut, Zoom and Share Accessibility Settings, each checked against
Apple's user guides for iOS 26 and iOS 27 (27.3.1 the newest) on
2026-12-22
([`log/2026-12-22-settings-paths-recheck.md`](log/2026-12-22-settings-paths-recheck.md)),
and what they say each setting does again on 2026-12-31
([`log/2026-12-31-touch-guide-lift-in-time.md`](log/2026-12-31-touch-guide-lift-in-time.md));
check them again when iOS changes.
Brickson asks for full screen in
Assistive Access, and inside it the guides give written Settings paths
instead of links (docs/DECISIONS.md, "Accessibility API coverage").
Until Family Setup has been opened once, Home's message area says where
setup is. Settings' Back to Talking sits over Home's Phrases, so a look
still resting on it when Settings closes meets Phrases, which does
nothing while the phrases show. Settings' Family Setup row is placed
from Home's frames, and Family Setup opens with Set Up Step by Step in
its frame, so a look held on the row meets a row that only opens the
next screen. Its first step opens with Learn About Each Way in that
frame, whose guide opens as a cover of its own with Done where Back to
Talking is, and starts its answers below every place a look can be
resting on the way in; Next only moves on, and the check-in card's Go
Through Setup Again answers the check-in and opens the first step with
Learn About Each Way in its own frame (docs/DECISIONS.md, "The first
step's own rows"). The card's three buttons are full-width rows, so no
word breaks at the largest text size (2026-11-12; CI reads each row's
words whole on both devices; `--check-in-due` makes the card show in
tests). It says
what the answers do to Home's sizes, and where iOS reports Switch
Control or VoiceOver on, which answer may fit, choosing nothing. The
exception is on narrow windows at the largest text sizes: by centre, a
look at the row's top trailing corner meets Back to Talking and closes
Settings onto Home's Emergency (nothing is said; modelled;
docs/DECISIONS.md, "Settings' first row, placed from Home's frames").
Family Setup's Phrases and Categories opens the Library (2026-11-05):
a family adds, changes, moves and deletes phrases and categories,
changes a category's picture, exports a backup through the share sheet
and restores one from the file picker, adding to the library or
replacing it where that removes nothing the person wrote; each choice
says in its own row, dimmed, what came of it (Added to My Phrases,
Phrases Replaced, Part Added, Part Not Added, Already in Your Phrases,
Phrases Already Match), why a choice was refused is said on its
question, and the Library's line just above Restore from a Backup says
only short outcomes. Every v1 export
up to 8 MiB opens in one step, including Replace on an untouched starter
library. Only files outside the writer's limits need part-by-part recovery.
A category holds at most 500 phrases (one saved with more by an earlier
build keeps every phrase and may only shrink), and a character at most
32 Unicode scalars. Past 64 rows, Home lays out only the rows it shows,
and a category's screen and the Move question show 64 at a time, under
a line that names them and Previous and Next (neither yet crossed with
VoiceOver, Switch Control or Full Keyboard Access on a device: *Known
gaps*), and a label draws at most 64 characters of one word, with an
ellipsis; Settings shows a phrase over 120 characters by its start and
an ellipsis, while speech, VoiceOver and Voice Control keep every word
and the phrase's editor and Home's message area show it whole; the
Library's reads and saves run on one queue away from the main thread,
the rows that open a question about a phrase or a category are dimmed
while a save waits (Restore from a Backup is not: a restore planned on
a library that has changed since is refused), and the Library opens
once its read has answered. Home still fetches
every phrase on the main thread after a save (docs/DECISIONS.md, "Large
libraries stay responsive").
Category names and picture names have a shared 256-scalar limit, which
Export and restore both keep. An overlong phrase stays
in the original file in its own refused part. A move keeps the words of
an existing overlong phrase unchanged. If that phrase blocks Add or
export, the app asks the family to shorten it in the Library.
Home shows an ordinary scrollable message as one flowing paragraph up to
2,000 whole characters and
64 KiB of UTF-8, the same limits used for editing and restoring phrases.
Only older values beyond either limit, or holding a character of more
than 32 scalars, get an ellipsis on the tile and spoken-message preview. Speech and Again keep the full words, and
VoiceOver reads every word up to 64 KiB, with an ellipsis for each run of such characters. Restore availability and the activated
choice or recovery part are planned on the concurrent pool; request identities
discard stale results and the save still compares the stored before-snapshot.
The question keeps only Add's and Replace's availability, not both full
plans. No edit or backup takes a library from three or four everyday
categories to more or fewer; a damaged or hand-made store already outside
them can still be edited, but never taken farther out (2026-11-12). An
everyday category with fewer than four phrases, as a new one starts, is
dimmed on Home until it has four, and its screen says how many more; Emergency is never
dimmed. No edit or backup takes a category, Emergency included, from
four or more phrases to fewer than four, or an Emergency or rest board
already short of four farther under, and no backup brings back a
deleted rest board's category with fewer than four (docs/DECISIONS.md,
"Four phrases in every category"). A phrase cannot take the name of Yes, No,
Emergency or Get Attention, "Help" included: the editor asks for another
word. A phrase saved with words another control on Home answers to, such
as "Stop", or a category name a phrase also has, is kept as written,
with a note that Voice Control may ask which one is meant, and a restore
that brings such a name says so too; a category name a Home control has
is still refused (docs/DECISIONS.md, "Phrases named like Home's
controls"). Each delete, move, picture and
restore asks on a screen of its own, with the way back where the row
that asked was and the choices well clear of it, and the chain engine
scores the Library's screens, on the controls each window shows, all
but three editors that open with Save dimmed (docs/DECISIONS.md, "The
Library in Settings" and "The Library's question screens").
"Speaking", "Sounding", audio failures, very low volume, a typed
message that cannot be saved or restored and a change to the phrases
refused after the family left the screen that asked share one passive
status line under the message, in space always kept for it, and
VoiceOver announces the warnings, every failed or cut-off alarm
included. If the
library cannot be saved, the app speaks from a filled in-memory library
and says changes will not be kept. If saved phrases exist but cannot be
opened or read, the file is left untouched and a second warning says so
and warns against deleting the app. A saved library damaged so that
Emergency has nothing to open gets the starter emergency phrases back at
launch, added after what is already there, and an emergency category
whose identity an earlier category shares gets a new one, with nothing of
the person's changed or moved (docs/DECISIONS.md, "The emergency category
is always there") ([`log/2026-10-23-emergency-repair.md`](log/2026-10-23-emergency-repair.md)).
Editing and backup are the tested library core
([`log/2026-10-21-library-core.md`](log/2026-10-21-library-core.md)),
reached from the Library's screens above
([`log/2026-11-05-library-screen.md`](log/2026-11-05-library-screen.md)).
The screen never locks. Ported code:
[`docs/PORTING.md`](PORTING.md).

The design reference and its specification are in [DESIGN.md](DESIGN.md)
and [work/design-screens.md](work/design-screens.md). PR #20's
[reconciliation record](log/2026-10-22-design-reconciliation.md) preserves
the landed slot decisions and lists drawings, placement questions and
measurements still pending before implementation follows them. The local
unit gate passed all 460 tests on iPad Pro 13-inch (M5), iOS 27.0, with
Xcode 27.1 (27A9275); PR #20 landed in `d79d836`.

## Verification

- **Decision index, 2026-11-24**, the owner's Mac: the five Python
  checks `scripts/test.sh` runs before the unit tests pass;
  `python3 scripts/test-docs.py` runs 72 tests, 12 of them in
  `DecisionIndexTests` ([record](log/2026-11-24-decision-index.md)).
- **Pure-Swift unit test coverage, 2026-10-27**, Xcode 27.1 (27A9275),
  iPad Pro 13-inch (M5) simulator, iOS 27.0: 18 new Swift Testing unit tests
  and one extended suite across `HomeLayoutEngineTests`, `HomeReservedRegionTests`,
  `HomeLayoutEngineFontTests`, `ChainEngineTests`,
  `SettingsIdleClockTests`, `LibraryRulesTests` and
  `CategorySelectionTests` pin pure-Swift helpers and edge cases in the
  layout engine (`HomeLayout`, `HomeReservedLayout`, `HomeWellEnvelope`,
  `LabelFont`), the chain-scoring engine (`ChainEngine`, `HomeChains`),
  `SettingsActivity`, `GuidedSetupStep`, `LibraryEditRejection` and
  `CategorySelection.inCell` without modifying production code. The full local
  unit gate passed 799 native unit cases (790 passed, zero failed, one
  existing #19 skip and eight strict expected failures), 45 docs/site/runner
  tests and 124 hook tests, with an unchanged String Catalog and 72.1%
  app line coverage (7,136 of 9,903 lines)
  ([`log/2026-10-27-pure-swift-unit-tests.md`](log/2026-10-27-pure-swift-unit-tests.md)).

- **App Store listing drafts (`docs/ASO.md` and `docs/APP-STORE.md`), 2026-10-27:**
  updated the store-text drafts (`Name`, `Subtitle`, `Keywords`, `Promotional text`,
  `Description` and `What's New`), the screenshot table and the App Review notes
  template to use `[App Name]` as a placeholder until the final name is
  confirmed in App Store Connect, with no price or cost words. Removed the five
  `[needs: …]` tags from the description draft for features now built on `main`
  (`Get Attention`, `layout engine`, `word fitting`, `typing` and `voice choice
  in Settings`), added a clean 1.0 paste-ready description block with the four
  remaining items omitted (three unbuilt features: profiles, editing, and
  backup; and one verification gate: real-device checks of each input method),
  and drafted a concrete first `What's New` entry. Checked character and byte
  counts against Apple's limits and verified with `python3 scripts/test-docs.py`
  (45 tests).
  [Record](log/2026-10-27-app-store-listing-drafts.md).

- **Accessibility reference audit (`docs/ACCESSIBILITY.md`), 2026-10-27:**
  confirmed every API and feature row in `docs/ACCESSIBILITY.md` against
  `developer.apple.com` (reading `.md` symbol pages and the framework update
  pages for `Accessibility`, `SwiftUI`, `UIKit`, `AVFAudio`, `AppIntents` and
  `XCUIAutomation`) and independent accessibility references. Corrected stale
  API names, minimum iOS versions and `main` implementation statuses (including
  `.spokenAudio` mode, `UIConversationContext` / `UITextInputDelegate`,
  `AccessibilitySettings.showBordersEnabled`, per-case `AccessibilitySettings.Feature`
  versions, `hoverEffect`, `accessibilityInputLabels`, Voice Settings,
  `accessibilityValue` / `accessibilityHint`, `DraftIssue` announcements and
  Dictation), and added a *New since this list was written* section covering 18
  Apple additions across iOS 18, iOS 26 and iOS 27. Follow-ups added:
  real-device check of `.default` audio session behavior when another app speaks,
  and evaluating `AccessibilitySettings.Feature.assistiveTouchDevices`
  for the setup guide. Verified with `python3 scripts/test-docs.py` (45 tests).
  [Record](log/2026-10-27-accessibility-reference-audit.md).

- **Mac Home and keyboard checks, 2026-10-25**, main `8316743`, Xcode 27.1
  (27A9275), iOS 27.0: on a 375×667 iPhone SE simulator the default-text
  keyboard probe passed and AX5 failed Home's conservative band check;
  with Larger Text Display Zoom (verified 320×568), both failed that
  check. All four keyboard-allowance measurements passed with the full
  software keyboard. Type is already disabled in those restricted cases.
  Manual AX5 typing on iPhone 17 and 13-inch iPad, portrait and also iPad
  landscape, kept the required communication controls fixed and above
  the full keyboard. Put Back was behind the phone's keyboard. No device
  check passed. The current app was subsequently installed and launched
  on a physical iPhone; the owner's informal handheld observation found
  no outline on white disabled tiles, with outlines on keyboard keys and
  coloured controls. Formal device testing is deferred until a mounted
  setup is ready; independent Mac work continues at the owner's request.
  The Home matrix found all eight starter phrases fitting on the 13-inch
  iPad at default/AX4/AX5, standard and Larger Text Display Zoom, in both
  orientations. Standard iPhone AX4/AX5 scrolls 4/52pt. Its zoomed 320×693
  window scrolls 169pt at default. A later native sample measured 329pt
  at AX4 through its 7pt-high grid, with no whole tile at either end;
  at AX5 the grid has zero height below the window. Those access checks
  fail ([AX4 result and images](evidence/2026-10-25-duo-design/phone-zoom-ax4-scroll-results.json)).
  Default zoom was restored and verified at 402×874 before cleanup.
  Duo's closed/open Home runs include failures; native Device Hub also
  covered both inner orientations and a 130° partial pose. Three separate
  cold iPhone boots passed the historical first-snapshot test without app
  warm-up; the flake was not reproduced or fixed.
  [Measurements, failures, limits and screenshots](log/2026-10-25-mac-keyboard-checks.md).

- **PR #17 main refresh, 2026-10-23:** merged library main `48bcf73`
  without rebasing. Nine new guard/documentation findings are corrected;
  the xargs optional-argument finding was rejected against GNU documentation
  because its suggested change broke a valid existing safeguard. The local
  unit script passed 591 native tests with the existing issue #19 skip,
  124 hook tests and 34 documentation tests; the catalog is unchanged.
  Xcode 27.1 (27A9275), iPad Pro 13-inch (M5), iOS 27.0.
  Five further findings on `227cda9` cover merge-queue requests, shell
  recursion/stdin, curl option clusters and CDPATH directory selection.
  All five failing reproductions now pass, as does the full refreshed
  local gate above. A further eight findings on `e98e95a` now have focused
  fixes, alongside the clean main `b6be682` refresh. The refreshed full
  local gate passed, including the inherited current-framework tests.
  Seven findings on `62b79b5` now cover implicit client configuration,
  send-pack, translated shell strings, abbreviated staging options, link
  labels and exact path spelling; their focused reproductions and the
  full local unit gate pass.
  Main `f34e8ae` (Settings on Home) is merged in. The old hosted unit
  job failed before Swift tests because the runner fixture hid gh from
  repeated guard-suite runs. The harness now isolates preflight dependencies
  and checks their ordering and failures; the real unit gate still runs
  both full suites. All 54 runner tests and the refreshed local unit gate
  pass. Eight further findings on `f3bfb0b` now have failing-first
  reproductions and fixes for command operands, branch changes, upload
  bodies and escaped reference labels; all 114 hook and 32 docs tests pass.
  Main `d654cef` (Show Borders on Home) is merged without conflicts.
  Its device-check caveats remain intact. Seven further findings on
  `7e64ecf` tighten runtime operands, branch renames, review flag clusters
  and escaped reference titles; the verifier now completes its report with
  CI pending. Six findings on `9845a0d` now cover expanded push operands,
  Wget/curl URL sources, decoded Copilot endpoints, trap actions and exact
  fragment case; their regressions fail before correction and pass after it.
  Main `43cea55` (PRs #39 and #37), then `412f4cf` (PR #38), are merged
  by merge commits. Eight findings on `a4ed3d9` reproduce but are
  declined, past the two-round fix cap, as ways round a guard against
  mistakes, and one on `571c8fc` is a refusal of a harmless command; the
  record lists them, with `git add ..` and `source` first for a later
  guard pull request.
  PR #17 has since merged as `7bff8f0`.
  [Guardrail record](log/2026-10-22-agent-guardrail-reconciliation.md).

- **PR #14 reconciliation, 2026-10-22:** incorporates main `cc35c30`, the
  invisible-text Emergency correction and the bounded category-name fix.
  Standalone invisible decorations no longer create duplicate names;
  composed names and stored/imported bytes remain intact. All 56 pure
  library tests pass. The fresh full native unit gate passed 560 tests,
  zero failures and one existing issue #19 crash-probe skip (561 total);
  the String Catalog is unchanged. Full local UI on `7ec516f` completed
  with 34 passed, one speech-wait failure and four existing probe skips
  per device, alongside the known host-audio limitation. Hosted CI on
  that head passed 560 units (one existing skip) and all 35 enabled UI
  tests per device (four existing probe skips). All 21 existing review
  conversations are resolved. The earlier Codex review was still running
  at that measurement; the final head has since passed and merged.
  The PR #32 main refresh passed the same 560-unit native gate with one
  existing skip and an unchanged catalog. The older AX5 audit finding
  remains unexplained. The owner later enabled auto-merge. The
  PR #29's CI-artifact documentation is now merged from main `cc35c30`;
  its fresh local gate passed 560 units with the existing issue #19 skip
  and unchanged catalog. Final-head CI `39887840347` on `f45a33a` passed
  560 native tests with the existing issue #19 skip, plus all 35 enabled
  UI tests on each of iPad and iPhone (four existing probe skips each).
  PR #14 then merged automatically into `48bcf73`; all 21 conversations
  were resolved.
  [reconciliation record](log/2026-10-22-library-reconciliation.md)
  preserves toolchain/device details, complete history and remaining checks.

- **GitHub CI** since PR #12 (merged 2026-10-21) builds with Apple's
  newest released Xcode, chosen on GitHub's `xcode-27` image (27.1,
  27A9275, on 2026-10-21), and tests on an iPad Pro 13-inch (M5)
  simulator on iOS 27.0
  ([`log/2026-10-21-toolchain.md`](log/2026-10-21-toolchain.md)); the
  image's other iOS runtime, 27.1, holds only iPhone Duo. On 2026-10-30
  CI was still on 27.1: Apple released Xcode 27.2 (27B52) on 2026-10-29,
  but GitHub's image held only its release candidate
  ([`log/2026-10-30-xcode-27-2.md`](log/2026-10-30-xcode-27-2.md)). By
  2026-11-05 CI had moved by itself: pull request #81's run 42042331740
  built with 27.2 (27B52) and passed its unit and UI tests on iOS 27.2
  simulators; on 2026-11-06 some machines still had the older image
  (*Known gaps*). Apple released Xcode 27.3 (27C47) on 2026-12-14;
  GitHub's image of 2026-12-16 has it but no iOS 27.3 simulator, so CI
  builds with 27.3 where a job's machine has it and tests on iOS 27.2,
  as every build and test job of the move's run 50256860488 did
  (*Known gaps*; [`log/2026-12-18-xcode-27-3.md`](log/2026-12-18-xcode-27-3.md)).
  Since
  PR #13 the UI tests run on the newest iPad Pro 13-inch and the
  newest standard iPhone, after a warm-up launch, and fail when no test
  ran ([`log/2026-10-21-test-seams.md`](log/2026-10-21-test-seams.md));
  since 2026-11-03 each family runs as a job of its own, at the same
  time.
  Since PR #28 each job keeps `build/TestResults` as a download on the
  run's page for 14 days, passed or failed, unless the job stopped
  before its tests started (a build failure leaves no bundle)
  ([`log/2026-10-22-ci-test-results.md`](log/2026-10-22-ci-test-results.md)).
  Since PR #39 (2026-10-23) a compiler warning in any target fails the
  build (docs/DECISIONS.md, "Warnings are errors";
  [`log/2026-10-23-warnings-as-errors.md`](log/2026-10-23-warnings-as-errors.md)).
  Since the chain engine (2026-10-23) every UI run follows the chains of
  held activations through Settings' first screens on each simulator and
  attaches what it finds (`settings-chains-…`; docs/DECISIONS.md, "One
  chain engine for dwell safety").
  Since the keyboard allowance (2026-10-23) every UI run measures Apple's
  keyboard in each orientation at the default and largest text sizes,
  and fails if it is taller than `KeyboardAllowance` keeps room for or
  if Home's safety row reaches below that room
  ([`log/2026-10-23-keyboard-allowance.md`](log/2026-10-23-keyboard-allowance.md)).
  Before PR #12, CI used Xcode 26.6 and iOS 26.5; 10 of 11 runs on
  `9362eca` were green, and the failure was simulator infrastructure.
- **The owner's Mac, 2026-12-18**, Xcode 27.3 (27C47, Swift 6.4.4, iOS
  27.3 SDK), macOS 27.3, main `71b1a33` in a separate clone: the app,
  unit tests and UI tests built for the simulator, and the app for a
  device in Release, with no compiler warning or error. On iOS 27.3
  simulators (runtime 24C64), the unit suite on an iPad Pro 13-inch
  (M5): 1,124 ran, 1,110 passed, 1 skipped (issue #19), 13 expected
  failures, catalog unchanged; the UI tests, in CI's three parts, on that
  iPad (82 ran, 79 passed, 3 probes skipped) and on an iPhone 17 (82 ran,
  75 passed, 7 skipped): the same counts and skips as `main`'s CI on iOS
  27.2. From iOS 27.3 one simulator runtime holds every iPhone and iPad,
  iPhone Duo included; the Duo was not run
  ([`log/2026-12-18-xcode-27-3.md`](log/2026-12-18-xcode-27-3.md)).
- **The owner's Mac, 2026-10-30**, Xcode 27.2 (27B52, Swift 6.4.2, iOS
  27.2 SDK), main `23c1ac4` in a separate clone: the app, unit tests and
  UI tests built for the simulator, and the app for a device in Release,
  with no compiler warning or error; the unit suite passed on an iPad Pro
  13-inch (M5), iOS 27.2 (24B8117): 799 ran, 790 passed, 1 skipped
  (issue #19), 8 expected failures, catalog unchanged. The UI tests and
  the iPhone Duo simulator were not run on 27.2. Of the Mac's two iOS
  27.2 runtimes, 24B91016s holds only iPhone Duo and 24B8117 every other
  iPhone and iPad ([`log/2026-10-30-xcode-27-2.md`](log/2026-10-30-xcode-27-2.md)).
- **A Mac, 2026-10-21** (PR #13's diagnosis), iPhone 17 and iPad Pro
  13-inch (M5) simulators on iOS 27.0: 17 UI tests passed on each, with
  strict accessibility audits in light and dark, Home's controls
  reachable and in fixed frames at the default and AX5 text sizes, and
  the quick-control words read back whole from screenshots at AX5; 136
  unit tests passed
  ([`log/2026-10-21-ui-test-diagnosis.md`](log/2026-10-21-ui-test-diagnosis.md)).
- **The owner's Mac, 2026-10-12 to 2026-10-16**, Xcode 27.0, iOS 27.0
  simulators, run by agents: 113 unit cases and 8 UI tests green on an
  iPad Pro 13-inch (M5). The app was also run on iPad and iPhone 17
  simulators at the default and largest text sizes, which found the phone
  problems under *Known gaps* (docs/recon/2026-10-15/README.md, 2.1). No
  person has yet run the app and heard a phrase on record.
- **Physical device, 2026-10-25:** the current app installed and launched
  on an iPhone 17 Pro Max, iOS 27.0.1. The owner supplied an informal
  handheld gaze observation, recorded with its limits in
  [the Mac check record](log/2026-10-25-mac-keyboard-checks.md).
  No controlled device check has passed. Formal testing waits for a
  mounted setup; see *Checks that need a real device*.
- **No test sees** VoiceOver announcements being posted, the message's
  scroll reset, the missed-callback watchdog on a physical device (it is
  unit-tested with fakes), or sound. A later temporary simulator trace
  observed 232 real-synthesizer watchdog checks over 239 seconds: progress
  reached the tracker, but the system stayed speaking/unpaused without a
  finish/cancel callback. Three isolated AV controls also timed out without
  Brickson's wrapper; cause remains unidentified, with no audio or wait
  change ([diagnostic](evidence/2026-10-25-duo-design/speech-diagnostic/README.md)). Windowed iPad
  sizes are untested. The 2026-10-25 Mac run checked Duo closed, open,
  partially open and rotated, with recorded failures and test-framework
  limits ([record](log/2026-10-25-mac-keyboard-checks.md)). Later item 6
  measurements queried the reserved regions and reached both native
  Split View panes. The item 6 Spec and scoped drawings are linked, and
  earlier PR #58 head `35bed06` has a green
  [hosted run](https://github.com/MiddleAgedBanana/Brickson/actions/runs/40244703180):
  777 unit cases and 51 UI cases per standard family completed. The AX3
  capacity correction passes 778 native unit cases (769 passed, zero
  failed, one existing #19 skip and eight strict expected failures), with
  a current catalog and 71.2% coverage. Two focused light/dark native
  probes show eight whole Basics tiles after returning 4pt of optional
  category growth; 59 of 60 modeled static layouts remain exactly
  unchanged. Its full standard UI run completed 51 cases per family, with
  one failed AX5 Speaking-wait case each and no other unexpected assertion
  ([receipt](evidence/2026-10-25-duo-design/ax3-growth-ui-results.json)). Earlier complete local
  runs failed one Speaking-wait case per family; unchanged main reproduces
  it on the same iPad, with cause unresolved. Default/AX5 captures were inspected on both
  families; representative Duo active-display captures were also inspected
  ([design record](log/2026-10-25-duo-fold-design.md)). The first UI test
  intermittently showed a blank canvas and failed AX startup on CI despite
  PR #13's warm-up launch, and local cold controls passed
  ([follow-up and recovered CI frame](log/2026-10-25-native-ax5-typing.md)).
  The cause, found on 2026-11-01 in the app's own log inside each failed
  run's result bundle: the app read the voice list on its main thread
  before its first frame, and a just-started simulator's voice service
  took more than 60 seconds to answer, so XCTest's automation session
  gave up. Since #73 the list is read away from the main thread
  (docs/DECISIONS.md, "The voice list never holds up launch"). Its first
  CI run passed, and on the iPhone simulator the first three launches
  were driven while the voice service had not yet answered; one green
  run does not prove the failure gone
  ([cause, evidence and how to read the app's log](log/2026-11-01-voice-list-off-launch.md)).
  Apple's accessibility audit never sees
  Home's "Speaking" line: audits wait for speech to finish, because one
  that ran while the line left reported text with no element (issue #30,
  [`log/2026-10-22-audit-still-screen.md`](log/2026-10-22-audit-still-screen.md)).

## Known gaps

Each names who closes it: *(owner)*, the thread working on it, or the
release in docs/ROADMAP.md when no thread has it yet.

- **Privacy before a push (#145).** A stale or forged tracking ref can
  hide an unpublished commit from `--outgoing`. Agents without the list
  and hook rely on `--outgoing --no-list`. It checks only built-in
  patterns and can miss even those matches in the skipped commit.
  A clean result cannot establish that the push is safe. CI reads the
  commits after publication. The pre-push hook checks the destination
  separately. *(Next privacy check thread, to cover agents without the
  hook while keeping the bridge's local checks offline.)* The hook
  stops a push whose source is written with spaces, such as
  `HEAD@{1 day ago}`, or whose destination has more distinct tips than
  one command line holds, and a connection helper can keep running
  after the lookup's ten-second limit. One limit does not fail closed,
  and the owner accepted it in the security review of #145 by merging
  it: the hook assumes reads and writes at the push
  address reach one repository, as on GitHub. A server that answered
  reads from another repository could make it skip, unscanned, commits
  the destination lacks.
- Home's larger sizes (2026-10-30) have not been tried by a person on
  a device: the switch and head floors are proposals, and no phone holds
  more than touch's sizes, so a gaze, head or switch answer on a phone
  gets touch's (docs/DECISIONS.md, "Sizes that follow how the screen is
  reached", *The fallback, the owner's choice*). Settings' Back to
  Talking keeps touch's frame under the larger sizes, smaller than their
  floors, an exception to invariant 1 the owner accepted on 2026-10-30
  (same section, *Back to Talking keeps touch's frame*). Which floors
  Settings' other controls hold under a larger profile is not recorded:
  its rows keep a 64-point minimum height in every profile
  (`SettingsMetrics.rowHeight`), the navigation bar's standard Back
  buttons keep the system's size, and the guide's Done sits in Back to
  Talking's frame; the next Settings thread measures them and puts them
  to the owner (docs/ROADMAP.md, *The quality bar*, Q3).
  *(device checks, before any build goes to App Review: docs/ROADMAP.md,
  *The quality bar*, Q3 and Q13)* The rest board's late-stage sizes
  (2026-11-01) are proposals too: their 136-point floors and the safety
  row's growth toward 4 degrees rest on a study with a phone's camera
  and people without ALS, not Apple's Eye Tracking. Where the board has
  as many rows as every category (four columns, and a board of eight
  phrases on a phone), its safety row grows out of the tiles (302 points
  tall on the 13-inch iPad in portrait, where every category's are 350;
  92 on the iPhone 17 with Basics, where they are 111), and on the
  iPhone 17 Pro Max a board of six takes head tracking's sizes, which
  make its tiles 110 points tall where touch's with every category are
  138 (with a board of eight it keeps touch's, and its tiles are 108);
  the owner can cap the growth or keep touch's there (docs/DECISIONS.md,
  "The late-stage profile", *Where the board's sizes hold*).
  *(device checks: docs/ROADMAP.md, *The quality bar*, Q11 and Q13; then
  the owner)* At
  touch's sizes, by the engine's model the phrase grid still scrolls (invariant 11) on
  phones smaller than the Pro Max at AX5, on the iPhone 17 at AX3 with
  Bold Text, on a 375×667 phone at every size (at the default size by
  half a point, since typing came to Home), on 320pt windows at every
  size, and on compact windows 667pt tall at AX3; with typing on Home it
  no longer does on the iPad mini and a zoomed 13-inch iPad in landscape
  at AX5, or on regular windows 667pt tall at AX3 (docs/DECISIONS.md,
  "Typing on Home", *Where the starter library fits, measured*).
  The 2026-10-25 simulator measurements replace Duo's outer-display
  prediction: it scrolls 3pt at default, 201pt at AX4 and 249pt at AX5;
  AX5 cannot show a whole tile even after scrolling. The zoomed iPhone
  320×693 grid is only 7pt high at AX4 and zero-height at AX5. These
  restricted windows need an arrangement that can show a whole row;
  paging alone cannot make one fit. What remains needs fewer tiles to a screen: drawn in
  Figma as R1's direction, pages of whole rows with "More, 1 of 2" in
  the grid's last slot (docs/work/typing-on-home.md, *Fewer tiles to a
  screen*), not built, because touch's sizes may scroll. The
  [measured fewer-tiles proposal](recon/2026-10-25-fewer-home-tiles.md)
  now records current whole-row capacities, More's slot cost and windows
  where no complete row fits; it changes no code or release boundary.
  *(R0 item 3, before App Review: docs/ROADMAP.md, *The quality bar*,
  Q3; then the owner)*
- Three pairs of nearly equal spacing values were kept as they were when
  the app moved onto its spacing scale, since changing them changes what
  people see: a dimmed Settings row's words 14 points in beside Settings'
  16-point gutter; Eye Tracking's and the late stage's 15-point gap
  between controls beside the 16-point step; and Home's message field with 6 points around its
  words against the Library editor's outlined field with 12
  (docs/DECISIONS.md, "One spacing scale"). *(the design of the app's
  look)*
- Nothing yet flags a spacing number written into a view instead of a
  step of the scale: the check belongs beside the look rules and known
  exceptions that pull request #114 adds to the forbidden-code check, so
  it waits for that to merge (docs/DECISIONS.md, "One spacing scale").
  The rendered equal-gaps check measures touch's sizes only, as the other
  UI tests ask for them; the engine's gaps are checked in every profile.
  *(the first pull request on the forbidden-code check after #114)*
- The slot plan has no answer yet for more than four everyday categories
  (docs/DECISIONS.md, "Home's slot plan", *Open*), so editing and import
  refuse a fifth (docs/DECISIONS.md, "Three or four everyday
  categories"). Only a store made some other way could hold one; Home
  keeps the fourth and later ones in the fourth cell, which scrolls
  (docs/DECISIONS.md, "Get Attention and Stop on Home"). *(the layout
  engine, a new thread)*
- A library with fewer than three everyday categories can leave Again,
  which speaks, nearest Stop's empty well: the cell under the well can be
  empty (docs/DECISIONS.md, "Get Attention and Stop on Home"; a strict
  known issue in `HomeLayoutEngineTests`). Since 2026-11-05 no edit or
  import can leave fewer than three, the owner's rule (docs/DECISIONS.md,
  "Three or four everyday categories"), so the hazard is out of reach of
  every library Brickson writes; the layout still has no answer for one,
  should a store ever hold one, so it stays on docs/ROADMAP.md, *The
  quality bar*, Q2. *(the owner, after the Snap to Item check, or the
  layout engine)*
- The top of Stop's well is nearest Again, 10 to 12pt above it (up to
  30.5pt where the categories sit lower), which speaks: by the stand-in's model about 10 to 40% of the well by nearest
  centre and about 40% by nearest edge. On the engine's frames Again is
  above it on every width; Yes, two rows up, never is, as the categories
  sit lower where the safety row is short (`HomeLayout.wellDrop`). A
  look resting there after Stop, or on the empty well, could repeat the
  last message. Open, not accepted; the same
  device check as the message hazard decides it (docs/DECISIONS.md, "Get
  Attention and Stop on Home"; a strict known issue in
  `HomeLayoutEngineTests`). It is the only hazard the chain engine finds
  in Home's states
  (`HomeLayoutEngineTests.noChainOnTheEnginesFramesMeetsAHazardButStopsWell`).
  Since typing came to Home (2026-10-24) it is gone on regular widths,
  where Emergency is above the well; on compact widths, while typing,
  Again's slot shows Speak, which says the typed message
  (docs/DECISIONS.md, "Typing on Home"). *(owner if it stays)*
- An alarm warning nobody acts on ("Alert stopped", "Alert failed") gives
  Home's status line to a newer sound problem once the person speaks
  (2026-12-24; docs/DECISIONS.md, "Get Attention and Stop on Home"), but
  not to a message problem: "Message not saved", "Message not restored",
  "Message full" or "Character not added" waits until Get Attention has
  sounded again and been stopped. Left on purpose (2026-12-31, same
  decision): "Message not saved" lasts as long as saving fails, so
  letting it lead would hide a call for help that went silent for as
  long. The cure is a place of its own beside the message. *(the new
  design's build)* Nor to the cut-off of a phrase that was already being
  spoken when the alarm went wrong, which is open there. *(owner)*
  VoiceOver still hears each.
- The rendered-label UI test reads only the quick controls back from
  screenshots, not the categories, whose words now keep 6pt from their
  sides like Emergency's, out of the selection ring's reach
  (docs/DECISIONS.md, "The layout engine", *Home on the engine*).
  *(the next accessibility thread)*
- A Get Attention tone started while the audio session could not be
  activated shows "Sounding" with no warning once a later activation
  succeeds (a phrase, or a retry whose new tone then fails to start),
  though nothing has shown it is heard with the silent switch on
  (docs/DECISIONS.md, "Get Attention", *Open*). *(the next audio thread,
  after a device check)*
- Yes and No border the message (12pt away), so a look resting on it
  can speak one of them. Reduced, not removed: Again no longer shares the
  message's edge, and by the model about 56% of the message is nearest a
  control that speaks by centre and 50% by edge on every window
  (Emergency is nearest the rest), down from about 61 to 67% with Again
  in the first row and 89 to 95% before that, on phones. Recorded as an open hazard, not
  an accepted exception (docs/DECISIONS.md, "Home's slot plan" and
  "Settings on Home"): a device check (Snap to Item by nearest centre or
  nearest edge) decides whether placement can remove it, or its measured
  cost goes to the owner before a dwell, switch, head or gaze profile
  ships. On the layout engine's frames without Phrases and Type it was
  at most 57% by centre and 51% by edge. Since typing came to Home
  (2026-10-24), Phrases and Type are beside the message, as the slot
  plan places them, and it is up to 97% by centre and 89% by edge on
  compact widths, 68% and 62% on regular ones; no placement inside the
  slot plan removes it. **Owner question, before any build goes to App
  Review or the external TestFlight pilot (docs/ROADMAP.md, *The quality
  bar*, Q2):** accept that as a
  named exception to invariant 10, or ask for another placement
  (docs/DECISIONS.md, "The layout engine", *Home on the engine*; "Typing
  on Home" left it as it was). *(the owner, before any build goes to App Review or the external pilot)*
- While typing, by nearest centre, a look resting in the top band of a
  dimmed phrase tile in the grid's top row (up to about 40% of its
  height on iPads, a fifth on phones), or between two of them, is nearer
  Clear's or Put Back's centre than its own tile's, so it can meet one of
  them, which change the message unasked
  (neither loses words: Put Back only brings back what Clear took, and
  Clear can be undone once). By nearest edge nothing is met: the empty
  grid's finding by both rules went when the tiles stayed in place,
  dimmed, except over the empty cells of an Emergency with fewer than
  four phrases (the next item). Open, not accepted, pinned strict in `HomeLayoutEngineTests`
  (docs/DECISIONS.md, "Typing on Home", *Open: by centre, dimmed phrases border Clear and Put Back*). *(owner, before any build goes to App Review or the external pilot)*
- A category with fewer phrases than Home's widest grid has columns
  (four), which the Library lets a family make, is dimmed on Home and
  never shows, and the Library keeps four in a category once it has
  them (docs/DECISIONS.md, "Four phrases in every category", the
  owner's decision of 2026-11-05).
  Three things stay open. Emergency is never dimmed, so an Emergency
  already short of four (no edit can make one, or take one farther
  under) shows its empty cells,
  where a look meets Clear or Put Back while typing and a phrase that
  speaks while browsing; scored, pinned as two strict known issues in
  `HomeLayoutEngineTests` (*Emergency with fewer than four*), and the
  Library tells the family to add phrases. A rest board already short
  of four does the same, measured on 448 windows and pinned in
  `LateStageProfileTests`; no edit, restore or Set Up makes one (*Open:
  a rest board with fewer than four*). Both are on docs/ROADMAP.md,
  *The quality bar*, Q2, for the owner's decision. And the dimming, like
  typing's, assumes Snap to Item stops on a dimmed control, unmeasured
  until docs/DEVICE-CHECKS.md, I8 and B2. *(the owner; the device
  checks)*
- A restored backup can hold a phrase the editor matches to "Yes",
  "No", "Emergency", "Get Attention" or "Help" and refuses:
  a backup's words are never changed. It is expected to cost a Voice
  Control user a second command for that control while the phrase shows:
  the exception to invariant 10 the owner chose on 2026-11-06
  (docs/DECISIONS.md, "Phrases named like Home's controls"). A hand-made
  backup can give a category such a name too, at that cost on every
  board, which follows from the same rule, though the question the owner
  answered named phrases. Both are unmeasured until device check I2.
  *(the device check)*
- On a phone at the largest text sizes the keyboard covers Save and the
  line under it on the Library's editors (iPhone 17, AX5, 2026-11-05).
  Save puts the keyboard away when its line carries a note or a refusal,
  but the line then starts at the screen's foot: Edit Phrase shows
  "Saved. Another", New Phrase "Added “Stop.” to", and the rest is a
  scroll away, a refusal's reason too, past the part of the screen
  Settings keeps. A plain
  "Saved." or "Added" stays behind the keyboard, and Save itself takes a
  scroll or Return to reach. *(the next library thread)*
- On a phone at the largest text sizes a category's screen in Settings
  opens with no phrase row in view: the line kept for a save's result
  above Add a Phrase is 366 points tall (iPhone 17e, AX5, 2026-12-13,
  on `main` as well). *(the next library thread)*
- At the largest text sizes a long Move question shows about one place a
  screen. Every place is as tall as the tallest on its page, whose
  120-character preview sets it: with the largest backup on the 11-inch
  iPad Pro simulator at AX5 (2026-12-13), each place is about 730 points
  tall, and reaching the second of about 500 took six slow drags (three
  on the 11-inch iPad simulator, in a category of about 600). On an
  iPhone 17e simulator at AX5 each place is 2,030 points tall (271 at
  the default size), its words centred, so a screen of it can show only
  a place's fill. It is not new: before the 500-phrase limit the places
  showed whole phrases, so rows were taller still (129,690 points each
  on `main` on the same iPhone at AX5). Equal heights keep a held look
  from resting nearest another place after a move (docs/DECISIONS.md,
  "The Library's question screens"), so a shorter preview in this
  question, or another way to choose a place, changes what the family
  sees and is a design question for its own change. The line naming a
  long list's page is among the question's words, which the screen
  keeps nearest the way back, so on the iPhone 17 simulator at AX5 it
  stood 2,290 points above Previous Places (2026-12-19): after a turn,
  only the places and a dimmed end show what changed. *(the owner, then
  a library thread)*
- The Move question has no resting space. On an iPhone 17e simulator
  with the largest backup at the default text size (`eb83f74`), a tap
  anywhere beside a place, out to the window's edge on either side,
  moved the phrase there, and the 16-point gap between two places is
  split between them at its middle, so no strip does nothing; a place
  cut off by the list's foot did not answer below the foot. `main`
  behaves the same, and so do its Library rows in Settings: it is how a
  standard button that fills a list row answers, not a defect of this
  question. It matters for someone resting a dwell pointer there, since
  a move reorders the person's phrases and the dwell rules keep such a
  control from lying nearest where a pointer rests (AGENTS.md, *Design
  rules for dwell, switch and pointer input*), so it is a question for
  this screen's design, beside the one above. *(the owner, then a
  library thread)*
- On a very long list, a press and drag within a few points of the
  trailing edge can take hold of the system's scroll indicator and
  scroll the list fast: on the Mac's simulator, 16 points of travel
  moved a 500-place Move question about 4,140 points (on `35bebea`,
  before the long lists showed 64 at a time). It is the
  system's behaviour on any long list, `main` included, but a pointer
  or dwell press and drag that lands there can carry someone far from
  where they were, so it belongs with the two observations above in
  the long lists' design. *(the owner, then a library thread)*
- The questions that Restore from a Backup opens (the restore question
  and the recovery screen) first show an empty area under their title,
  with the question's words last. Restore is the Library's last row, so
  Cancel takes its place near the screen's foot, the choices sit just
  above Cancel, and the words go just under it (`LibraryQuestionPlace`;
  docs/DECISIONS.md, "The Library's question screens"). On an iPhone 17
  simulator at the default text size the empty area was about 160
  points tall; at the largest text the words, and on the recovery
  screen the paging rows, were below what showed, with only Cancel in
  view (2026-12-18). `main` places them the same way, and the Move
  question too, from Move Phrase low in Edit Phrase: with the largest
  backup on the iPhone 17 simulator at the default text size, about 370
  points under its title were empty, and no place or Previous Places
  showed before scrolling (2026-12-19). A placement that shows the
  words first without bringing a choice nearer the spot just activated
  is a design question for these screens. *(R0 item 9, then a library
  thread)*
- Past 64 rows, Home's phrases build their rows as they scroll into
  view, and a category's screen in Settings and the Move question show
  64 at a time with Previous and Next; how VoiceOver, Switch Control
  and Full Keyboard Access cross them, and how VoiceOver reads a page
  turn, is not yet checked on a device. None of the three runs in a
  simulator. On an iPhone 17e simulator with the largest library
  (`eb83f74`), 152 slow drags through Basics' 500 tiles on Home and
  back saw every phrase, in order, but on the iPad simulator XCTest's
  Tab presses moved no focus with Full Keyboard Access on. Until device
  check B3 passes, nothing says these lists work with those inputs, and
  no build goes to TestFlight ([DEVICE-CHECKS.md](DEVICE-CHECKS.md),
  B3; docs/DECISIONS.md, "Large libraries stay responsive" and "Long
  lists show a page at a time"). *(the owner, with an agent for the
  build)*
- The first time the software keyboard appears after launch, on the tap
  into the phrase editor's field, the screen is held 317 to 351 ms
  (worst 360) on the 11-inch iPad Pro simulator with the largest backup,
  at the default and the largest text size (2026-12-13). Brickson's own
  code was 4 of about 180 profile samples, and 7 of 198 when the typing
  that followed used the keyboard's own keys; the rest was UIKit setting
  up the simulator's keyboard. A hardware keyboard's disconnect holds it
  249 to 261 ms there, where XCTest fakes the keyboard; 22 of 245 samples
  were Brickson's. Whether a device's first keyboard, or a real
  keyboard's disconnect, takes as long is the Hangs check in *Checks
  that need a real device*. *(the device check)*
- Apple's 100 ms for an activation (docs/ROADMAP.md, *The quality bar*,
  Q5; [DEVICE-CHECKS.md](DEVICE-CHECKS.md), A3) is not met even on the
  Mac's simulator. On the 11-inch iPad Pro simulator, median at the
  default and the largest text size, in ms, with the largest library
  unless said: opening the Move question of a full category 135 and
  124, and 118 and 214 on the iPhone 17e simulator, with its places
  built once (2026-12-18; 238, 225, 222 and 316 before, the last over
  250 ms, and 147 and 138 on the iPad before the Move wording);
  Settings' first open 144 and 147, and 140 and 136
  with only the starter library; typing in the phrase editor 134 and
  134; Home showing a full category 90 to 93 and 135 to 145; Add's
  stall 73 to 78 and 135 to 139; Replace's 74 and 131 (2026-12-13 and
  2026-12-14). A
  category's screen, 86 and 89, and opening the phrase editor, 89 and
  84, are just under. The gate is a device check, which no simulator
  can pass, and the oldest device is expected to be slower, so A3 is
  expected to fail today. The work is R0 item 14 in docs/ROADMAP.md;
  the Move question's opening is the large-library pull request's to
  fix, so that it no longer grows with the category. *(R0 item 14)*
- VoiceOver now says each answer a Library result line shows, once, even
  one that reads as the last, and one already in place as its screen
  opens (2026-12-31; docs/DECISIONS.md, "The Library in Settings"). No
  test here can hear it, nor whether a line said as its screen opens
  waits until VoiceOver has read the screen, as it is asked to, nor
  whether what a delete or a restore did is heard once and not a second
  time from the screen its question covers. docs/DEVICE-CHECKS.md, B2,
  step 4, listens for all three. *(owner, on a device)*
- A change refused after the family went Back or closed Settings is now
  told where they are: as "Change not saved" at the foot of Settings and
  on Home's status line, and on the Library's or a category's line where
  one is in front (2026-12-31; docs/DECISIONS.md, "The Library in
  Settings"). Unit tests choose the place; no UI test makes a save fail, so
  those words have not been seen on a screen, and no step on a device can
  make one fail on purpose. *(a launch argument that refuses saves, with
  the next UI test work)*
- No typing on Home where the keyboard's room reaches the safety row:
  320pt windows at every size, a 375×667 phone from AX3, and the iPad
  mini and a zoomed 13-inch iPad in landscape from AX3. There Type is
  dimmed, with a VoiceOver hint saying why, so the keyboard never covers
  Emergency, Yes, No, Speak or Get Attention on entry. If the room goes
  while typing, the intended behavior is to put the keyboard away while
  typing stays on and the phrases stay dimmed (`HomeLayout.offersTyping`;
  docs/DECISIONS.md, "Typing on Home", *The keyboard's room, measured*).
  A native Duo AX3 tall-to-wide transition instead left the keyboard
  visible on both `35bed06` and the local capacity candidate. A private
  baseline-only trace reports focus false at the settled wide observation;
  the keyboard remains visible. Cause is unresolved and no focus fix is claimed
  ([record](log/2026-10-25-duo-fold-design.md)). The keyboards on these windows are
  not measured (the room is the tallest keyboard measured on their
  shape), so measuring them may give typing back; offering it with the
  covered controls two activations away would be an exception for the
  owner. *(Codex's keyboard check, then the owner)*
- A label with a word too wide for its slot even at the default text size
  is cut short with an ellipsis when it is one word, but in a phrase of
  several words that word can wrap mid-word. No starter label has one
  (`StarterLabelFitTests`). Since 2026-11-05 a family can save a phrase
  with one, with a note that it can wrap on the narrowest screens: the
  owner's choice (docs/DECISIONS.md, "Words wider than Home's narrowest
  buttons"). A category name with one is refused, by editing and import.
  *(accepted by the owner; the layout engine, if it ever gives such a
  word room)*
- At the largest text size some Settings rows hold a word wider than a
  row's room for words, so it breaks mid-word (AGENTS.md, "Words never
  break"): on CI's iPhone 17, "Accessibility" in More Accessibility
  Settings and "Categories" in Phrases and Categories; on a 375-point
  phone, "Shortcuts" and "Reaching" too. Measured from word widths and
  a capture's row geometry, not yet read from captures of those rows.
  The check-in card's rows, which broke the same way side by side, are
  full-width since 2026-11-12 (`SettingsTests` reads their words;
  [`log/2026-11-12-check-in-card.md`](log/2026-11-12-check-in-card.md)).
  CI's first run read every word whole but "Go", drawn whole beside an
  icon the button's rounded end cuts on a row four lines tall, so the
  check also reads past that icon (`RenderedWords.pastItsIcon`), and
  CI's next run read every word whole. Since 2026-12-13 that icon is on
  the fill: a row keeps a one-line row's corner however tall it grows,
  and its words keep room from that corner at the standard text sizes
  (docs/DECISIONS.md, "Concentric corners").
  *(the next Settings thread)*
- A person's colour emoji (a flag's red, for one) can stand under 3:1
  on every fill the app draws: no one colour gives every emoji 3:1, and
  nothing may recolour a person's words. Apple's contrast check passes
  over them only on a control that shows a person's own words, as the
  owner agreed on 2026-12-19 (docs/DECISIONS.md, "Colour emoji in a
  person's words"), and is tried without the exception with each new
  major iOS. *(each new major iOS)*
- Apple's contrast check reads a person's words under the navigation
  bar, which the system fades as a list scrolls beneath it, as failing;
  an engineer at Apple reproduced it, with no fix to apply. The check
  passes over them only on a control of a person's words that starts
  under the bar, as the owner agreed on 2026-12-19 (docs/DECISIONS.md,
  "Words under the navigation bar"), and is tried without it with each
  new major iOS. *(each new major iOS)*
- Apple's contrast check reads the app's own words under the navigation
  bar as failing too, by the same fade: on CI's iPhone on 2026-12-19 it
  named the recovery question's words there, at the largest text, on a
  list its own audit had moved. The owner's exception above covers only
  a person's words. Since then the Restore and recovery questions are
  audited at their end, where at the largest text their words stand
  thousands of points above the screen, so no audit judges them there
  ([`log/2026-12-09-backup-resource-budget.md`](log/2026-12-09-backup-resource-budget.md),
  *The audit's own moves*, *CI on `07e401e`*). Whether the app's own
  words under the bar are excused as a person's are is the owner's
  call, once a test needs it. *(each new major iOS, or the next test
  that audits the app's words under the bar)*
- On windows under 345pt with Bold Text, the message beside Phrases and
  Type is too narrow for "understand.", which can break there; since
  typing came to Home (2026-10-24) this is Home's (docs/DECISIONS.md,
  "The layout engine", *The message on the narrowest windows*; "Typing on
  Home"). 320pt windows need their own arrangement. *(the layout engine,
  a new thread)*
- The running app's frames are not compared with the engine's point by
  point: the UI tests check what the engine predicts for CI's iPhone and
  iPad (fits, on screen, fixed places), not each frame
  ([`log/2026-10-24-home-on-the-layout-engine.md`](log/2026-10-24-home-on-the-layout-engine.md)).
  *(Wave 3 item 5, or a Mac thread)*
- Settings' Back to Talking broke "Talking" across two lines ("Talk-",
  "ing") on CI's iPhone at the largest text size (PR #33's captures).
  Since 2026-10-24 it takes Phrases' frame and a `FittedLabel` in the
  categories' font, which keeps words whole, drops the icon first and
  takes two lines where it must (docs/DECISIONS.md, "Typing on Home");
  no test reads its rendered words back yet. *(the next accessibility
  pass: add it to the rendered-label test)*
- The rendered-label tests read the five English quick-control labels
  (Yes, No, Emergency, Get Attention, Again), and, on an iPad in
  portrait at Home's larger sizes, Phrases, Type and the everyday
  categories (`HomeSizesTests`), and on rest boards of six and eight
  phrases, on CI's iPhone and iPad, the quick controls and every
  everyday category, dimmed or not (`HomeRestBoardTests`); never a
  phrase tile, and nothing at
  AX3. `StarterLabelFitTests` measures every starter label against its
  narrowest slot instead. *(Accessibility coverage checklist)*
- The Get Attention tone is the reference app's placeholder; a
  harmonic-rich replacement and its level under speech need a listening
  check on a device (docs/DECISIONS.md, "Get Attention"). *(owner, with a
  device build)*
- In dark mode, iPad multitasking can lift a window's background from
  black to the elevated gray. Against `#1C1C1E` (UIKit's value, as CI
  read it on 2026-11-15) the accent, control and Emergency fills
  come to 2.84 to 2.96:1, under invariant 6's 3:1. Since 2026-11-02
  every Home button draws a white border in dark mode, and `PaletteTests`
  measures it against the lifted screen (4.5:1 or better), so no button's
  fill meets that screen. Two things there still meet it with no border,
  and since 2026-11-15 `PaletteTests.everyFillKeepsItsContrastBudget`
  measures both, as named known issues, with and without Increase
  Contrast (where the lifted gray is lighter still, `#242426` as CI read
  it, so the ratios fall to 2.59 to 2.70:1): the typing fields'
  2pt edge, the control fill (2.84:1 against `#1C1C1E`), on Home's message
  field and the Library's text fields; and the system's bordered prominent
  buttons tinted with the accent or control fill (2.96 and 2.84:1), on
  Settings' rows, Voice Settings' speeds and setup's choices. A rule-backed
  fix that needs no new colour exists: draw the primary-ink border Home's
  controls draw in dark mode (`HomeButtonLook`) on those too, and a
  primary-ink field edge in dark mode. It changes how they look, so it
  waits for the owner's design of the app's look, which chooses dark
  mode's values and may solve it with brighter dark fills instead. The
  test reads the lifted gray from UIKit; the measured ratios are in CI's
  unit result bundle (the `unit-test-results` artifact's
  `ExpectedFailures`), not its printed log, which leaves out tests that
  record known issues. These are breaches of invariant 6, not accepted exceptions:
  the owner decides whether they wait for the design or get the border
  now.
  *(the owner's design of the app's look; docs/DECISIONS.md, "Colour
  tokens in four appearances")*
- Every colour token has four slots (light, dark, and each with Increase
  Contrast) since 2026-11-15, each holding the one value the app always
  had, so nothing looks different (docs/DECISIONS.md, "Colour tokens in
  four appearances"). What the measurements leave for the owner's design
  of the app's look, which chooses new values, each a named known issue in
  `PaletteTests` that fails loudly when its value is fixed (the design
  review sheet shows every token, shape and control in each appearance on
  an iPhone and an iPad, measured from the pixels: `scripts/design-review/`,
  docs/DECISIONS.md, "A design review sheet in debug builds"):
  - **Fills that look alike** (`theFillsTellApartInEveryVision`, CIEDE2000
    under 15, in all four appearances): Emergency `#C8161E` and Get
    Attention `#B45309` are 2.7 apart for deuteranopia, 9.9 for
    protanopia and 9.1 for tritanopia, close to one colour; the control
    fill `#5A6474` and Stop `#0F766E` are 3.7, 9.7 and 14.8 apart for the
    same three; the accent `#0A60D6` and the control fill 13.9, and the
    accent and Stop 10.9, for tritanopia. Words, icons and places still
    tell each of them apart, so nothing depends on colour alone.
  - **Edges on the lifted dark screen**: the item above.
  - **Increase Contrast adds nothing yet.** Each Increase Contrast slot
    repeats its default value, which `increasedContrastNeverLowersContrast`
    allows; Apple asks for "an increased contrast option for each variant
    that provides a significantly higher amount of visual differentiation"
    (Human Interface Guidelines, Color).
  - **Dark mode reuses light's values.** Apple's own dark colours are
    lighter than its light ones; Brickson's are the same, which is why
    white words leave the fills near 3:1 on dark screens: with white
    words at 4.5:1 on a fill, the fill can stand at most 3.78:1 from the
    lifted gray and 4.67:1 from black, the "contrast budget".
  *(the owner's design of the app's look)*
- Home's controls and message field, Settings' cards and the Library
  editor's field draw a fixed 12-point corner, whatever the window
  around them, where Apple's current design nests corners concentrically
  (Settings' rows keep the system button's own shape). The concentric shapes and their rule exist since
  2026-11-17 (docs/DECISIONS.md, "Concentric corners"), tested in numbers
  and on rendered pixels, but no screen uses them: which control takes
  which kind of corner is the look's. The change that adopts them checks
  that every label stays clear of a larger curve and that each target
  floor holds at a rounder corner.
  *(the owner's design of the app's look)*
- iPad windows the person can resize have two gaps besides being
  untested (*Verification*). No scene has a minimum window size, though
  docs/LESSONS.md, "Windows need a minimum size", asks for one derived
  from the safety controls at the largest text size: `BricksonApp`'s
  `WindowGroup` sets no minimum frame and no `windowResizability`, and
  the reference's `WindowSizePolicy` was not ported (docs/PORTING.md,
  *Port and generalize*). And nothing scores a look resting through a
  resize: Home takes three columns or five from the window's width
  (`HomeLayout.isRegular`: five where each of five columns gets 122
  points, 132 with Bold Text), so dragging an iPad window's edge across that width moves
  controls under a look that has not moved. That is the kind of hazard
  iPhone Duo's changed-window finding is (R0 item 13), and only iPhone
  Duo's windows were checked for it. Its score belongs in the chain
  engine, as a surface for windows that change, never a new script
  (AGENTS.md, *Design rules for dwell, switch and pointer input*, "Score
  chains with the one chain engine"); how iPadOS moves a pointer when a
  window is resized is not known until a device shows it (*Checks that
  need a real device*). Found
  2026-11-03 in a review of the project's documents
  ([log](log/2026-11-03-agents-md-for-codex.md)). *(R0, docs/ROADMAP.md,
  *The quality bar*, Q10; no thread has it yet)*
- Typing on Home (since 2026-10-24) has automated coverage on CI's iPad and
  iPhone simulators, in portrait, at the default text size, with the full
  software keyboard (`TypingOnHomeTests`); `KeyboardProbeTests` checks the
  safety row against the keyboard's room at default and AX5, in portrait
  and, on iPad, landscape. Manual AX5 checks on the owner's Mac
  (2026-10-25) kept the required communication controls above the full
  keyboard on iPhone 17 and the 13-inch iPad in both iPad orientations.
  Put Back was covered on the phone (y=547–624, keyboard top 546).
  A later native-input check on app code `6d040d5` reproduced that
  coverage; Clear emptied the field, but Put Back remained behind the
  full keyboard. The visible software Return key submitted the message,
  and reopening Type retained the draft. This proves visible state,
  not sound ([follow-up](log/2026-10-25-native-ax5-typing.md)). That record
  landed in [PR #59](https://github.com/MiddleAgedBanana/Brickson/pull/59),
  now merged as `e568aa7`; its `0d87ae1` hosted unit/UI checks passed.
  Put Back's
  placement still needs a layout answer. On iPad, Clear and Put Back
  were observed, and Device Hub checked their reachability. Native
  Device Hub activation of Return changed the last-spoken display.
  [Record and screenshots](log/2026-10-25-mac-keyboard-checks.md).
  The later item 6 probes also measured default-text full-screen Duo
  typing in both axes with the full US English keyboard; the core controls,
  Clear and Put Back were geometrically uncovered. AX5 Type was unavailable.
  [Receipts](evidence/2026-10-25-duo-design/native-frame-comparison.md).
  Not checked: windowed iPad/Duo keyboards, the iPad's floating and split
  keyboards, other languages (`KeyboardAllowance`'s *Not covered yet* in
  docs/DECISIONS.md, "Typing is a state of Home"), and on a real device
  whether the cursor and keyboard come at once when Type is chosen by
  Switch Control, Voice Control or a dwell, what a look slipping off the
  keyboard's top row meets, and Return among the letter keys for dwell
  users (docs/DECISIONS.md, "Return speaks"; the checks in
  [`log/2026-10-21-typing-foundation.md`](log/2026-10-21-typing-foundation.md)).
  The status line's "Message not saved", "Message not restored",
  "Message full" and "Change not saved" are unit-tested only. The 2026-10-25 keyboard probes
  measured 375×667 and its zoomed 320×568 window, at default and AX5.
  Standard AX5 projects a 3pt keyboard overlap at Again/Get Attention;
  zoomed AX5 projects larger overlaps. Zoomed default clears the keyboard
  measured by 18pt but fails the conservative band, so that one result
  does not establish that Type can be enabled. Probe and Home are separate
  launches; no actual keyboard covered Home in these restricted states.
  The device checks are in *Checks that need a real device*. *(Codex on
  the owner's Mac, then the owner's devices)*
- The Library's screens (docs/DECISIONS.md, "The Library in Settings")
  leave these open. The share sheet cannot hold Settings' idle reset, so
  a reset can return Settings to its root behind it. The chain engine
  does not follow past the share sheet or the file picker, nor where a
  look rests after the picker closes, nor into New Phrase, New Category
  and Rename Category, whose Save is dimmed until a family member types
  ("The Library's question screens", *Not scored*). The Figma drawings
  of a category's rows, Delete, Change Picture and the Restore question
  show the first version, before the chain engine moved them
  ([work file](work/library-screen.md), *What building it changed*).
  Whether the file picker reads a backup from iCloud Drive, and the share
  sheet's AirDrop and Mail, need a device (*Checks that need a real
  device*). A Replace that would remove the person's own words is
  refused; a safety-copy exception is not adopted and requires the
  owner's decision before implementation (docs/DECISIONS.md, "Replacing
  the library"). *(R0 item 6 follow-ups; the device checks, the owner)*
- `rollback()` crashes SwiftData after deletes, even without a cascade
  (issue #19, seen with Xcode 26.6 on iOS 26.5). Brickson never calls it.
  Run once on 2026-11-05, the reproduction passed with Xcode 27.2 on an
  iOS 27.2 simulator, in memory; not on a store on disk, a device, or
  iOS 26 with this Xcode. It stays disabled and the rule stands, because
  Brickson also runs on iOS 26. The result is on issue #19. *(nothing
  left for the probe)*
- On the owner's Mac, on the iPhone simulator, the app sometimes reported
  no idle for over a minute after Save on New Category, so
  `LibraryTests.testCategoriesStayBetweenThreeAndFour` ran past
  Settings' 90-second reset and failed. Run five times each on 2026-11-06,
  unchanged `main` and PR #82's branch both failed once and ran slow
  once; it has not failed on CI
  ([`log/2026-11-05-phrases-named-like-controls.md`](log/2026-11-05-phrases-named-like-controls.md)).
  Probably the fault that turning UIKit's animations off in UI tests
  ended a week later (docs/DECISIONS.md, "Tests", 2026-11-13): on
  2026-12-22 six runs on that Mac passed with XCTest waiting for no
  animation after that Save
  ([`log/2026-12-22-keyboard-up-back.md`](log/2026-12-22-keyboard-up-back.md)).
  *(nothing left to do unless it comes back)*
- GitHub's `xcode-27` machines do not all run one image while a new one
  rolls out, so one run's jobs can differ and a re-run can land on
  another image. On 2026-11-06, PR #82's jobs ran on image 20261104.0337,
  which has Xcode 27.2 and iOS 27.2, and on 20261026.0314, which has only
  27.2's release candidate, so `scripts/select-xcode.py` skipped it and
  took 27.1 with iOS 27.0. Nothing is pinned, on purpose
  (docs/DECISIONS.md, "Build with Apple's current Xcode"), and nothing
  needs changing: it ends when GitHub finishes the rollout. A new image
  can also be faulty: on 2026-11-16, from about 00:15 to 10:50 UTC, jobs
  that landed on image 20261112.0361.1 (macOS 27.2) lost their simulator
  or crawled to the 90-minute limit, other developers reported the same
  (`actions/runner-images` issues 15334 and 15337), and GitHub went back
  to 20261104.0337.1 that day. On 2026-11-19 GitHub published a
  pre-release image with the same macOS, 20261119.0378. On 2026-12-16
  GitHub published 20261216.0451, which adds Xcode 27.3 (27C47) but,
  by its published software list, no iOS 27.3 simulator: GitHub said 27.3
  was late because it installs a newer simulator system on the whole
  machine (`actions/runner-images` issue 15534). A job there builds with
  27.3 and tests on iOS 27.2 until GitHub adds the runtime (run
  50256860488, 2026-12-18); nothing is pinned to wait for it
  ([`log/2026-12-18-xcode-27-3.md`](log/2026-12-18-xcode-27-3.md)).
  When jobs lose
  the simulator or stop at their limit, read the image's version at the
  top of the job's log first ("Runner Image"): a second try may land on
  the older image
  ([`log/2026-11-19-ui-tests-wait-for-a-settled-mac.md`](log/2026-11-19-ui-tests-wait-for-a-settled-mac.md)).
- `HomeAccessibilityOrderTests` failed now and then on CI, always in its
  first state, "just opened", on the iPhone and the iPad, at both text
  sizes, reading Home in screen order (Phrases and Type first). The
  cause, found 2026-11-17 in the app's own log in CI's result bundles:
  until SwiftUI had applied `accessibilitySortPriority`, the tree XCTest
  read listed a container's elements in the order they are declared, and
  Home declared its regions and the safety row's controls top to bottom.
  On one run (#125's, 44135506925) the first tree read was in that order
  in 9 of 39 iPhone launches and 2 of 39 iPad ones, for 0.35 s to at
  least 3.9 s on a drawn, still Home; only the order test checks it. Home
  now declares them in the order they are reached (`HomeRegion.allCases`,
  `HomeRegion.safetyRowOrder`), so the controls' order is the same before
  and after the sort, with every control's, region's and text's frame
  unchanged on the iPhone 17 and iPad Pro 13-inch simulators in portrait
  and light (docs/DECISIONS.md, "Home's scan order and names";
  [`log/2026-11-17-home-order-before-sorting.md`](log/2026-11-17-home-order-before-sorting.md)).
  Not known: whether a person's VoiceOver or Switch Control ever met the
  old order on a device; the window was seen only on CI's simulators. The
  test still reads again after a wrong first read and says what it saw,
  so a failure of another kind would show. No unit test notices if
  `HomeView` goes back to declaring them in screen order: only this
  test, when SwiftUI sorts late, and the log's script on CI's result
  bundles. *(closed 2026-11-17; the next thread whose CI shows it reopens
  it)*
- `SettingsTests.testAnIdleSettingsReturnsToItsFirstScreenAndStaysOpen`
  failed now and then with "Family Setup did not open" (or its tap found
  no hit point) on commits that did not touch it: 2026-10-22,
  2026-11-08, 2026-11-12 (38 minutes into its job, at a load of 26),
  2026-11-17 (at a load of about 510), 2026-11-21 (run 44902798573,
  after the settle wait, at a load of about 125) and 2026-11-23 on
  `main` (run 45119137212), so the machine's load did not explain it.
  The cause, shown on the 2026-11-21 and 2026-11-23 runs and consistent
  with the four before them as recorded, was in the app, not the test
  (this closes kind H in
  [`log/2026-11-19-ui-tests-wait-for-a-settled-mac.md`](log/2026-11-19-ui-tests-wait-for-a-settled-mac.md)):
  an untouched Settings
  rebuilt every screen at each idle limit (`.id(activity.resetCount)`),
  for as long as it stayed open, and a tap whose touch spanned a rebuild
  was never delivered. On CI on 2026-11-21 the tap began about 0.18 s
  before the 3-second redraw; on 2026-11-23 each of XCTest's three tries
  began its search for the row before a redraw and was refused after it
  for want of a hit point, the row it had found having been replaced. On the owner's Mac, 2 of 60 taps swept across the first reset
  were lost, then 10 of 40 aimed at it, and the app's own log showed no
  attempt to open Family Setup in any lost one. At the real 90-second
  limit the window was narrower but the same: an activation on Family
  Setup at that instant did nothing. Settings now resets only after use
  (docs/DECISIONS.md, "Settings resets when idle and never closes",
  2026-11-22), and with it 0 of 40 aimed taps were lost
  ([`log/2026-11-22-settings-reset-only-after-use.md`](log/2026-11-22-settings-reset-only-after-use.md)).
  `HomeSizesTests`' failure on #130's first push, at Set Up Step by
  Step, had another cause: Family Setup did open, then XCTest's looks at
  the app took about 31 s each on a stalled machine (before the settle
  wait), and Settings' real 90-second reset returned it to its first
  screen before the tap. *(closed 2026-11-22; the next thread whose CI
  shows it reopens it)*
- At least twenty CI jobs from 2026-11-13 to 2026-11-22, twelve "Unit
  tests" and eight iPad UI jobs, never an iPhone one, were cancelled by
  nobody: only "The operation was canceled." in the log, no new push, far
  from any time limit, and the rest of the run carried on. A cancelled
  Mac job keeps `github-agent-log.txt` in its results
  (`scripts/github-agent-log.sh`), and the three caught so far say the
  same: 9.3 to 10.9 minutes after the simulator began to start, GitHub's
  agent on the machine, silent for four to six minutes before, had its
  requests time out, lost its session with GitHub ("Runner session is
  invalid") and cancelled the job itself as it shut down. In all seven
  such jobs whose timeline could be read, our build had run for under 20
  seconds: the Mac was swamped by iOS's own start of the simulator, whose
  daemons run at priority 31, above GitHub's agent at 20. The
  pull request of
  [`log/2026-11-22-simulator-start-in-the-background.md`](log/2026-11-22-simulator-start-in-the-background.md)
  runs that start-up work in macOS's background band from the moment
  the simulator has started (a minute after its boot at the latest)
  until the build is done, then takes that setting off every one of its
  processes, checked, and waits for the Mac to settle before the first
  test (docs/DECISIONS.md, "Tests", 2026-11-22). No job cancelled itself
  in that pull request's four CI runs on its last code change's scripts, but
  whether that ends the cancels needs about twenty runs on `main`. For a
  job cancelled by itself after it merges, first check that its
  simulator's record shows the start-up work was put in the background:
  the script carries on without it when the watcher did not start or
  could not claim the simulator. If it was, the agent starves on
  something else, and the job's `github-agent-log.txt` and the agent's
  lines in the record are where to start. Until then, a second try of such a job is the
  remedy. How to read the agent's log is in
  [`log/2026-11-21-github-agent-log.md`](log/2026-11-21-github-agent-log.md).
  *(the next thread on CI, after about twenty runs on `main`)*
- Whether the wait before the UI tests ends the waits that ran out on a
  busy Mac is measured on one CI run so far: six UI jobs, all passed,
  no step stalled, at a cost of about eight minutes a job. After about
  twenty runs
  with it on `main`, count again with the script in
  [`log/2026-11-19-ui-tests-wait-for-a-settled-mac.md`](log/2026-11-19-ui-tests-wait-for-a-settled-mac.md):
  a wait that ran out in a test started on a settled Mac has another
  cause and needs its own look. *(the next thread on CI)*
- `CornerShapesTests.aConcentricShapeTakesItsContainersCurveLessTheRoom()`
  failed twice in a row on 2026-11-19, on pull request #127, which
  changes documents only, and again on 2026-12-11 on #146, which
  changes no app or test code
  ([record](log/2026-12-11-guard-clean-copy.md), *The second review
  round*): each time it measured a 26-point corner
  where the rule gives 30, after the renderer timed out ("image
  provider ... timed out"). The same app and test code passed it on
  #127's previous push, on #130's run the same evening and on #146's
  next push. 26 is
  what the test's own note says measuring along the diagonal would give.
  Cause unknown; on #127 a second try did not clear it. *(the next
  thread on corners or CI)*
- Apple's audit reported "Dynamic Type font sizes are partially
  unsupported" on almost every text of a screen at once in four CI iPad
  runs from 2026-12-15 to 12-22, on three screens
  ([issue #149](https://github.com/MiddleAgedBanana/Brickson/issues/149)).
  The cause is shown: Apple's check gives each of its twelve text sizes
  about a fifth of a second and measures whatever is drawn. An app that
  gets no processor time in it never draws that size, and pausing the
  app there gives the same finding. What held the app up on CI was not
  seen directly: neither the machine's load nor Brickson's own processor
  time sets the third run's failed sweeps apart from the ones that passed
  beside them
  ([`log/2026-12-22-settings-paths-recheck.md`](log/2026-12-22-settings-paths-recheck.md),
  *The Dynamic Type finding on CI, a third time*). No fault a person could
  meet was found: the app draws a new size within a few hundredths of a
  second, and its text grows at every size (no device measured). UI-test
  launches now draw a new size first in that wait
  (docs/DECISIONS.md, "Tests", 2026-12-22;
  [`log/2026-12-22-text-size-check-race.md`](log/2026-12-22-text-size-check-race.md)).
  On the owner's Mac, with the app paused in every wait, the test that
  failed on CI failed 6 of 6 runs without this and passed 12 of 12 with
  it; what CI does with it shows only over time. If it comes back, follow
  [`log/2026-12-19-step-4-dynamic-type-audit.md`](log/2026-12-19-step-4-dynamic-type-audit.md),
  *If it happens again*, and count that sweep's sizes in the recording
  first. A finding on one text, or a text that does not grow there,
  points to a real fault: fix it test first. Almost every text at once
  with a size missing fits this cause again, once that list's other steps
  back it up. Almost every text at once with all twelve sizes there does
  not fit it, and needs a cause of its own. The issue was closed on
  2026-12-24. Still open: the longest text-size checks, on a full
  category's Move question, took 13 to 14.2 seconds on CI's iPad that
  day, and Apple's check gives up at about 15, so a slower machine could
  run out of time there and fail the test with nothing wrong on the
  screen. About three quarters of it is Brickson laying out the page's 64
  rows again, 0.5 to 1.1 seconds a size on CI, so the fix is rows that
  cost less, never a retry or a shorter check
  ([`log/2026-12-24-ci-headroom.md`](log/2026-12-24-ci-headroom.md),
  *The text-size checks' own limit*). *(a thread on the Mac, which can
  measure the rows)*
- Brickson crashed 5.5 to 8.1 seconds after launch in four CI UI tests
  in 12 days, on different tests and branches (2026-12-08, 2026-12-10
  and twice on 2026-12-20, one of them `main`'s run of `5ec638d`), each
  inside Apple's own accessibility code: the queues that load
  accessibility support into an app (AXCodeLoader, AXBinaryMonitor),
  with signs of memory corruption (a bad address, or a lock released by
  a thread that does not own it). No Brickson code is on any crashing
  thread. In two of the four, the app's launch read of the installed
  voices was waiting inside Apple's speech service at that moment, and
  on every launch Apple's own log warns about that read: "Potential
  Structural Swift Concurrency Issue: unsafeForcedSync called from
  Swift Concurrent context". Not shown to be the app's fault, and not
  ruled out. Apple does not document when that code runs; on a
  simulator it runs when XCTest reads the app through accessibility, as
  VoiceOver, Switch Control and Voice Control reach an app on a device,
  so it may be within a person's reach; no device has shown it.
  Evidence:
  [`log/2026-12-20-idle-reset-and-launch-crashes.md`](log/2026-12-20-idle-reset-and-launch-crashes.md).
  Since 2026-12-20 the voice read runs on a queue of its own, outside
  Swift's concurrency threads, as Apple's warning asks
  ([`log/2026-12-20-voice-read-outside-swift-concurrency.md`](log/2026-12-20-voice-read-outside-swift-concurrency.md));
  that is not shown to end the crashes, and only CI's record over the
  following weeks can show it. A crash after that change shows only
  that the move did not prevent it, not that the read plays no part;
  its report goes to Apple. *(CI reliability work; the report to Apple
  is the owner's to send)*
- Settings' Get Attention place is still empty, although AGENTS.md's
  design rules say "Settings opens on a large way back and a start-only
  Get Attention". Scored on 2026-10-24, Get Attention there would sound
  the alarm unasked on every window, 2 to 5 chains each, mostly from the
  standard Back button just under that place, so it was not added.
  Keeping it out, adding it anyway or finding a place first is the
  owner's decision (docs/DECISIONS.md, "Get Attention in Settings' bar:
  the owner decides"); the AGENTS.md wording for keeping it out is
  proposed in
  [`log/2026-10-24-settings-chains.md`](log/2026-10-24-settings-chains.md).
  Settings' sound line stays at the foot of the cover, where its nearest
  controls are the rows a screen has scrolled to its lower edge, some of
  which speak a sample or change a setting; a place whose neighbours do
  neither comes with Get Attention's, if it comes. *(the owner, then a
  new thread)*
- Chains of activations through Settings' screens are scored on its
  first screens, on every step of Set Up Step by Step and on Voice
  Settings (`SettingsOnHomeTests` with the chain engine, on CI's iPad and
  iPhone; docs/DECISIONS.md, "One chain engine for dwell safety"). The
  steps after the second (the voice, turning on what was chosen,
  keeping Brickson open, the summary) are followed since 2026-12-07,
  and three hazards are open there, not accepted, until a placement
  removes them or the owner accepts them, and reported by
  `SettingsOnHomeTests` without failing: a look held on the second step's Next meets a speed or a
  voice on the voice step (CI's iPad at both text sizes and in
  landscape, the iPhone at the default size), one held on the voice
  step's Next meets Open Dwell Control Settings, which leaves Brickson
  (the iPhone at the default size with Eye Tracking alone chosen), and
  one held on the summary's Done meets the check-in card's rows and
  answers the check-in (the iPhone at the default size, the iPad at
  AX5) (docs/DECISIONS.md, "The later setup steps, reached with a held
  look"). *(the new design's build)* Since 2026-10-30 no other hazard
  is open on the scored screens in the models: a held look no longer saves a setup
  answer or closes Settings under the look, on CI's windows or on 630
  swept ones, and `SettingsOnHomeTests` fails on any (docs/DECISIONS.md,
  "The first step's own rows"); each of the second step's choices lies
  where a look resting on Next meets Next again (docs/DECISIONS.md, "The
  late-stage profile", *Where the second step's choices start*).
  Settings' Family Setup row is placed from Home's frames, Set Up Step
  by Step takes its frame in Family Setup, and Learn About Each Way
  takes that frame on the first step; its guide opens as a cover of its
  own with Done in Back to Talking's frame, the answers start below
  every place a look can be resting on the way in, and Next only moves
  on (the check-in card's Go Through Setup Again answers the check-in
  instead, and opens the first step with Learn About Each Way in its
  frame). A device check says whether it binds. Since 2026-11-12 the
  card's rows are scored too, where the card shows without scrolling
  (`SettingsChainsTests`, and `SettingsOnHomeTests` with
  `--check-in-due`, which passed on CI's iPad and iPhone at both text
  sizes in pull request #103's run 43249231746, on `0c53792`):
  once the card is answered, the first step Set Up Step by Step opens
  on that visit starts its answers below where the card's rows were,
  so on CI's windows its first screenful shows no answer, and the second
  step it leads to keeps its choices clear of that place too, since a
  look over it meets the first step's Next (CI's UI run found a held
  look there choosing a category under the bar; docs/DECISIONS.md, "The
  late-stage profile", *After the check-in, clear of the card's place
  too*). Go Through
  Setup Again's step takes the place the button showed in as it was
  chosen, however far Family Setup had scrolled, as the Library's
  questions do, and the model scores it scrolled; Set Up Step by Step
  still takes its row's place in the content, so with Family Setup
  scrolled a look can rest elsewhere on its step, and whether it
  should follow Go Through Setup Again is the next Settings thread's to
  decide ([`log/2026-11-12-check-in-card.md`](log/2026-11-12-check-in-card.md);
  docs/DECISIONS.md, "The first step's own rows", *Where Go Through
  Setup Again showed, scrolled or not*). On narrow or short windows at large text
  sizes the first step's first screenful shows no answer, so a family
  scrolls to answer. On a phone the second step's first screenful shows
  only the choices that can sit under its words without meeting a look
  on Next (Every Category and the first category on the iPhone 17 at the
  default size, none at AX3 and larger, where the words fill it), and
  the rest start below the bar, past a gap, where the family scrolls to
  them. On short, very wide windows (wider than about 1300
  points and at most 667 tall, at the default text size), Home's
  Settings lies as near Back to Talking as the row, as before. If
  Settings' first screen has been scrolled when its row is chosen,
  which only happens where its content is taller than the screen, Set
  Up Step by Step takes the row's place in the content, not on the
  screen; placing it from the scroll position would make a place depend
  on what the person did (invariant 8). The 2026-10-26 Mac check measured
  matching unscrolled AX3 row frames in light and dark, in both iPad
  orientations and phone portrait. On the phone at AX5, a 90pt root scroll
  reproduced the gap: the old row centre became empty space on Family
  Setup. Physical held-look checks remain unverified; the
  [record includes screenshots and a mounted-device procedure](log/2026-10-26-settings-simulator-checks.md).
  *(a device check, then the next Settings thread)*
  Since 2026-11-12 Voice Settings is scored too: on main's CI frames a
  look held after Family Setup's Voice Settings row met a speed, which
  sets the voice's speed and plays a sample, and now Back to Family
  Setup takes the place the row showed in, scrolled or not, with the
  speeds and voices below it (docs/DECISIONS.md, "Voice Settings,
  reached with a held look"; read in the app on CI's iPad and iPhone,
  where the row showed whole, by pull request #105's run 43307160244).
  Not scored yet: the chain through iOS's Personal Voice question once
  the Ask button shows (after answering, the look rests where the
  question's button was, over whatever Voice Settings has there), which
  needs a device that supports Personal Voice and is part of device
  check D1; resting over Voice Settings' own words (Speed and its
  sentence, Voice), just above controls that change the speed or the
  voice; resting over the check-in card's own words; Family Setup
  scrolled before a row other than Go Through Setup Again or Voice
  Settings is chosen, the card's other rows on the phone at the largest
  text size included, where the card lies below the first screenful;
  the first step's guide scrolled; the later steps scrolled, and the
  step that turns on what was chosen with other ways chosen; Family
  Setup reopened once the check-in was answered; and Settings' other
  screens.
  Since 2026-10-30, answers change Home's sizes as Settings closes;
  Settings' first screens over a larger Home are scored
  (`ProfileChoiceTests`), and `HomeSizesTests` audits them over the
  larger Home a person's first launch has (passed on CI, #70);
  the screens above are not
  ([`log/2026-10-21-settings-and-first-run.md`](log/2026-10-21-settings-and-first-run.md),
  follow-up 10). *(Settings' other screens: a new thread)*
- CI compiles only the Debug configuration. Warnings are errors in
  Release too, and code under `#if DEBUG` compiles differently there, so
  a warning only Release sees would first stop an archive. The Release
  build for a device compiled unsigned on the owner's Mac on 2026-11-05,
  with no warnings ([`log/2026-11-05-phrases-named-like-controls.md`](log/2026-11-05-phrases-named-like-controls.md)).
  Before the first archive, run
  `scripts/test.sh device -configuration Release` on
  the Mac again ([`log/2026-10-23-warnings-as-errors.md`](log/2026-10-23-warnings-as-errors.md)).
  *(the owner's Mac, or an agent on it)*
- English only. `scripts/test.sh unit` brings the String Catalog up to
  date (xcodebuild alone does not), and CI fails when the committed one
  is stale. The voice sample sentence in `SpeechService` is not in it
  yet (Voice Settings no longer shows `SpeechRateSteps`' rate names). *(Test seams and CI evidence)*
- No off-main test reaches the real KVO closure (the volume handler is
  called directly). The synthesizer and tone-player delegates, the
  Personal Voice answer (the closure handed to the system, built by
  `SystemPersonalVoice.forwardingAnswer`, and the answer awaited through
  `SpeechService`) and a session notice are tested from a background
  thread, and the voice list is tested to be read away from the main
  thread and outside any task (docs/LESSONS.md). *(R0, item 4)*
- The audio session stays active after speech, so other apps' audio does
  not resume by itself. This is a decision, not an oversight
  (docs/DECISIONS.md, "Background audio"); `.releaseWhenIdle` waits on a
  device check. *(owner, with a device build)*
- If SwiftData cannot create even an in-memory library, the app stops
  (`fatalError` in `PhraseLibraryStore.openForApp`). *(owner)*
- Personal Voice permission is still asked at first launch without
  explanation. Voice Settings' explained Ask button is built
  (docs/DECISIONS.md, "Asking for Personal Voice from Voice Settings") but
  shows only under `.fromSettings`, which waits for device check D1; a
  debug build launched with `--personal-voice=ask-from-settings` is the
  build D1 needs. If D1 passes, the switch is the first line of
  `AppAudio.personalVoiceAskPolicy(for:)` ("Personal Voice permission is
  asked at launch, for now"). *(owner, with a device build; then an
  agent)*
- Words that get longer while Voice Settings is open still push what is
  below them down: the Personal Voice card going from ready to turned
  off (docs/DECISIONS.md, "Voice Settings keeps its places while it is
  open"). When Automatic moves to another Personal Voice
  because the kept one is gone, no line says so yet
  ([`log/2026-10-22-voice-screen.md`](log/2026-10-22-voice-screen.md),
  *Follow-ups*). *(the next Settings thread)*
- Every sentence of the privacy policy describes something built since
  the Library (2026-11-05) built editing and exported backups
  (docs/APP-STORE.md, section 3, lists each sentence). The sections for recorded phrases, caregiver alerts and
  Siri and Shortcuts, which 1.0 does not ship, were deleted on 2026-10-23
  ([`log/2026-10-23-accessibility-page-and-privacy-trim.md`](log/2026-10-23-accessibility-page-and-privacy-trim.md)
  keeps their words). *(App Store readiness and ASO)*
- iPhone Duo: Wave 3 item 6 now allocates Home from typed fold and
  camera rectangles, including inactive regions, with even phrase lanes.
  In six native simulator poses, strict checks found no fold/camera
  intersection in static Home controls or geometrically cropped tiles;
  32 full AX tile/camera intersections remain off the AX5 browsing
  viewport. Clipping is not physical Snap proof. Browsing shows eight
  whole tiles at default text in all four full-screen open rotations,
  and four at AX5 (trailing content 14–82pt). Closed shows six at default
  (3pt trailing extent) and none at AX5 (249pt extent). Later bounded native Basics/light probes
  established actual top-to-bottom travel of 82pt in one wide AX5 window,
  14pt in one tall AX5 window and 8pt in the paired default pane, each
  after actual movement and aligned endpoints. These are three samples,
  not maxima for every pose/category ([measurements](evidence/2026-10-25-duo-design/measured-scroll-results.json)). The measured pane inputs produce eight/zero whole
  tiles at default/AX5 in the earlier pure pane fixtures. The later native
  paired left pane shows six/zero, with a newly returned inactive bottom
  occlusion; original active-display captures are in the implementation
  record. Other pane arrangements remain unverified. Default inner-display typing keeps the core
  controls, Clear and Put Back above the full US English keyboard;
  AX5 Type is unavailable. Settings' root Back stays within Phrases,
  but AX5 rows still intersect the fold. The original current19-case Home
  checks fail in closed/open poses (1/9 failed cases respectively).
  Native Family Setup's standard Back is trailing; its AX5 chain reaches
  Back to Talking and Get Attention. Unchanged main reproduces that exact
  path, outside the accepted first-step-only scope. The
  [native comparison](evidence/2026-10-25-duo-design/native-settings-chain-results.json)
  retains it as an open baseline failure. A [changed-window diagnostic](evidence/2026-10-25-duo-design/transition-report.md)
  finds added hazards under hypothetical pointer-coordinate maps;
  actual platform mapping is unknown, so that gate has not passed.
  PR #58's review scope is fold/camera allocation, the measured AX3
  capacity correction and the verified drag-to-speech repair; it does not
  close every Duo release gate.
  Settings/setup remain broader R0-13 work;
  no new exception is accepted. The
  [implementation record](log/2026-10-25-duo-fold-design.md) and
  [native comparison](evidence/2026-10-25-duo-design/native-frame-comparison.md)
  distinguish native measurements from the illustrative Settings model.
  The [earlier Mac record](log/2026-10-25-mac-keyboard-checks.md) preserves
  app `8316743`'s failures before PR #56. Earlier local standard UI suites
  fail the same Speaking-wait case also reproduced on main; their cause
  is unresolved and the failed suites are retained. Earlier `35bed06`
  has green hosted unit/UI checks. The AX3 growth correction
  passes 778 native unit cases and two focused light/dark probes; its
  full standard UI run completed 51 cases per family with one failed
  AX5 Speaking-wait case each. Retained typing from tall to wide
  leaves the keyboard visible on baseline and candidate; a baseline-only
  trace also reports focus false. This separate failure remains unresolved.
  Physical testing stays deferred;
  CI still has no Duo family and screenshots are required from April 2027
  (docs/DECISIONS.md, "iPhone Duo"). *(R0 item 13 / Wave 3 item 6)*
- **Open, outside PR #58:** the private AX5 capacity alternative is
  unselected and is not part of the shared app; automatic keyboard
  dismissal after a tall-to-wide Duo turn still fails; Put Back remains
  covered by the phone's AX5 keyboard. (The intermittent startup flake's
  cause was found on 2026-11-01 and fixed by #73: *Verification*.) The
  drag investigation first found a reflected XCTest coordinate and
  passing long paths; a later verified
  80pt tile-start drag proved a shared-app bug by speaking on release.
  Its cause was found on 2026-11-11: a Button speaks on lift unless the
  scroll view takes the touch over, which a fitting grid's disabled
  scroll view never did (docs/DECISIONS.md, "Phrase-grid drag
  cancellation", *Why a drag spoke*).
  The repair keeps native pan handling even when tiles fit, using the
  same standard Buttons and ScrollView with no fitting-content disable
  and `.scrollBounceBehavior(.always)`. Removing the disable alone failed.
  The recovered private AX5 source also reproduces the original gutter
  failure; only these two scroll modifiers change its light/dark result
  to passing. Its full flow/suite and capacity design remain unselected
  and unverified. [Failures, source recovery and bounded passes](log/2026-10-25-duo-fold-design.md#pr-58-continuation-and-drag-investigation-2026-10-26).
  Before the extra batch, selected runs passed all seven cases on each of
  Duo, iPad and iPhone: the five `PhraseDragTests` cases (including the
  1.5s hold, first taps and static/fitting settled frames) plus two existing
  slow-press cases, with no skips or expected failures. The pre-extra-batch
  unit gate passed 778 total: 769 passed, zero failed, one existing #19
  skip and eight strict expected failures; catalog current with `CI=true`,
  coverage 71.1% (7,026/9,875). The later pre-extra-batch hosted checks
  pass units and all 56 UI cases per family (iPad 51 passed / 0 failed /
  2 skipped / 3 expected; iPhone 48 / 0 / 6 / 2). Complete local UI on
  `4c02a0c` ran 56 per family but each failed only the old AX5 Speaking waits
  (iPad 50 / 1 / 2 / 3; iPhone 47 / 1 / 6 / 2). PR #58 is still a draft:
  the owner authorized one extra repair batch after two post-green fix
  pushes, for the missing renderer initial-region top inset and a native
  test that must prove all eight tiles fit before its unconditional
  settled-frame comparison. [Intent, Spec and Plan](work/layout-engine.md#owner-authorized-renderer-and-fitting-test-review-batch)
  preceded implementation. P1's native default-text light/dark iPad
  reproduction fails both cases with eight intended assertions: Phrases
  y40 instead of the independently expected y62 crosses a synthetic
  y52–62 band, while Settings' Back is y62. [Original images, frame JSON
  and provenance](log/2026-10-25-duo-fold-design.md#extra-batch-rendered-red-result-and-unverified-implementation)
  distinguish this fixture from an actual OS pose. The renderer now
  consumes the allocated first inset through a standard spacer; P2 now
  requires actual fit in the default light/dark native cases and compares
  their settled tiles unconditionally. The affected final-source iPad
  selection passes 10/10 without skips or expected failures; seven runtime
  audio-session diagnostics are retained. Ordinary zero-inset frames
  match exactly across 40 light/dark comparisons. A 1pt clipped-viewport
  App variant passes with the fit flags off and fails before input with
  them on, proving the guard; all 153 Swift/project-source hashes were
  restored. [Green and mutation evidence](log/2026-10-25-duo-fold-design.md#extra-batch-ipad-green-and-fitting-guard-proof).
  The affected final iPhone selection also passes 10/10 with retained
  runtime audio diagnostics. Extra-batch full units pass 781 total:
  772 passed, zero failed, one existing #19 skip and eight strict expected
  failures; catalog current under `CI=true`, coverage 71.2% (7,054/9,903).
  The final affected Duo selection passes 7/7, zero failures/skips/expected
  failures, with seven retained runtime audio warnings, on the actual
  OS-reported opposite tall open/flat window (180 degrees), without a
  synthetic reservation fixture. Coordinate and default fitting guards
  passed; all 153 source hashes match final and all three owned simulators
  are shut down. At this recorded pre-push checkpoint only new-head hosted
  CI and review resolution remain pending after the single authorized
  push; live PR checks/review state provide the subsequent result. These
  selections are not new full ordinary UI runs; no Release/device proof
  is inferred. Two Greptile conversations
  remain open, Codex review is running and security review completed with
  no reported findings at this checkpoint. The extra batch needs its own
  final-source gates; current-head PR checks govern review readiness. The recovered
  private source is preserved in ignored `build/recovered-private-source.tar.gz`,
  with all 87 restored App hashes verified inside the archive. Engine
  geometry, floors and capacity are unchanged; the renderer is corrected
  to consume those allocations. No input-profile rule or
  release exception is accepted.
- The app icon is a placeholder; `design/brand/` is not installed. *(Release chores, R0 item 11)*
- Siri's alternative name "Brick Son" (`INAlternativeAppNames`) has no
  effect yet: Apple applies it only to apps with Siri support, which
  Brickson does not have (docs/DECISIONS.md, "App identity"). *(R2 Siri
  and Shortcuts)*
- The bundle identifier contains the owner's first name and is permanent
  after the first upload. *(owner)*
- The check for code the app must never contain holds only the app's own
  code to the frameworks table (docs/DECISIONS.md, "Apple's current
  frameworks first"). Holding the test targets to it waits on two things
  found while building the check. They predate it and are **not**
  accepted gaps: a review still flags both. The UI tests' row, "UIKit
  types in UI tests", does not name `TypingOnHomeTests`, which reads the
  device idiom for a failure message, and `HomeRestBoardTests` imports
  UIKit and uses none of it. Adding a file to the row is an exception, so
  the owner decides between that and changing the test
  ([record](log/2026-11-13-forbidden-code-check.md), *Follow-ups*).
  *(owner)*
- A phrase the speech service never begins is stopped after 15 seconds
  and shows "Stopped — Again", whose sentence says speech "stopped
  unexpectedly". A plainer warning for a phrase that never began, such as
  "Not spoken — Again", would be new words on Home and is not built
  (docs/DECISIONS.md, "A phrase that does not start", *The words on
  screen*). The limit also cannot catch a start report sent for speech
  that is never heard, and a phrase that began and then stays "speaking"
  with no finish still shows "Speaking" (*Verification*, the 2026-10-25
  diagnostic). *(owner, for the words; the limit is checked against real
  starts in device check P3)*
- Two places in Settings break a guard of Apple's look on purpose, each a
  named known exception in `scripts/forbidden-code.py`
  (docs/DECISIONS.md, "Guards for Apple's look"), kept as inputs to the
  new design because changing either changes what a person sees.
  `SettingsRowButtonStyle` is a `PrimitiveButtonStyle`: only one can wrap
  the system's bordered prominent style, which it does to redraw the
  dimmed look at 4.5:1; the system's style still decides when the row
  fires. `SettingsPairLabel` draws the icons above Hear and Use at a fixed
  20 points, so they do not grow with the person's text size.
  *(the new design)*
- agy runs a command without its guard when its hook is missing or
  fails: measured on agy 1.5.29, a hook that exits with an error,
  cannot be found, runs past its timeout or answers with something that
  is not JSON lets the command run (agy 1.5.3 refused instead, measured
  on 2026-11-08). The adapter turns every failure of the guard it can
  catch into a refusal, but an agy write job may write agy's hook
  folder, so the bridge refuses agy write jobs until the hook sits where
  no job can write it (docs/AGENT-BRIDGE.md, "agy write jobs are
  paused"). An agy session started by hand in agy's folder can write its
  hook folder too. *(the agent bridge's next pull request)*
- Six of the guard's timed commands (braces and long words, the middle
  loop of `test_a_long_word_or_many_folders_are_read_in_time` in
  `scripts/test-hooks.py`) are checked for a quick answer and no crash,
  not for which answer. What the guard should say to each has to be
  settled first. *(the next pull request that changes the guard)*

## Next steps, in order

For the owner (the remaining questions are listed in docs/DECISIONS.md,
*Waiting on the owner*, and every one a release needs in
docs/ROADMAP.md, *The quality bar*, Q24):

1. Answer the few questions that are yours, in docs/DECISIONS.md,
   *Waiting on the owner*: the final name (and with it the bundle
   identifier), the price, how the name is said, and your EU trader
   status (needed before the App Store release in the EU). Before any
   build goes to the external TestFlight pilot or App Review, every
   dwell hazard in docs/ROADMAP.md, *The quality bar*, Q2 (ten today,
   plus iPhone Duo's changed-window finding) must be gone, or accepted
   by you. Six wait on your answer, once the
   Snap to Item device check (Q12) has measured them: whether Yes and No
   may border the message, the top of Stop's well nearest Again, and
   dimmed phrases bordering Clear and Put Back (*Known gaps*), and three
   your rules of 2026-11-05 put out of reach of every edit, which a
   damaged or hand-made store can still show: an Emergency or a rest
   board already short of four phrases, and fewer than three everyday
   categories. The other
   four, iPhone Duo's chain from Family Setup at the largest text size
   and the three on Set Up Step by Step's later steps (a look held on
   Next meeting a speed, a voice or Open Dwell Control Settings, and one
   held on the summary's Done answering the check-in), come to you only
   if a thread cannot remove them by placement. So does
   the changed-window finding (a look resting
   on iPhone Duo before the window changes meets Get Attention, Speak,
   No or Clear after it), once a device has shown how the pointer really
   moves when the window changes (R0 item 13; *Known gaps*). Also before
   then: whether Get Attention goes in
   Settings' bar (docs/DECISIONS.md, "Get Attention in Settings' bar:
   the owner decides"); whether and when US age-check laws make Brickson
   ask for an age range, probably with a lawyer's view
   ([docs/APP-STORE.md](APP-STORE.md), section 6; a thread reads that
   section's sources again before 1.0 is submitted, because the laws, the
   court cases and Apple's page will have moved); and, once a thread has
   measured them, Settings' floors under a larger profile (Q3). (How long
   you use each TestFlight build yourself is answered: two weeks before the
   pilot, seven days on the build sent to App Review, your choice on
   2026-11-01.)
   Everything App Store Connect will ask, in order, is in
   [docs/APP-STORE.md](APP-STORE.md), section 1.
2. Read docs/ROADMAP.md, *The quality bar*: the 29 gates every release
   passes before App Review, your "would I recommend this to someone?"
   last. Each says who checks it. The ones marked owner are yours: the
   device gates on your own iPhone and iPad with the build that will
   ship, from TestFlight once the App Store Connect record exists (a
   build from step 4 lets you rehearse them but passes none), and the
   rest as written answers. The step-by-step procedure for each, with
   what passes and which steps an agent runs from your Mac, is
   [docs/DEVICE-CHECKS.md](DEVICE-CHECKS.md).
3. Run the app once yourself and hear a phrase ([local setup](GETTING_STARTED.md)).
4. Put your Team ID in `project.yml` (`DEVELOPMENT_TEAM`), then run the app
   on your iPhone and iPad and work through *Checks that need a real
   device* with [docs/DEVICE-CHECKS.md](DEVICE-CHECKS.md), starting with
   its first two sessions: Snap to Item and Dwell measured, the three
   dwell hazards and Settings by a stray dwell, then the floors. B3,
   long lists with VoiceOver, Switch Control and Full Keyboard Access,
   passes before any build goes to TestFlight. Before
   them, an agent can run Brickson's UI tests on each device from your
   Mac (its A1): plug the device in, unlock it, write "go" in the
   thread, and stay near for the device's passcode.
5. Review the starter phrases (`Brickson/Resources/StarterPhrases.json`): two
   are near duplicates, and "Please move me." could be clearer.
   Also, after each merge that changes the guard or
   `.claude/settings.json` (as #90 did), bring your main checkout up to
   date, because Mac sessions run its copy of the guard (AGENTS.md,
   *Guardrails for agents*): `git -C ~/code/brickson pull --ff-only`
   while it is on `main` with nothing uncommitted. Success: it ends
   with "Fast-forward" or "Already up to date". And whenever
   `scripts/agent-hooks/brickson_guard_adapter.py` changes (#146 changed
   it), install it again as
   [docs/AGENT-BRIDGE.md](AGENT-BRIDGE.md), "Installing the guard
   adapter", says: until you do, the bridge refuses every Codex job, and
   every agy job, and says why. A Codex session you start outside every
   Brickson folder works there as before; if it ever says to run
   `python3 ~/code/brickson/scripts/agent-bridge.py status`, run that in
   Terminal (the bridge has no copy of the guard kept for it); that
   command works once you have pulled `main` there after #146 merged.
6. Nothing to do: on 2026-12-18 the agent skills on your Mac moved to
   one place that Claude Code, Codex and Antigravity all load
   ([docs/GETTING_STARTED.md](GETTING_STARTED.md), *Agent skills on
   your Mac*). The `xcode-skills` folder and the hidden skill copies in
   `~/code/brickson` went into a backup on your Mac.
7. The privacy check is on main (pull request #86, merged 2026-11-08),
   with its private list on your Mac and its GitHub secret set, one
   entry each, as you decided (docs/DECISIONS.md, "Personal details
   stay out of the repository", *Avery's decision of 2026-11-08*). The
   push check in `~/code/brickson` (`git config core.hooksPath
   .githooks`, a setting of your checkout that its worktrees share)
   needs your yes before an agent there turns it on. Your choice too:
   whether cloud sessions get the list, in the project's settings. When
   the list changes, the secret must be set again; an agent on your Mac
   can do both (the same decision, its setup part). Without the secret,
   "Privacy check", and with it "Unit tests", fails on every pull
   request from a branch of this repository; one GitHub gives no
   secrets (from a fork, or Dependabot's) checks the built-in patterns
   only, and says so.
8. Optional since 2026-11-12, when `AGENTS.md` was cut to fit within
   the 32 KiB Codex reads by default (docs/DECISIONS.md, "AGENTS.md puts
   first what Codex reads"); done on your Mac on 2026-11-04, and it only
   adds room. For another Mac, in
   Terminal, run this one line; it adds the setting at the top of
   Codex's settings file, creating the file if needed, and changes
   nothing if a line of the file already sets it, however the name is
   written (a line starting with `#` is a comment and sets nothing):
   `f=~/.codex/config.toml; mkdir -p ~/.codex; touch "$f"; command grep -Eq "^[[:space:]]*(\"project_doc_max_bytes\"|'project_doc_max_bytes'|project_doc_max_bytes)[[:space:]]*=" "$f" || { printf 'project_doc_max_bytes = 131072\n' | cat - "$f" > "$f.new" && command mv "$f.new" "$f"; }`
   Success: `command grep -n project_doc_max_bytes ~/.codex/config.toml`
   prints a line reading `1:project_doc_max_bytes = 131072` (if your
   file already set it, it prints your own line instead; any number
   larger than the file, under 32,768 bytes today, works). Codex reads
   it when a new session starts.
9. Settings for the reviewers and GitHub's machines, from 2026-11-07
   (docs/DECISIONS.md, *Code review* and *Dependencies*), once that
   pull request has merged:
   - **Install cubic:** done. Its app has reviewed pull requests since
     #114 (2026-11-15).
   - **Allow only GitHub's actions (and your own):** done. GitHub's API
     showed it on 2026-11-07, with "Allow actions created by GitHub"
     ticked and nothing else.
   - **Leave CodeRabbit's "Autofix" box unticked** if its comment on a
     pull request ever shows one (`.coderabbit.yaml` removed it): it
     has CodeRabbit write commits itself, and reviewers here never
     write the code.
   - **Optional, your choice:** turn off training on your work in
     ChatGPT (Settings → Data controls → "Improve the model for
     everyone") and in Codex's own settings ("Include environments", at
     chatgpt.com/codex/cloud/settings/general), and in Greptile
     (Settings → Organization → Data & Privacy → "Help us improve
     Greptile").

For agents: the design phase is the whole queue (owner, 2026-12-23;
docs/DECISIONS.md, "Design comes first"). Until the owner has chosen the
new design, finish the pull requests already open and fix what fails the
people who use the app; start no new screen or feature, and change
today's look for no other reason. The rest of this section is what is
built and the order as it stood before. Where it names a next step that
adds or changes a screen, that step is paused until then; the new design
does not wait for its device checks or experiments.

This still holds: no build goes to App Review until every gate of
docs/ROADMAP.md, *The quality bar*, has passed, the owner's answer last
(owner, 2026-10-30), unless the owner decides that one urgent fix goes
sooner (docs/DECISIONS.md, "Every release passes the quality bar"); a
pull request that moves a gate edits its *Today*
line. The device procedures are written
([docs/DEVICE-CHECKS.md](DEVICE-CHECKS.md), 2026-11-04): the next device
work is the owner's first two sessions there, for which a thread makes the
look-target sheet and, when the owner writes "go" with a device on the
cable, runs A1 over Remote Control; its record lists what else it
leaves ([`log/2026-11-04-device-procedures.md`](log/2026-11-04-device-procedures.md),
*Follow-ups*). The hands-on experiments that the research of
2026-11-14 asked for have one ordered run sheet,
[docs/EXPERIMENTS.md](EXPERIMENTS.md), and a probe app to run them,
`BricksonProbe/`, which never ships (docs/DECISIONS.md, "A probe app for
the experiments, kept out of Brickson"): a Mac session ran its
simulator group on 2026-11-15
([`log/2026-11-15-experiments-simulator.md`](log/2026-11-15-experiments-simulator.md),
which lists what each step found and what moves to a device); its
device group starts with A-1 and needs the Team ID. R0 in
[docs/ROADMAP.md](ROADMAP.md), in order; the owner's
long-term vision, the direction behind it, is its *Where this goes*.
The next pull requests, in order, with which may run side by side and
which change Home, are its
[Wave 3](ROADMAP.md#wave-3-the-next-pull-requests-in-order) (planned
2026-10-23): items 1 to 5 and 7 to 9 are built (item 8's sizes on since
2026-10-30; item 9, the late-stage profile and the rest board, on
2026-11-01, [`log/2026-11-01-late-stage-profile.md`](log/2026-11-01-late-stage-profile.md),
*Follow-ups*, and its boards of eight phrases on 2026-11-02,
[`log/2026-11-02-rest-boards-of-eight.md`](log/2026-11-02-rest-boards-of-eight.md),
*Follow-ups*), typing on Home (item 5) on
2026-10-24 ([`log/2026-10-24-typing-on-home.md`](log/2026-10-24-typing-on-home.md),
*Follow-ups*); next on Home is item 6, iPhone Duo in every pose. Its Mac
design pass has started after PR #56 merged. The continuation in
[the layout-engine work file](work/layout-engine.md#item-6-fold-and-camera-design-2026-10-25)
now uses queried fold/camera rectangles and native left/right Split View
measurements. The earlier horizontal-scrolling owner blocker is
withdrawn: the measured full-screen tall phrase viewport is below the
division. Right-pane AX5 still leaves no whole phrase tile visible.
The scoped 84-state drawings are complete, with an outward whole-point
fold allowance after a strict native overlap failure. The local engine
passed the earlier 777-case unit gate, including six test-helper
regressions and the native mode-word inset correction; `35bed06` also has
51 UI cases per standard family in a green hosted run. The AX3
correction returns only optional category growth after final lane/camera
allocation: its 778-case native unit gate and two focused light/dark
probes pass, with eight whole Basics tiles and unchanged root Back. Its
full standard UI run completed all 51 cases per family with one failed
AX5 Speaking-wait case each and no other unexpected assertion. Earlier complete and selected local
Speaking-wait failures remain recorded with cause unresolved.
The [word-floor receipt](evidence/2026-10-25-duo-design/native-mode-word-results.json)
retains that separate failing reproduction and unit gate. AX5 capacity
remains open; retained typing from tall to wide also leaves the keyboard
visible on baseline and candidate; the baseline-only trace reports focus
false. No font, spacing,
floor or placement rule changed.
Representative Duo active-display checks show the AX5 and Settings gaps;
the paired left pane shows six/zero whole tiles at default/AX5.
Changed-window diagnostics expose added paths under unverified
coordinate maps, so folding safety has not passed. PR #58's narrow
fold/camera and AX3 correction, including the drag-to-speech repair,
can be reviewed separately after its current-head checks pass; that is
not a release-readiness claim.
No new exception is accepted. Existing AX5 Settings row/fold intersections remain broader
R0-13 gaps, explicitly shown in the drawings. The
same-app second-window attempt remains inconclusive; the temporary
XCTest windowing probe skipped. Physical checks remain deferred.
Its item 2, the chain engine, is built; a change
that moves a control keeps its tests passing. Item 7 scored Get
Attention in Settings' bar, which would sound the alarm unasked, for the
owner to decide, and built a fix for the chain that saves a setup
answer, held until Back to Talking is placed over harmless controls:
item 5 placed it over Phrases, and the fix still sounds the alarm
through its guide, so it stays held for the next Settings thread
(docs/DECISIONS.md, "Typing on Home", "One chain engine for dwell
safety" and "Get Attention in Settings' bar: the owner decides"). On
2026-10-25 it placed Settings' first row from Home's frames, with Set Up
Step by Step in its frame, which ends Settings closing under a look on
CI's windows (modelled, and measured by PR #56's first CI run), except
a phone at its largest text size, where the first step's own rows are
next; on 630 swept windows (modelled) it ends the closings through
Settings' first screen and Family Setup, but the sweep does not draw
the first step
(docs/DECISIONS.md, "Settings' first row, placed from Home's frames").
On 2026-10-30 it placed the first step's own rows: Learn About Each Way
in Set Up Step by Step's frame, its guide a cover with Done in Back to
Talking's frame, the answers below every place a look can be resting,
and Next only moving on, which ends, modelled on CI's windows and on
the 630 swept ones now drawn through the first step, both the closing
on the phone at its largest size and every held look that saved a
setup answer, and CI's UI run of that change (pull request #66) found
neither in the chains its UI tests score on CI's windows
(docs/DECISIONS.md, "The first step's own rows").
Every change follows AGENTS.md, *Apple's current frameworks first*: the
legacy uses kept, and the moves still planned with who owns each, are in
docs/DECISIONS.md under that title
([`log/2026-10-23-current-frameworks.md`](log/2026-10-23-current-frameworks.md)).
The library core landed with PR #14, and the launch repair that keeps
Emergency working after it; the Library's screens, export and restore
landed on 2026-11-05 ([`log/2026-11-05-library-screen.md`](log/2026-11-05-library-screen.md),
*Follow-ups*, whose first two, the short category and phrases named like
Home's controls, are built:
[`log/2026-11-05-four-phrases.md`](log/2026-11-05-four-phrases.md) and
[`log/2026-11-05-phrases-named-like-controls.md`](log/2026-11-05-phrases-named-like-controls.md),
and so is its library already outside the bounds, which no edit now
takes farther out:
[`log/2026-11-12-no-farther-out.md`](log/2026-11-12-no-farther-out.md),
with that record's own follow-up, a deleted rest board that no backup
now brings back short:
[`log/2026-11-12-rest-board-comes-back-full.md`](log/2026-11-12-rest-board-comes-back-full.md)).
The rollback probe was run on 2026-11-05 (*Known gaps*). Since
2026-11-12 every unit run opens a store saved by each schema version
with today's build, and a new version commits the store it saves
([`log/2026-11-12-stores-from-every-version.md`](log/2026-11-12-stores-from-every-version.md)).
What is left from the *Follow-ups* in
[`log/2026-10-23-emergency-repair.md`](log/2026-10-23-emergency-repair.md)
is safety copies, a pull request of its own. Calls (R0 item 8) wait for a device build. Files under
`.github/workflows` are committed by the owner (docs/SDLC.md, *Deploy*). The toolchain's follow-ups
(Xcode's recommended settings, iOS 27 APIs behind `#available`) are in
[`log/2026-10-21-toolchain.md`](log/2026-10-21-toolchain.md). Xcode's
JSON project format is planned, not adopted: the owner's 2026-10-25
handoff requires released Xcode 27.2 and its first fix release before
the trial on the owner's Mac starts. Both halves are met: Apple
released 27.2 on 2026-10-29 and 27.3, its first fix release, on
2026-12-14, which the owner's Mac has; the trial is the next toolchain
job there. Xcode 27.3 leaves four more
([`log/2026-12-18-xcode-27-3.md`](log/2026-12-18-xcode-27-3.md),
*Follow-ups*): CI's first run on iOS 27.3 simulators, once GitHub's
image has them; the check of UIKit's animations in the UI tests on a CI
iPad (docs/DECISIONS.md, "Tests", 2026-11-13); whether the UI tests move
to Swift Testing, which 27.3 can run
(*Apple's current frameworks first*, its first row); and folding the
iPhone Duo simulator from a UI test with 27.3's `XCUIHinge`. XcodeGen
stays until the gates hold (docs/DECISIONS.md, "Xcode's
JSON project format"). iPhone
Duo is R0 item 13: the earlier closed/open/partly folded/rotated failures
remain in the [Mac record](log/2026-10-25-mac-keyboard-checks.md); item 6's
[reserved-region implementation](log/2026-10-25-duo-fold-design.md) adds
native geometry and unit evidence while broader Settings/setup, windowing
and physical checks remain open.
PR #56 has cleared the owner's alarm-path merge prerequisite for Wave 3
item 6; its implementation now uses these measured spaces
([`log/2026-10-23-iphone-duo-readiness.md`](log/2026-10-23-iphone-duo-readiness.md), *Follow-ups*);
recheck the minimum iOS against its two rules whenever Apple's next major
release drops devices (docs/DECISIONS.md, "Minimum iOS, iPhone and
iPad").
Get Attention and Stop are on Home; what is left of that work (Settings'
Get Attention, the real tone, the windows that now scroll) is in
[`log/2026-10-23-get-attention-on-home.md`](log/2026-10-23-get-attention-on-home.md),
*Follow-ups*, and the rest of the speech work's list in
[`log/2026-10-21-speech-and-get-attention.md`](log/2026-10-21-speech-and-get-attention.md). Voice Settings' explained Ask button is built; switching the app to
asking from Settings waits for device check D1, and what the Voice
screen still lacks is in
[`log/2026-10-22-voice-screen.md`](log/2026-10-22-voice-screen.md),
*Follow-ups*.
Every accessibility API in the map of Apple features by ALS stage has a
row in [`ACCESSIBILITY.md`](ACCESSIBILITY.md), with its release and
roadmap item; what each R0 item picks up from it, in order, is in
[`log/2026-10-21-accessibility-coverage.md`](log/2026-10-21-accessibility-coverage.md),
*Follow-ups*. Item 3's scan order, regions and Voice Control names are
done, and so is Home's border under Show Borders, drawn in dark mode
with the setting off too since 2026-11-02 (pull request #74); the Large Content
Viewer stays off Home's controls other than Settings' gear, because on
simulators a slow press with it spoke nothing (docs/DECISIONS.md, "Show
Borders and the Large Content Viewer on Home";
[`log/2026-10-23-large-content-and-iphone-duo.md`](log/2026-10-23-large-content-and-iphone-duo.md)).
What is left of item 3's list, in order, is in
[`log/2026-10-23-show-borders-and-large-content.md`](log/2026-10-23-show-borders-and-large-content.md),
*Follow-ups*, except the Large Content Viewer in its item 5, now settled.
The layout engine, Wave 3's item 3 in [docs/ROADMAP.md](ROADMAP.md), is
built, and Home is on it (item 4; docs/work/layout-engine.md and
[`log/2026-10-24-home-on-the-layout-engine.md`](log/2026-10-24-home-on-the-layout-engine.md),
*Follow-ups*); item 5, typing, brought the slot plan's Phrases and
Type and its one-row C ([`log/2026-10-24-typing-on-home.md`](log/2026-10-24-typing-on-home.md));
input profiles came with item 8 (2026-10-30,
[`log/2026-10-30-sizes-that-follow-reach.md`](log/2026-10-30-sizes-that-follow-reach.md);
switched on the same day, [`log/2026-10-30-sizes-switched-on.md`](log/2026-10-30-sizes-switched-on.md)), and the late-stage profile with the rest board with item 9 (2026-11-01), both before R0's first
App Review build (owner, 2026-10-30); the phone on its side waits until
that build has gone to App Review. The earlier order is in
[`log/2026-10-21-phone-layout.md`](log/2026-10-21-phone-layout.md).
Since #146, a Codex job the bridge gives runs the guard from a clean
copy no job can write to, and a write job that changes the guard's code,
or any file that runs outside the sandbox, is not committed
([`log/2026-12-11-guard-clean-copy.md`](log/2026-12-11-guard-clean-copy.md)).
Codex jobs need the adapter from that pull request installed (step 5).
The agent bridge's next pull request covers every Codex session started
in a Brickson folder, and agy's hook, once #143 has merged.
It also closes three gaps Codex's reviews of #146 found. First, a
command from a Codex session started outside Brickson that moves into a
Brickson folder itself (a `cd` inside the command) will be checked:
today the adapter checks only a command whose folder, as Codex gives
it, is a Brickson folder, as the adapter installed before #146 did
(docs/DECISIONS.md, "The guard from a clean copy"). The adapter will
also know a checkout the bridge registered by that registration alone, so a
command from a Codex session started outside Brickson, run in a job's
worktree whose guard file the job has removed, is still checked (today
it is not, on `main` as with #146); and the bridge will read the hook
folders without following a link anywhere in their path. The adapter
will also refuse a clean copy reached through a link, and a call whose
input is not an object (Copilot's review of #146; the bridge already
removes such a copy after a job). agy's hook will move where no agy
job can write it, each agy job will keep a log of its own that ends
the job `guard-changed` when the hook failed, and agy write jobs,
paused since #146 (docs/AGENT-BRIDGE.md, "agy write jobs are paused"),
will run again. That pull request changes the adapter, so the owner
copies it into place once more, with the same commands (step 5).
Until then, a Codex session the owner starts by hand in a Brickson
folder still runs the guard code of that folder, and agy's hook that of
agy's folder, so if the agent there changes that code, its later
commands are judged by its own change (one started outside every
Brickson folder runs the bridge's copy of `main`'s guard for a command
whose folder, as Codex gives it, is a Brickson folder) (docs/DECISIONS.md, "The guard
from a clean copy"; for an agy job the bridge puts the code back
afterwards). The stages in
[`work/agent-bridge-next.md`](work/agent-bridge-next.md) follow, one
pull request each, but for stage 1, which has two. Its first half came
before all of this
(2026-12-30,
[`log/2026-12-30-bridge-job-tools.md`](log/2026-12-30-bridge-job-tools.md)):
a brief names the plugins, MCP servers and tools its job needs, in Codex
and in agy. Then came rooms
([`log/2026-12-30-bridge-rooms.md`](log/2026-12-30-bridge-rooms.md)), in
which a Codex job sees nothing of the project; agy has none yet. Then a
brief could name the websites its job may read, and a job given by a
brief that left something undone, or does not say, no longer ends
`finished`; and an agy job is no longer told the keys and passwords that
the bridge was started with
([`log/2026-12-30-bridge-sites.md`](log/2026-12-30-bridge-sites.md)). Then
a Codex job's commands were held to this repository and what they work
with, out of every other folder of the owner's, and told none of those
either, as far as a variable's name tells that it holds one
([`log/2026-12-31-bridge-job-wall.md`](log/2026-12-31-bridge-job-wall.md)). The
other half of stage 1, an agent asking for a tool in the middle of a
job, is still to build.

**Every result line in the Library says each answer it shows** (2026-12-31,
[`log/2026-12-31-library-answers-heard-again.md`](log/2026-12-31-library-answers-heard-again.md)),
which followed the large-library pull request (#144): done, but for what
only a device can tell (*Known gaps*).

## Checks that need a real device

Simulators cannot show these. Each row's step-by-step procedure, with
what passes and who runs each step, is in
[docs/DEVICE-CHECKS.md](DEVICE-CHECKS.md), whose *Coverage* maps every
row. Record each result in a `docs/log/` file (device, OS version,
settings, date) and summarise it here.

| Check | What it decides |
|---|---|
| Speech plays with the silent switch on, and after a phone call | Audio session handling (invariant 4) |
| A phrase cut off by a call shows "Stopped, Again" | The cut-off rule (code audit M1) |
| D1: with no question at launch, a Personal Voice allowed after a phrase has been spoken speaks in the next phrase, after a voice-list refresh, a rebuilt synthesizer or only a relaunch (docs/recon/2026-10-15/directions/onboarding-and-settings.md, 2.5). Run from Xcode with `--personal-voice=ask-from-settings` added to the scheme's arguments (Product > Scheme > Edit Scheme > Run > Arguments), and ask with Voice Settings' Ask to Use Personal Voice | Whether the app may switch to `PersonalVoiceAskPolicy.fromSettings` (docs/DECISIONS.md, "Personal Voice permission is asked at launch, for now") |
| In the same run: iOS's question appears over Voice Settings, which is still there after a wait of over 90 seconds; after Allow or Don't Allow the card shows the answer, "Answered. …" sits where the button was, nothing below the card moved, and Open Personal Voice Settings appears only after leaving and reopening Voice Settings; and, under Dwell or Head Tracking, a look kept where iOS's answer button was meets nothing that speaks, changes the voice or leaves Brickson | "Asking for Personal Voice from Voice Settings", "Voice Settings, reached with a held look" |
| D4: Personal Voice access turned off in the Settings app while Brickson waits in the background; on return a phrase speaks in another voice, and turning access back on brings the Personal Voice back | "A Personal Voice is used only while it is allowed" |
| Restart the device, then open Brickson at once: Home appears without waiting; a phrase chosen straight away speaks at once (in the system's voice if the voice list has not arrived); how long the list takes; the first phrase after it is in the chosen voice or Personal Voice; whether that first phrase itself waits, and how long phrases take to begin against the 15-second start limit | "The voice list never holds up launch", "A phrase that does not start" |
| D5: with two Personal Voices, the order the system lists them in, and whether each keeps its identifier across a relaunch, a restore and Share Across Devices | "Automatic keeps the person's Personal Voice" |
| Personal Voice appears and is chosen once permission is given, and keeps speaking after the screen locks | Voice choice and when to ask |
| Opening Settings by a stray dwell, and leaving it by Back to Talking, lands on nothing that speaks or alarms (`SettingsOnHomeTests` scores it on the simulator's frames); Voice Settings opened by a stray dwell, from Family Setup scrolled or not, lands on Back to Family Setup and changes nothing; a look held on Next or Done through Set Up Step by Step's later steps, where three hazards are open (docs/DECISIONS.md, "The later setup steps, reached with a held look"; docs/DEVICE-CHECKS.md, F4, step 4); the idle reset under real dwell. Physical iPad and iPhone checks remain unverified; use the [2026-10-26 mounted-device procedure](log/2026-10-26-settings-simulator-checks.md#environment-and-settings-for-the-physical-run), including the phone at AX5. | Settings' safety bar and root (docs/DECISIONS.md, "Settings is a cover with a fixed safety bar") |
| Each Family Setup guide's steps match the device, on iOS 26 and iOS 27, iPhone, iPad and (Live Speech) Apple Watch, and Brickson works inside Guided Access and Assistive Access | Family Setup's guides ([`log/2026-12-22-settings-paths-recheck.md`](log/2026-12-22-settings-paths-recheck.md)) |
| Open Personal Voice Settings and Open Dwell Control Settings open the right page | `AccessibilitySettings.openSettings(for:)` |
| Each input method reaches every control: touch, Voice Control, Switch Control, Full Keyboard Access, AssistiveTouch Dwell, head tracking, Eye Tracking | That standard buttons are the whole integration (invariant 1) |
| A Switch Control double activation does not make a phrase stutter | Repeat absorption (invariant 10) |
| How far Snap to Item jumps, and whether the pointer stays on an activated control or follows the gaze | Spacing and placement for dwell profiles, and which of the chain engine's findings bind: it scores both pointers at any distance, and "Settings closes under the look" needs the pointer to follow the gaze (docs/DECISIONS.md, "One chain engine for dwell safety") |
| Whether Snap to Item and Dwell pick a target by its nearest centre or its nearest edge, and which control a look resting on the message selects | What removes "Yes and No border the message" (docs/DECISIONS.md, "Settings on Home"), and "the top of Stop's well is nearest Again" ("Get Attention and Stop on Home") |
| Whether a lingering look re-fires a dwell | How much repeat protection matters |
| Whether Snap to Item ignores controls scrolled off screen, or wholly under the navigation bar | Whether scrolling can keep family controls out of reach, and whether the chain engine may keep scoring only the controls in the window and leave out a Library row the bar covers |
| A look held on the bar over a row it partly covers, its centre hidden, on Phrases and Categories and Family Setup at AX5, by Eye Tracking and Head Tracking: does Snap to Item or Dwell reach the row? (before any TestFlight build) | Whether the chain tests may keep scoring a look only where a row shows; if not, placement or a cure as good for the Library and Voice Settings before release (docs/DECISIONS.md, "The Library's question screens") |
| What the real software keyboard covers in each orientation (CI measures the simulator's on every UI run; a device, other languages and windowed iPads are not measured), that a third-party keyboard never appears in Brickson, and typing checks 1–8 in [`log/2026-10-21-typing-foundation.md`](log/2026-10-21-typing-foundation.md) | `KeyboardAllowance`'s references, the typing layout (docs/LESSONS.md, "Test with the real software keyboard"), the word row, Return under dwell, and whether Brickson needs its own keyboard |
| Typing on Home by touch, Switch Control, Voice Control ("Tap Type"), Full Keyboard Access and Dwell with Snap to Item: Type brings the cursor and Apple's keyboard at once; Speak and Return say the message; Clear, then Put Back; Phrases puts the keyboard away and keeps the message; a look slipping off the keyboard's top row meets nothing that speaks or changes the message; Snap to Item stops on the dimmed phrase tiles and categories while typing; and, on an iPhone SE with Display Zoom and at AX3 without it, where Type is dimmed, whether the real keyboard would cover Speak or Get Attention | docs/DECISIONS.md, "Typing on Home" (*The keyboard's room, measured*; *Open: by centre, dimmed phrases border Clear and Put Back*) and "Return speaks" |
| Get Attention heard from the next room, on the speaker and over Bluetooth | The alarm's sound and level, and the replacement tone |
| A phrase spoken while Get Attention sounds is understood over the tone at 0.32 | `AttentionAlertStatus.toneVolumeWhileSpeaking` |
| A phone call, Siri and another app's alarm during a phrase and during Get Attention: each stops and shows "Stopped — Again" or "Alert stopped", and nothing restarts by itself, on iOS 26 and iOS 27; whether the synthesizer reports a pause, before or after the notice, and whether a carry-on report follows | Interruption handling and the iOS 27 notices (docs/DECISIONS.md, "Audio session notices"); whether a pause report may be read as a cut-off ("A phrase the system cuts off", *Pause and carry-on reports are logged, not acted on yet*) |
| Two calls in a row: the first stops Get Attention ("Alert stopped"), the second cuts off a phrase spoken after it ("Stopped — Again"), and choosing Again brings "Alert stopped" back | That a newer sound problem takes the line and gives it back (docs/DECISIONS.md, "Get Attention and Stop on Home", *A newer sound problem takes the line*) |
| Lock the device during a long phrase and while Get Attention sounds: both carry on | Background audio, before the App Review notes promise it |
| Get Attention from Home's own control, by touch, Dwell with Snap to Item, Switch Control and Voice Control ("Tap Help"): it sounds with the silent switch on; a look held on Get Attention never stops it; a look still resting where Stop was after Stop meets a category; with Switch Control's Auto Tap, where the cursor goes once Stop's element leaves | "Get Attention and Stop on Home" (`GetAttentionOnHomeTests` scores the simulator's frames) |
| Whether a voice reports its final word before finishing, and whether the system reports a cut-off phrase as finished | How often "A phrase the system cuts off" relies on its 3-second window |
| Unplugging headphones during a phrase and during Get Attention | Output loss: speech carries on, the alarm stops and says so |
| Whether the tone player ever reads as not playing for a moment while it plays (route changes, Bluetooth) | Whether the once-a-second health check needs a second look before stopping the alarm |
| Comfortable dwell time and movement tolerance | Setup recommendations per profile |
| Each profile's floors on an iPad with a person using Eye Tracking, Head Tracking and Switch Control's point scanning, at the default text size and AX3, and the rest board's late-stage sizes with Eye Tracking | Whether the switch and head floors proposed in docs/DECISIONS.md, "Sizes that follow how the screen is reached", and the late stage's floors and 4-degree growth proposed in "The late-stage profile", hold, before the larger sizes reach App Review |
| Whether Guided Access works together with Eye Tracking | Setup recommendations |
| Which phrases people reach for, and how many categories can be scanned by eye | The starter library |
| "Open Brickson" by Siri and Voice Control, said by a few people, and how VoiceOver reads the icon | `APP_SPOKEN_NAME` and the alternative names |
| With VoiceOver on, a cut-off phrase or very low volume is announced once, in full, without moving focus | Home's audio announcements (invariant 4) |
| A volume change made while Brickson was in the background shows when it returns | The volume warning (code audit L2) |
| Buttons under Increase Contrast and Reduce Transparency, measured on the rendered pixels | Contrast of system components (invariant 6) |
| The screen never dims or locks during a long session | `ScreenWakePolicy` (invariant 12) |
| On a folding iPhone, open, partially folded and closed, and in Stage Manager, Slide Over and iPhone Mirroring windows: nothing safety-critical is hidden or split, nothing a person uses sits in the fold, Dwell keeps working as the phone folds and unfolds, Eye Tracking and Head Tracking (whose pages from Apple say they work only closed or fully open) work while it is closed and come back when it is closed or fully open again with nothing moved, and whether the inner camera's reserved region covers the area that goes dark while either is on (the iPhone Duo simulator shows the layout first: R0 item 13; Wave 3 item 6) | Layouts from the space available; docs/DECISIONS.md, "iPhone Duo" |
| On an iPad with Brickson in a window you can resize (Stage Manager), with Eye Tracking and with AssistiveTouch Dwell, each with Snap to Item on: drag the window's edge across the width where Home switches between three and five columns, and record where the pointer is during and after the resize, whether it stays put or follows the gaze, and what it would activate when it comes to rest | Whether the chain engine needs a surface for iPad windows that change, and which pointer it scores (*Known gaps*; docs/ROADMAP.md, *The quality bar*, Q10) |
| Eye Tracking and Dwell on an external display | Whether gaze profiles hold off the built-in screen |
| Switch Control with Auto Scanning, Group Items on and off, and Auto Tap: the scan steps to Emergency, Yes and No from every Home state, and whether Home's regions become scan groups | Scan order and grouping (docs/ACCESSIBILITY.md, section 1) |
| With VoiceOver, Switch Control (item and group scanning) and Full Keyboard Access, Home is reached as Yes, No, Emergency, Get Attention, Again, then the message, Phrases and Type, Stop while it shows, the categories and Settings, the phrases, in every state; what each says on entering a region; whether the cursor stops on the message or the status line; Voice Control's "Show names" shows each control's visible words and "Tap Repeat" presses Again | "Home's scan order and names": the order, unlabelled regions, and whether `accessibilityRespondsToUserInteraction` is needed |
| With VoiceOver on, a phrase tile with and without the `startsMediaSession` trait: does VoiceOver stay quiet while the phrase speaks | Whether phrase tiles carry the trait (R0 item 4) |
| Brickson inside Assistive Access with `UISupportsFullScreenInAssistiveAccess`: its window size (all the space above the Back button), whether Eye Tracking and Switch Control work there, and that the guides show no Open … Settings button and say to leave Assistive Access first | Assistive Access support (R0 item 7; Wave 3 item 1) |
| Guided Access with each input method, and with a short Display Auto-Lock while Brickson keeps the screen awake | Setup advice, and invariant 12 under Guided Access |
| Which of the VoiceOver, Switch Control and AssistiveTouch flags each input method turns on | Profile suggestions (R1) |
| With a real finger at an accessibility text size, in the shipped build: press Yes slowly (about half a second) and lift, then a phrase tile; then hold Yes, slide onto No and lift, and hold a phrase tile, slide onto the next and lift; where every phrase fits, press a phrase tile, slide up about a finger's width and lift, then press one and slide sideways on it and lift (docs/DECISIONS.md, "Phrase-grid drag cancellation"); also with Touch Accommodations' Hold Duration on, and with AssistiveTouch Dwell. Each press speaks; a slide says the control it began on or nothing, never the next; the slide up says nothing, and the sideways slide says its phrase. In a window where Settings shows its gear alone (iPhone Duo's outer display with Bold Text on is one; [`log/2026-10-23-settings-on-home.md`](log/2026-10-23-settings-on-home.md)): tap the gear (Settings opens); hold it until its large copy shows and lift, and record whether Settings opened (opening means a real finger is not swallowed as XCTest's touch was); hold it and slide onto each control beside, above and below it, and lift: Settings opens or nothing happens, never anything else; dwell on it; and press Yes and a phrase tile slowly there: each speaks. The simulator results these confirm are in [`log/2026-10-23-large-content-and-iphone-duo.md`](log/2026-10-23-large-content-and-iphone-duo.md) | That Home speaks on a slow real press and a slide never says the next control; from the gear, whether a real finger's held press is swallowed as XCTest's was, and whether the gear keeps the viewer (docs/DECISIONS.md, "Show Borders and the Large Content Viewer on Home") |
| A finger that lands on Yes, then on a phrase tile, and rests there for 10 seconds before it lifts, with Touch Accommodations off and then with Hold Duration on: nothing speaks while it rests, lifting says that phrase once, and the next press speaks at once; what the person sees meanwhile is written down | What someone gets who can reach a button but not lift away quickly (invariant 2). Apple's pages on buttons and Hold Duration do not say, and the longest still press measured on a simulator is 1.5 seconds |
| The same rest with Tap Assistance on, for each touch location, alone and with Hold Duration: whether Yes, then a phrase tile, speaks when Tap Assistance Gesture Delay runs out, when the finger lifts, or never (docs/DEVICE-CHECKS.md, I1, step 5) | Family Setup's touch guide, which says only that a touch held too long "may not count as a tap": Apple's pages do not say what happens then ([`log/2026-12-31-touch-guide-lift-in-time.md`](log/2026-12-31-touch-guide-lift-in-time.md)) |
| Show Borders on, in light and dark, with and without Increase Contrast, and Show Borders off in dark: every Home control shows its border, a press thickens it, a selected category and Emergency show their inner ring, measured on the rendered pixels; Settings' system buttons show theirs | "Show Borders and the Large Content Viewer on Home"; Show Borders on Settings and setup |
| In the build that ships: the time from an activation completing to a phrase's first sound, read frame by frame from a screen recording with sound, as the median of ten activations each for the default voice and a Personal Voice | docs/ROADMAP.md, *The quality bar*, Q6 (the default voice's median within half a second) |
| A cold launch's time to first frame with Instruments' App Launch template on the oldest device at hand (within 400 ms); Brickson reopening on Home with the typed message after the system ended it in the background; no flash at launch before Home, in light or dark mode | Q7 |
| 100 activations with the Hangs instrument at 100 ms on the oldest device at hand, again with the largest one-step backup added (with the first keyboard, a hardware keyboard's disconnect and reconnect, and Full Keyboard Access on the Move question), and the device's Hang Detection (Settings > Developer > Hang Detection, at its shortest threshold) on through the TestFlight period; a thread reads the crash reports in Xcode's Crashes organizer and the crash feedback testers send through that period, and every crash and hang found is fixed | Q5 |
| Eight hours on the iPad with Brickson in front under Guided Access, and four on the iPhone, unplugged, with a Performance Trace in Power Profiler mode: the screen never dims or locks, everything works at the end, battery used per hour at touch's and Eye Tracking's setup, and no `EXC_RESOURCE` or `JetsamEvent` report for Brickson in Analytics Data; then, attached to Xcode on the Mac, memory out of the gauge's warning region with no growth across 100 phrases, and the thermal state never serious | Q8 |
| Two hours each on the mounted iPad with Eye Tracking and Dwell with Snap to Item, Head Tracking with Dwell, Switch Control's auto scanning and its Gliding Cursor (point scanning), and half an hour each on the iPhone with Switch Control and Eye Tracking, following Q11's script: every activation not meant and where the pointer rested before it, activations per common task, recalibrations and rests | Q11, and invariant 10 over hours rather than one activation |
| Export a Backup to Files, iCloud Drive, AirDrop and Mail, and restore it on the other device from iCloud Drive and the Files app; a `.json` file that is not a backup is refused; the share sheet left open past Settings' idle time changes nothing | The Library's backups (docs/DECISIONS.md, "Exporting and restoring a backup") |
| With a phrase saved as "Again", or a restored "Help", "Yes" or category named "Yes": what Voice Control does on "Tap Again", "Tap Help" and "Tap Yes", with Flexible Item Names off and on, on "Tap Help" and "Tap Yes" while typing, that with only "Help me." and "Yes, please." showing each takes one command, and that "Tap Get Attention" still sounds the alarm at once | docs/DECISIONS.md, "Phrases named like Home's controls" |
| Editing phrases and categories with Voice Control (pictures by name), Switch Control, Full Keyboard Access and Dwell with Snap to Item; a look held on Delete for Good, and resting under the lowest asking rows; a look resting on a category dimmed on Home for having fewer than four phrases; and Back from New Phrase with the keyboard still up, then the next control at once | The Library's question screens; docs/DECISIONS.md, "Four phrases in every category" and "Tests" (2026-12-22) |
| Crossing a list of more than 64 rows (with the largest backup added: Home's phrases, then a category's screen and the Move question, page by page) with Full Keyboard Access, VoiceOver and Switch Control, one item at a time, Home from the first tile through the 100th, then to the last and back, and each page turn heard; with Voice Control's numbers and Dwell with Snap to Item; and a place on the second page and the last place chosen. Passes before any build goes to TestFlight | Whether Home's long grid stays lazy, and whether a page turn needs words of its own (docs/DECISIONS.md, "Large libraries stay responsive" and "Long lists show a page at a time") |

## Repository, CI and website

- The `main` ruleset matched docs/DECISIONS.md on 2026-10-15 (GitHub's
  API); its required checks are "Unit tests" and "UI tests".
  The unit job allows 60 minutes; since 2026-12-13 the Python checks run
  beside it in "Script checks", 60 minutes of its own, which "UI tests"
  waits for (docs/DECISIONS.md, "Tests"). The UI job allowed 120 for both
  device families and took about 105; from 2026-11-03 each family had
  a job of its own with 90 minutes, and on 2026-11-16 those jobs ran
  past 90 minutes. Since 2026-11-16 the UI tests run in three parts per
  family (`scripts/ui-test-parts.py`), six jobs of 90 minutes each at
  the same time, and "UI tests" is a job that passes only when all six
  passed (docs/DECISIONS.md, "Tests";
  [`log/2026-11-16-ui-test-parts.md`](log/2026-11-16-ui-test-parts.md),
  which has every test's time and the tests a unit test might replace).
  Each result bundle and record now names its part
  (`ui-<family>-part<n>.xcresult`, `simulator-load-<family>-part<n>.txt`).
  A simulator that has already shut down when the run ends counts as
  cleaned up. Since 2026-11-17 every UI test wait goes through
  `BricksonUITests/Waiting.swift` with a limit from `UIWait.swift`, three
  times as long on CI except the strict ones that prove a safety
  control's first response, and a wait that runs out says how long it
  waited and how long its slowest look at the app took; a look over 5
  seconds prints a `UI-WAIT` line even when the wait ends well, so search
  a slow job's log for it (docs/DECISIONS.md, "Tests";
  [`log/2026-11-17-ui-test-waits.md`](log/2026-11-17-ui-test-waits.md)).
  `scripts/ui-test-waits.py` refuses any other wait, in every file since
  2026-12-25
  ([`log/2026-12-25-order-test-waits.md`](log/2026-12-25-order-test-waits.md)).
  On 2026-11-12
  the iPad job took 87 of its 90 minutes (pull request #103: about five
  minutes of new check-in tests, and one Home typing test whose taps
  each waited 120 seconds for the app to go idle), and the same day it
  was stopped at the limit three times: on the first attempt of #103's
  run on its final head (`0c53792`), on `main`'s run at `2bf98d6`, and
  on pull request #106's first run, a change to documents only. There,
  with no test failed,
  `TypingOnHomeTests.testEmergencyPhrasesAndSettingsLeaveTypingAndKeepTheMessage`
  took 758 seconds against 42 on `main`'s run of the same app code:
  from its tap on Emergency while typing, all twelve of its waits for
  the app to settle ran out at 60 seconds, the app never reporting its
  animations finished
  ([`log/2026-11-12-check-in-card.md`](log/2026-11-12-check-in-card.md),
  *Follow-ups*;
  [`log/2026-11-12-ci-claims-narrowed.md`](log/2026-11-12-ci-claims-narrowed.md)).
  The cause, found on 2026-11-13: in about one iPad run in six, after
  typing ended on Home, XCTest's wait for UIKit's animations stopped
  being answered, and every later wait in that launch ran out at 60
  seconds. Since 2026-11-13 UI tests launch with UIKit's animations off
  (docs/DECISIONS.md, "Tests"), and no bundle kept from 2026-12-08 to
  12-22 shows it on Home. On 2026-12-22 it came back in the Library,
  with animations off, and stopped the iPad's part 2 at its limit with
  no test failed (pull request #156, `58a345c`, run 50952234808): after
  a tap on Back with the keyboard up, each wait again ran out at 60
  seconds, and `LibraryTests.testAPhraseIsAddedChangedMovedAndDeleted`
  took 2,925 seconds against 38 to 90. The app was idle and working;
  what sticks is XCTest's own count of running animations. Since pull
  request #158 a test that goes Back with the keyboard up closes the app
  right after, so a stall there costs about three minutes; it can still
  happen, about once in 500 such Backs (docs/DECISIONS.md, "Tests",
  2026-12-22;
  [`log/2026-12-22-keyboard-up-back.md`](log/2026-12-22-keyboard-up-back.md)).
  To look for it, search the test runner's output in the result bundle
  for "App animations complete notification not received"; the job's log
  on GitHub does not hold these lines. One right after such a Back is
  this fault; anywhere else it is new. Part 2 is the longest of the
  three: from 2026-12-20 the iPhone's took 65 to 84 minutes on `main`, of
  the 90 allowed, until its slowest scrolling was cut and two classes
  moved to the other parts on 2026-12-24. In
  the two runs measured since it took 55 and 47, and the next longest,
  the iPad's part 2, 45 and 49
  ([`log/2026-12-24-ci-headroom.md`](log/2026-12-24-ci-headroom.md)).
  The stop on #103 was different: there XCTest's wait for the
  simulator's home screen ran out, from a turn back to portrait to the
  end of the job; nothing in the app can fix that, and the record gives the owner's options
  ([`log/2026-11-13-ipad-ui-test-stall.md`](log/2026-11-13-ipad-ui-test-stall.md)). Four iPad
  runs in a row stalled because iOS's lock-screen wallpaper prewarm
  starved the simulator; since then
  `scripts/test.sh` pauses those extensions on a simulator it started
  and writes `simulator-load-<family>.txt` (on CI,
  `simulator-load-<family>-part<n>.txt`) beside each result bundle:
  read it first if a stall comes back
  ([`log/2026-11-03-ui-test-stall.md`](log/2026-11-03-ui-test-stall.md)).
  Since 2026-11-04 the watcher reads processes with the Mac's own calls,
  never `ps`, which a starved Mac left it blind to for minutes, and
  while pausing it looks for new extension instances every second: iOS
  starts new ones during the prewarm even with the first ones paused (49
  on the iPhone in the probe run, where one test's 10 s wait ran out
  inside that burst). Each "paused" line says what the instance had
  used
  ([`log/2026-11-04-watcher-without-ps.md`](log/2026-11-04-watcher-without-ps.md)).
  Pausing the extensions does not stop PosterBoard's own redraw. On
  #123, twice while it ran, `HomeSizesTests` still found Settings' Family
  Setup row in the accessibility hierarchy 10 seconds after Family
  Setup's title appeared. In one of those runs, the screen recording
  already showed Family Setup without the row. That wait is now 60
  seconds, a CI timing allowance that loosens no check
  ([`log/2026-11-17-phrase-start-limit.md`](log/2026-11-17-phrase-start-limit.md)).
  Since 2026-11-19 the UI tests also wait, after the warm-up launch and
  before the first test, until the Mac's load has stayed under 50 for
  each of its processors (150 on GitHub's Mac) or twenty minutes have
  passed. A week of CI records, read side by side, showed that the
  waits that ran out on pull requests that had not touched the failing
  test were in tests started while the Mac was still busy with the
  simulator's first start, and almost never in tests started later
  (docs/DECISIONS.md, "Tests", 2026-11-19; [`log/2026-11-19-ui-tests-wait-for-a-settled-mac.md`](log/2026-11-19-ui-tests-wait-for-a-settled-mac.md),
  which sorts that week's failures into their kinds). The wait writes
  its start and end into the simulator's record: when a UI test's wait
  runs out, read there first whether the Mac had settled. Since
  2026-11-22 the unit tests wait too; on a simulator the script started,
  the simulator's start-up work runs in macOS's background band from the
  moment it has started (a minute after its boot at the latest) until
  the build is done, so GitHub's agent keeps in touch, and that setting
  is then taken off every one of its processes, checked, before that
  wait; a run whose check fails stops there. The
  watcher now starts before the simulator, so its record covers the
  first minutes, and each line says how much of a processor GitHub's
  agent got (docs/DECISIONS.md, "Tests", 2026-11-22;
  [`log/2026-11-22-simulator-start-in-the-background.md`](log/2026-11-22-simulator-start-in-the-background.md)). Home's
  layout test uses bounded live queries while retaining every tile's
  visibility and position checks. After incorporating `main` at `d79d836`,
  its audit helper also keeps issue-time captures and native XCTest
  findings. CI reported an unidentified AX5/light text-accessibility
  finding; the unchanged focused local test passed, but no cause is
  established. A temporary contrast defect failed as expected and retained
  issue-time and native evidence; its app mutation was removed. Final
  units passed 460/460; iPad and iPhone UI each passed 33 tests with four
  existing probe skips on the tree incorporating `d79d836`. A further
  merge incorporates `main` at `479175d` (PR #31): its still-screen waits
  and two runner tests remain alongside the diagnostic captures and native
  findings. Its unit gate passed 460/460 with the catalog unchanged;
  both combined UI suites completed with 34 passed, one failed and four
  existing skips per device. The AX5 light/dark Speaking waits failed,
  with the status visibly still present and CoreAudio startup errors in
  the iPad app logs. Focused local checks reproduced the known host-audio
  limitation. Exact-head CI on `f1f7954` passed 460 units and 35 enabled UI
  tests per device (four existing probe skips); the owner merged PR #32
  as `313de2c`. No host audio service or setting was changed.
  Earlier-head CI also failed, with its native audit evidence now retained
  ([`log/2026-10-22-ci-home-test.md`](log/2026-10-22-ci-home-test.md)).
- The unit job took 36 to 39 minutes on 2026-10-30 under its old
  limit of 40; the dwell chain sweeps were most of it. The chain engine
  now costs about half as much with the same results: the job's next
  two runs took 24.4 and 28.2 minutes, and the limit is 60
  ([record](log/2026-10-30-unit-test-time.md)). The Settings sweep's
  remaining cost was `SetupAnswersPlace`; since 2026-11-05 it halves and
  reads a frame across the answers' width by its corners, with the same
  results on the tests' shapes and within a hair of rounding on thirds
  of a point ([record](log/2026-11-05-library-screen.md)).
- CodeQL scans the workflow files and the Python scripts, not the Swift
  code, on purpose (docs/DECISIONS.md, *Code scanning*); the failed Swift
  attempt of 2026-10-10 was deleted from the Tool status page on 2026-11-08.
  On 2026-12-08 the owner chose to remove SonarQube Cloud, the only
  scanner that read the Swift code, and the reviewer Graphify, as
  neither was of use to them; the compiler's strict checks, the tests
  and the reviewers cover that ground (docs/DECISIONS.md, *SonarQube
  Cloud and Graphify removed*, which lists the owner's steps outside
  the repository). The rule SonarQube Cloud's alerts led to, for how a
  script hands a value to another program, stays (docs/DECISIONS.md,
  "SonarQube Cloud's alerts").
  The root [SECURITY.md](../SECURITY.md) gives Codex Security context for
  the app, tooling and website from the existing rules and decisions;
  [.github/SECURITY.md](../.github/SECURITY.md) remains the private-reporting
  policy. This is review context, not evidence of a completed scan
  ([record](log/2026-11-08-security-policy.md)).
- Since 2026-11-07 no checkout keeps the job's token, and a "Dependency
  review" job on every pull request fails one that brings in an action
  with a known security advisory; it is not a required check
  (docs/DECISIONS.md, *Dependencies*). `.github/workflows/actions.lock`
  now holds the commit of every action the workflows run, and a
  "Verify lockfile" job checks it on every pull request, also not a
  required check. A pull request that adds a workflow or changes a
  `uses:` line runs `gh actions-lock` on the owner's Mac (AGENTS.md,
  *Gotchas*; [record](log/2026-11-07-workflow-lockfile.md)).
- Open PR pushes now follow AGENTS.md, "Pushing to an open PR": [rule and verification](log/2026-10-23-open-pr-push-policy.md).
- The docs cross-reference check reads every title a citation names,
  quoted titles starting with a small letter and titles after the first
  included: [record](log/2026-10-23-docs-check-gaps.md).
- Codex reviews every push to a pull request; Copilot reviews a pull
  request that changes code once, when the agent asks right after
  opening it, its local Codex review answered (since 2026-11-08; AI
  Scan is off since that day), with
  `python3 scripts/request-copilot-review.py <number>`, which every
  agent can run and which asks nothing on a documents-only pull request
  or once GitHub shows Copilot was asked or declined (since 2026-12-19,
  [record](log/2026-12-19-copilot-request-script.md));
  Greptile reviews once, when a pull request opens; cubic reviews when
  one opens and after each push, and is asked with
  `@cubic-dev-ai review this PR` only if it has not reviewed; CodeRabbit
  reviews when a comment asks, `@coderabbitai review`, at most once an
  hour, asked once after a round's last push. Since
  2026-11-07 each one's settings are in the repository
  (`.coderabbit.yaml`, `cubic.yaml`, `.greptile/`), with every feature
  that writes code and has a setting turned off, and AGENTS.md's rule
  holds the rest (docs/DECISIONS.md, *Code review*).
  One more of the owner's reviewers never approves and no agent asks
  it: Gitar comments by itself (its auto-apply off; its trial ends
  about 2026-11-29, then summaries only; docs/DECISIONS.md, *Code
  review*, 2026-11-19 and 2026-11-26). The owner chose to remove
  Graphify and SonarQube Cloud on 2026-12-08; until their apps are gone,
  each conversation either opens on a pull request is checked against
  the code like any finding and, unless it shows a real defect,
  resolved with one line naming docs/DECISIONS.md, *SonarQube Cloud and
  Graphify removed*.
  None reviews Dependabot's pull requests by itself. The AI credits
  Copilot's reviews use show only in Settings → Billing → AI usage;
  the owner budgets 35 to 50 reviews a month (docs/DECISIONS.md,
  *Code review*).
- The [website](https://middleagedbanana.github.io/Brickson/), its
  [privacy policy](https://middleagedbanana.github.io/Brickson/privacy/)
  (Effective December 22, 2026, when the steps to leave iCloud Backup were completed; the page since PR #40) and its
  [accessibility page](https://middleagedbanana.github.io/Brickson/accessibility/)
  (since PR #40; the App Store's Accessibility URL, updated 2026-10-27 for
  current Home, Settings and simulator checks, with Largest Text layout fixes
  and a Safari VoiceOver walk on iOS 27.0:
  [`log/2026-10-27-website-review.md`](log/2026-10-27-website-review.md)) publish after each
  merge; on 2026-10-15 the first two matched `site/` byte for byte. The
  support page's "in development" lines change at release, and the
  accessibility page changes with every device check and every row of
  `docs/ACCESSIBILITY.md` that changes what it says.
- On the owner's Mac, since 2026-11-08 local, git-ignored hooks hold
  Antigravity and Codex to what the guard below refuses (Codex not for
  input typed into a command already running). Since #91 merged
  (2026-11-08), a thread on the Mac hands them a job and reads the result
  with `scripts/agent-bridge.py`
  ([`log/2026-11-08-codex-antigravity-setup.md`](log/2026-11-08-codex-antigravity-setup.md));
  [`AGENT-BRIDGE.md`](AGENT-BRIDGE.md) says how. Since 2026-12-07 the
  bridge runs agy only in `~/code/brickson-agy`, a clone of its own with
  an agy project of its own and no standing permissions; the older
  `~/code/brickson-antigravity` is no longer used.
  Its jobs cannot push by mistake, but that is a guard, not a sandbox: an
  agent that unsets the job's no-push settings can still push, and
  isolation outside the agent is not built
  ([record](log/2026-11-08-agent-bridge.md), *Known limits*). Since #99,
  an agy job runs only with agy's hook exactly as installed (and, since
  2026-12-08, with an adapter that is the same file as the one Codex's
  hook runs), and if the
  job changes the hook, the bridge puts it back and the job fails
  ([record](log/2026-11-12-bridge-safety-gaps.md)); the bridge now does
  the same for the guard's own code in agy's folder (`guard.py` and the
  `privacy-check.py` it loads, with the bytecode caches beside them
  removed), however the job ended, even after a stop once agy has
  exited, and a write job
  whose commits change that code leaves the folder unclean, so the next
  agy job is refused until a thread has dealt with them. Since #146, the
  bridge refuses agy write jobs until agy's hook sits where no job can
  write it, since agy runs a command when its hook fails
  ([AGENT-BRIDGE.md](AGENT-BRIDGE.md), "agy write jobs are paused"), and
  a write job whose commits change a file that runs outside the sandbox
  and put it back is held like one that leaves it changed. Since #146, a
  Codex job runs the guard from a clean copy of `origin/main`'s, never
  the guard of the branch or files it works in,
  kept read-only outside every checkout and registered for the job's
  checkout, so Codex's hook runs that copy whatever the job does to the
  checkout's own guard code (Codex's sandbox keeps `.git`, `.agents` and
  `.codex` read-only but not `.claude/`); `status` asks the guard
  through such a copy too. After a write job the bridge puts back the
  checkout's guard code, as it does for agy (after a read job or a
  review it leaves it, and the bytecode caches beside it, as they are,
  since a change there may be a thread's own, and that checkout keeps
  running the copy until a thread has read the change), and a job that
  changed it,
  or any file that runs outside the sandbox, ends `guard-changed`, with
  nothing of a write job committed (Codex's security review, on
  #140; docs/DECISIONS.md, "The guard from a clean copy";
  [record](log/2026-12-11-guard-clean-copy.md)). A Codex session started
  by hand is not covered yet (*Next steps, in order*).
  Codex keeps a
  worktree's git folder read-only in its sandbox on purpose, so a Codex
  write job leaves its work uncommitted and the bridge commits it, in one
  commit, once Codex has exited 0 and the privacy check beside the bridge
  has passed that commit, made first as an object, with its files,
  message, author and committer, before the branch moves to it;
  otherwise nothing is committed and the job says why; the bridge's own
  git, its privacy check and its jobs run without git's
  repository-location variables; the bridge's own git and its privacy
  check also run with every git filter the settings define turned off,
  as hooks and `core.fsmonitor` already were (the settings git uses to
  reach a remote are not turned off), and, since #146, with git's
  replacement objects off; and a job that leaves git
  unreadable still ends with `summary.json` and `done`, saying what
  could not be read
  ([record](log/2026-11-12-bridge-commits-and-guard-code.md)).
  CodeRabbit's finding that #99's record should again list the Mac check
  under *Not verified* was declined, and CodeRabbit then withdrew it: the
  check was made before #99 merged (same record, *CodeRabbit's review of
  the second push*). Of the eleven findings CodeRabbit left on #108,
  which did this bridge work another way, five are fixed in this bridge,
  four were already fixed in it, so nothing was ported for them, and two
  were about #108's own record (same record, *Brought over from pull
  request #108*). The reviews of that push found six more faults in the
  bridge, fixed in the same pull request: a job could keep a bytecode
  cache folder the bridge never clears, commits that changed the guard's
  code and put it back were reported as unchanged, a stop was dropped
  while the agent's processes were being stopped, a failed listing of a
  job's commits read as none, a status claimed a put-back that had
  failed, and a refusal that could not unstage the job's files did not
  say so. Eight findings were not changed, one of them a security
  finding that the owner decided on 2026-11-19 stays a known limit: the
  bridge reads which filters are set a moment before its git runs, so a
  job outside any sandbox could add one in between, which gains it
  nothing it could not already do (same record, *The reviews of the
  fifth push*). A review made when that pull request was marked ready
  found that it had stopped refusing a start whose environment sets a
  push URL (`GIT_CONFIG_COUNT` or `GIT_CONFIG_PARAMETERS`), which a job's
  push would have reached; the bridge refuses such a start again (same
  record, *After it was marked ready*). On 2026-12-07, #140 rebuilt the
  bridge's job layer and ran each command, and the failures it could
  safely cause (a refused command, a stop at an approval, a timeout, no
  sign-in, a server that gave no tools, Codex running without its hook),
  through real Codex and agy jobs on the Mac: each job now names its
  model, confirmed from the agent's own record; the bridge commits agy's work as it does
  Codex's, and either agent's only from a job whose own record was read
  and that ended confined and to its end; a Codex write job's commands
  stay off the network; Codex itself is seen running its guard whenever
  the hook's settings change; and commands an agent leaves running are
  stopped, except one that moves to a process group of its own after
  whatever started it has ended, which the bridge cannot find, and the
  last of a chain of helpers that outlasts three more KILLs. Since
  2026-12-08 a job whose stop may have left something running, or that
  could not read the process list, ends `left-running` and the bridge
  commits nothing; a stop is acted on only where the bridge can do so cleanly,
  so one during set-up takes the job back, and one once the job is
  listed ends it `stopped` with `done`, whenever it comes before the
  job's verdict is chosen; every process the bridge starts runs in a
  session of its own, so a terminal's Ctrl-C reaches the bridge alone
  ([record](log/2026-12-08-bridge-stops.md)).
  The other
  outcomes are shown with stand-in agents only, and
  a real 60-minute idle stop and a real usage limit were not shown
  ([record](log/2026-12-07-bridge-every-time.md), *Not verified*).
  PR #143 adds `review` and `integrate` for agy write jobs, for when
  their pause since #146 lifts (docs/AGENT-BRIDGE.md, "agy write jobs
  are paused"). Use
  `python3 -I` for both, including on the Mac's Python 3.9, and Git 2.40
  or later, which `review` checks before it prints. Review keeps
  the tip reachable and checks the agent's commits since the recorded
  start, including merges, case changes and reverted edits. Integration
  pins the destination and full IDs, previews each merge or pick to
  protect hooks, agent settings, the guard's adapter source and Python
  imports even after a rename,
  checks for local files at renamed destinations, and verifies the
  contents of each unsigned commit before moving on.
  Keep the checkout on the reviewed branch; review refuses a detached
  HEAD. After a stop or conflict use the same review ID with
  `--continue` or `--abort`; a conflict names its files. Abort returns that branch to the recorded base.
  Older jobs without the start ID need a fresh run. See the
  [guide](AGENT-BRIDGE.md#after-a-write-job) and
  [test record](log/2026-12-09-review-agent-work-before-integration.md).
  Jules, Google's cloud coding agent, is no longer one of Brickson's
  agents: Google made it read-only after 2026-11-11 and shuts it down on
  2026-12-31, so the documents no longer name it, and no other agent
  took over a role of its
  ([record](log/2026-11-12-jules-wind-down.md)).
- Claude Code sessions with one repository run a guard before Bash and
  the selected GitHub tools named in `.claude/settings.json`
  (`.claude/hooks/guard.py`; AGENTS.md, *Guardrails for agents*). Repository
  hooks are not loaded in multi-repository cloud sessions, and on
  2026-11-03 they were not loaded in a Brickson cloud thread with only
  this repository cloned (AGENTS.md, *Guardrails for agents*). The guard
  refuses `git add -A`, force pushes, pushes to `main`, merges, approvals
  and Copilot reviews and tasks asked for by a Copilot tool, `gh`, the
  REST API, a GitHub tool's reviewer or assignee field or a GraphQL agent
  assignment, Copilot's own review tool and review endpoint included:
  agents ask with `scripts/request-copilot-review.py`, which asks once
  per code pull request from GitHub's own record; an
  `@copilot` mention and other GraphQL requests are held by AGENTS.md
  alone. It also refuses a commit or a post that holds a
  personal detail, a push from a checkout whose pushes skip the privacy
  hook or whose branch has none, and a command or file tool that names
  the private list or the config folder that holds it. A regular
  expression's `.*` counts as a glob of that folder only where the
  command runs near a config folder or reaches one, or in a folder the
  guard cannot tell, where code in the command moves a program to
  another folder or names the home folder, where the command hands it
  to code the guard cannot read (a script or a program run from its
  file, a program run by its path from outside the folders installed
  programs live in whatever its name, code read from a pipe, a sed
  script that runs a shell command,
  or code an option of sed, awk or a script runner may load, which
  counts for any option the guard does not know), or where a word hands
  a program the home folder, a folder above it or a config folder (the
  owner's call, 2026-12-11; [record](log/2026-12-11-guard-clean-copy.md)).
  The privacy check (`scripts/privacy-check.py`) runs in git's pre-push
  hook, in the guard, by hand and in CI's "Privacy check" job, which
  "Unit tests" waits for (docs/DECISIONS.md,
  "Personal details stay out of the repository";
  [`log/2026-11-07-privacy-check.md`](log/2026-11-07-privacy-check.md)).
  The [push check](log/2026-12-09-pre-push-remote-advertisement.md)
  asks the destination which commits to skip. If the lookup fails, it
  warns that already-published history may be checked again.
  Its six follow-ups from #86's last review are closed: RTF formatting,
  a block in minified HTML, and a PDF line of level text no longer hide a
  list word (text a PDF rotates still can, when it is shown in pieces
  after other text), an XMP place near zero degrees is found, and the
  guard reads HTTPie's standalone `@file` body and refuses
  `gh pr create --fill`
  ([`log/2026-11-08-privacy-check-follow-ups.md`](log/2026-11-08-privacy-check-follow-ups.md)).
  AGENTS.md was rewritten short on 2026-11-12 (owner's request, after
  agents.md, the Codex and Claude Code documentation and well-known
  guides): one file of 31,985 bytes, from 83,866, with commands,
  conventions and hard limits and no history; the whole file fits inside
  Codex's 32 KiB. Keep it that way: short, concrete rules, the reasons in
  docs/DECISIONS.md. Record: [the change](log/2026-11-12-agents-md-trim.md).
  `scripts/test.sh checks` runs the docs cross-reference check
  (`scripts/test-docs.py`), the guard's tests, the privacy check's tests
  (`scripts/test-privacy.py`), the agent bridge's tests, the check for
  code the app must never contain (`scripts/test-forbidden-code.py`) and
  the Copilot request script's tests (`scripts/test-copilot-review.py`);
  CI runs it in the "Script checks" job, beside the unit tests, and
  "UI tests" fails unless it passed (docs/DECISIONS.md, "Tests",
  2026-12-13; [record](log/2026-12-13-script-checks-job.md)). That check
  fails the run when the
  code breaks a rule of AGENTS.md a script can decide: network code, a
  device check, a package, a workflow given a write token and the rest in
  docs/DECISIONS.md, "A check for code the app must never contain"
  ([record](log/2026-11-13-forbidden-code-check.md)), and the rules of
  Apple's look a script can decide in the app that ships: glass, a
  `PrimitiveButtonStyle`, a toggle, a system alert, a picture that is not
  an SF Symbol and the rest in "Guards for Apple's look"
  ([record](log/2026-11-15-guards-for-apples-look.md)).
  New issues start from the "Something went wrong" form; blank issues are
  off. Record: [`docs/log/2026-10-21-agent-guardrails.md`](log/2026-10-21-agent-guardrails.md).
  The review fixes cover configured and wildcard pushes, alternate Git
  repositories, wrapper arguments, failed directory changes, attached
  approval/Copilot options, API payload files and unquoted backtick
  commands spanning several words. Later review fixes cover `env` directory
  options, API URL fragments, all-tree commit pathspecs, repository syncs
  and Copilot task aliases; the docs checker also validates reference links.
  AGENTS.md also records
  the owner's shared workflow habits for session context, merge commits,
  attribution and testing before batched pushes. The reconciled branch's
  local unit gate passed 460 tests with no failures or skips on an iPad Pro
  13-inch (M5), iOS 27.0, using Xcode 27.1 (27A9275); the String Catalog
  was unchanged. Full UI suites on that iPad and an iPhone 17 each passed
  33 tests, with no failures and four unchanged opt-in keyboard-probe skips.
  The interrupted iPhone setup was resumed as a complete family run.
  Merge `4415827` incorporates documentation-only `d79d836`; its fresh
  unit gate passed all 460 tests, with the same app and test sources. CI on
  `7d6b3e1` passed units and the iPhone UI suite but hit an iPad
  app-termination failure. Both result bundles were retained; current-head
  green CI remains required. The later guard/parser and coverage wording
  corrections passed a fresh native unit gate: all 460 unit tests, 41 hook
  tests and 16 documentation tests passed; the catalog stayed unchanged.
  A later blockquoted-reference correction also passed a fresh native
  gate: 460 unit, 41 hook and 18 documentation tests, unchanged catalog.
  Main's `479175d` audit-timing fix is now included without conflicts;
  its fresh gate passed 460 unit, 41 hook and 18 docs tests, with the
  catalog unchanged. Final-head CI/review remain pending.
  The earlier local UI counts precede that audit-helper change.
  Nine further verified findings now pass 48 hook and 19 documentation
  tests: exclusion-only pathspecs, xargs operands, merge-status reads,
  word-internal hashes, child HOME, inherited gh repository flags,
  angle-bracket links, hook error handling and the report-only verifier's
  catalog command. Their fresh native gate passed 460 unit tests, with
  no failures/skips and an unchanged catalog; final-head CI is pending.
  CI on `3c379f1` passed all 460 units and 35 enabled UI tests per device
  (four existing opt-in probe skips). A final nine-finding parser batch
  includes 57 hook and 20 docs tests. Main `313de2c` is incorporated;
  the combined gate passed all 460 native units, 57 hook tests and 20
  docs tests with the catalog unchanged. New-head CI remains pending. It distinguishes executed commands from here-document data,
  actual API writes from prose/read requests, and code blocks from links.
  Five later findings add checked shell here-strings, contextual Git aliases,
  conservative curl-config refusal, GraphQL approval checks and repository-bound
  documentation links. The final gate passed 460 native unit, 61 hook and
  21 docs tests with the catalog unchanged; new-head CI is pending.
  Eleven more reproduced command-form/code-example findings passed the final
  gate: 460 native unit, 71 hook and 22 docs tests, with an unchanged catalog.
  Main `cc35c30` is incorporated. Eight further findings cover pending-review
  approvals, curl uploads, Git digit flags, gh aliases, persistent shell
  environment, citation code examples, repeated heading anchors and the
  verifier's staged snapshot. The final local gate passed 460 native unit,
  76 hook and 24 docs tests with the catalog unchanged.
  New-head CI remains pending.
  Eight later findings cover separate curl operations, protected REST writes,
  subshell scope, ANSI-C quoting, full heredoc delimiters, wrapper clusters,
  encoded relative links and Setext headings. All eight reproduced before
  correction. The full unit script passed 460 native tests; the final
  guard/docs checks passed 82 and 26 tests. The catalog is unchanged.
  The owner re-enabled auto-merge on both PRs; #14 has since merged,
  and #17 has since merged as `7bff8f0`.
  Reconciliation and verification: [`log/2026-10-22-agent-guardrail-reconciliation.md`](log/2026-10-22-agent-guardrail-reconciliation.md).

## History

Before 2026-10-21: [`docs/HANDOFF-LOG.md`](HANDOFF-LOG.md). Since: one file
per pull request in [`docs/log/`](log/README.md). The research behind the
roadmap: [`docs/recon/`](recon/README.md).
