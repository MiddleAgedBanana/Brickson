# One slow moment of GitHub's machine no longer fails the guard's timing check

*2026-12-25. Pull request #164 (`claude/guard-timing-check`). A Claude
project thread in the cloud.*

## What changed and why

For a person using Brickson, nothing changes: this is one check of the
command guard, the script that reads each command an agent wants to run
and refuses the harmful ones.

For the people working on it: the "Script checks" job could turn any
pull request red although nothing was wrong with it. "UI tests", which
`main` requires, reads that job's result and failed with it. It happened
three times, each time on the same command:

| CI run | Pull request | The guard's answer took | All of `scripts/test-hooks.py` took |
|---|---|---|---|
| [51157682787](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51157682787), 2026-12-22 | #158 | 5.1 seconds | 402 seconds |
| [51684365723](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51684365723), 2026-12-25 | #161 | 5.6 seconds | 450 seconds |
| [51700636789](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51700636789), 2026-12-25 | #162 | 4.6 seconds | 408 seconds |

**The cause.** Claude Code stops the guard after 10 seconds, so
`scripts/test-hooks.py` gives it 4 for each of its longest commands, and
one answer past 4 seconds decided. The command all three failed on is the
most work of them all (a word of 60,000 letters after eleven pairs of
braces), so it is the first to pass 4 seconds on a slow moment. It was a
moment and not a slow machine: the runs took an ordinary time as a whole
(the 33 finished runs with the same 228 tests took 323 to 509 seconds,
half of them under 418).

**The fix** (docs/DECISIONS.md, "Tests", 2026-12-25): an answer past the
limit is measured again, up to three times, and the test fails when all
three are past it. The limit is still 4 seconds by the clock. An answer
that takes the hook's whole 10 seconds, when Claude Code would have
stopped the guard, still fails at once. The commands, and what the guard
must answer to each, are the same.

**What it no longer catches, for the owner to accept with the pull
request:** the test passes as soon as one of three answers takes under 4
seconds. So a guard that takes 4 to 10 seconds in only some answers, even
two of every three, can pass, and so can one that has grown to about 4
seconds. Claude Code would have waited for each of those answers. The
guard writes nothing down between two answers, so no way is known for its
own code to be slow once and quick the next time: over all 22 timed
commands, each answered five times, the number of function calls it made
for one command never differed by more than 10, of up to 5.5 million.

## The first version, and why it changed

The first version (`358bb63` to `3a8abb8`) read the guard's processor
time, how long it really worked, and kept only the hook's own 10 seconds
by the clock. Codex, CodeRabbit and Greptile each pointed out that a
guard which waits 4 to 10 seconds, and does not work, then passes, where
before it failed. Codex also asked that no answer past the hook's 10
seconds gets a second try.

All of it was right, and the loss bought little. 109 answers in a row to
the longest command, on the cloud machine with Python 3.9, took 2.0 to
3.5 seconds, usually about 2.4. Processor time and the clock agreed on
every one to within 0.04 seconds, the slow ones too: this virtual machine
counts its slow moments as work. The slowest answer stood alone, between
2.7 and 2.3 seconds. So it is the second try that helps, and the clock
can stay.

## Commits

- `358bb63`: the first version, by the guard's processor time.
- `0ef0ff6`: the hook's own 10 seconds by the clock beside it, this record
  and the decision.
- `3a8abb8`: what that version gave up, named for the owner.
- `f7bbd84`: the version above.
- `3b11d2a`: `main` with #161 and #163. The decision index's line for
  "Tests" is shorter, to stay inside the index's limit with both changes
  in it.
- The commit that adds this line: what is given up, said in full, and one
  more case in the check's own test, after an independent check of
  `3b11d2a` found the first wording too mild and the case missing.

## Verified

In this cloud session, on Linux with 4 processors, the two tests that
time the guard, `main`'s and this pull request's, with the guard as it
is and with a mistake put in it on purpose:

| | `main`'s tests | this pull request's |
|---|---|---|
| Nothing in the way | pass | pass |
| One guard of every two stopped for 5 seconds halfway | fail | pass |
| **Slow guard:** no limit on the text braces make (`BRACE_TEXT`) | fail | fail |
| **Slow guard:** 5 seconds of extra work in every answer | fail | fail |
| **Waiting guard:** 5 seconds asleep in every answer | fail | fail |
| 12 other programs busy the whole time | fail | fail: 5.8, 6.4 and 6.3 seconds |

The last row is the price of keeping the clock: a machine that is slow
the whole time still fails the test. GitHub's job runs its checks one
after another, so no other check competes with this one.

`test_the_time_check_catches_a_slow_guard_and_not_a_slow_moment` is new
and uses a made-up clock. Twelve deliberate mistakes in the check were each
caught: one, two or four tries; a limit of 3.5, 4.2 or 5 seconds; a stop
at 4, 5 or 11 seconds, none, or one that looks only at the first answer;
and never failing. A smaller change, such as a limit of 4.05 or a stop at
9 seconds, is not. The whole of `scripts/test-hooks.py` passes, 229
tests.

Before the pull request opened, Codex reviewed the first version
(`0ef0ff6`) on the owner's Mac, read-only, and its three timing tests
passed there.

GitHub's CI passed on `f7bbd84` and on `3b11d2a`: the unit tests, all six
parts of the UI tests, and "Script checks", where the 229 tests took 392
and 506 seconds on GitHub's Mac.

## Not verified

- How long the longest command usually takes on GitHub's Mac: the logs
  give a time only when the test fails.
- What slowed GitHub's machine in the three runs, and that its slow
  moments are as short as they look from the outside. Three slow answers
  in a row would still fail the test, and their times would then be in
  the log.

## Follow-ups

- One loop of `test_a_long_word_or_many_folders_are_read_in_time` checks
  that the guard answers in time and does not crash, not what it answers
  (CodeRabbit, on this pull request; older than it). docs/HANDOFF.md,
  *Known gaps*, has it.
- The agent bridge's tests (`scripts/test-agent-bridge.py`) have clock
  checks of their own, named in `docs/log/2026-12-22-keyboard-up-back.md`,
  *Follow-ups*. None has failed on GitHub since 2026-12-14. An agent,
  when one does.
- Most of the longest command's time goes to Python's own `shlex`, which
  reads a long word letter by letter. A real command is far shorter; an
  agent, if one ever keeps a person waiting.
