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

See the pull request.

## Verified

To be filled in from the runs on the owner's Mac and this pull request's
first CI run.

## Not verified

To be filled in.

## Follow-ups

- Pull request #147 adds two quick suites to the unit mode's checks and
  source-check installs to the unit job. When it is brought up to date
  with main, its suites move into `scripts/test.sh checks`, where
  `scripts/test-runner.py` now expects every `scripts/test-*.py` to run.
  Owner: whoever updates #147.
- If "Script checks" passes 45 minutes on a run, split the bridge's
  tests into a job of their own or make them faster (docs/DECISIONS.md,
  "Tests", 2026-12-13).
