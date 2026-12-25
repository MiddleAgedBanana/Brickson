# Two UI tests that a busy machine made fail

*2026-12-25. Pull request #165 (`claude/order-test-waits`). A Claude
project thread in the cloud, which cannot build Swift or run a UI test.
The Library test also ran on the owner's Mac; GitHub's CI runs the rest.*

## What changed and why

Nothing a person using Brickson sees or hears. Only tests and one script
change; no app file does. Both tests failed on the same run of #164, a
pull request that changes no app or UI test code, and in both the app was
right and GitHub's Mac was slow. So one pull request carries both fixes.

### 1. The order test's waits

`HomeAccessibilityOrderTests` checks that Yes, No, Emergency and Get
Attention come first in Home's accessibility tree, the list of controls
the app hands to VoiceOver and Switch Control, as XCTest reads it.
Whether each of them steps through Home in that order needs a device
(docs/HANDOFF.md, *Checks that need a real device*). Its waits were older than the shared helpers of
[2026-11-17](2026-11-17-ui-test-waits.md): each handed a fixed 10 or 15
seconds to XCTest, on GitHub's busy Macs too. When XCTest was slow to
read the screen, the time ran out before its first answer came, and the
test said "Emergency was not selected" of an app that had already shown
its emergency phrases.

**How often.** The logs of 147 failed UI test jobs were read, from
2026-11-04 to today (one more could not be downloaded). These waits
failed in 13 of them, 15 times. Every one of the 15 has the same shape:
the test's first look at the app was still unanswered when the wait's
time ran out, and XCTest cut it off, 9.2 to 9.5 seconds into the look for
a 10-second wait and 14.3 and 16.9 for a 15-second one. ("Stop leaving"
also shows two more tries, in the same hundredth of a second.)

| Date | Job | What it waited for |
|---|---|---|
| 11-04 | [iPhone](https://github.com/MiddleAgedBanana/Brickson/actions/runs/41748946044/job/126308925631) | Needs |
| 11-17 | [iPhone part 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/44097878882/job/134089726636) | Again |
| 11-19 | [iPhone part 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/44461150435/job/135347957351) | Conversation |
| 11-19 | [iPad part 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/44576707811/job/135746016970) | Needs |
| 11-24 | [iPhone part 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/45368017239/job/138354709636) | Feelings, Emergency |
| 11-25 | [iPhone part 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/45525291311/job/138906996011) | Stop leaving |
| 11-25 | [iPhone part 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/45555402346/job/139006127960) | Again |
| 11-28 | [iPhone part 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/46123273207/job/140912180538) | Basics, Needs |
| 12-08 | [iPhone part 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48128533434/job/147698072034) | Emergency |
| 12-13 | [iPad part 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/49069491161/job/150939479004) | Emergency |
| 12-13 | [iPad part 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/49156791662/job/151216121092) | Basics |
| 12-18 | [iPhone part 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50256860488/job/155005508505) | Needs |
| 12-25 | [iPad part 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51754162798/job/159993761488) | Emergency |

In the last one the result bundle's recording shows the emergency phrases
within half a second of the tap, while iOS was starting its wallpaper
extensions and all three processors were busy. On 12-18 the test's next
reading had Needs' phrases ([record](2026-12-18-xcode-27-3.md)). The
other recordings were not watched.

**The fix.** The waits go through `Waiting.swift`, as in every other UI
test: a look that starts before the limit counts even if its answer
comes after it, the limits are three times as long on CI, and a wait
that runs out says how long its slowest look took. What each test asserts
is unchanged: the same order, regions, tiles and states.

`KeyboardSuggestions.swift` moves with it, as docs/HANDOFF.md asked. Its
wait for "no suggestion buttons" could end on its first look, if that
look alone took 3 seconds; now only a look that starts after the watch
(3 seconds, 9 on CI) decides it.

`scripts/ui-test-waits.py` no longer has a list of files it lets off, so
a bare wait anywhere in the UI tests but the two helper files fails
"Script checks".

**Limits that got shorter**, on a Mac only: Again after a phrase has 10
seconds, not 15, as `HomeReachabilityTests` gives it; each showing of the
suggestion bar has 10, not 15 and 30, because an empty first showing
never fills and the next had its words at once every time
([record](2026-11-17-keyboard-suggestion-bar.md)). On CI both have 30
seconds, so there an empty first showing takes 15 seconds longer than
before. It had its words on the first showing on both devices in each of
the five newest green runs. The order test's second reading after a wrong
order still lasts 5 seconds (15 on CI), and the test still fails.

The limits that prove a safety control answers at once are untouched and
do not stretch: a phrase on the first tap, Emergency (`LaunchTests`) and
Get Attention (`GetAttentionOnHomeTests`).

### 2. The Library test's drags

`LibraryTests.testNoHeldLookChangesTheLibraryAtTheLargestText` drags a
category's screen down until its three rows that ask a question can be
chosen where they show. Each drag is held still at its end so that the
screen cannot coast. On
[#164's iPhone part 2](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51754162798/job/159993761810)
it failed with "libraryDeleteCategory cannot be chosen where it shows".

The recording, measured frame by frame, shows why: the first three drags
moved the screen 30 points each. During the fourth the picture stood
still for 80 milliseconds, and after it the screen coasted 130 points
more in 1.6 seconds, as after a flick. Change Picture came to rest at
347.3 points, not 277.3 as in the six newest green iPhone runs, which
took six drags each, and Delete Category's middle lay past the foot of
the screen. The test only ever dragged one way, so it could not come
back.

**How often.** No other failed job since 2026-10-23 shows this test
failing this way (420 jobs' logs were searched for its message; one more
could not be read). But the same coasting had already failed another
Library test: on 2026-12-13 a held drag of 29 points moved the Move
question's places 124 points on a busy iPad simulator
([job](https://github.com/MiddleAgedBanana/Brickson/actions/runs/49145970345/job/151181589903),
[record](2026-12-09-backup-resource-budget.md), *CI on `275f067`*). There
the recording showed the drag's touches arriving late and bunched
together, which iOS took for a flick. The still picture here points the
same way.

**The fix.** When the last row lies too far down, the next drag goes the
other way. There are 16 drags at most, where there were 8, so a screen
that cannot show the rows still fails, on the same checks as before.
Where no drag coasts, the drags and the resting place are the same. A
drag that goes back prints `ROWS-DRAGGED-BACK`, so a screen that jumps
too far often shows in the job's log.

**What it does not cure.** On 2026-12-13 the short drags before the one
that coasted moved nothing at all, eleven times. These drags are 40
points long, and longer ones would not do: the rows can be chosen only
while the screen rests in a band about 54 points tall. Six drags of the
16 are needed, so ten that move nothing are allowed and an eleventh fails
the test.

## Commits

- `915e1cc`: Move the last UI test waits onto the shared helpers.
- `38d1d64`: Bring the Library's screen back when a test's drag coasts.
- The commit that adds this line: say when a drag goes back, and correct
  this record after its reviews.

## Verified

GitHub's CI on `38d1d64`
([run](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51778323548)):
every job passed the first time, the order test and the Library test on
the iPad Pro 13-inch (M5) and iPhone 17 simulators, iOS 27.2.

On the owner's Mac (Xcode 27.3, iPhone 17 simulator, iOS 27.3), at
`38d1d64` with the printed line added,
`testNoHeldLookChangesTheLibraryAtTheLargestText` alone, three times:

- **As it is:** passed in six drags, with no `ROWS-DRAGGED-BACK` line.
- **Each drag down made 130 points long, not 40,** so that the second
  goes too far: Delete Category's top came to rest at 658.7 with the
  screen's foot at 705, one drag went back, and the test passed.
- **The same with the way back taken out:** it stopped at the same place
  and failed with CI's message, "libraryDeleteCategory cannot be chosen
  where it shows". So the way back is what made the second run pass.

On Linux, no simulator:

- **Test first:** with the list of files let off removed and nothing
  else changed,
  `UITestWaitTests.test_the_ui_tests_wait_only_through_the_helpers`
  failed with the 11 bare waits, 9 and 2. It passes now, and fails again
  if either file gets a bare wait back.
- Both files, `UIWait.swift` and `Waiting.swift` compile with Swift
  6.4.2, warnings as errors, against stand-ins for the parts of XCTest
  they use, and ran on a pretend Home and keyboard: a 12-second look at
  Emergency or at Again passes; an Emergency that is never chosen, a Stop
  that never leaves and an order that is wrong for 1.2 seconds still
  fail, each saying what it saw; an empty first showing of the bar is
  shown again; a bar with no words ever fails; and with a first look of
  4 seconds before the bar appears, the old code said there were no
  buttons and the new code finds the words.
- The Library test's own scrolling function, taken from the file as it is,
  ran on a pretend screen with the real one's sizes. A fourth drag that
  coasts 130 points fails the old function with CI's message and passes
  the new one, in 6 drags; one that coasts 300 points, and one whose way
  back coasts too, also pass. Rows too tall to show together, and a
  screen that coasts 200 points on every drag, still fail.
- The repository's Python checks, but for one bridge test that fails here
  on `main` too, because this machine runs as root
  (`test_a_codex_job_runs_a_clean_copy_of_the_guard`); CI runs it.

## Not verified

- An empty first showing of the suggestion bar, and a keyboard with no
  suggestion buttons, with the new limits on a simulator: stand-ins only.
- A drag that really coasts: the Mac's was only a longer one. CI's next
  one will print `ROWS-DRAGGED-BACK`.
- That every slow look would have found the control chosen: shown for
  12-18 and 12-25 only.
- That late touches made this drag coast: the 80 milliseconds without a
  new picture fit what 2026-12-13's recording showed, but this run's
  touches were not read.
- Whether VoiceOver and Switch Control step through Home in the tree's
  order: a real device only.
- XCTest's own time limit for one query of the app is not ours to
  lengthen: a look it gives up on still fails the test.

## Follow-ups

None.
