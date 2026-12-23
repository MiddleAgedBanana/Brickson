# Why Apple's text-size check failed on CI's iPad, and the fix

*2026-12-22. Pull request #159 (`claude/project-thread-t94idz`). A Claude
project thread in the cloud, with its builds and runs on the owner's Mac.*

## What changed and why

For a person using Brickson, nothing changes, and nothing found says
they could have met a fault.

For the people working on it: on CI's iPad, Apple's Dynamic Type audit
sometimes reported every text on a screen at once as "partially
unsupported" ([issue #149](https://github.com/MiddleAgedBanana/Brickson/issues/149)):
four runs from 2026-12-15 to 12-22, and in each failed sweep the screen
recording misses one of the twelve text sizes. The cause is now shown,
and UI-test launches no longer leave room for it
(docs/DECISIONS.md, "Tests", 2026-12-22).

| CI run (iPad, iOS 27.2) | Commit | Screen | Size missing |
|---|---|---|---|
| [49434991681](https://github.com/MiddleAgedBanana/Brickson/actions/runs/49434991681), attempt 1, 2026-12-15 | `194c430` | Set Up Step by Step, Step 4 | 12th, the largest |
| [50513154410](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50513154410), 2026-12-19 | `072ec10` | the Move question of a full category | 11th |
| [51081124714](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51081124714), 2026-12-22 | `c5ca030` | Basics' phrase rows; the Move question | 7th; 11th |
| [51140204469](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51140204469), 2026-12-22 | `702396c` | Basics' phrase rows | 12th |

- `--text-size-redraw=first`, a launch option read only in a debug build
  with test storage, as `--uikit-animations=off` is, has the app draw
  each new text size in the first block its run loop runs
  (`Brickson/App/LaunchTextSizeRedraw.swift`). `launchedApp` passes it
  on every launch.
- No audit, exception, retry, wait or time limit changed.

## The cause

Measured on the owner's Mac with a throwaway probe in a debug build of
`5db62bd` that noted, in the app, each change of text size, each time
SwiftUI drew, and each time accessibility read a label. Its audit was
Basics' second page with the largest backup, where two of the four CI
runs failed, with a text of its own that cannot grow, which every sweep
must report.

**What Apple's check does.** It runs in the app, on its main thread, in
one call. For each of the twelve sizes it sets the size, posts the
text-size notice, turns the run loop for about 200 ms, measures, and
goes on. It does not ask whether the app has drawn.

**What the app does.** It draws a median 4 ms after the change (at most
38 ms on a quiet Mac), on the next refresh, inside that wait.

**What goes wrong.** When the app gets no turn until the wait is over,
that size is never drawn, the check measures the size before it, and
every text on the screen is reported. That is what CI showed: one size
missing, every text at once, and the app's own "does not support these
font sizes" lines on that sweep alone.

| Disturbance, no fix | Sweeps finished | Sweeps with findings beyond the fixed text | Sizes never drawn |
|---|---|---|---|
| none | 5 | 0 | 0 |
| the app busy for 600 ms at the start of the check's wait, at every size | 10 | 8 | 42 |
| the simulator's drawing process (backboardd) stopped 300 ms and let go 40 ms, over and over | 10 | 0 | 0 |
| the app stopped 220 ms and let go 250 ms, over and over | 40 | 1 | 1 |

So the app's own share of the processor is what counts, not the
simulator's drawing process. The last row is the failure with nothing
held inside the app: it lost one size (accessibility 3) in 40 sweeps,
and that sweep had 13 findings beside the fixed text. Stopping the app
for longer, or giving it background priority, made sweeps run into the
check's own limit of about 15 seconds.

**What it means for a person.** Nothing found: the app drew every size
that was not replaced within a fifth of a second, and the last size set
was always drawn. A person changes the size once and it stays. Not
measured on a device.

## Why the fix is this one

- **A block queued on the run loop from the text-size notice** runs
  before anything else in the check's wait, so the size is drawn however
  late the wait gets its turn, and the drawing stays inside the wait.
- **Drawing inside the notice itself** was tried first and also ended the
  failure (0 of 20 sweeps, against 8 of 10), but it adds each redraw to
  the check's wait: one size took a median 338 ms where it took 254. On
  CI the longest sweeps already take 6.7 to 13.2 seconds (the four big
  sweeps of `testLongListsShowAPageAtATime` in nine iPad runs from
  2026-12-20 to 12-22), and Apple's check gives up at about 15.
- **Trying the audit again or excusing the finding** would hide a text
  that truly does not grow.
- **Keeping wallpaper extensions from starting** (the lead in
  [`2026-12-19-step-4-dynamic-type-audit.md`](2026-12-19-step-4-dynamic-type-audit.md))
  only makes a busy moment rarer. The machine being busy is the
  condition; what makes it busy is not the cause.

Apple's current, typed message for the notice
(`UIContentSizeCategory.DidChangeMessage`) hears the check's own notice,
13 of 13 times in a sweep and before its wait begins, so no older
notification API is needed.

## Commits

See the pull request's commit list.

## Verified

On the owner's Mac (macOS 27.3.1), Xcode 27.3 (27C47), iPad Pro 13-inch
(M5) simulator with iOS 27.3, as `launchedApp` starts it (portrait,
light, the default text size):

- **The whole unit suite** on `6c4641a`: 1,289 tests ran, 1,275 passed,
  none failed, 1 was skipped and 13 failed as their known issues
  expect, with no warning.
- **The new tests catch a broken fix.** Leaving out the layout, queuing a
  task instead of a run loop block, and never observing each failed
  `aUITestLaunchDrawsANewTextSizeFirst()`, and nothing else in its suite.
- **The real test, `testLongListsShowAPageAtATime`**, unchanged. "Paused"
  is the app stopped from outside for 350 ms at the start of the check's
  wait, at every size, in every audit:

  | | Launch option | Runs | Passed | Sizes never drawn |
  |---|---|---|---|---|
  | paused | off | 6 | 0 | 87 of 360 |
  | paused | on | 12 | 12 | 0 of 720 |
  | undisturbed | on | 12 | 12 | 0 of 720 |

  The six failures were text-size findings and nothing else. Twelve,
  because if the test still failed one run in three, twelve passes in a
  row would come by luck less than once in a hundred tries; the paused
  runs carry the proof, since undisturbed the Mac never showed the
  failure.
- **The audit alone**, on Basics' second page with a text that cannot
  grow planted on it, which every sweep of every row reported:

  | | Launch option | Sweeps | Reporting Brickson's texts | Sizes never drawn |
  |---|---|---|---|---|
  | app busy 400 ms | off | 10 | 7 | 52 of 120 |
  | app busy 400 ms | on | 20 | 0 | 0 of 240 |
  | paused 350 ms | off | 20 | 10 | 73 of 240 |
  | paused 350 ms | on | 40 | 0 | 0 of 480 |
  | undisturbed | off, on | 5, 5 | 0, 0 | 0, 0 of 60 |

  An undrawn size is not always reported: of the 16 paused sweeps that
  missed sizes, 6 reported none of Brickson's own texts. So before
  this change a sweep could also pass with sizes it had never measured.
  A pause just before the wait began did no harm (0 of 20 sweeps, option
  off). Undisturbed, one size took a median 253 ms with the option and
  256 without, so the check is no longer than it was.
- **The other test that failed this way on CI,
  `testTheStepByStepSetupPassesTheAccessibilityAudit`**, paused in the
  same way: 2 of 2 runs failed with the option off (40 of 168 sizes
  never drawn; text-size findings only) and 4 of 4 passed with it on (0
  of 336).
- **The iPhone** (iPhone 17 simulator, iOS 27.3), with the option on:
  `testLongListsShowAPageAtATime` passed 2 of 2 runs undisturbed and 2
  of 2 paused, with no size undrawn (0 of 240).

Codex reviewed the branch before the pull request opened (high effort):
no fault in the code and one finding, that the old *Known gaps* entry
held facts worth keeping. It is now in
[`archive/`](../archive/2026-12-22-before-text-size-check-cause/docs/HANDOFF.md).

In the cloud: the Python checks (`test-docs`, `test-hooks`,
`test-privacy`, `test-forbidden-code`, `test-runner`, `test-site`,
`test-select-xcode`, `test-copilot-review`).

## Not verified

- **CI's own machine.** The finding came in 3 of 32 finished iPad runs of
  that part from 2026-12-19 to 12-22, so a few green runs there prove
  little; the proof is the paused runs above. What took the processor
  from the app on CI was not seen directly: the pauses here stand in for
  it, and give the same signature.
- **The other UI tests on the Mac.** Every UI test now launches with the
  option; two were run there. CI runs them all.
- **A real device**, at any text size.

## Follow-ups

- **The longest text-size sweeps on CI come close to the check's own time
  limit**: up to 13.2 of about 15 seconds, on a full category's screen
  and its Move question. None has run out there. Before one does, look
  at why one redraw of such a screen takes most of a second on CI.
  *(the next thread on CI)*
- **Close issue #149** once the fix is on `main`, if the owner agrees.
  *(the owner)*
