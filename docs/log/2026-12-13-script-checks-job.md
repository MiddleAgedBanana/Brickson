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
#144 and #143, where seven runs were stopped at the limit (five of
#144, two of #143). Nobody using Brickson notices anything; people
working on it get unit test runs that finish, and every failing check in
one run.

- `scripts/test.sh checks` runs the five checks, every one of them even
  after one fails, then fails and names each check that failed.
  `scripts/test.sh unit` no longer runs them.
- `.github/workflows/tests.yml` has a new job, "Script checks", that runs
  `scripts/test.sh checks` on the same Mac image as the unit tests,
  beside them (it waits for no other job), with 60 minutes of its own.
  "UI tests", a check the
  `main` ruleset requires, now waits for it too and fails unless it
  passed, so the checks stay required without a change to the ruleset.
- `scripts/test-runner.py` tests the new mode, that no other mode runs
  the checks, that the job runs beside the unit tests on the same image
  with nothing able to swallow a failure, that "UI tests" waits for it
  and fails when it did not pass, and that every `scripts/test-*.py`
  runs in some job.
- `scripts/test-forbidden-code.py` checks the new line in
  `scripts/test.sh` and that the workflow runs `scripts/test.sh checks`,
  where it checked the old line. The other suites, `privacy-check.py`
  and `forbidden-code.py` change only the sentence that says where they
  run, and docs/DECISIONS.md's entry on the check for code the app must
  never contain now says which job fails when that check does.

The decision, with the measured times and why a Mac rather than a Linux
machine, is docs/DECISIONS.md, "Tests", 2026-12-13.

## Commits

- `63ac3cc` Run the Python checks in a CI job of their own.
- `c430e23`, `477396d`, `a03e02c`, `7c376f2` What Codex's four reviews
  before opening found in the new tests (below).
- `93e9273` Record what was verified on the Mac and what was not.
- The commit that adds the first CI run's results and corrects the
  sentences the check before calling it ready found untrue.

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
- Each change below, made one at a time in a copy of the scripts and the
  workflow, makes a test fail: in the checks mode, a swallowed failure,
  stopping at the first failure, blaming another file, a dropped suite,
  the checks back in the unit mode, and arguments accepted; in the
  workflow, "UI tests" not waiting for the job or not reading its
  result, the job waiting for another, on another image, with
  `|| true`, or without the Xcode choice (caught by the test, there
  before, that every job running the tests first chooses Xcode); for the
  coverage test, a suite's step run only on `workflow_dispatch`, the
  checks job run only on pushes, "UI tests" not waiting for it or not
  reading its result, and `continue-on-error` on a suite's step or on the
  checks job; for the gate, its step run only on pushes and
  `continue-on-error` on its step or job. A second check before calling
  this ready made the same changes again, with the same result.
- GitHub CI on `93e9273` (run 49150114431, Xcode 27.2, Python 3.9.6):
  every job passed. "Script checks" took 25.5 minutes (`test-docs.py` 81
  tests in 7.8 s, `test-hooks.py` 236 in 395.8 s, `test-privacy.py` 153
  in 45.2 s, `test-agent-bridge.py` 247 in 1045.2 s,
  `test-forbidden-code.py` 114 in 17.7 s, then "All script checks
  passed."). "Unit tests" took 40.4 minutes and ran no Python suite;
  1110 of its 1124 tests passed, with 1 skipped and 13 expected
  failures. "UI tests" read the script checks' result (`CHECKS: success`)
  and printed "Every part of the UI tests passed on the iPad and the
  iPhone, and the script checks passed." The machine was slow: the
  bridge's tests took 1.41 times as long as on main's last run, and the
  unit job's simulator 11.9 minutes to start against 4.7, so on it the
  old combined job would have needed about 63 minutes and been stopped.
- The lockfile: "Verify lockfile" (`gh actions-lock --verify`) passed on
  `93e9273`, and the two actions the new job uses are recorded for
  `tests.yml` at the commits the job downloaded.
- The `main` ruleset (24934283) requires exactly "Unit tests" and "UI
  tests"; neither name changed, and the workflow has no path filter.
- Codex's review (`codex review --base origin/main`), four rounds before
  opening: each round found one gap in the new tests (a step a condition
  skips, `continue-on-error`, the gate's own step skipped, a job waited
  for but not checked), fixed in the commits above with cases in a test
  on a made-up workflow; the second also asked for the decision index's
  "Tests" line, now reworded within the index's limit.

## Not verified

- A failing script check on GitHub. No suite was made to fail on CI, so
  "Script checks" failing and "UI tests" then failing is shown only by
  `scripts/test-runner.py`, which runs the gate's script with failing,
  cancelled and skipped results. In run 49150114431 the gate saw only
  success.
- The two steps "Script checks" runs only when it is cancelled (keeping
  GitHub's agent log and uploading `build/TestResults`) have not run on
  GitHub.
- How much "Script checks" and "Unit tests" overlap in practice. The
  workflow lets them start together, but GitHub runs only a few Mac jobs
  at once: in run 49150114431 "Script checks" started at 19:42 UTC and
  "Unit tests" at 19:56, each when another Mac job ended, and they
  overlapped for about 11 minutes. The whole run took 99 minutes,
  against 97 for main's last run.
- How much time the unit job saves. On run 49150114431 it took 40.4
  minutes against 44.9 on main's last run, but its build-and-test step
  took 37.6 minutes against 23.3, so one run on a slow machine does not
  show the gain.
- That no test had failed in all seven runs stopped at 60 minutes: the
  logs of `66d1f75` and `eb83f74` were read in full; the others were
  checked by their jobs' results and lengths only.
- The estimate that #143's larger bridge suite would take about 44
  minutes with setup on the slowest machine seen was computed once and
  not rechecked.
- `gh actions-lock --verify` on the Mac, where the guard refuses `gh`
  extensions; it passed on GitHub (above).
- The app was not built and no unit or UI tests were run on a Mac for
  this change: those results are GitHub's, and of the six UI test parts
  only the jobs' results were read.

## Follow-ups

- Pull request #147 adds two quick suites to the unit mode's checks and
  source-check installs to the unit job. When it is brought up to date
  with main, its suites move into `scripts/test.sh checks`, where
  `scripts/test-runner.py` now expects every `scripts/test-*.py` to run.
  Owner: whoever updates #147.
- If "Script checks" passes 45 minutes on a run, split the bridge's
  tests into a job of their own or make them faster (docs/DECISIONS.md,
  "Tests", 2026-12-13).
