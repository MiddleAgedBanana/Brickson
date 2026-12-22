# UI tests close the app after leaving a screen with its keyboard up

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
- in 475 readings of the Mac's load during the stall, Brickson was among
  the busiest programs in 54 and the program that draws the simulator's
  screen in 22, never above 5%, so nothing was being animated;
- typing, saving, moving and deleting all worked, and the test passed;
- closing the app, as the next test started, took 0.06 seconds and
  ended it.

**How sure.** That the count is what stuck: high. That the miscounted
animation is the keyboard's own: likely, from the timing here and from
three public reports with a debugger attached (linked in
docs/DECISIONS.md); it has not been seen in Brickson's own build.

**Where it can happen.** On Back with the keyboard up, after Save in New
Phrase, Edit Phrase and Rename Category. In 72 passing runs' bundles
(2026-12-19 to 12-22) XCTest was waiting for an animation after 59 of
110 such Backs, always done within about a second of the tap, and after
none of 108 Backs from the same editors with the keyboard already away.

**Where it does not.** Save on New Category also changes screens after
typing, so `9d0b4f0` closed the app there too. Measured on the Mac, that
was not needed, and `889687d` takes it back: the field is turned off
while the category saves, so the keyboard goes before the new category's
screen opens, and in six runs XCTest was never waiting for an animation
there. That also makes it likely that the long waits seen after that
Save on 2026-11-06 (docs/HANDOFF.md, *Known gaps*) were November's fault,
from before UI tests turned UIKit's animations off.

**What the tests do now:**

- `goBackWithTheKeyboardUp` taps Back, runs the checks it is given, and
  closes the app, also when a check fails. The test goes on in a new
  launch that keeps the storage.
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
- The commit after it: these results.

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
- **GitHub CI:** on the pull request.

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
