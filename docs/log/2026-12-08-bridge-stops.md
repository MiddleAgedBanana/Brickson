# The bridge stops cleanly, and checks agy's adapter

*2026-12-08. Pull request #142 (`claude/project-thread-mfxcz1`). A Claude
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
- **The first review round on this pull request** (Copilot, CodeRabbit
  and cubic) found five more in the bridge's code, each fixed with a test
  that failed first:
  - the report of the privacy check on agy's commits that could not be
    written (a full disk) ended the bridge in a Python error with no
    `done`: it is now a `privacy-check` problem, and the summary says
    the commits must not be pushed until the check runs on them again;
  - a time limit too large to be a number of seconds (`1e308` minutes)
    ran Codex with no limit and ended agy's set-up in a Python error: it
    is refused like `inf`;
  - told to stop, a fetch, a question or a check gave its group TERM's
    5 s only while its own command lasted, so a helper still cleaning up
    when the command had ended got KILL at once: the rest of the group
    now gets the rest of the 5 s;
  - a look at what the agent runs could start after the job's time limit
    had passed, and hold the time-out up for as long as `ps` took (up to
    10 s): while the agent runs the bridge now reads a stop, then the
    time limit, and only then looks (`due`), and a look still going at
    the limit gives way and counts as never taken;
  - when git could not even start to unstage a refused commit's files,
    the bridge ended in a Python error with no `done`: the refusal is
    recorded, saying the files may still be staged.

  Looking for that last escape elsewhere, before the push, found it in
  every git the bridge runs once a job is set up: a git that could not
  start there ended a Codex or agy write job in a Python error with no
  `done`. Now `git()` and its read of git's filters stop like a failed
  git when git cannot start. Since that read now stops, the privacy
  check catches the stop too, so a check whose read of git's settings
  cannot start still says it did not run, and why.
  Two more tests pin the instants the records name below (a stop as the
  job is listed, and one as git moves the branch), and one goes through
  the agent's wait itself, with a slow stand-in for `ps`.

  Codex's review of that code, run through the bridge before the push,
  found three more, each fixed with a test that failed first: an agent
  that ended while a slow look ran on to the time limit was called
  `timed-out` (its exit is now read before the time limit is); a check
  that ended in the same instant as a stop gave what it left in its group
  KILL at once, not TERM and the 5 s; and once a command was reaped and
  nothing of its group was left, the group's number was still sent KILL,
  when it could by then be another group's: it is now sent nothing.

  Its review of those fixes found three more, each fixed with a test that
  failed first: a command that ended before any reading saw it running,
  still listed and not yet reaped, did not lead to its group, so a helper
  it left there could run on unstopped while the job was committed (the
  group is now followed from it, and it is never signalled itself); a
  group seen gone during a stopped check's grace was asked about again
  before KILL, so a number given to another group by then could be sent
  KILL (once seen gone, it never is); and a hangup as a job was listed,
  which closed the output its folder is printed to, took the listed job
  back (the stop now outranks the closed output, and the job ends
  `stopped` with `done`).

  Its review of those found three more. Two are fixed, each with a test
  that failed first: in a partial clone, the bridge's own git (a reset
  or a switch as it makes a job's checkout, which no stop cuts short)
  could fetch a missing object from a stalled remote and hold the bridge
  there (every git the bridge runs through `git()` that no stop cuts
  short now runs with `GIT_NO_LAZY_FETCH` and fails at once, with a git
  that obeys that setting, which a later pull request tests; the fetch
  and the privacy check, which a stop does cut short, may still fetch,
  and the two reads of git's settings outside `git()` read no objects);
  and a TERM that found a stopped check's group already gone did not
  count as seeing it gone. The third asked for proof that a group
  followed for one reading past its last member is still the one seen;
  no reading of `ps` can always give it, since a helper started in a
  TERM trap looks the same, so that instant is named in the guide and
  docs/DECISIONS.md, beside the one between asking whether a group is
  left and signalling it. This ends the local reviews: the push goes to
  the reviewers on GitHub.

  Its notes on the records are answered there: the guide and
  docs/DECISIONS.md name the instant that always remains after each
  look for a stop (as the job is listed, as the agent is started, as git
  moves a write job's branch) and what each leads to; the 5 s grace
  stands beside the fifth of a second; the guide's stop timing names
  the last reading of `ps` before the agent is signalled; the
  `guard-changed` row says how to repair each of `guard_hook`,
  `guard_code` and `guard_cache`; and the `stopped` row points to
  `may_still_run`. The adapter test's put-back now fails through a
  stand-in, not a folder's mode, so it holds for any user, root
  included. Two findings asked to make a look for a stop and the step
  after it one step (starting the agent; moving the branch); no look can
  be, since a stop can always come just after it, so each instant is
  named instead, with what it leads to.
- **The reviews of the push (`9f59476`).** cubic found three things.
  The record's count of new tests was already corrected. A test whose
  helper loops until a signal ends it now ends that helper itself, after
  checking with `ps` that the number is still the helper's, so a bridge
  that never signals can no longer leave the loop running (run that
  way, the test fails and leaves nothing running). And an agent that
  ends in the few milliseconds the bridge takes to end a look's `ps` at
  the job's time limit is read as finished: `poll()` gives no time of
  exit, so no check of the clock there can tell it from an agent that
  ended during the look, which Codex's review of `8edafdc` asked to be
  read as finished; the instant is named in the guide and
  docs/DECISIONS.md instead. Codex's review asked for the owner's
  decision on following a process group one reading past its last
  member: `main` follows a group only while a process seen in it still
  runs, so the window in which a group's number given out again would
  lead the bridge to someone else's processes is new here. That
  decision was the owner's; they accepted the window on 2026-12-08,
  with the instant cubic raised on `e178f81` (below).
- **The reviews of the push (`8e18050`).** CodeRabbit found that
  `status` still printed its check lines and its list of recent jobs
  with a plain `print`, so a terminal closed under it ended `status` in
  a Python error; they now go through the bridge's own printing, and a
  stop noted while a line is printed still ends `status` stopped (both
  cases of a closed output failed before the fix; the stop after a
  printed line, and the list of recent jobs, were pinned only by the
  tests added after the last push, below). Two group tests were made
  stronger, one of them new: the test of a group seen gone during the
  grace now also counts how often the group is asked about and checks
  that the bridge then waits out no more of the grace, and a new test
  drives the case where a stop is read in the same slice as a check
  ends. Both pin what the code already did. The timing check moved there from the
  real-process test, which needed the system to reap the orphaned
  helper at once; on a system that leaves it unreaped, the group still
  looks left. Three lines of the guide were corrected: a job's
  `status` says the agent never started (only write jobs have
  `bridge_commit`); `left-running` means the bridge commits nothing more,
  not that nothing was committed; and a `privacy_check` of `not kept`
  means running the check again whatever file is there. Two findings
  were declined: the wait after KILL for a check the bridge started has
  no limit (the agent itself is given 5 s, as on `main`), because a
  process held inside the system ends only when the system lets it, and
  ending the wait sooner would let the take-back run while that process
  may still hold the checkout (named in the guide's Known limits); and
  `look()` going over the whole process table again for each process
  group it finds is not rewritten, since that would only make it
  faster, in code that decides what to stop, and nothing it finds is
  wrong. Both are recorded in docs/DECISIONS.md, "The agent bridge".
- **The reviews of the push (`e178f81`), and the owner's decision.**
  CodeRabbit raised nothing new and answered that the wait after KILL
  is a documented trade-off. cubic asked for the owner's decision on
  the other instant docs/DECISIONS.md names: between asking whether a
  group is left and signalling it, the group could end and its number
  go to a new group. For the agent's own group that instant is
  `main`'s, since `stop_group` is unchanged; for a check's group it is
  new here. In XNU's published source a new process number is the one
  after the last given out, up to 99998 and then from 100, skipping any
  number still in use by a process (one not yet reaped included), a
  process group or a session, so either instant needs the counter to
  come round to exactly that number in that moment. Both were put to the owner together, with accepting
  them as named recommended; on 2026-12-08 they answered that the
  recommendation was fine, and docs/DECISIONS.md records it as *Avery's
  decision of 2026-12-08*. Closing the first instant for checks would
  mean keeping a check's first process unreaped until its last signal,
  in a pull request of its own if it is ever wanted. Codex posted no
  review of `8e18050` or `e178f81` in the hours after either push.
- **What the verifier found after the last push (`e2f2260`).** Two
  sentences were wrong and two were wider than what was shown. XNU
  never gives out 99999 (`PID_MAX`), so process numbers go up to 99998,
  not 99999 as this record and docs/DECISIONS.md said. The wait after
  KILL with no limit is a check's (`end_group`); the agent itself is
  given 5 s after KILL by `stop_group`, as on `main`, but the guide and
  docs/DECISIONS.md said "the command it started". The count of tests
  made stronger for CodeRabbit's review of `8e18050` counted one test
  twice, and the claim that every new or changed test failed first took
  in two group checks that came with no code fix and pin what the code
  already did. And no test failed without `status`'s stop check after
  a printed line, or with its list of recent jobs printed by plain
  `print`: the first failed line already sends what follows nowhere.
  Each is corrected, and two tests now pin the `status` changes: a stop
  sent as the last check line prints ends `status` with no list of
  recent jobs, and an output closed just before that list ends
  `status` as ready, with no Python error. With the owner's go-ahead,
  this went in as one more push after the final one.
- **A helper a command starts as it is stopped is found.** The bridge
  follows each process group it saw one reading past its last member it
  saw, so a helper started in a TERM trap is found by its group even when
  its command ends at once.
- **Something left running is an outcome of its own.** A job whose stop
  may have left a process running, or that could not read the process
  list, ends `left-running` (unless an outcome ranked before it, such as
  `stopped`, applies) and the bridge commits nothing, over `finished`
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
  with forty-seven new tests in.

## Commits

In the order they were made:

- `5e0dec2` Hold the checkout first and answer the last small review findings
- `8048d42` Close the four ways a stop could go wrong
- `74cb42a` Refuse an agy guard adapter that is not Codex's own
- `3161234` Wait for what the bridge tests wait on, not fixed times
- `77e8053` Break Codex's hook settings, not its adapter, in status's test
- `d973298` End a stopped or timed-out check with all it started
- `c674b27` Keep a cited log's path on one line in the bridge's comments
- `fb23e29` Record how the bridge stops now, and what was run
- `26ae08e` Act on a stop wherever Codex's review found one slip by
- `c0aff4f` Ask status's test again about an adapter that lets the canary through
- `7ada7d4` Record Codex's and the verifier's findings and the last runs
- `76f7c5b` Say the owner chose to close the guard question
- `673428a` Keep Ctrl-C from the bridge's own git, and let status and looks give way
- `976202f` Answer Codex's last review of how the bridge stops
- `b55d128` Record the last reviews and runs, and leave the earlier log as it was
- `c93af9a` Record the real write job run on this pull request's code
- `df98f5b` Answer the verifier: timings, which findings had tests, and the next step
- `2a854b9` Answer the first review round on this pull request
- `54fe5c2` Record the first review round: the stop instants, the grace and the runs
- `bee2ff9` Read a git that cannot start like one that fails, and pin the stop instants
- `8edafdc` Read an agent's exit after a slow look, and give a stopped check's helpers their grace
- `6308943` Follow a group from a command that ended unseen, and let a hangup's stop outrank a closed output
- `4535654` Record Codex's reviews of bee2ff9 and 8edafdc and what they changed
- `cf93310` Keep the bridge's own git off the network, and count a signal that finds a group gone
- `9f59476` Record Codex's review of 4535654, the named instants and the last runs
- `ddf19ac` Correct the records the verifier found untrue or wider than the code
- `8e18050` Answer the reviews of 9f59476
- `e178f81` Answer CodeRabbit's review of 8e18050
- `2b84cb3` Record the owner's decision on the two process-group instants
- `3d190b8` Merge `main` (#141, which removed SonarQube Cloud and Graphify)
- `e2f2260` Bring HANDOFF's opening state up to date after #141
- The commit that adds this line: what the verifier found after the
  last push, corrected, and two tests that pin `status`'s changes

## Verified

On the owner's Mac, with the Python CI uses for the bridge's tests
(`/usr/bin/python3`, 3.9):

- `scripts/test-agent-bridge.py`: 190 tests pass, 373.9 s for the whole
  file on the last code, against 372.5 s for the 143 tests before this
  change; whole runs of the file on this Mac during this work took
  between 365.6 s and 426.9 s, some with other work beside them (a Codex
  review, for one).
- The test that now ends its own helper, run against a bridge that
  never signals a check's group: it fails, and no helper loop is left
  running after it.
- The tests changed for CodeRabbit's review of `8e18050`, each run
  against a bridge with one fix taken back: the probe count fails when
  the bridge asks again after seeing a group gone; the same-slice test
  fails when that branch sends KILL at once; and the test of a group
  seen gone during the grace fails when the grace loop no longer asks
  whether the group is gone (it then waited out the whole second). Both
  cases of the closed-output `status` test failed on `8e18050`: each
  ended `status` in a Python error (a broken pipe) at its first check
  line. The probe count, the same-slice test and the timing check pass
  on `8e18050`: they pin what the code already did.
- The two `status` tests added after the last push, each run against a
  bridge with the change it pins taken back: with no stop check after a
  printed line, the stop sent as the last check line printed still let
  the list of recent jobs print; with that list printed by plain
  `print`, `status` ended in a Python error (a broken pipe).
- Each new or changed test that came with a code fix fails on the code
  before it: the stop
  tests on `5e0dec2`; the guard question took 25 s to give way to a stop;
  the next agy job ran after an adapter rewrite whose put-back failed;
  on `77e8053`, the stalled fetch held the bridge past the test's 60 s,
  Ctrl-C at the terminal was reported as a broken guard, the hook check
  hid what it may have left running, and a question's 1 s limit took
  30 s; the group test fails with its one-reading limit removed (again
  on the last code), and the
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
  listing removed. On `df98f5b`, each test for this pull request's
  first review round failed: an unwritable report on agy's commits, and
  git unable to start to unstage, each ended the bridge in a Python
  error with no `done`; a `1e308`-minute limit ran the Codex job and
  review with no limit and ended agy's set-up in a Python error; a
  helper whose TERM trap takes a second got KILL at once, without
  finishing, and one that ignores TERM got KILL at once instead of after
  its grace; and the tests of the wait's order and the bounded look
  failed for want of `due` and `within`. On `2a854b9`, a git that could
  not start after the agent ran ended the job in a Python error with no
  `done`, and the test of a privacy check whose read of git's settings
  could not start fails on the report's words, which named only the
  error's type (since `bee2ff9` that read stops, so the check now catches
  the stop and says why it did not run); the tests that pin a stop as
  the job is listed, one as git moves the branch, and the agent's wait
  through `run()` pass there too, since they pin what the code already
  did. On `bee2ff9`, each test for
  Codex's review of it failed: an agent that ended during a look that
  ran on to the time limit ended `timed-out`, a helper of a check that
  ended as the stop came got KILL before its TERM trap finished, and a
  group seen gone was sent KILL, with a grace and without one. On
  `8edafdc`, each test for Codex's review of it failed: the helper of a
  command first seen ended was never seen, a group seen gone during the
  grace was sent KILL once asked about again, and a hangup as the job was
  listed took it back with exit 2, with one output closed and with both.
  On `4535654`, a reset in a partial clone whose remote waits 30 s before
  it answers was still waiting after 20 s, and a group a TERM found gone
  was sent KILL after its grace.
  The adapter test fails with its stand-in's put-back failure removed. With the
  second review's fixes undone one at a time (git sharing the bridge's
  group, a look that never gives way, one whose giving way counts as an
  unreadable list, `status` with no look for a stop after its last
  line), the test for each fails.
- `codex review` of the branch against `origin/main`, through the
  bridge, on `fb23e29`, `7ada7d4`, `673428a`, `bee2ff9`, `8edafdc` and
  `4535654`: the four, three, six, three, three and three findings
  above, all fixed but the last review's third, which is named instead.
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
  - On `2a854b9`, after the first review round's fixes: `status`
    answered every line with nothing not ready; TERM to the bridge the
    moment a real fetch's https helper ran in a Codex write job's set-up
    (0.78 s in): exit 2 within 0.21 s, "told to stop before the job
    started", nothing it started still running, no worktree or branch
    made; and a real Codex write job committed one scratch file and
    nothing else, ending `finished` in 14.1 s with `left_running` none
    and `may_still_run` false; its branch was removed after.
  - On `cf93310`, the last code: `status` answered every line with
    nothing not ready; TERM to the bridge the moment a real fetch's https
    helper ran in a Codex write job's set-up (0.27 s in): exit 2 within
    0.11 s, "told to stop before the job started", nothing it started
    still running, and no worktree, branch or line in the jobs list left
    after it; five real Codex write jobs sent Ctrl-C to the bridge's
    process group 1.5, 2, 2.5, 3 and 4 s in, after they were listed (the
    newest process seen in the job just before each was a shell, `ps` or
    a git command): each ended `stopped` (exit 1) with `may_still_run`
    false and nothing it started still running a second later, their worktrees and branches kept as designed and removed
    after; and a real Codex write job committed one scratch file and
    nothing else, ending `finished` in 18.2 s with `left_running` none
    and `may_still_run` false; its branch was removed after.

On GitHub, CI's "Unit tests" job ran the bridge's tests on a macOS
runner: 186 passed in 581.9 s on `8e18050`, and 188 in 576.1 s on
`e178f81`. "Privacy check" passed on both.

## Not verified

- UI tests passing on every part of one push. No app code changes
  here. On `8e18050` every part passed but iPhone part 3, which failed
  `FoldOffsetUITests/testTheFirstRowClearsATopDivisionInDarkMode` with
  "Timed out while launching application via Xcode", as
  `docs/log/2026-11-08-copilot-right-after-opening.md` records for the
  same test. On `e178f81` two parts passed and two were never taken by
  a hosted runner; iPad part 2 timed out launching the app in
  `testEveryHomeStateAtDefaultTextInLandscape`; and in iPhone part 1
  the wait for Emergency to be selected at the largest text ran out in
  `HomeAccessibilityOrderTests/testQuickControlsComeFirstInEveryStateAtTheLargestText`
  (the part's 25 tests passed on `8e18050` in 985 s, and took 1,303 s
  here). The last push runs CI again; its result is in
  the pull request.

- A stop in the moment a real agent is being started, a second stop as
  the bridge begins to clean up, a real job ending `left-running`, and
  one ending `stopped` with something that may still run: each only
  through the tests' stand-ins.
- The fixes for Codex's last four reviews, and for this pull request's
  first review round, were run for real only in the runs above: each
  other stop they change only through the tests, and a look cut short by
  a job's time limit, an agent that ends during a slow look, a helper
  that outlives its command when told to stop, a helper left by a
  command first seen once it had ended, a hangup as a job is listed, and
  a partial clone, only through the tests' stand-ins.
- Every real job that was stopped was a Codex write job, besides
  `status`: no real agy job, Codex read job or Codex review was stopped,
  and a hangup was sent only by the tests (the real runs sent TERM and
  Ctrl-C).
- In a partial clone, the privacy check's own git can still fetch a
  missing object on demand; it gives way to a stop and has a 15-minute
  limit. Not tried.
- Whether agy's own file tools, rather than a terminal command, can
  write to `~/.codex/hooks`; and a change made to both copies of the
  adapter together is not caught.
- A fetch from a remote that asks for an ssh passphrase: in a session of
  its own it can no longer ask at the terminal (both remotes here are
  https, where the bridge already turns prompts off).
- Python versions other than 3.9 for the bridge's tests, and the
  partial-clone test with a git other than 2.54 and 2.56.
- A stop in the instant between the bridge's last check and the call
  that starts the agent: the agent then starts and is stopped within a
  fifth of a second (the tests stop it one step later). The same holds
  for the instant between the bridge's last look for a stop and git
  moving a write job's branch: the branch moves, and the job still ends
  `stopped`. A stop after the job's verdict is chosen, as `summary.json`
  and `done` are written, leaves the verdict as it was.
- In following and signalling a process group: a group number given out
  again between asking whether a group is left and signalling it, or
  within the one reading a group is followed past its last member. Both
  are named in the guide and docs/DECISIONS.md, accepted by the owner on
  2026-12-08, and not shown with a real agent.

## Follow-ups

- The guard Codex's hook and `status` run is to come from a clean copy
  no job can write to, and a Codex job that changes the guard's code is
  to be refused: the owner chose this on 2026-12-08, for a pull request
  of its own (docs/HANDOFF.md, the bridge's paragraph). This pull
  request does not touch the guard.
