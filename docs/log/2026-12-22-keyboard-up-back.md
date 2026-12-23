# UI tests close the app after going Back with the keyboard up

*2026-12-22. Pull request #158 (`claude/project-thread-k24e9c`). A
Claude project thread in the cloud, which cannot build Swift, with a
session of its own on the owner's Mac for every run below.*

## What changed and why

Nothing a person using Brickson sees or hears. On 2026-12-22 the UI
tests stopped at their 90-minute limit on the iPad with no test failed
(pull request #156, `58a345c`,
[run 50952234808](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50952234808),
part 2). `LibraryTests.testAPhraseIsAddedChangedMovedAndDeleted` alone
took 2,925 seconds. The tests now meet that fault for about three
minutes instead of 48 (docs/DECISIONS.md, "Tests", 2026-12-22).

**The cause.** While a test drives the app, Apple's test tool, XCTest,
counts the animations running inside it, and waits before and after
every tap until the count is zero. When Back takes the keyboard away
with its screen, the count can stay above zero for the rest of the
launch, with nothing moving. Each wait then lasts its full 60 seconds.

**Why it is the test tool and not the app:**

- the app answered XCTest's other question, whether its main thread was
  idle, at once every time, and reading the screen took 0.03 to 0.07
  seconds;
- in 475 readings of the Mac's load during the stall, the program that
  draws the simulator's screen was among the busiest in 22, never above
  5%, so nothing was being animated. Brickson was among them in 54, and
  above 5% in 14 (37% at most), each within 6 seconds of a wait's end,
  as the test took its next step;
- typing, saving, moving and deleting all worked, and the test passed;
- closing the app, as the next test started, took 0.06 seconds and
  ended it.

**How sure.** That the count is what stuck: high. That the miscounted
animation is the keyboard's own: likely, from the timing here and from
three public reports with a debugger attached (linked in
docs/DECISIONS.md); it has not been seen in Brickson's own build.

**Where it can happen.** On Back with the keyboard up, after Save in New
Phrase, Edit Phrase and Rename Category. In the bundles of 72 passing UI
test jobs (2026-12-19 to 12-22), 36 of which take such a step, XCTest
was waiting for an animation after 59 of 110 such Backs, always done
within about a second of the tap, and after none of 108 Backs from the
same editors with the keyboard already away.

**Where it does not.** Save on New Category also changes screens after
typing, so `9d0b4f0` closed the app there too. Measured on the Mac, that
was not needed, and `889687d` takes it back: the field is turned off
while the category saves, so the keyboard goes before the new category's
screen opens, and in six runs XCTest was never waiting for an animation
there. Settings opened from typing on Home
(`TypingOnHomeTests.testEmergencyPhrasesAndSettingsLeaveTypingAndKeepTheMessage`)
takes the keyboard away without a Back: in 18 iPad bundles with that
test XCTest never waited for an animation, so it stays as it is. The
first also makes it likely that the long waits seen after that
Save on 2026-11-06 (docs/HANDOFF.md, *Known gaps*) were November's fault,
from before UI tests turned UIKit's animations off.

**What the tests do now:**

- `goBackWithTheKeyboardUp` taps Back, runs the checks it is given, and
  closes the app, also when a check fails. The test goes on in a new
  launch that keeps the storage. So no UI test goes on in the Library in
  the same launch after such a Back any more; docs/DEVICE-CHECKS.md, B2,
  step 5, does, on a device.
- Each edit is looked for on Home before the app closes. A new launch
  reads Home's phrases afresh, so it would hide an edit that never
  reached Home, as on 2026-11-05
  ([`2026-11-05-library-screen.md`](2026-11-05-library-screen.md)).
- `back(to:in:)` fails when a keyboard is up, and says why.
- `testAPhraseNamedLikeAControlIsSavedWithANote` opens New Phrase a
  second time when Apple's suggestion bar shows no words. It went back
  with the keyboard up to do that; now it saves a name the app refuses,
  which puts the keyboard away, and then goes back. It does not open the
  app again, because the bar can be empty again in a new launch
  (docs/DECISIONS.md, "Tests", 2026-11-16).

**Records this corrects.** The entry of 2026-11-13 in docs/DECISIONS.md
and the comment in `LaunchAnimations` said that turning animations off
left XCTest nothing to wait for; it does not stop every animation. Row F
of [`2026-11-19-ui-tests-wait-for-a-settled-mac.md`](2026-11-19-ui-tests-wait-for-a-settled-mac.md)
says pull request #107 fixed the stall: it did on Home, where no bundle
kept from 2026-12-08 to 12-22 shows it, and not in the Library.

## Commits

- `9fe6e39`: the check alone. Red on purpose.
- `3f76958`: closing the app after a Back with the keyboard up.
- `9d0b4f0`: the same after Save on New Category; undone by `889687d`
  once it was measured.
- `2cc1025`: the records.
- `21b8eda`: each edit looked for on Home before the app closes, and the
  closing also when a check fails, both from a review before the pull
  request opened.
- `702396c`: the last runs on the Mac, and the pull request opened.
- `2f959b6`: what the reviews of the opened pull request asked for: the
  order of the steps in `AGENTS.md`, a different phrase each time and a
  prompt Back in the device check, what a 60-second line means in
  docs/DECISIONS.md, and this record; and CI's first run, with what the
  tests cost there.
- `471be4a`, documents only: which tries count in the device check, from
  the reviews of `2f959b6`; what docs/HANDOFF.md, *Repository, CI and
  website*, says about the stall, which stopped at November; CI's second
  run; and issue #149's new sample taken out of docs/HANDOFF.md again,
  since pull request #159 rewrites that entry with it. It stays below.
- `main` at `8e22fbc` (pull request #157), merged in.
- The commit that adds this line, documents and one comment: what the
  last check of the whole change found in the records. The rule said "a
  screen left with its keyboard up", wider than what the tests do and
  than what was measured; it now says Back. Some numbers came from a
  small sample or were said too broadly: the phrase test's earlier times
  and what the change costs, the load during the stall, and part 2's
  time. "Nothing is checked less" is replaced by what is given up.

## Verified

On the owner's Mac, Xcode 27.3 (27C47), an iPad Pro 13-inch (M5) and an
iPhone 17 simulator with iOS 27.3, portrait, text size and appearance as
the simulators had them (some tests set their own), with the full
software keyboard:

- **Red first.** With the check alone (`9fe6e39`), the three tests that
  went back with the keyboard up: 2 of 3 failed on the iPad and 3 of 3 on
  the iPhone, all with the check's own message. The third fails only when
  the suggestion bar shows no words the first time, as it did on that
  iPhone and not on that iPad.
- **Then green.** At `21b8eda`, all 15 `LibraryTests` passed on each,
  with no 60-second wait, as they had at `9d0b4f0`. The phrase test took
  32 seconds on the iPad and 30 on the iPhone.
- **The rare path.** On a new iPad and a new iPhone simulator the bar was
  empty for 15 seconds the first time and showed three words the second,
  with nothing forced; the test passed on both, in 42 and 41 seconds.
- **The check on Home.** With Home drawing its phrases the way it did
  before 2026-11-05 (no query of phrases, and the grid reading
  `category.phrasesInOrder`), put back for one run on each and then
  undone, the phrase test failed on both: "Home does not show the changed
  words". Home still said "Please open the door." while the Library said
  "Please close the door." Taking away only the query of phrases, with
  Home still turning them into plain values, did not bring the fault back
  with this Xcode, so how the grid reads them matters too. Home's code
  needs no change for that.
- **The closing after a failed check.** With a failure forced on the
  iPhone, then undone, the app was closed as the teardown began, a second
  before the device was turned back, and nothing waited for the app.
- **The animation itself.** In the logs at `9d0b4f0` every question XCTest
  asked about animations had its answer (717 on the iPad, 1,407 on the
  iPhone). It was waiting for one three times on each, each time after a
  Back with the keyboard up, for 0.37 to 0.41 seconds.
- **Save on New Category.** Three more runs on each, with taps added for
  the measurement only, so that XCTest asked during the change of screen:
  none after that Save, one after every Back with the keyboard up. The
  taps left up to 0.7 seconds unasked on the iPad, a time two other runs
  covered and found nothing in.
- **The unit tests** on the iPad, at `9d0b4f0` (what came after changes
  UI tests, comments and documents only): 1,286 ran, 1,272 passed, none
  failed, one skipped (issue #19) and 13 expected failures.
- **The Python checks** pass, except that in the cloud
  `test_a_codex_job_runs_a_clean_copy_of_the_guard` fails, there only
  because that machine runs as root, who can write to a read-only file.
  It passes there as an ordinary user.
- **GitHub CI** on `702396c`
  ([run 51140204469](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51140204469),
  Xcode 27.3, iOS 27.2 simulators): every job passed but UI test part 2
  on the iPad, where one test of 26 failed (*CI on `702396c`*, below),
  and so the required "UI tests" job. The three tests this changes
  passed on both, with no 60-second wait in part 2. The phrase test took
  92 seconds on the iPad and 81 on the iPhone, against medians of 54 and
  53 in the 86 passing runs of each kept from 2026-12-08 on: with the two
  later runs, the two more launches cost about 30 to 40 seconds.
- **GitHub CI** on `2f959b6`
  ([run 51157682787](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51157682787)):
  the unit tests and all six UI parts passed, and the test runner's
  output in the six result bundles has no 60-second line (counted the
  same way, the stalled run's has 49: 48 in the phrase test and one as
  the next test began). The phrase test took 96 seconds on the iPad and
  85 on the iPhone; part 2 took 57 and 71 of its 90 minutes, on the iPad
  one of the longest since 2026-12-14 (23 to 59). "Script checks"
  failed, and with it the required "UI tests" job (*CI on `2f959b6`*,
  below).
- **GitHub CI** on `471be4a`
  ([run 51284710932](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51284710932)):
  every job passed, with no 60-second line in the six bundles. The
  phrase test took 87 seconds on the iPad and 83 on the iPhone, and part
  2 took 48 and 79 minutes.

### CI on `702396c`

`LibraryTests.testLongListsShowAPageAtATime` failed on the iPad: Apple's
audit reported "Dynamic Type font sizes are partially unsupported" on the
texts of the phrase rows showing on Basics' screen, 12 findings, and
nothing else failed. It passed on the iPhone. This pull request does not
reach that step: the app is unchanged but for a comment, and up to there
the test uses no helper this changed. It is the finding of
[issue #149](https://github.com/MiddleAgedBanana/Brickson/issues/149).
Each step of
[`2026-12-19-step-4-dynamic-type-audit.md`](2026-12-19-step-4-dynamic-type-audit.md),
*If it happens again*, was read:

1. **The screen recording.** The failed sweep, 259.5 to 267.9 seconds
   into it, shows eleven text sizes and then the default size again,
   where a whole one shows twelve. The digits' height goes 25, 26, 27,
   28, 31, 34, 36, 44, 52, 60 and 69 pixels and then back to 28, so the
   twelfth size, the largest, is missing, as on 2026-12-15. Every word
   grew with each size shown.
2. **The app's own output.** It has 40 lines "does not support these font
   sizes", all from 19:46:32.19 to 19:46:32.38 UTC, as the screen went
   back to the default size, and none anywhere else in the part.
3. **The machine.** The load was 35 to 37 on 3 processors, the middle of
   that test's range and lower than in the samples of 2026-12-15 and
   12-19. Two lock-screen wallpaper extensions were paused at 19:46:32,
   after 1.0 and 0.8 seconds of processor time, as the sweep ended.

So the reading on record still fits, that the check measured one size
before the app's redraw reached the screen, and is still not proven. A
very high load is not needed for it. Nothing found says a person using
large text is affected; no device was measured. The finding is not
excused and no test changes for it: the issue stays open, and CI's run of
the next push is a new run of the same audit, whose passing would say
nothing about the cause. The run's result bundle can be downloaded until
2027-01-05.

### CI on `2f959b6`

In "Script checks" one of the guard's 228 tests failed,
`test_a_long_word_or_many_folders_are_read_in_time` in
`scripts/test-hooks.py`. That test gives the guard 4 seconds by the clock
for each of its long commands; for one the guard answered, but after 5.1.
This pull request changes neither the guard nor its tests, and the same
job had passed in the 47 other finished runs since 2026-12-14. The whole
suite took its usual time (402 seconds, against 293 to 532), so a short
pause of GitHub's machine is the likely cause, not shown. The run was
not started again. The check belongs with the scripts' other timing
checks, in a pull request of its own (*Follow-ups*).

## Not verified

- That the stall no longer costs a run its time limit. It came once in
  528 such steps in the bundles kept from 2026-12-08 to 12-22, so no run
  can show it on demand. What is shown: a stuck app closed in 0.06
  seconds on 2026-12-22, and the tests close it right after the step.
- Which animation XCTest miscounts, and whether it counts a start twice
  or misses an end. A debugger on the Mac could tell; it would not
  change the fix.
- A person's iPad or iPhone. The wait cannot happen there, since nothing
  counts outside a test; docs/DEVICE-CHECKS.md, B2, step 5, checks the
  same step with Switch Control and VoiceOver.

## Follow-ups

- A step in CI that counts the 60-second lines in every run, so that a
  return anywhere else is seen the day it happens. *(a thread; not in
  this pull request, since it changes the workflow or its scripts)*
- Look again with each new Xcode (docs/DECISIONS.md, "Tests",
  2026-11-13 and 2026-12-22). Apple's release notes for Xcode 27.2 and
  27.3 do not mention the fault.
- The guard's timing check above, with the agent bridge's own: measure
  what the guard does instead of the machine's clock, or allow for a
  pause, without letting a slow guard pass. *(a thread; it changes
  `scripts/test-hooks.py`)*
- The two UI test files that still hold bare waits (docs/HANDOFF.md,
  *Repository, CI and website*) stay as they are: this pull request keeps
  to one fault. *(the next pull request on the UI tests' waits)*
