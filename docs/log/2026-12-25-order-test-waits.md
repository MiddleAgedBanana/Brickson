# The last two UI test files wait through the shared helpers

*2026-12-25. Pull request #165 (`claude/order-test-waits`). A Claude
project thread in the cloud, which cannot build Swift or run a UI test:
GitHub's CI is this change's first real build and run.*

## What changed and why

Nothing a person using Brickson sees or hears. Only tests and one script
change; no app file does.

`HomeAccessibilityOrderTests` checks that Yes, No, Emergency and Get
Attention are the first controls VoiceOver and Switch Control reach on
Home. Its waits were older than the shared helpers of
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

## Commits

The one commit on `claude/order-test-waits`.

## Verified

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
- The repository's Python checks, but for one bridge test that fails here
  on `main` too, because this machine runs as root
  (`test_a_codex_job_runs_a_clean_copy_of_the_guard`); CI runs it.

## Not verified

- The UI tests themselves on an iPad or iPhone simulator, until CI has
  run them.
- That every slow look would have found the control chosen: shown for
  12-18 and 12-25 only.
- XCTest's own time limit for one query of the app is not ours to
  lengthen: a look it gives up on still fails the test.

## Follow-ups

None.
