# A busy machine no longer fails the guard's timing check

*2026-12-25. Pull request #164 (`claude/guard-timing-check`). A Claude
project thread in the cloud.*

## What changed and why

For a person using Brickson, nothing changes: this is one check of the
command guard, the script that reads each command an agent wants to run
and refuses the harmful ones.

For the people working on it: the "Script checks" job could turn any
pull request red although nothing was wrong with it. "UI tests", which
`main` requires, reads that job's result and failed with it. It happened
twice, both times on the same command:

| CI run | Pull request | The guard's answer came after |
|---|---|---|
| [51157682787](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51157682787), 2026-12-22 | #158 | 5.1 seconds |
| [51684365723](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51684365723), 2026-12-25 | #161 | 5.6 seconds |

**The cause.** Claude Code stops the guard after 10 seconds, so
`scripts/test-hooks.py` gave it 4 for each of its longest commands. It
read those 4 seconds from the clock, which also counts the time the
guard stands still while the machine does something else. The command
both runs failed on is the most work of them all (a word of 60,000
letters after eleven pairs of braces), so it is the first to pass 4
seconds on a slow moment.

**The fix** (docs/DECISIONS.md, "Tests", 2026-12-25):

- The 4 seconds are now processor time: how long the guard, and the git
  it starts, really worked.
- The clock still counts, against the 10 seconds the guard really has.
- An answer past either limit is measured again, and the best of three
  counts. A virtual machine, as GitHub's are, can count a pause of the
  computer under it as work, and a slow guard is slow all three times.

The commands, and what the guard must answer to each, are the same.

**What it no longer catches, for the owner to accept with the pull
request:** a guard that spends 4 to 10 seconds waiting, not working. It
would still answer in time, with less to spare. The guard waits for git,
gh and the disk only, but one of the timed commands makes it ask git 60
times.

## Commits

- `358bb63` Time the guard by its work and not by the clock: the first
  version, processor time and the best of three.
- `0ef0ff6` Hold the guard to the hook's own 10 seconds by the clock as
  well: also a sterner test of the check itself, the decision and this
  record.
- The commit that adds this line: what Codex's review changed.

## Verified

In this cloud session, on Linux with 4 processors, the two tests that
time the guard, `main`'s and this pull request's, with the guard as it
is and with a mistake put in it on purpose:

| | `main`'s tests | this pull request's |
|---|---|---|
| Nothing in the way | pass | pass |
| 12 other programs busy | fail: 6.4 seconds | pass |
| Each guard stopped for 5 seconds halfway | fail: 5.6, 6.1 and 6.7 seconds | pass |
| **Slow guard:** no limit on the text braces make (`BRACE_TEXT`) | fail | fail: 8.5 to 9.3 seconds of work on one command, over 30 on another |
| **Slow guard:** 5 seconds of extra work in every answer | fail | fail |
| **Waiting guard:** 12 seconds asleep in every answer | fail | fail |
| **Waiting guard:** 5 seconds asleep in every answer | fail | pass (see above) |
| 24 other programs busy | fail: 4.2, 6.9 and 11.8 seconds | fail |

The last row is right to fail: the longest command then took 11 to 12
seconds by the clock three times running, and the real guard would have
been stopped.

The longest command is 1.5 to 2.1 seconds of work here on Python 3.13
and mostly 2.0 to 2.4 on Python 3.9, which GitHub's Mac uses. On 3.9,
two runs of ten took 3.5 and 4.2 seconds of work with little else going
on, so work alone can pass the limit on a slow moment too: that is what
the best of three is for.

`test_the_time_check_catches_a_slow_guard_and_not_a_busy_machine` is
new. It fails when the check reads the clock alone, this program's own
work or none, forgets the clock, or lets one slow answer decide; each
was tried. The whole of `scripts/test-hooks.py` passes, 229 tests.

On the owner's Mac, with its own Python 3.9.6, the three tests pass in
11 seconds.

Codex reviewed `0ef0ff6` there before the pull request opened, read-only,
and had two findings:

- One answer past 10 seconds should fail at once, since Claude Code asks
  only once. Not done: the guard writes nothing down between two answers,
  so when the next is quick the machine was slow, not the guard, and a
  pause of the machine is what this change stops failing for.
- The owner should approve what is given up. Right: this record, the
  decision and the pull request now say it is the owner's to accept.

Since 2026-12-14, "Script checks" finished 71 times on GitHub and failed
4 times: these two, and the two the agent bridge's test caused (#163).

## Not verified

- A cloud session is a Linux machine; CI runs these checks on a Mac.
  What the longest command costs in processor time on GitHub's Mac is
  not known. The guard does one thing at a time, so it is at most what
  the clock showed: under 4 seconds in 69 of the 71 runs.
- What slowed GitHub's machine in the two runs. The logs say how long
  the guard took by the clock, and nothing about its work.

## Follow-ups

- The agent bridge's tests (`scripts/test-agent-bridge.py`) have clock
  checks of their own, named in `docs/log/2026-12-22-keyboard-up-back.md`,
  *Follow-ups*. None has failed on GitHub since 2026-12-14. An agent,
  when one does.
- Most of the longest command's time goes to Python's own `shlex`, which
  reads a long word letter by letter. A real command is far shorter; an
  agent, if one ever keeps a person waiting.
