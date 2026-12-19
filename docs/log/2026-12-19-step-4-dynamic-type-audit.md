# Step 4's Dynamic Type finding on CI's iPad: what was run, and the likely cause

*2026-12-19. Pull request #152 (`claude/project-thread-sjc624`). A
Claude project thread in the cloud, writing up runs made on the owner's
Mac on 2026-12-18. Documents only.*

## What changed and why

On 2026-12-15 one CI run reported Apple's audit finding "Dynamic Type
font sizes are partially unsupported" on almost every text of Set Up Step
by Step's Step 4 of 6, on the iPad simulator, and nowhere else
([issue #149](https://github.com/MiddleAgedBanana/Brickson/issues/149)).
The issue says what closes it: run the test on a Mac, idle and under
load like CI's, and with Step 4 audited for Dynamic Type alone; if it
does not reproduce, record what was run and what each result was measured
on, and name the cause if one is found, never adding a retry or an
exception (AGENTS.md, *Gotchas*, "Audit only a still screen"). This
record is that. Nothing in the app, its tests or CI changes, and
`docs/HANDOFF.md`, *Known gaps*, gets one entry that points here.

For a person using Brickson: nothing found says that someone using large
text is affected. Step 4's text grows through every text size on the
simulators it was checked on. No device was measured.

For the people working on it: the most likely cause is that Apple's
Dynamic Type check raced the app's redraw on a busy CI machine, and the
largest of its twelve text sizes never reached the screen before the
check moved on. That is the best fit to the evidence, not something seen
directly. What made the redraw late is not known; a burst of iOS's
lock-screen wallpaper extensions is a lead. Whether this closes issue
#149 is the owner's call.

## What was found

### Shown, inferred and open

**Shown by the records:**

- In the failing test's screen recording, Step 4's Dynamic Type sweep
  shows eleven text sizes and then the default size again: no frame at
  the twelfth, largest size. Every other sweep in that launch shows
  twelve, and so do all six sweeps of Step 4 recorded under load on the
  Mac.
- The app's own log has 45 "does not support these font sizes" lines on
  Step 4, at the moment its screen went back to the default size, and
  none on any other screen in either CI attempt.
- On simulators, Step 4 draws every kind of its text large at the largest
  text size, and grows at every step of the sweep.
- Step 4's check ran 20 times on the owner's Mac (iOS 27.3) with no
  finding, idle and under load, and passed twice on CI (iOS 27.2).

**Inferred, the most likely reading:** the check stepped the app through
its twelve text sizes, and at the largest one it measured before the
app's redraw reached the screen. Every text then looked unchanged at that
one size, so each was reported as "partially unsupported". A view that
does not grow would fail at every size, and on its own; here every text,
down to one-character step numbers, grew at eleven sizes and missed the
same one.

**A lead, not proven:** a burst of lock-screen wallpaper extensions on
the already fully busy 3-processor CI machine, at the moment the largest
size was due (*Wallpaper extensions during each sweep*).

**Not ruled out:** the wallpaper burst; the app's own share in the late
redraw on a starved machine; iOS 27.2 and Xcode 27.2, which CI used and
the Mac does not have; a 3-processor machine's slowness beyond what a
14-core Mac imitates; a silent stretch of a few seconds in some audits,
whose place moved between the two CI attempts and is unexplained;
XCTest's recorder missing a frame on the starved machine (*What was
ruled out, and what was only not reproduced*).

### The runs on CI

| | failing | passing, same commit | passing, earlier |
|---|---|---|---|
| run, job | [49434991681, attempt 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/49434991681/job/152169501869) | [49434991681, attempt 2](https://github.com/MiddleAgedBanana/Brickson/actions/runs/49434991681/job/152250624236) | [49416056317](https://github.com/MiddleAgedBanana/Brickson/actions/runs/49416056317/job/152103768237) |
| commit | `194c430` (#143's head) | `194c430` | `384c82c` |
| test started (UTC, 2026-12-15) | 01:37:40 | 04:25:35 | about 00:27 |
| result | 37 findings on Step 4; steps 5 and 6 never audited | passed in 62 s | passed |

All three: "UI tests on iPad, part 1 of 3",
`SettingsTests.testTheStepByStepSetupPassesTheAccessibilityAudit`, iPad
Pro 13-inch (M5) on iOS Simulator 27.2, Xcode 27.2 (27B52), GitHub's
`xcode-27` image 20261123.0387.2. The app, its UI tests, `project.yml`
and the workflows are the same in both commits.

The 37 findings are all audit type 65536 with Apple's detail "User will
not be able to change the font size of this SwiftUI.AccessibilityNode".
32 name an element: 31 texts of Step 4's scrolling content (its
headings, paragraphs, step texts and step numbers) and the Next button's
label, each with its frame at the default size. The last 5 name no
element: reporting the 37 took from 50.7 s to 163.2 s into the test,
because the test saves a screenshot and tree for each, and Settings'
90-second idle reset had by then returned to its first screen, so the
next tap of Next found no button. That is a consequence, not a second
fault. The full list is in issue #149.

### What the app's own log adds

The audit runs inside the app's process, and the app's standard output,
kept in each result bundle, logs one "AX Audit: ... unknown contrast
issue type" line for each text the audit reads and one "AX Audit:
Element: @, with text: @, does not support these font sizes:@" line for
each text that fails the Dynamic Type check (the details are redacted as
"@"):

| audit | failing attempt: contrast lines, font-size lines | passing attempt |
|---|---|---|
| Step 1 | 13, 0 | 13, 0 |
| Each Way guide | 48, 0 | 48, 0 |
| Step 2 | 9, 0 | 9, 0 |
| Step 3 | 22, 0 | 16, 0 |
| **Step 4** | **46, 45** | **46, 0** |
| Step 5 | not reached | 31, 0 |
| Step 6 | not reached | 6, 0 |

Of the 45 font-size lines, 15 came at 01:38:28.65 and the other 30 by
01:38:29.20. Because they are redacted, which element each names cannot be read,
and nothing here explains why XCTest reported 37 and the app logged 45.

### The recording: no frame at the largest size on Step 4

XCTest keeps the screen recording of a failed test, saving a frame only
when the screen changes. Each Dynamic Type check shows in it as a burst
of frames in which the text grows step by step and then returns to the
default size. Measured as the height in pixels of the first line of text
under the navigation bar (the screen's heading) in each frame:

| sweep in the failing launch | frames | heading height in each frame (pixels), then back to default |
|---|---|---|
| Step 1 (passed) | 13 | 29 31 32 33 36 38 41 51 58 66 69 46, back 33 |
| Each Way guide (passed) | 13 | 26 27 30 31 35 37 41, three frames whose first line is not the heading, 39 73, back 31 |
| Step 2 (passed) | 13 | 36 38 39 41 44 47 50 62 70 80 91 102, back 41 |
| Step 3 (passed) | 13 | 30 32 33 34 37 39 42 51 58 66 75 **84**, back 34 |
| **Step 4 (failed)** | **12** | 29 31 32 33 36 38 41 51 58 66 75, **back 33** |

Step 4's first eleven sizes match Step 3's within a pixel, and from the
eighth on exactly. It went from the eleventh size, 48.01 s into the
recording (about 01:38:28.2), straight back to the default size at
48.51 s (about 01:38:28.7). That 0.50 s step is the longest gap in any
sweep: the others' gaps were 0.12 to 0.39 s on CI and 0.11 to 0.15 s on
the loaded Mac. The app logged its font-size failures at 01:38:28.65, as
the screen returned to the default size. For Step 1 and the Each Way
guide the measurement does not follow the heading at every frame, so
their twelve sizes rest on the frame count.

The recording shows only that no frame at that size is in it. It cannot
say whether the app drew the largest size too late for the check, never
got the request in time, or whether the recorder itself missed a frame on
the starved machine. From outside, it is also not known whether the check
waits for the app at each size or keeps a fixed pace.

### Wallpaper extensions during each sweep

The watcher in `scripts/simulator-load.py` pauses each lock-screen
wallpaper extension it finds started on a simulator `scripts/test.sh`
booted, and its record (`simulator-load-ipad-part1.txt`) says when and
how much processor time each had used. Both attempts had the Mac fully
busy (300% of its three processors) with a load average of about 79
around Step 4's audit. The app used 60 to 86% of a processor during the
failing attempt's audits and 46 to 95% during the passing attempt's.

| sweep in the failing launch | wall clock (about, UTC) | extensions paused in or just after it | their processor time |
|---|---|---|---|
| Step 1 | 01:37:56 to :58 | none | 0 |
| Each Way guide | 01:38:03 to :06 | KaleidoscopePoster 01:38:05, RhizomePoster 01:38:06 | 1.3 s |
| Step 2 | 01:38:10 to :13 | none | 0 |
| Step 3 | 01:38:18 to :21 | none | 0 |
| **Step 4** | **01:38:25 to :29** | **a pair paused at 01:38:28; another pair at 01:38:30, after the sweep** | **2.8 s by 01:38:28; 6.3 s with the second pair** |

So the one sweep that missed a size had about twice the wallpaper work of
the Each Way guide's sweep, which passed, by the time its largest size
was due. At 01:38:30 the simulator was at 247% of a processor, with
KaleidoscopePoster at 54% and RhizomePoster at 42%. In the passing
attempt, MercuryPosterExtension was paused before Step 4's audit (1.0 s)
and KaleidoscopePoster during it (0.2 s).

This is one failing sample. Bursts as large recur in that run outside
the Dynamic Type sweeps (5.4 s at 01:39:02, 7.0 s at 01:40:30 to :34),
and over each whole attempt the watcher paused a newly started extension
about as often (208 times in the failing one, 203 in the passing one,
1 to 24 a minute from the first test to the last). Where a burst fell
against the sweep is one difference between the attempts, not shown to be
the only one: the load at the first audits and Step 3's contrast-line
count differed too.

### Other checks of the failing bundle

- The accessibility tree taken before the audit and the trees attached
  to the first 32 findings are identical once memory addresses and
  process ids are taken out. The last 5 are of Settings' first screen.
- The test runner's output has no line saying the audit was tried again,
  so Apple's audit service did not time out, and `AccessibilityAuditRunner`,
  which tries again only after such a time-out and never after a finding,
  ran the audit once.
- The screenshots attached to the findings show Step 4 unchanged, at the
  default size, until the idle reset. Apple's own "App Screenshot" on
  each finding is the screenshot taken before the audit, so it says
  nothing about what the app drew during the check.

### The runs on the owner's Mac

On 2026-12-18, `main` at `71b1a33` in a separate worktree, Xcode 27.3
(27C47), an iPad Pro 13-inch (M5) simulator on iOS 27.3 (the only runtime
installed there; iOS 27.2, which CI used, is not), on an Apple M4 Pro
with 14 processor cores. Each bundle was checked to have run exactly one
test, and the app's own log was read for font-size lines in every run.

| set | load | result |
|---|---|---|
| idle, 5 runs | 1-minute load 22 to 27 (under 2 a core) | 5 passed, no font-size line, test 26.4 to 27.8 s |
| heaviest, 5 runs | 42 busy loops plus repeated clean builds; load 417 to 672, median 532 (about 38 a core) | 1 passed with no font-size line; in 4 the app never launched, so no audit ran |
| about CI's load per core, 5 runs | 42 busy loops; median 398 (about 28 a core, CI about 26) | 5 passed, no font-size line, test 29.4 to 31.5 s, the app at 58 to 83% of a core |
| Step 4 audited for Dynamic Type alone, idle | 1 run, 3 checks | passed |
| the same, loaded, recorded | 2 runs, 6 checks; median load 338 | passed; the recording shows all 12 sizes in each of the 6 sweeps: 29 31 32 33 36 38 41 51 58 66 75 **84**, back 33 |

The Dynamic Type-only test was a temporary addition to the UI tests,
walking to Step 4 and auditing it with `types: .dynamicType` three times
in one launch, beside one that opened the app at the largest text size;
neither was kept. At the largest size Step 4 draws its heading 84 pixels
tall, at launch and in every loaded sweep, the same as Step 3's largest
frame in the CI recording, which confirms that the sweep's twelfth size
is the largest accessibility size and that Step 4 draws it.

Two conditions of the failing CI sweep were never met on the Mac. No
wallpaper extension burst showed during any sweep (in the loaded sets the
simulator was started by hand, so the watcher was not pausing or listing
extensions; the busiest-process lines name only PosterBoard, at up to
10%), and no way to start such a burst on demand was found. The Mac is
also faster: the whole test took about 30 s there against 62 s on CI's
passing attempt.

### What was ruled out, and what was only not reproduced

**Ruled out:**

- **A change to the app between the runs.** The app, its unit and UI
  tests, `project.yml` and the workflows are identical in `384c82c`
  (passed on CI), `194c430` (failed, then passed on CI) and `71b1a33`
  (the app the Mac checked 20 times), so no code change explains why
  one run failed.
- **Text that does not grow, or a size limit.** Every text grew at eleven
  sizes in the failing sweep, and at all twelve everywhere else. Step 4's
  text uses Apple's text styles (`.body`, `.body.weight(.semibold)`,
  `.title2.weight(.bold)`, in `SettingsHeading`, `SettingsParagraph` and
  `SettingsSteps`) inside `SettingsScreen`'s plain `ScrollView` and
  `VStack`, and the Next button's label is a plain `Label` in
  `.title3.weight(.semibold)` (`SettingsRowLabel`). None of them sets a
  `.dynamicTypeSize(...)` limit, and Step 4 draws every one of them
  large at the largest size.
- **Another screen or state.** The trees match the one before the
  audit, and the screenshots show the same screen until the idle reset.
- **The audit service timing out, and the test's retry.** Neither shows
  in the runner's output.

**Not reproduced, so still open:**

- **The app's own share in the late redraw.** A pass on the same
  commit shows the failure comes and goes; it does not show the app
  played no part. Step 4 is one of the two longest screens audited (the
  audit read 46 texts on it and 48 on the Each Way guide, against 6 to
  31 elsewhere), and how long it takes to redraw at the largest size on
  a starved machine was not measured. The Mac's 20 checks ran the same
  app, 9 of them through a temporary test, but on iOS 27.3, not CI's
  27.2.
- **Load as the cause on CI's machine.** At about CI's load per core,
  the Mac passed 5 of 5 runs and its 6 recorded Dynamic Type-only checks
  drew all 12 sizes, with the app at 58 to 83% of a core as on CI. That
  shows only that load at that level did not cause it on a 14-core Mac
  running iOS 27.3 with no wallpaper burst; it says nothing for CI's
  3-processor machine.

### Is a person affected?

Nothing found says so, from simulators only. Step 4 draws every kind of
text large at the largest size, at launch and when the size changes with
the screen open; it passed 22 Dynamic Type checks (20 on the Mac, 2 on
CI), and again on this pull request's CI runs on `7379657` and
`3d4568d` (Xcode 27.3, iOS 27.2). The one miss came on a CI machine with every processor busy, and
nothing shows text that refuses to grow. The worst it suggests for a
device is that a very busy device could take a moment longer to redraw
this long screen at the largest size; that was not measured on a device.

### Also seen, not part of this issue

Under the heaviest load on the Mac (load about 420 to 670), the app
failed to launch in 4 of 5 runs and in both loaded runs of the
experiment's first try ("does not have a process ID"), with the simulator
at 0 to 7% of a processor and nothing paused. Neither load nor the time
since the simulator's boot explains which runs launched. No audit ran in
those runs, so they say nothing about Step 4.

## If it happens again

1. Download the failing job's result bundle before its artifact expires
   (14 days) and read the failing test's screen recording. Count the
   frames of each Dynamic Type sweep, a burst in which the text grows
   and then returns to the default size: twelve sizes, then the default.
   A sweep with one size missing, together with a finding on every text
   of that screen at once, fits this cause but does not prove it: the
   recorder could itself have missed a frame. Steps 2 and 3 are what
   back it up. A finding on one view, or a view that does not grow in
   the recording, points elsewhere: look for a size limit or a text
   that does not scale, and fix it test first.
2. In the app's standard output (the bundle's exported diagnostics), find
   which audit logged "does not support these font sizes" lines and
   when. Lines on that sweep alone, at the moment its screen returns to
   the default size, fit this cause; lines on other screens or at other
   moments do not.
3. In `simulator-load-<family>-part<n>.txt`, read which wallpaper
   extensions were paused around that sweep and how much processor time
   each had used, and the machine's load then. A second sample with a burst
   on the sweep strengthens the lead; one without weakens it.
4. Keep the finding open on its issue, as the rules require: never re-run
   it away or loosen the audit. Add the new sample to issue #149 and to
   *Known gaps*.

## Commits

- `7379657`: this record and its *Known gaps* entry, and the state line
  of `docs/HANDOFF.md` brought up to date after #150's merge.
- `3d4568d`, after the first review: what was ruled out is split from
  what was only not reproduced; the steps for a recurrence say what
  backs a reading up; *Verified* lists each check and its result.
- The commit that adds this line, after the verifier: the Next button's
  label is named as what draws it (`SettingsRowLabel`, not
  `FittedLabel`), the Mac's 20 checks say that 9 came through a
  temporary test, and CI's result on `3d4568d` is added.

## Verified

- In this cloud thread, which can build and run nothing of the app:
  `python3 scripts/test-docs.py` (84 tests), `test-hooks.py` (236),
  `test-privacy.py` (163), `test-forbidden-code.py` (114),
  `test-runner.py` (156, 6 skipped), `test-site.py` (7) and
  `test-select-xcode.py` (23) passed. `test-agent-bridge.py` ran 297
  tests with 3 failing subtests (and 3 skipped, which need a file
  system that treats capital and small letters alike), all of
  `test_a_codex_job_runs_a_clean_copy_of_the_guard`, which checks that
  a job cannot write its copy of the guard: this session runs as root,
  which can. The same 3 fail on unchanged `main`, and this pull request
  changes no code.
- `python3 scripts/privacy-check.py --outgoing --no-list` found nothing,
  without the private list, so it is not a full pass (AGENTS.md,
  *Guardrails for agents*).
- CI on `7379657`
  ([run 50477352252](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50477352252)):
  every job passed. "Script checks" ran the docs, hooks, privacy, agent
  bridge (all 297 tests, off root) and forbidden-code checks; the six UI
  test parts passed, among them Step 4's audit test on the iPad (iPad
  Pro 13-inch (M5), iOS Simulator 27.2, Xcode 27.3) in 59.7 s.
- CI on `3d4568d`
  ([run 50482105053](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50482105053)):
  in its first attempt every job passed but "UI tests on iPhone, part 2
  of 3", which stopped at the simulator's start check before any test
  ran ("after 5 passes new processes were still appearing"). That job
  was run again once and passed, so every job, among them "Unit tests"
  and "UI tests", is green; Step 4's audit test passed on the iPad in
  39.4 s.
- A report-only verifier read the diff, the code this record cites, its
  links and the CI runs it names. It found the Next button's label
  credited to the wrong view, which the commit that adds this line
  corrects.
- Everything under *What was found* comes from the two CI result bundles
  of run 49434991681 and the Mac's runs on 2026-12-18 described above,
  read there with `xcrun xcresulttool` (activities, attachments and
  exported diagnostics). Both bundles are kept on the owner's Mac outside
  the repository; GitHub's copies expire on 2026-12-29.

## Not verified

- No device was measured.
- Nothing was run on iOS 27.2 outside CI, or on a 3-processor machine
  outside CI.
- The wallpaper lead was not reproduced: no local run had a burst during
  a sweep.
- The cloud thread that wrote this record cannot build or run the app; it
  ran none of the app's tests, and it relies on the Mac's record for
  every number above.

## Follow-ups

- **Keep wallpaper extensions from starting during the UI tests.** The
  watcher pauses each one only after it has started: in the two CI
  attempts it paused 208 and 203 new instances, some after 1.3 to 2.1 s
  of processor time, and iOS starts new ones while the old ones are paused
  ([`2026-11-04-watcher-without-ps.md`](2026-11-04-watcher-without-ps.md)).
  Stopping them from starting would remove the lead's condition, if it
  can be done; nothing has been tried. It would change
  `scripts/simulator-load.py`, which pull request #147 also changes, so
  it waits for #147. *(the next thread on CI, after #147)*
- **Issue #149.** Whether this record closes it, under its own "What
  closes this", step 3, is the owner's call. *(owner)*
