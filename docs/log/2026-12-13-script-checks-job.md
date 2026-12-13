# The Python checks get a CI job of their own

*2026-12-13. Pull request #148 (`claude/project-thread-9ov2jl`). Claude,
in a thread on the owner's Mac.*

## What changed and why

The five Python checks that need no build and no simulator (the
documents' cross-references, the Claude Code guard's tests, the privacy
check's tests, the bridge's tests and the check for code the app must
never contain) ran inside the "Unit tests" job, before the build. They
had grown to fill the job's 60 minutes: 19.4 of 44.9 minutes on main's
last run before this change, and 30.2 and 30.3 minutes on pull requests
#144 and #143, where five runs were stopped at the limit with no test
failed. Nobody using Brickson notices anything; people working on it get
unit test runs that finish, and every failing check in one run.

- `scripts/test.sh checks` runs the five checks, every one of them even
  after one fails, then fails and names each check that failed.
  `scripts/test.sh unit` no longer runs them.
- `.github/workflows/tests.yml` has a new job, "Script checks", that runs
  `scripts/test.sh checks` on the same Mac image as the unit tests, at
  the same time, with 60 minutes of its own. "UI tests", a check the
  `main` ruleset requires, now waits for it too and fails unless it
  passed, so the checks stay required without a change to the ruleset.
- `scripts/test-runner.py` tests the new mode, that no other mode runs
  the checks, that the job runs beside the unit tests on the same image
  with nothing able to swallow a failure, that "UI tests" waits for it
  and fails when it did not pass, and that every `scripts/test-*.py`
  runs in some job.
- `scripts/test-forbidden-code.py` checks the new line in
  `scripts/test.sh` and that the workflow runs `scripts/test.sh checks`,
  where it checked the old line. The other suites, `privacy-check.py` and
  `forbidden-code.py` change only the sentence that says where they run.

The decision, with the measured times and why a Mac rather than a Linux
machine, is docs/DECISIONS.md, "Tests", 2026-12-13.

## Commits

- `63ac3cc` Run the Python checks in a CI job of their own.
- `c430e23`, `477396d`, `a03e02c`, `7c376f2` What Codex's four reviews
  before opening found in the new tests (below).
- The commit that adds this record's results.

## Verified

On the owner's Mac (Xcode 27.2, macOS 27.2.1, `/usr/bin/python3` 3.9.6
from the selected Xcode), while the Mac also ran simulator tests for
another pull request:

- `scripts/test.sh checks`: `test-docs.py` 81 tests, `test-hooks.py` 236,
  `test-privacy.py` 153, `test-agent-bridge.py` 247 and
  `test-forbidden-code.py` 114, all OK, then "All script checks passed.",
  in 17.9 minutes (the bridge's 13.1 of them).
- `scripts/test-runner.py`: 156 tests OK, and `scripts/test-docs.py` again
  at the last commit: 81 OK. `scripts/forbidden-code.py` over the
  checkout: nothing found.
- Each new test fails under the change it names, made one at a time in a
  copy of the scripts and the workflow: in the checks mode, a swallowed
  failure, stopping at the first failure, blaming another file, a dropped
  suite, the checks back in the unit mode, and arguments accepted; in the
  workflow, "UI tests" not waiting for the job or not reading its result,
  the job waiting for another, on another image, with `|| true`, or
  without the Xcode choice; for the coverage test, a suite's step run
  only on `workflow_dispatch`, the checks job run only on pushes, "UI
  tests" not waiting for it or not reading its result, and
  `continue-on-error` on a suite's step or on the checks job; for the
  gate, its step run only on pushes and `continue-on-error` on its step
  or job.
- Codex's review (`codex review --base origin/main`), four rounds before
  opening: each round found one gap in the new tests (a step a condition
  skips, `continue-on-error`, the gate's own step skipped, a job waited
  for but not checked), fixed in the commits above with cases in a test
  on a made-up workflow; the second also asked for the decision index's
  "Tests" line, now reworded within the index's limit.

## Not verified

- The new job on GitHub's Macs: that "Script checks" starts beside "Unit
  tests", how long each takes there, and that "UI tests" waits for it.
  This pull request's own CI run is the first proof.
- `gh actions-lock --verify` on the Mac: the guard there refuses `gh`
  extensions. The new job uses only `actions/checkout@v7.0.1` and
  `actions/upload-artifact@v7.0.2`, already recorded for `tests.yml`;
  `scripts/test-runner.py`'s lockfile test passes, and the "Verify
  lockfile" check runs `gh actions-lock --verify` on this pull request.
- A failing check on CI: the tests run the checks mode and the gate's
  script with stand-ins; no real suite was made to fail on GitHub.

## Follow-ups

- Pull request #147 adds two quick suites to the unit mode's checks and
  source-check installs to the unit job. When it is brought up to date
  with main, its suites move into `scripts/test.sh checks`, where
  `scripts/test-runner.py` now expects every `scripts/test-*.py` to run.
  Owner: whoever updates #147.
- If "Script checks" passes 45 minutes on a run, split the bridge's
  tests into a job of their own or make them faster (docs/DECISIONS.md,
  "Tests", 2026-12-13).
