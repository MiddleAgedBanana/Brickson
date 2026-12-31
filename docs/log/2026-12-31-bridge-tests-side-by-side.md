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
machine to themselves. Told to stop, it interrupts the commands of each
process and lets it end the test it is in, which clears away what that test
started, and starts no other; told again, or after a minute, it ends them
with all that the system still shows as started by them. A process that
cannot start stops the run the same way, and a run whose output nobody reads
can still be stopped.

Codex reviewed the change on the owner's Mac before the pull request opened
and found four things, all fixed here: seven tests that fail when something
took too long had no mark (it named one; looking for others like it found
the rest, and the test for missing marks now looks for more); a process that stopped early and said all
was well passed; a stop left what the tests had started running; and a stop
at the moment a process started could miss that process.

## Commits

- `1a6c134` Run the agent bridge's tests side by side: the new way to run,
  the marks, the tests of it and the decision.
- `2f61f26` Stop a side-by-side test run cleanly, and count every test: the
  four findings above.
- `009af3f` Stop the commands a side-by-side test waits for, too: a stop
  reaches the commands a test is waiting for (cubic's review of the pull
  request).
- `2a19188` End everything a side-by-side test run started, however it is
  stopped: the forced end takes all that the tests started (Greptile's
  review), a process that cannot start stops the run, and a stop works while
  nobody reads the output (CodeRabbit's review).
- `afe0de1` Record what the first side-by-side run on GitHub measured.
- The commit that adds this line: a stop that comes as a process starts is
  held back until the process can heed it, where one instant forgot it
  (CodeRabbit's third finding, first accepted as it was, and Codex's), and a
  test reads a helper that has ended and is not yet cleared away as ended
  (Codex and cubic). Codex's third finding is answered in docs/DECISIONS.md,
  "Tests" (2026-12-31).

## Verified

- Twelve tests of the new way to run, with a small test file of their own:
  every test runs once, two run at the same time, a marked one waits for the
  others, a failure in any process fails the run and is shown, a process that
  ran fewer tests than it was given fails it, a named test runs alone, and a
  stop does as above, once, twice, as a process starts, before it knows its
  tests, when one cannot start and when nobody reads the output, and what a
  test starts can be stopped as before. A thirteenth fails when a test that
  times something has no mark. Deliberate breaks of the code, one at a time,
  each fail one of them (21).
- The whole suite, run this way, on GitHub's Mac with three processors
  (`2f61f26`): 324 tests in three processes and 20 by the clock, all passed,
  in 13.9 minutes, where the last three runs took 25.3 to 30.8. "Script
  checks" as a whole took 23.2 minutes.

## Not verified

- How long it takes on GitHub's slowest machines: one run is measured, and
  the machines differ.

## Follow-ups

- None.
