# The agent bridge's tests run side by side

*2026-12-31. Pull request #170 (`claude/project-thread-immkqx`). A Claude
project thread in the cloud.*

## What changed and why

Nothing in the app. "Script checks", the job on GitHub that runs the
repository's Python checks, had grown to 35 to 41 minutes of its 60, most of
it the agent bridge's tests, one after the other. They now run in as many
processes at once as the machine has processors (three on GitHub's Macs). The
reasons and what was not chosen are in docs/DECISIONS.md, "Tests"
(2026-12-31).

`python3 scripts/test-agent-bridge.py` does this by itself. With the name of
a test it runs that one alone, as before. The tests that fail when something
took too long are marked `by_the_clock` and run after the others, with the
machine to themselves.

## Commits

- The pull request's own.

## Verified

- Six tests of the new way to run, with a small test file of their own:
  every test runs once, two run at the same time, a marked one waits for the
  others, a failure in any process fails the run and is shown, a process that
  ends early fails it, a named test runs alone, and a stopped run stops its
  processes. A seventh fails when a test that times something has no mark.

## Not verified

- The whole suite, run this way, before the pull request opened: its first
  run is GitHub's "Script checks", which is also what shows how much
  time this saves.

## Follow-ups

- None.
