# A script check no longer fails by chance

*2026-12-24. Pull request #163 (`claude/bridge-test-timing`). A Claude
project thread in the cloud.*

## What changed and why

For a person using Brickson, nothing changes: this is one test of the
tool that hands jobs to other coding agents.

For the people working on it: the "Script checks" job could turn any
pull request red although nothing was wrong with it. "UI tests", which
`main` requires, reads that job's result and failed with it. It happened
twice on pull requests that change nothing in `scripts/`:

| CI run | Commit | Pull request |
|---|---|---|
| [50861068443](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50861068443), attempt 1, 2026-12-21 | `8359e91` | #155 |
| [51680557208](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51680557208), 2026-12-24 | `ed1acf6` | #162 |

**The cause.** `test_a_codex_job_runs_a_clean_copy_of_the_guard` in
`scripts/test-agent-bridge.py` commits the same change in two folders,
the owner's clone and a worktree. A commit's id covers the second it was
made in, so the two ids are the same when both commits land in one
second, and different when they don't. The bridge takes the guard from
`origin/main`, so every job in the test runs the copy from the owner's
commit. The test's last line expected one copy to have run for each
different commit: right by luck in one second, wrong in two.

**The fix.** The last line now expects the one copy the jobs must run,
the one from `main`'s commit. It checks no less: when the two ids differ,
a run of the worktree's copy now fails the test, and before, it was
asked for.

## Commits

- `142bac8` Expect only main's guard copy to run in the bridge's guard
  test: the test's last check, and this record.
- The commit that fills in this list (cubic's review).

## Verified

In this cloud session, as an ordinary user, with the two commits either
as they are or held 1.2 seconds apart by a pause added for the check
only:

| `test-agent-bridge.py` | The two commits | Result |
|---|---|---|
| `main`'s | 1.2 seconds apart | 297 ran, this one test failed |
| this pull request's | 1.2 seconds apart | 297 ran, none failed |
| this pull request's | as they are | 297 ran, none failed |

One test skips three of its cases here: they need a disk that does not
tell capitals apart, as a Mac's does not. Nothing else that ran depends
on the second the two commits were made in.
The first row's failure is the one both CI runs show: "Items in the
second set but not the first", naming the copy from the worktree's
commit.

## Not verified

- A cloud session is a Linux machine; CI runs these checks on a Mac.
- As root, which a cloud session is by default, the same test still
  fails, there only: it checks that a file cannot be written, and root
  can write any file.

## Follow-ups

None.
