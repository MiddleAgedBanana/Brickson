# The bridge stops cleanly, and checks agy's adapter

*2026-12-08. This pull request (`claude/project-thread-mfxcz1`). A Claude
Code thread on the owner's Mac, after #140 merged.*

## What changed and why

Nothing a person using Brickson sees changes: this is the bridge that
hands jobs to Codex and Antigravity (agy) on the owner's Mac
([`docs/AGENT-BRIDGE.md`](../AGENT-BRIDGE.md)). It closes the four gaps
#140's last review left in how a job stops, and the findings of #140's
last round that were left for a pull request of their own
(docs/DECISIONS.md, "The agent bridge").

- **A stop is acted on only where the bridge can do so cleanly.** Before,
  a stop signal (INT, TERM, HUP) during a job's set-up ended the bridge
  with the job's worktree or branch left behind, and one that came while
  the agent was being started, or a second one as the bridge began to
  clean up, could end it in a Python error with no `done` and the agent
  still running. Now a stop is only noted where it lands. Before the job
  is listed it takes back what was made and refuses the job (exit 2);
  a fetch, a question to the guard, or a check that runs an agent's
  command still waiting is ended at once. Once listed, the job ends
  `stopped` with `done`: the agent never starts, or is stopped, or has
  already ended (Codex jobs too now end `stopped` then, as agy's did).
- **A stopped or timed-out check ends with all it started.** A fetch, a
  question to the guard, or a question or check that runs an agent's
  command now runs in a session of its own and is ended with its whole
  process group, never waiting on its output. A helper it started (git's
  https remote) could hold that output open, so a stop during a stalled
  fetch waited for the helper, and a question's time limit no longer
  bounded it. A terminal's Ctrl-C now reaches only the bridge, which says
  it was told to stop, never that the guard may be broken. (Found by a
  second look at the stop work before this pull request opened.)
- **Codex's review of this branch** found four more places a stop could
  slip by, each fixed with a test that failed first: a stop noted as a
  check's command ended left what it started in its group running; one
  noted while the agent's environment was made still started the agent;
  one noted while the bridge read the checkout at the end was missed, so
  the job ended `finished`; and a stopped `status` left the question it
  was asking running, with no time limit, now that questions run in
  sessions of their own.
- **Codex's second and third reviews**, on `7ada7d4` and `673428a`, found
  nine more. Each of the seven in the bridge's code was fixed with a
  test that failed first; the other two were in the tests and in this
  pull request's records:
  - a terminal's Ctrl-C reached the bridge's own git too, so it could end
    a `git switch` after it made a job's branch but before the bridge
    noted how to take it back, or end a take-back half way: every process
    the bridge starts now runs in a session of its own;
  - a stop as `status` started a question left the question running with
    nothing to end it: `status` now notes a stop, as a job does, and acts
    on it once the question can be ended;
  - a stop during a look at what the agent runs waited for `ps` (up to
    10 s) before the agent was signalled: a look now gives way to a stop;
  - the tests' stand-ins for the process list did not take the look's new
    argument (found before any push);
  - a command seen at one reading only, which ended before the next,
    left a helper in its group unfound: a group is now followed from the
    reading that first sees it;
  - a stop noted while git's environment was made for moving a write
    job's branch still moved it: the bridge looks for a stop once more
    after that;
  - a job that ended `stopped` with something that may still run showed
    only `done: stopped` in `jobs` and `status`: they now say something
    may still be running, from the summary's new `may_still_run`;
  - an answer folder the set-up could not take back was left without a
    word, which the decisions had come to allow: it is now named like the
    rest;
  - this pull request had edited an earlier log, which the log's rules
    forbid: that edit is undone. What it said belongs here: of the four
    gaps, the helper one is a helper a command starts as it is stopped,
    when the command then ends at once.
- **A helper a command starts as it is stopped is found.** The bridge
  follows each process group it saw one reading past its last member it
  saw, so a helper started in a TERM trap is found by its group even when
  its command ends at once.
- **Something left running is an outcome of its own.** A job whose stop
  may have left a process running, or that could not read the process
  list, ends `left-running` and nothing is committed, over `finished`
  with a note; Codex's hook check refuses in the same case, and says so
  even when it was also stopped.
  `left_running` now names only what a signal reached as stopped, and
  names apart what ended before any stop reached it and what could not
  be sent one.
- **agy's adapter must be Codex's.** An agy adapter changed so that it
  still answered the bridge's two questions let the next job start once
  its put-back had failed. agy's adapter must now be the same file as
  the one Codex's guard hook runs, as the setup installs them.
- **Smaller findings from #140's last round:** a Codex read or review
  holds its checkout before asking Codex or the guard anything, so a
  job refused as busy runs nothing there; take-back messages go through
  the bridge's own printing, so a closed output stops none of them; a
  time limit of `nan` or `inf` is refused; a folder a job leaves where
  the bridge writes a file is moved aside; a report that cannot be
  written before the commit, or more changed files than one command can
  name, is a refusal or a commit, never a Python error.
- **The suite's waits.** Tests that slept a fixed time now wait for what
  they wait on, so the bridge's tests take about as long as before
  with twenty-five new tests in.

## Commits

- `5e0dec2` Hold the checkout first and answer the last small review findings
- `8048d42` Close the four ways a stop could go wrong
- `74cb42a` Refuse an agy guard adapter that is not Codex's own
- `3161234` Wait for what the bridge tests wait on, not fixed times
- `77e8053` Break Codex's hook settings, not its adapter, in status's test
- `d973298` End a stopped or timed-out check with all it started
- `c674b27` Keep a cited log's path on one line in the bridge's comments
- `26ae08e` Act on a stop wherever Codex's review found one slip by
- `c0aff4f` Ask status's test again about an adapter that lets the canary through
- `673428a` Keep Ctrl-C from the bridge's own git, and let status and looks give way
- `976202f` Answer Codex's last review of how the bridge stops
- `fb23e29`, `7ada7d4`, `76f7c5b`, `b55d128`, `c93af9a` and the last
  commit: the records (this file, docs/HANDOFF.md, docs/DECISIONS.md and
  its index, docs/AGENT-BRIDGE.md)

## Verified

On the owner's Mac, with the Python CI uses for the bridge's tests
(`/usr/bin/python3`, 3.9):

- `scripts/test-agent-bridge.py`: 168 tests pass, 393.7 s for the whole
  file on the last code, against 372.5 s for the 143 tests before this
  change; whole runs of the file on this Mac during this work took
  between 365.6 s and 393.7 s with nothing heavy beside them, and up to
  409.0 s with other work beside them (a Codex review, for one).
- Each new or changed test fails on the code before its fix: the stop
  tests on `5e0dec2`; the guard question took 25 s to give way to a stop;
  the next agy job ran after an adapter rewrite whose put-back failed;
  on `77e8053`, the stalled fetch held the bridge past the test's 60 s,
  Ctrl-C at the terminal was reported as a broken guard, the hook check
  hid what it may have left running, and a question's 1 s limit took
  30 s; the group test fails with its one-reading limit removed, and the
  spawn tests with `stop_group` reaching only the group's leader. On
  `fb23e29`, each test for Codex's four findings failed: the helper
  outlived the stop, agy started, the job ended `finished` (exit 0), and
  `status` died from the hangup and from TERM (exit -1 and -15) with
  its question still running. On `7ada7d4`, each test for Codex's second
  review failed: Ctrl-C to the bridge's process group ended `git switch`
  and `git worktree add` half way (one left a branch the take-back could
  not remove) and stopped agy's folder being put back; `status` left its
  question running; a look held a stop for over 10 s; and a stop during
  the privacy check waited on its helper past the test's 60 s. On `673428a`, each test for the third failed: the
  helper of a command seen once was not stopped, a stop as the branch
  was about to move still committed, `jobs` said `done: stopped` alone,
  and a failed take-back of the answer folder was not named; the
  listing test also fails on the new code with only its change to the
  listing removed. With the
  second review's fixes undone one at a time (git sharing the bridge's
  group, a look that never gives way, one whose giving way counts as an
  unreadable list, `status` with no look for a stop after its last
  line), the test for each fails.
- `codex review` of the branch against `origin/main`, through the
  bridge, on `fb23e29`, `7ada7d4` and `673428a`: the four, three and six
  findings above, all fixed. No further review was run on the last
  code.
- Real runs from a worktree of this branch at `d973298`:
  - `status`: every line ready.
  - Ctrl-C to the bridge's process group, and TERM to the bridge, the
    moment a real `git fetch`'s https helper ran in a Codex write job's
    set-up: exit 2 within 0.12 s, "told to stop before the job started",
    nothing it started still running, no worktree or branch made.
  - TERM while the job's new checkout's guard was asked, six times on
    `d973298` and once on `26ae08e`: exit 2 within 0.16 s each time,
    nothing left running, and no worktree or branch left afterwards. In
    six of the seven, `ps` showed the adapter, and the guard it started,
    in a group of their own; in the first, it showed two adapter
    processes in the bridge's group as their questions ended, which a
    probe of forty such children never showed again (taken to be how
    `ps` reports a process that is ending).
  - A Codex read job in the background, and a second one started at once
    in the same worktree: the second was refused as busy at once; the
    first passed Codex's hook check (its settings had changed since last
    seen) and finished.
  - A Codex write job and an agy write job each committed one scratch
    file and nothing else; their branches were removed after. In the agy
    job, a terminal command writing to `~/.codex/hooks` was refused by
    agy's sandbox ("Operation not permitted"), and `ls` showed the
    folder holding only the adapter before and after the job.
  - On `26ae08e`, `status` and the fetch and guard stops again, and TERM
    to `status` while it asked the guard: exit 2, "status was told to
    stop", within 0.01 s, with the question ended.
  - On `673428a`: `status` answered every line with nothing not ready;
    TERM and Ctrl-C to `status` the moment its question to the guard
    started: exit 2, "status was told to stop", within 0.07 s, with
    nothing it started still running; and twenty real Codex write jobs,
    each sent Ctrl-C to the bridge's process group, as a terminal does,
    at a different moment from half a second to six seconds in (among
    them while a fetch's https helper ran, while the bridge's own git
    ran, and while Codex ran). Six came before the job was listed: exit 2,
    "told to stop before the job started", and no worktree or branch
    left. Fourteen came after: exit 1, `stopped`, with their worktrees
    and branches kept as designed, and removed after. In all twenty,
    nothing the job started still ran a second later.
  - On `b55d128`, after the fixes for Codex's third review: `status`
    answered every line with nothing not ready, and a real Codex write
    job committed one scratch file and nothing else, ending `finished`
    with `left_running` none and `may_still_run` false, listed by `jobs`
    as `done: finished`; its branch was removed after.

## Not verified

- A stop in the moment a real agent is being started, a second stop as
  the bridge begins to clean up, a real job ending `left-running`, and
  one ending `stopped` with something that may still run: each only
  through the tests' stand-ins.
- The fixes for Codex's third review were run with a real agent only
  in the one write job above, where nothing was stopped: each stop they
  change only through the tests.
- Whether agy's own file tools, rather than a terminal command, can
  write to `~/.codex/hooks`.
- A fetch from a remote that asks for an ssh passphrase: in a session of
  its own it can no longer ask at the terminal (both remotes here are
  https, where the bridge already turns prompts off).
- Python versions other than 3.9 for the bridge's tests.
- A stop in the instant between the bridge's last check and the call
  that starts the agent: the agent then starts and is stopped within a
  fifth of a second (the tests stop it one step later). The same holds
  for the instant between the bridge's last look for a stop and git
  moving a write job's branch: the branch moves, and the job still ends
  `stopped`. A stop after the job's verdict is chosen, as `summary.json`
  and `done` are written, leaves the verdict as it was.

## Follow-ups

- The guard Codex's hook and `status` run is to come from a clean copy
  no job can write to, and a Codex job that changes the guard's code is
  to be refused: the owner chose this on 2026-12-08, for a pull request
  of its own (docs/HANDOFF.md, the bridge's paragraph). This pull
  request does not touch the guard.
