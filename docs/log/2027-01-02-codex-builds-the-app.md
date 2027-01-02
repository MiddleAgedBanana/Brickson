# A Codex job builds and tests the app itself

*January 2, 2027. Pull request #NNN (`claude/project-thread-immkqx`). The
thread that finishes the agent bridge, in a cloud session; a Claude
session on the owner's Mac ran its real jobs.*

## What changed and why

Nothing in the app. Until now a Codex job could write Swift and not find
out whether it builds: its sandbox keeps it from Xcode's own folders and
the simulators, so a Claude thread built its work afterwards and sent
back what was wrong. A job can now build and test the app itself, with
the build server the owner already has in Codex's settings
(MobileBuildMCP).

The owner decided on 2027-01-02 that such a job needs no limit of its
own, after a trial that showed what that means: the server, and the code
it builds, run outside the wall that holds the job's own commands
(docs/DECISIONS.md, "The agent bridge"). The wall itself stays as it is.

- **A brief that names the server and its tools is all it takes.** The
  bridge tells the server, for that job alone, to report to nobody, to
  open no window and to take what to build from each call, has Codex wait
  for a build as long as the job may take, and refuses the job unless
  Codex says it took all of that. The owner's settings are not changed.
- **The numbers of its test runs are Xcode's.** The summary's `test_runs`
  holds what Xcode counted in each run, read by the bridge. The server's
  summary had left two tests of 16 out, the ones that fail as their suite
  expects, and the job itself cannot open Xcode's result. The first real
  job showed two faults in this list. The server prints its files as a
  tree too, and a line of that was taken for a second result that is not
  there. And of one long answer Codex had kept only the two ends in its
  record, so one run of five was missing with no word about it. Now each
  call to run tests has its entry, with the one result that was written
  while it alone ran, or with the reason why none was found, and with
  Xcode's own verdict, since tests that could not start are in no number.
- **A second build needs a folder of its own.** Built twice into one
  `testProductsPath`, the new products went inside the old folder and the
  old list of tests stayed beside them, so the next run could have tested
  the old code. The job is told, and so is `AGENTS.md`.

## Commits

- The pull request's own.

## Verified

- Each new test failed before the code it covers.
- **A real job on the owner's Mac** (2027-01-02, codex-cli 0.180.0,
  MobileBuildMCP 2.7.1, iOS 27.3): Codex wrote three unit tests that the
  app lacked, for saving the parts of a large backup one after the other.
  It built the app five times, broke the app's code in three ways to see
  each new test fail, put the code back, and ran the whole unit suite:
  1,330 tests, 1,316 passed, none failed, 1 skipped, 13 failed as
  expected. `test_runs` and Xcode's own count, read apart from it, gave
  the same numbers. No window of the Simulator was open before or after.
  The tests come in a pull request of their own.
- Codex reviewed the change before the pull request opened, more than
  once, and what it found is mended or answered in docs/DECISIONS.md, "The
  agent bridge".
- A real codex-cli 0.180.0, in the cloud, merged what the bridge tells the
  server with the owner's own table for it, kept what else that held, and
  named both when asked for its settings.

## Not verified

- Whether code that such a job builds can send something out. Take it that
  it can.
- Places macOS guards itself (the Documents folder, Photos), which that
  code may have to ask for.
- UI tests, and a build for a real device, by a Codex job.

## Follow-ups

- Nothing here needs the owner after the merge.
- Antigravity's jobs do not build the app: no one has asked for it yet.
  *(the agent bridge, when a job needs it)*
