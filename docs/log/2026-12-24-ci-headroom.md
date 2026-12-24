# Room under the time limit for the iPhone's second UI test part

*2026-12-24. Pull request #161 (`claude/project-thread-6yfi1f`). A
Claude project thread in the cloud, which cannot build Swift: every
result below is from GitHub's CI.*

## What changed and why

Nothing a person using Brickson sees or hears. CI stops a UI test job at
90 minutes, and since 2026-12-20 the iPhone's part 2 took 65 to 84 of
them. One slower machine would have stopped it with no test failed, and
nothing could have merged.

**The cause.** At the largest text a restore question is 5,200 to 5,900
points long, and Apple's two text-size checks each leave it near its top
([record](2026-12-09-backup-resource-budget.md), *The audit's own
moves*). The test then went back to the question's end with slow, held
drags that move it 249 points each: 21 to 24 of them, about 95 seconds,
after each of the two checks, on five questions. On `main`'s run of `40be37a` that was 216 of
the 265 held drags in the two tests, about 16 of the job's 69 minutes.

**The fix**, in `LibraryTests`:

- **No way back after the last check.** Nothing after it reads where the
  question rests: the next tap scrolls to its own control, and frames are
  compared relative to the question's words.
- **The way back before the clipped-text check is by fast swipes**
  (`swipeToTheEnd`), then a wait until the last choice rests at the foot.
  Each kind of the audit still starts with the last choice whole, checked
  by `showWhole` as before.
- **Held drags still cross each question whole**, so that it moves only
  with the finger is still checked: the Restore question twice, in the
  test's own words check (`expectDrawnWhole`), and the recovery question
  once, now written out in `checkRecovery`. Before, the recovery
  question's crossings happened only as a way back.
- **Each held drag looks up the list's frame once**, not three times.

`HomeRestBoardTests` move to part 1 and `HomeReachabilityTests` to part
3 (`scripts/ui-test-parts.py`), so part 2 holds the Library and the one
class it must run after. The limit stays 90 minutes, no workflow file
changes, and no check, audit kind or text size is dropped.

**Not chosen:** a longer limit, which only hides the slowness; a fourth
part, which adds 11 to 14 minutes of starting a simulator and building
for each family, with five Macs at once for every run; fewer kinds of audit or text sizes, which would check less.

## Measured before

Minutes of each job, `main`'s last ten finished runs. "F" is a job with a
failed test.

| Run | Unit (of 60) | Script checks (of 60) | iPad 1 / 2 / 3 (of 90) | iPhone 1 / 2 / 3 (of 90) |
|---|---|---|---|---|
| `51bd687`, 12-14 | 37.5 | 28.4 | 36.8 / 37.1 / 29.1 | 33.5 / 32.6 / 37.2 |
| `71b1a33`, 12-15 | 37.6 | 31.9 | 31.0 / 28.1 / 37.1 | 17.7 / 36.0 / 33.3 |
| `ecb0bdd`, 12-18 | 42.1 | 26.2 | 30.5 / 30.9 / 38.1 | 32.0 / 25.3 / 31.1 |
| `e3f2dcf`, 12-19 | 30.1 | 28.0 | 21.5 / 28.9 / 35.5 | 28.3 / 28.4 / 31.2 |
| `5ec638d`, 12-20 | 25.6 | 26.9 | 36.5 / 46.9 F / 30.1 F | 23.3 / **71.8** / 29.4 |
| `0cf04d1`, 12-21 | 35.7 | 29.0 | 29.6 / 47.4 / 33.4 | 31.9 / **71.0** / 30.7 |
| `5db62bd`, 12-22 | 39.6 | 26.9 | 30.2 / 39.4 / 27.2 | 29.5 / **65.3** / 28.8 |
| `8e22fbc`, 12-23 | 36.9 | 28.6 | 31.1 / 50.0 / 30.0 | 35.2 / **69.1** / 32.2 |
| `21b61ce`, 12-23 | 36.1 | 30.6 | 30.7 / 55.3 / 33.7 | 20.0 / **84.2** / 32.7 |
| `40be37a`, 12-23 | 38.7 | 32.0 | 32.4 / 55.7 / 31.2 | 34.6 / **69.0** / 31.3 |

Only the iPhone's part 2 came within a quarter of its limit (67.5
minutes). `5ec638d` brought the long lists and the restore questions'
tests (#144). About 4 to 17 minutes of every UI job go to starting the
simulator and building.

Minutes of tests by class over the same runs, lowest to highest:

| Class | iPad | iPhone |
|---|---|---|
| `LibraryTests` before #144 / since | 4.1 to 7.6 / 16.0 to 29.5 | 5.9 to 7.0 / 43.6 to 59.2 |
| `SettingsTests` | 9.0 to 13.6 | 9.7 to 15.2 |
| `HomeRestBoardTests` | 3.7 to 6.0 | 3.7 to 5.3 |
| `PhraseDragTests` | 4.4 to 5.3 | 4.1 to 4.7 |
| `SettingsOnHomeTests` | 4.4 to 5.5 | 3.6 to 4.7 |
| `HomeReachabilityTests` | 2.1 to 4.8 | 2.3 to 3.6 |
| every other class, each | under 4 | under 4 |

## Measured after

One run of the whole change
([run 51662226551](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51662226551),
`e5aba43`, which also held the one-run timing below). Every UI test
passed on both families.

| | iPad 1 / 2 / 3 | iPhone 1 / 2 / 3 |
|---|---|---|
| Job, minutes of 90 | 42.4 / 45.3 / 37.0 | 32.5 / **55.4** / 32.9 |
| Tests alone, minutes | 25.7 / 31.2 / 21.1 | 20.4 / 40.1 / 18.3 |

| The iPhone's part 2 | `main`, last six runs | `21b61ce`, the 84-minute one | This run |
|---|---|---|---|
| All its tests, minutes | 52.2 to 67.7 | 67.7 | 40.1 |
| `testRestoreChoicesSayWhatCameOfThemAtTheLargestTextInDark`, seconds | 609 to 1,038 | 1,038 | 311 |
| `testRecoveryAtTheLargestTextInDark`, seconds | 637 to 824 | 824 | 285 |
| `testLongListsShowAPageAtATime`, not changed, seconds | 647 to 765 | 763 | 757 |
| `testTheLargestBackupLeavesHomeResponsive`, not changed, seconds | 136 to 153 | 153 | 160 |
| `testATurnToAOneRowPageMovesNothing`, not changed, seconds | 56 to 61 | 61 | 76 |

The tests this change leaves alone took as long as in the 84-minute run,
or longer, so this was a slow machine, and 55 minutes is nearer a bad
day than a normal one. The five ways back took 7 or 8 swipes each
(`QUESTION-END` in the test runner's output); held drags in the two
tests went from 265 (`40be37a`) to 70. No job is within a quarter of its
limit now.

## The text-size checks' own limit

Each of Apple's two text-size checks goes through twelve sizes and gives
up at about 15 seconds. The longest check of each iPad run of `main`
took 11.9, 9.8, 10.9, 12.3 and 12.7 seconds from `0cf04d1` to `40be37a`,
and 7.7 to 10.2 on the iPhone, from the start and the answer of each
check in the test runner's log. In the run above the iPad's took **14.18
seconds**, the longest yet, and the iPhone's 9.25.

What takes the time was unknown, so for that one run the app also timed
its own drawing of each new size (`e5aba43`, taken out again before this
pull request opened). It is mostly the app:

| Check, iPad | Whole check | Brickson's own layout | Each size |
|---|---|---|---|
| The Move question's first page, four checks | 12.9 to 14.2 s | 9.5 to 10.6 s | 0.5 to 1.1 s |
| A full category's screen | 10.4 s | 6.9 s | 0.4 to 0.7 s |

So about three quarters is Brickson laying out 64 rows again, longer as
the text grows; the block that draws first started within 0.02 seconds
every time. The Move question costs most: each of its 64 rows is laid
out in both wordings it can show ("Before" and "After"), so that a move
changes no row's height, and the test's page holds the phrases slowest
to draw. No fault a person could meet was found: it is one wait after a
change of text size, on a machine far slower than the owner's Mac,
where opening the Move question held the screen for 118 to 142
thousandths of a second (docs/DECISIONS.md, "Long lists show a page at a
time"). No device was measured.

This pull request does not change it. Making those rows cheaper to lay
out is a change to the app that needs measuring on a Mac. Checking a
shorter page, trying again when the check gives up, or leaving out a
size would each check less.

## Verified

- CI, run 51662226551 above: all six UI test jobs and Script checks
  passed on `e5aba43`. The test code is the same here.
- In the cloud: every `scripts/test-*.py` passed but
  `test-agent-bridge.py`, where three cases of
  `test_a_codex_job_runs_a_clean_copy_of_the_guard` fail because the
  cloud machine runs as root, which can write to a read-only file; CI,
  which does not, passed it. `ui-test-parts.py check` and
  `ui-test-waits.py` passed.

## Not verified

- Not run on a Mac or a device: nothing here was built outside CI.
- How long part 2 takes over many runs: one run shows the saving, not
  the range.
- The privacy check ran without the private list
  (`--outgoing --no-list`).

## Follow-ups

- **The text-size checks' limit** (docs/HANDOFF.md, *Known gaps*): lay
  out the Move question's and a full category's rows in less time, on a
  Mac, measured first. It would also shorten
  `testLongListsShowAPageAtATime`, now part 2's longest test, at 757
  seconds on the iPhone and 516 on the iPad.
- If part 2 still passes 45 minutes on a normal day after that, split
  `LibraryTests` in two classes, the long lists in one of their own, and
  run that one in another part.
