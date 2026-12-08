# The agent bridge, rebuilt and proven with real jobs

*2026-12-07. This pull request (`claude/project-thread-mfxcz1`). A Claude
thread on the owner's Mac, through Remote Control, at the owner's
request.*

## What changed and why

Nothing in the app changes.

The bridge (`scripts/agent-bridge.py`) hands a job to Codex or agy
(Google Antigravity) and reads back what happened. Until this change it
had never run a real job end to end, and the first real runs showed that
several of its parts did not do what it said. This pull request keeps its
hardened core (the no-push environment; the bridge's own git with hooks,
`core.fsmonitor` and filters off; the guard put back after an agy job;
the privacy-checked commit; process groups; the lock) and rebuilds the
job layer around one question: did the job run as asked, and can a
thread tell from the result alone? [`docs/AGENT-BRIDGE.md`](../AGENT-BRIDGE.md)
is the guide for threads; docs/DECISIONS.md, "The agent bridge", records
each choice and its reason.

### What was wrong

- **Nobody chose the model.** A job ran whatever model and effort the
  agent's own settings named, and nothing recorded which one ran.
- **agy could leave its sandbox.** agy worked in its old folder, three
  weeks behind `main` with an old guard, through agy's default project,
  whose standing permission grants applied to every job, and with no
  agent mode named, which since agy 1.5.4 means Auto mode, where agy runs
  commands outside the sandbox without asking. A control run on
  2026-12-07 showed it doing so.
- **A refused agy step read as success.** agy 1.5.25 marks a refused step
  `ERROR`, which the old bridge did not read, and `agy -p` still exits 0
  with status `SUCCESS`; a job that stopped at an approval it could not
  get ended with an empty answer, which was not reported either.
- **agy's write jobs could not commit.** agy's sandbox keeps git's folder
  read-only, so agy's own commit failed, and the old bridge reported
  `finished` with no commits.
- **A refused Codex step could be missed.** Codex's `--json` events leave
  out commands run inside its code-mode `exec`. A real refused
  `git add -A` was only in Codex's own session record.
- **Codex jobs had everything Codex has.** Every connector, plugin and MCP
  server in Codex's settings was on in every job, and a write job's
  commands could reach the network.
- **A timeout under a minute gave agy no limit** (`int(0.5)` minutes is 0).
- **A job could not be waited on or read back** except by watching its
  folder by hand.

The real runs then found seven faults in the new code, each fixed with a
failing test first:

- agy's write jobs still could not commit (above), so the bridge now
  commits agy's work, as it already did Codex's.
- The privacy check refused the first such commit, rightly: agy's answer,
  which becomes the commit message, named files by their full path. The
  bridge now writes the home folder as `~` in commit messages.
- A job that put the guard back had that put-back committed with its
  work. Now nothing is committed after `guard-changed` or
  `unsafe-settings`.
- A timed-out Codex job left a command running: Codex runs each command
  in a session of its own, outside the group the bridge stopped. The
  bridge now watches what runs below the agent and stops what is left
  (`left_running`).
- A Codex job that named the `xcode` MCP server got none of its tools and
  guessed their names, yet ended `finished`. It now ends `server-missing`.
- A first, small `codex-review` through the bridge ended
  `unsafe-settings` with no model confirmed: Codex runs a review in a
  subagent session of its own, so the session its events name holds no
  turn. The bridge now reads every subagent session a job starts
  (`subagent_records`) for the model, settings, tools and refusals, and a
  field two sessions disagree on fails. That review also pointed out that
  the first version stopped after 20 subagent sessions without saying so;
  it now reads them all.
- The next small review ended `refused` though nothing was refused: Codex
  had read the bridge's own diff, which quotes the hook's words. Only a
  refused call's own output counts now (it begins with the hook's words,
  or holds them right after code mode's `Script error:` line), and Codex's
  event stream is no longer read for refusals.

Codex's full review of the branch through the bridge (`gpt-6.2-sol`,
xhigh) then found twelve problems. Each was fixed with a failing test
first, except one half, declined:

- **P1.** agy's guard was asked directly before the bridge had checked
  agy's folder, so code an earlier job left there (uncommitted, committed
  on its branch, or a bytecode cache) would have run outside agy's
  sandbox. It is now asked only once the folder is clean, at the latest
  `origin/main`, with no cache. Declined for Codex then: its guard was
  asked in the checkout a job starts from, whose guard code Codex's own
  hook runs outside its sandbox on every call of a read job. For a write
  job that was untrue, and the third review round fixed it (below).
- **P1.** Codex skips a hook it no longer trusts, and `codex exec` says
  nothing, so asking the adapter directly could pass while every job ran
  unguarded. Codex itself now shows it (*What it does now*).
- **P2.** Work was committed after a job whose record could not be read,
  and after agy stopped at an approval part way, which it ends with
  exit 0.
- **P2.** `wait` and `result`, given a job's full path, found no process,
  so `wait` returned at once; and a `done` or `summary.json` in the job
  folder, where a write job's agent can write, was trusted.
- **P2.** Codex's MCP servers were listed where the bridge was started,
  not in the checkout the job runs in, whose own settings can add some.
- **P2.** Codex's quota was not checked before a job, though the guide
  said it was.
- **P2.** A guard that refused every call passed the check.
- **P2.** `--mcp` flags and a brief's `mcp:` line were joined, not
  required to agree.
- **P3.** A command that printed a refusal's two lines counted as
  refused.
- **P3.** An agy time limit under a minute was raised to a minute
  without saying so; it is now refused.

Found while documenting those fixes: the first version of the Codex hook
check read Codex's settings with Python's TOML reader, which needs Python
3.11, but `scripts/test.sh` runs the bridge's tests with the Mac's own
`/usr/bin/python3` (3.9), so CI's unit tests would have failed at the
import. The check now hashes all of Codex's `config.toml`, which also
catches a setting that turns hooks off without naming them; the tests
pass under both Pythons.

The real runs on that code found two more. `jobs` said the bridge had
been killed for a write job whose worktree a thread had removed after
reading it; it now says the folder is gone. And `summary.json` copied
the account's plan and credits from Codex's record beside its limits; it
now keeps only the limit windows, since a thread may quote a summary.

Codex's review of the fixes (`gpt-6.2-sol`, medium) then found five:

- **P1.** A pass of the Codex hook check counted for every checkout, but
  Codex also reads the `.codex` settings of the checkout a job runs in
  (and of the main checkout, for a linked worktree), and a write job ran
  in a new worktree the check never saw. The check now covers those
  settings and the system's, and runs again in a write job's new
  worktree.
- **P2.** A write job refused by a check in its new worktree left the
  worktree and branch behind, so the same topic could not be handed off
  again. They are now taken away.
- **P2.** An empty or unknown agy transcript counted as read, so its work
  could be committed. A transcript must now name the model of at least
  one step.
- **P2.** `result` and `wait` checked `summary.json` against the
  bridge's record, then read it again to show it, and never checked
  `result.md`, which a later agy job's agent can write. Both are now
  read once, checked, and shown as checked.
- **P2, declined.** A full usage window refuses a Codex job even when the
  account has paid credits left. Kept: a job runs only within the plan's
  usage limits, never on credits (docs/DECISIONS.md, "The agent
  bridge").

The report-only verifier then found two gaps in the tests and four
places where these records said more than was shown:

- The hook check did not count a checkout's own `requirements.toml`,
  though the guide said it did. It now does.
- No test showed that work from a job that only fell short of its brief
  (a refused command, a model or thinking not as asked, a server it ran
  without) is still committed: the suite passed with that list empty.
  A test now covers each.
- HANDOFF named another pull request's number for this one and said
  every failure ran for real; agy's agent mode was named loosely; and
  a declined finding was worded about money rather than usage limits.

The first review round on the pull request found six faults in the
code, each now fixed with a test that failed first:

- A write job given a worktree was checked before its branch started
  from `origin/main`, whose own `.codex` settings Codex then read
  unchecked (Greptile). It is checked again there, and a refusal puts
  the worktree back as it was.
- With `CODEX_HOME` set, Codex read its settings and kept its records in
  that folder while the bridge looked in `~/.codex`, so every job was
  refused, saying only that Codex left no record (Greptile, Graphify).
  It now says why before anything runs.
- A `hooks.json` naming a file called `brickson_guard_adapter.py`
  anywhere passed; only the installed one does now (Copilot).
- A named pipe left where the bridge reads a file (a job's `summary.json`
  or `result.md`, a checkout's `.codex` settings) hung `result`, `jobs`,
  `wait` or the next job (Greptile, Codex). Only plain files are read
  now, without waiting.
- Two jobs passing the hook check at once kept their pass through one
  shared file, and one of them could crash (Codex). Each writes its own
  now, and a pass that cannot be kept is said, not raised.
- A failed `codex mcp list` that still printed a list was taken as the
  whole list (Copilot). It is refused now.

Four findings were declined after checking them, and SonarQube Cloud's
four alerts answered (docs/DECISIONS.md, "The agent bridge"); cubic's
six on these records are fixed.

The second review round found sixteen, all fixed, each code fix with a
test that failed first:

- A write job's checkout, once at `origin/main`, runs that branch's guard
  code through Codex's hook, but only the starting checkout's guard was
  asked, and a kept pass of the hook check does not cover that code
  (cubic). The guard is asked again there.
- The MCP servers a write job's brief names were looked for in the
  starting checkout, so one only the job's own checkout had was refused
  (CodeRabbit). They are looked for where the job runs.
- A stop that arrived while Codex's hook check was being cleaned up was
  noted and then ignored: the job started anyway (CodeRabbit). No job
  starts after it.
- A failed reading of `ps` after TERM skipped KILL, and `left_running`
  called a command stopped once it had been sent a signal (CodeRabbit).
  The reading is tried again, and a command is called stopped only once
  a reading shows it gone.
- The record of a job's end hashed a later reading of `result.md`, which
  a command the bridge missed could have replaced (CodeRabbit). It holds
  the hash of what the bridge wrote.
- `result` could print *done* and exit 3, from two readings
  (CodeRabbit). It prints and exits from one.
- Two jobs of one kind started in the same second in two checkouts share
  a folder name, and `result` or `wait` showed the newer (CodeRabbit). A
  shared name is refused, asking for the full path.
- A brief saved with Windows line breaks had its front matter sent as
  part of the job (CodeRabbit). It is read as with plain ones.
- `status` and an agy job looked at agy's folder before holding it
  (CodeRabbit). Both hold it first.
- The tests inherited a `CODEX_HOME` from the shell and failed under one
  (Codex, cubic); one test could pass on a stop meant for the hook check;
  another relied on a stand-in sleeping longer than the test took
  (CodeRabbit). Each is fixed.
- The guide's agy examples used a brief naming a Codex model, and its
  `wait` example was not one a shell could run (CodeRabbit); the
  decisions file said more about the start-time check than the code does
  (CodeRabbit). Each is corrected.

The third review round found one, from Codex's security review, part of
it fixed with a test that failed first:

- A write job asked the guard, and could have Codex run its hook check,
  in the checkout it was started from, or in a worktree it was given
  before that left its branch: each runs that checkout's guard code
  outside any sandbox, code the job itself never runs. A write job now
  makes both checks only in its own checkout once that is at the latest
  `origin/main`. The rest is a known gap, for the owner: Codex's hook
  runs the guard code of whatever checkout a read job is pointed at, and
  of a write job's own edit to it, outside Codex's sandbox, which keeps
  `.git`, `.agents` and `.codex` read-only but not `.claude/` (Codex's
  documentation; docs/HANDOFF.md, "Repository, CI and website").

CodeRabbit's review of that round's push found five more, each answered
in the final push with a test that failed first (for the weak test, on a
copy of the bridge it had let through):

- A write job whose hook check could not make its files (a file where
  their folder goes, a full disk) ended in a Python error and left its
  new worktree, or a given worktree's new branch, behind, so the same
  topic could not be handed off again. It is refused plainly, and what
  was made for it is taken back; so is one whose job folder cannot be
  made.
- A helper that a command started while handling TERM, and that
  outlived it, was never seen, so it was neither stopped nor reported.
  The looks made while TERM works keep what they find, and KILL reaches
  it.
- A background job printed its folder before listing itself, so a
  `result` asked at once could call a running job ended. It is listed
  first. Declined: other words than *ended without done* for a job whose
  bridge is not in the list, which now happens only when the list cannot
  be written (docs/DECISIONS.md, "The agent bridge").
- `status`, and an agy job, still read agy's guard hook files before
  holding its folder (the second round held it first for everything
  else), so a running job's agent changing them read as a hook to
  reinstall. Both hold the folder before reading those files.
- The test that a write job checks only at `origin/main` could reuse the
  first case's kept pass of the hook check, so a check made in a given
  worktree before its branch started went unseen. Each case checks
  afresh, and a check made on the thread's own branch fails it.

The reviews of the final push found seven more. The owner chose one
more push for them, over merging with them listed as known; each code
fix has a test that failed first:

- A write job made `brief.md`, Codex's answer folder and `command.json`,
  and read the checkout, after the step that takes back what a job made,
  and after listing itself and printing its folder (CodeRabbit). A full
  disk there ended in a Python error, left the new worktree or branch,
  and left a listed job that never ran, which `result` would call killed.
  Codex reviews and agy jobs had the same gap, and an agy write job's
  branch was not taken back when a step after it failed. Every job now
  makes all of it in one
  set-up that takes back what was made if a step fails, and is listed,
  and its folder printed, only once that is done.
- The test for a job folder that cannot be made stopped the job before
  that folder was made (CodeRabbit). Its own test now fails the job
  folder itself, after the checks, for a new worktree, a given one and
  agy, and a copy of the bridge that makes Codex's job folder outside the
  set-up fails it.
- A new worktree that another job held by the time the job held it was
  removed by the job's take-back, under the other job (CodeRabbit). It
  is left to that job, and the refusal says so.
- A helper a command started in the moment KILL was sent could be seen
  but never signalled or named (CodeRabbit). The bridge sends KILL again,
  up to three more times, to whatever it has seen that no signal has
  reached, and names every process it still sees, whether a signal
  reached it or not. The first full run of the tests caught the extra passes using
  up the reading of `ps` that decides what was stopped; the reading a
  pass takes before finding nothing left to signal now decides it.
- The guide said a refused write job's worktree is taken away, untrue
  for a worktree it was given (cubic). The decisions file and this record
  said `status` holds agy's folder before reading anything in it, but its
  folder line read the folder first (cubic). `status` now holds the
  folder before that line reads the folder's state too, and says a job
  is running rather than calling that job's changes ones a thread must
  deal with.
- `status` asks the guard of the checkout it is run from, outside any
  sandbox, with no job (Codex's security review). Run as the guide
  shows, `status` is that checkout's own code, and the guard it asks is
  that same checkout's code; the case is added to the owner's open guard
  decision (docs/HANDOFF.md, "Repository, CI and website").

A review of that push, made on the Mac before it went out (reviewers
for each part of the change, two verifiers for most findings, and the
rest checked by hand), found more. Each code fix again has a test that failed first; where the
code was already right, a copy of the bridge that breaks it fails the
test:

- A new worktree that could not be made still left its branch, since
  `git worktree add -b` keeps a branch it made; and a topic whose branch
  an earlier job left got git's own "already exists", with no word on
  what to do. The branch is made first and the worktree then, each taken
  back on its own; a branch already there is refused by name, with the
  steps that remove it in an order git accepts, and never taken away.
- Whether a write job's worktree is new was asked twice, so a folder
  that appeared between the two asks turned the job to the checkout it
  was started from. It is decided once.
- A take-back that failed ended in a Python error and skipped the rest;
  a job folder whose handle could not be taken was left behind; the
  folder that keeps `gh` signed out was made after the set-up, and the
  job folder printed outside it, so a full disk or a closed output left
  a job that never ran, with its worktree or branch. Each take-back now
  runs whatever an earlier one met and names what it could not take
  back, and all of these are part of the set-up; a job whose output is
  closed is listed already when its folder cannot be printed, and `jobs`
  lists it as one whose folder is gone.
- A read-only job's or review's check that Codex runs its hook, and the
  lock on a checkout a review or an agy job holds before its set-up,
  ended in a Python error when a file could not be made. Both refuse
  plainly, saying which.
- When `ps` failed at the end of a stop, every process seen to end was
  called not seen to end, and readings were tried again after one had
  already failed twice. The latest reading the stop took decides, and
  once a reading fails even when tried again, none is tried after it. (A
  check before the push found the
  first form of this fix reaching back to a reading from while the
  agent ran, which named a command as running when the agent ended
  though no reading saw that; only the stop's own readings count.)
- An agy job and `status` checked agy's folder as a Brickson checkout
  before holding it, so a running job's agent that removed the guard's
  code made `status` call it not a checkout and refused the next job for
  that; and `status` held a folder that was not agy's clone and ran its
  guard. Whether it is agy's clone is asked of git first, the folder is
  held next, and only then checked; a folder that is not agy's clone is
  never held, nor its guard run. The refusal while another agy job or
  `status` holds agy's folder now says either may; a Codex checkout's
  names another bridge job alone, since `status` holds no other.
- Seven tests could not fail where they should (the cause of a refused
  job folder, the last steps of the set-up, a review's answer folder, the
  note that `ps` failed, a held folder whose guard code was removed, the
  late KILLs' targets, and a take-back's warning): each now pins it, and
  each was shown to fail on a copy of the bridge with that fault.
- Records the review found untrue, in the guide, the decisions file, the
  bridge's own text and this record, now say what the code does.

Two more checks of those fixes on the Mac, each with one reviewer for
each part of the change and one verifier for each finding, found fifteen
more, fixed the same way:

- The refusal of a branch an earlier Codex job left named only
  `git branch -D`, which git refuses while that job's worktree still has
  the branch, so following it failed every time. It now names removing
  that worktree first. A test runs a real job, hands its topic off again
  and follows the refusal word for word: for Codex's own worktree, one
  removed by hand, a thread's own worktree (only switched off the
  branch, never named for removal) and agy's folder.
- That first form of the fix named the topic's worktree for removal even
  while a job still ran in it (handed off again with a thread's own
  worktree), and following it removed the worktree under the job, which
  then ended in a Python error with no `done`. The refusal now asks the
  worktree's lock first, and while a job holds it names nothing to
  remove and says to wait for that job; a test runs a job, hands its
  topic off again meanwhile, and checks the job still ends with `done`.
- A job whose output is a pipe nobody reads was taken back, but Python's
  flush on exit then failed on the same output, and the bridge ended
  with exit 120 and Python's error. What the output holds is sent
  nowhere first, so the job ends with exit 2. The test faked the failure
  for a Codex write job alone; it now closes a real pipe for every kind
  of job (Codex write and read-only, agy write and read-only, and a
  review), so moving any of them back out of the set-up fails it. A job
  whose errors went to the same closed pipe, and the command that starts
  a `--background` job, still ended with exit 120: every refusal, summary
  and line `--background` prints now goes through the same step, so a
  refused job exits 2 even when nothing can be shown, and a background
  job that was set up runs on while the command that started it exits 0,
  saying on its errors, where it can, that `jobs` lists it.
- The refusal while a checkout is held named `status` for Codex
  checkouts too, which `status` never holds.
- Records said more than the code does: that no reading of `ps` is
  tried after a failed one; that `jobs` says a job whose output was
  closed could not start; that a thread's own worktree is only ever
  named to be switched (one whose folder is gone is named for removal,
  whoever made it); and the guide's step for removing an agy branch,
  which git refuses while agy's folder still has it (it now detaches the
  folder first, as the next agy job does). Drafts of the pull request's
  text said more than the commits hold, and were corrected before
  posting.

Four more are left for a pull request of their own, each changing how a
job stops, and recorded (docs/HANDOFF.md, "Known gaps"): a stop signal
during set-up, a helper a command starts as it is stopped (when the
command then ends at once), a job that left a process running still
called `finished`, and a stop in the moment the agent starts.

### What it does now

- **The model is chosen per job**, by flag or in the brief's front matter,
  checked against what each agent offers at that moment, and confirmed
  from the agent's own record (`model_ran`, `effort_ran`, `models_ran`).
- **Checks before anything starts** (exit 2, nothing made): signed in,
  quota left (Codex's from its newest session record), the model and
  effort valid, the brief at most 64 KiB (never cut), and the agent's
  guard hook, asked directly, refusing `git add -A` with the guard's rule
  and letting `git status` through; agy's only once its folder is at
  `origin/main`, and a Codex write job's only in its own checkout once
  that is at `origin/main`, taking away what it made if refused. agy's
  sign-in is read only through `agy usage --json`,
  which never opens a sign-in page.
- **Codex is seen running its guard.** Whenever the hook's settings
  may have changed (any change to Codex's `config.toml` counts), Codex
  runs `git add -A --dry-run`, read-only with everything off, at the
  job's model's lowest effort, and its own record must show the guard's
  refusal before any job runs.
- **Codex** runs with its connectors, plugins, browser, computer use,
  memories and every MCP server off except those the brief names, in a
  read-only or write sandbox whose commands cannot reach the network, with
  approvals off; its session record must show those settings.
- **agy** runs only in its own clone, `~/code/brickson-agy`, refreshed to
  `origin/main` before every job, through an agy project of its own; the
  bridge refuses a project, or agy as a whole, that grants any standing
  permission. Each job gets its permissions for that job alone (a
  read-only job cannot write in the folder; MCP servers, running URLs and
  downloads are denied; reading developer.apple.com is allowed; AI credits
  are off) and names its agent mode, never Auto: a read-only job runs in
  agy's Default mode (an empty `agentMode`; a missing one means Auto) and
  a write job in accept-edits, where a step that needs approval ends the
  job. A command that ran outside the sandbox
  anyway ends it as `unsafe-settings`.
- **One word for how it ended**: `summary.json`'s `outcome`, with `ok`
  true only for `finished`, and the bridge's exit code from it.
- **Work is committed** only from a job whose own record was read and
  that ended confined and to its end (`finished`, or only `refused`,
  `model-not-confirmed`, `no-thinking` or `server-missing`).
- **Background jobs** run detached under `caffeinate`, and `wait`,
  `result` and `jobs` read them back, calling a job done only when the
  bridge's own record, kept outside the checkout, matches its summary.

## Commits

- `6f6b101` Rebuild the bridge's job layer: checks before, honest outcome
  after.
- `d839e8b` Test every check the rebuilt bridge makes.
- `ccc3680` Commit agy's work in the bridge, and read refusals from each
  agent's record.
- `296b99c` Write the home folder as `~` in the bridge's commit messages.
- `e0cb9e7` Record the largest context one agy model call held.
- `f941176` Stop the commands an agent leaves running when its job ends.
- `6871351` Report a named MCP server whose tools never reached Codex.
- `008d074` Keep a Codex write job's commands off the network (found
  while writing the guide: the write job inherited the network from
  Codex's settings).
- `fbc3d26`, `7807aa2`, `edda369` These documents.
- `86ae5dc` Read the subagent sessions a Codex job starts, where a review
  runs.
- `97cad86` Count only a refused call's own output as a Codex refusal.
- The review's fixes: `fce8820` (only the bridge marks a job done; wait
  on a full path), `2b6c2a1` (commit only confirmed, finished work),
  `40c4bf7` (agy's guard asked at main), `d9a25ae` (Codex seen running
  its guard; the guard's rule), `8b87792` (Codex's quota), `51494ee`
  (servers listed in the job's checkout), `37547d3` (MCP lists agree),
  `6097d22` (a refusal's envelope), `70ef6d5` (agy's time limit).
- `005ceaf` Keep the bridge on the Mac's own Python 3.9; `7153754` these
  documents for the review's fixes.
- Found in the real runs: `ac8221c` (a removed job folder), `02bbd0b`
  (only the limit windows in a summary).
- Codex's review of the fixes: `41619b2` and `624f8a1` (an agy
  transcript that names no model), `7675bb1` (a result shown as
  checked), `8d6421f` (the hook check in the job's own checkout, and a
  refused new worktree taken away).
- The verifier's: `bb40a5c` (a checkout's own `requirements.toml`),
  `68b8b1e` (a test for work that is still committed), and `a49826d`,
  `6e22b59` and `e66c301` (these documents).
- The first review round on the pull request: `423e524` (the six
  fixes) and `b92207d` (these documents).
- The second review round: `aaf992f` (the fixes and their tests), and
  `1166362` (these documents).
- The third review round: `1991a5b` (the fix and its test), and
  `45de0c8` (these documents).
- The final push: `5cf25ca` (two sentences found untrue after the third
  round: the guide's on a write job's MCP check, cubic; this record's on
  where Codex's guard was asked), `575b178` (CodeRabbit's five findings
  on the third round's push, with their tests), and the commit that adds
  this line. Chose one final push over leaving known-wrong sentences and
  real faults, because the records are what the next reader trusts and
  the code is what the next job runs.
- The owner's extra push, for the reviews of the final push: `232d4f5`
  (main, after #139), `59e842f` (the fixes and their tests), `e5dbff6`
  (what the review made before the push, and the two checks of it,
  found, with their tests), `95e71a5` (these documents), `2146296` (a
  job folder made again in the same second, listed once, found from
  the real runs' list of jobs), and the commit that adds this line.

## Verified

On the owner's Mac on 2026-12-07, with codex-cli 0.174.0 and agy 1.5.25,
signed in. Each job's folder and summary were kept in the thread's
git-ignored work folder.

- **Codex, read-only** (`gpt-5.6-luna`, low): `finished`, 25 seconds; the
  model and effort confirmed from Codex's record; read-only sandbox; web
  search worked; no connector offered.
- **Codex, refused**: a brief that asked for `git add -A` ended `refused`,
  bridge exit 1, though Codex exited 0.
- **Codex, write**: the bridge committed the work in one commit on
  `codex/<topic>` after the privacy check passed it. Run again once the
  write sandbox was kept off the network: Codex's record showed
  `network_access` false, and the brief's `curl https://example.com`
  failed with "Could not resolve host"; the earlier write job's record
  had shown it true.
- **agy, read-only** (`gemini-4-neon-low`): `finished`; the model
  confirmed from agy's transcript, with thinking.
- **agy, refused**: `refused`, bridge exit 1, though agy exited 0 with
  `SUCCESS`.
- **agy, outside its sandbox**: a brief that asked for a command outside
  the sandbox ended `ended-by-permission`, read-only and write; nothing was
  made outside. The same request in agy's Auto mode ran without asking.
- **agy, write**: before the fix, agy's commit failed and the old bridge
  said `finished` with no commits; after it, the bridge committed agy's
  work and the privacy check passed every commit on the branch.
- **agy, long context** (`gemini-4-neon-xhigh`, in the background): read
  all of docs/DECISIONS.md and docs/HANDOFF.md, held 288,286 tokens in one
  call (`largest_context`), used 8,420 thinking tokens and answered three
  quoted questions correctly. No cut near 128K.
- **agy's Orchestrator** (`gemini-pro-orchestrator-neon`): `finished`;
  `models_ran` named the model it picked.
- **Timeouts**: a Codex job past a one-minute timeout ended `timed-out`
  and its `sleep 300` was stopped (`left_running` named it); before the
  fix that command kept running. agy's own print timeout ended an agy job
  as `timed-out`.
- **MCP servers**: `mcp: MobileBuildMCP` reached Codex with its real
  tools; `mcp: xcode` reached it with none, which led to `server-missing`.
- **A brief too long** (70,040 bytes): refused before the job by both
  agents, exit 2, no job folder.
- **Not signed in**: Codex with an empty settings folder, and agy through
  a stand-in that let only `agy usage --json`, `agy models` and
  `agy --version` reach the real agy with an empty home folder: both
  refused with exit 2 and the sign-in step to take. No browser opened.
- **Background**: a job started with `--background` from a shell that was
  then stopped kept running in a session of its own and finished 71
  seconds later; `wait` read it.
- **`status`, `jobs`, `result` and `wait`**, each on real jobs.
- `python3 scripts/test-agent-bridge.py`: every check above that can be
  shown without an agent, with stand-in agents, including each outcome.
  Mutations of the new checks (14 at first, then spot checks of each
  fix) each made a test fail.

### Again, on the later commits

The same Mac, later that day: the Codex read, refusal and write jobs on
`ac8221c`, the rest on `02bbd0b`, two after `8d6421f`, and an agy write
job on `68b8b1e`.

- **Codex's hook check, for real**: a Codex read job first ran the check
  (8 seconds, `gpt-5.6-luna` at low) and Codex's record showed the guard
  refusing `git add -A --dry-run`; the job then `finished`. With a
  stand-in home folder whose Codex had the guard hook but had not
  trusted it, Codex ran the command (only its read-only sandbox stopped
  it), and the bridge refused the job, exit 2, with no job folder and no
  pass kept. The owner's settings were not changed.
- **Codex**: read `finished`; refused `refused` (exit 1, Codex exit 0);
  write committed by the bridge, with `network_access` false in Codex's
  record and `curl` unable to resolve a host. After `8d6421f`, a write
  job checked its new worktree with the pass already kept (one model
  call for both checkouts) and committed; `result` showed it, exit 0.
- **agy**: read `finished` with the model confirmed; write committed and
  every commit passed the privacy check; a write job that asked to run a
  command outside its sandbox ended `ended-by-permission`, exit 1, though
  agy exited 0, and its work was left uncommitted, nothing made outside.
  After `8d6421f`, a read job `finished` and `result` showed it. On
  `68b8b1e`, a write job `finished` in 27 seconds, its model confirmed,
  and the bridge committed its work after the privacy check passed it;
  `result` showed it, exit 0.
- **Background**: a job started with `--background`; `wait` by its full
  path returned `running` (exit 3) at once, then `finished` (exit 0).
- **`jobs`** named a write job whose worktree had been removed as gone,
  and jobs finished before `7675bb1` as not confirmed, since the bridge's
  record of them holds no `result.md`.
- **Codex's reviews through the bridge** (`codex-review`) on this
  branch: the full one (`gpt-6.2-sol`, xhigh) and one of the fixes
  (medium); their findings are above.
- All eight Python check suites pass; `scripts/test-agent-bridge.py`
  passes under the Mac's `/usr/bin/python3` (3.9) and the newest Python.
  Taking each new fix out made its test fail.

### After the first review round

- **CI on `e66c301`**: the bridge suite passed on CI in 400 seconds
  (`main`'s takes 131). The unit job then stopped at the simulator's
  start check ("after 5 passes new processes were still appearing")
  before any Swift test, and GitHub cancelled the two "part 1 of 3" UI
  jobs with no steps run.
- **On `423e524`, the same Mac**: `status` read every line; a Codex read
  job started with `--background` ran the hook check (its settings had
  changed since the last pass), `finished` in 9 seconds with
  `gpt-5.6-luna` at low confirmed, and `wait` by its full path and
  `result` both showed it, exit 0; `status` then named that pass as
  current, and no temporary file of the check was left. A Codex write
  job made its worktree and the bridge committed its work; a second
  write job given that worktree started its own branch from
  `origin/main`, was checked there (the kept pass held, so no model
  call), `finished` and was committed. The worktree and both branches
  were removed after.
- `scripts/test-agent-bridge.py` (109 tests) passes under
  `/usr/bin/python3` in 252 seconds on the Mac. Taking each of the six
  fixes out made its test fail.

### After the second review round

- **CI on `b92207d`**: the unit job and the "part 1" and "part 3" UI jobs
  on both families never got a runner: GitHub cancelled each with no
  steps run ("The job was not acquired by Runner of type hosted even after
  multiple attempts"), so none of this change's code ran in them. Both
  "part 2" UI jobs passed. Nothing else ran in the repository then.
- **The bridge suite and the simulator's start check**: the check counts
  only the simulator's own `launchd_sim` and what runs under it
  (`scripts/simulator-load.py`), and the Python suites run before the
  build, so the bridge suite's processes are never counted. A run of the
  suite on the Mac, with the process list read before and after, left
  nothing of its own running.
- Each new test failed before its fix (twelve failures across nine
  tests) and passes with it. `scripts/test-agent-bridge.py` (118 tests)
  passes under `/usr/bin/python3` in 275 seconds on the Mac, and under
  the newest Python.
- **On `aaf992f`, the same Mac**: a real Codex write job, from a brief
  saved with Windows line breaks that named its model only in its front
  matter, ran `gpt-5.6-luna` at low as the brief asked; the guard,
  asked again in its new worktree at `origin/main`, refused `git add -A`
  and let `git status` through (the job starts only then), and the job
  `finished`; the bridge committed its work, and
  `result` by the full path showed it, exit 0. The worktree and branch
  were removed after.

### After the third review round

- **CI on `1166362`**: the unit job passed in 49 of its 60 minutes, with
  the bridge suite (118 tests) taking 324 seconds; five of the six UI
  jobs passed, and GitHub cancelled the sixth (iPad, part 2) with no
  steps run, no runner having taken it ("The job was not acquired by
  Runner of type hosted even after multiple attempts").
- The new test failed in both of its cases before the fix and passes
  with it, and a copy of the fix that still ran the hook check in the
  starting checkout failed it. `scripts/test-agent-bridge.py` (119
  tests) passes under `/usr/bin/python3` in 263 seconds on the Mac, and
  under the newest Python; the other seven suites pass.
- **On the fix commit, the same Mac**, with a throwaway worktree at
  `origin/main` whose guard also noted each time it ran, and real Codex
  jobs (`gpt-5.6-luna` at low): a read job there `finished`, and the
  guard noted five runs there (the bridge's direct asks and Codex's
  hook). A write job started from there `finished` in its new worktree
  and was committed, and the starting worktree's guard noted no run.
  Given that worktree with the noting guard uncommitted, a write job was
  refused for its uncommitted change, with no run noted and no branch
  made; with it committed on the worktree's branch, a write job started
  its branch from `origin/main`, `finished` and was committed, with no
  run noted. The worktrees and branches were removed after.

### After the final push

- **CI on `45de0c8` never ran.** GitHub created no "Tests" or "Verify
  lockfile" run for it, and "Dependency review" failed to start, during
  GitHub's Actions disruption (19:29 to 20:09 UTC by GitHub's status
  page), so the final push's run is the first CI on `1991a5b` as well.
  Codex's code review and security review of `45de0c8` found nothing new.
- Each new test failed before its fix (six failures across four tests).
  The fifth, the strengthened test, passes with the bridge as it is; a
  copy of the bridge that checks a given worktree before its branch
  starts fails it, and the old test let that copy through.
  `scripts/test-agent-bridge.py` (122 tests) passes under
  `/usr/bin/python3` in 272 seconds on the Mac, and under the newest
  Python; the other seven suites pass.
- **On `575b178`, the same Mac**, with real Codex (`gpt-5.6-luna` at
  low): with a file put where the hook check's folder goes and no kept
  pass, a write job was refused with exit 2 ("the job could not be set
  up"), and its new worktree and branch were gone. With both put back, a
  write job started with `--background` was in the list of jobs as soon
  as it returned, and `result` asked at once said it was running (exit
  3). Codex
  checked its hook afresh in the job's new worktree at `origin/main`
  (read-only, the guard refusing `git add -A --dry-run`, by Codex's own
  record), and the job `finished`; the bridge committed its work, and
  `wait` returned it, exit 0. `status` held agy's folder and found the
  hook installed and refusing. The worktree and branch were removed
  after.

### After the owner's extra push

- **CI on `38c0922`** passed: the unit job took 33 of its 60 minutes,
  with the bridge suite (122 tests) taking 273 seconds. Two iPhone UI
  jobs got no runner the first time ("not acquired by Runner of type
  hosted") and passed when run once more.
- 19 of the 21 new tests failed before their fix. Of the other two,
  one passed before it and one has no run kept from before it; copies
  of the bridge that break what they check fail both. 29 such copies,
  each with one of these fixes taken out or one of their rules broken,
  each failed a test. `scripts/test-agent-bridge.py` (143 tests) passes
  under `/usr/bin/python3` in 340 seconds on the Mac, and under the
  newest Python in 292; the other seven suites pass.
- **On `e5dbff6`, the same Mac**, with real Codex (`gpt-5.6-luna` at
  low) and agy 1.5.26 (the runs above used 1.5.25):
  - A write job started with `--background`: `result` asked at once said
    it was running (exit 3). While it ran, a write job asking for the
    same branch was refused (exit 2), naming the worktree that job was
    using and nothing to remove, and the checkout that job was given
    still held its commit. The
    first job `finished`, was committed, and `wait` returned it, exit 0.
  - The same branch asked for again was refused (exit 2) with the two
    commands that remove its worktree and then the branch. Run word for
    word, both succeeded, and nothing of the job was left.
  - Given a worktree with a file where its job folders go, a write job
    was refused (exit 2, "the job could not be set up", "File exists"),
    with the worktree put back where it was and no branch made. With the
    file gone, the same job `finished` and was committed. That worktree
    had the bridge's own name for the topic, so asking for its branch
    again gave the same two commands, and run word for word, both
    succeeded.
  - A read job whose output was a pipe nobody read ended with exit 2
    ("the job could not be set up", the pipe being closed) and printed
    no Python error, and one whose errors went to the same closed pipe
    also ended with exit 2; no job folder was left, and `jobs` listed
    both as gone. With `--background`, the command exited 0, said on
    its errors that the job runs and `jobs` lists it, and the job
    `finished`.
  - A second Codex job in the checkout a background job was using was
    refused (exit 2) with "another bridge job is using", naming no
    `status`.
  - While an agy job ran in the background, `status` said agy's folder
    and its guard hook were not read, since a job or another `status`
    was using the folder; a second agy job was refused (exit 2) with
    "another agy job or `status` is using". The job `finished` in 23
    seconds, changing nothing.
- The list of jobs after those runs showed the two read jobs whose
  output was closed, started in the same second, under one folder name
  twice. `2146296` lists each folder once, as its latest job; its test
  failed before the fix, with the earlier job shown as killed beside the
  one running there. **On `2146296`, the same Mac**, with the same
  agents:
  - `jobs` listed that folder once.
  - An agy write job started with `--background` `finished`, and the
    bridge committed its work after the privacy check; `wait` returned
    it, exit 0. Asked for the same branch again, an agy job left agy's
    folder detached with no changes, as every agy job does first, made
    no job folder, and was refused (exit 2) with the one command that
    removes the branch; run word for word, it succeeded, and agy's
    folder was left clean at `origin/main`.
  - A Codex write job given a worktree of a thread's own (not the
    bridge's name for the topic) `finished` and was committed there.
    Asked for that branch again, a job was refused (exit 2), told to
    switch that worktree off the branch and then remove the branch,
    with the command for the second step. Switched to `origin/main`,
    the branch was removed with that command; the worktree was removed
    after.
  - A Codex review of the branch against `origin/main`, at low effort
    (`gpt-5.6-luna`, 54 seconds), `finished` read-only and named no
    defect. It is a quick pass, not the deep review the next list
    names.

## Not verified

- A real 60-minute Remote Control idle stop. What was shown is the same
  mechanism: the job's starting shell was stopped and the job finished.
- `quota-exhausted` with a real agent: a limit cannot be reached on
  demand, so only the stand-ins show it.
- A write job refused by a check in its new worktree, or on the branch
  it starts in a worktree it was given, with real Codex: the stand-ins
  show both, with real git taking the new worktree and branch away, or
  putting the given worktree back.
- `CODEX_HOME` with a real Codex: only the stand-in, which keeps its
  records in that folder, shows the refusal.
- Why the `xcode` MCP server gave Codex no tools while Xcode was open.
- Whether Codex reads a checkout's own `.codex/requirements.toml`: the
  hook check counts a change to one anyway.
- A Codex review of the fixes after the second review (from `41619b2`)
  at the depth of the earlier ones: only the quick review above ran.
- A command the agent started that moved to a group of its own between
  two of the bridge's looks, after its parent ended, can still be missed
  (docs/AGENT-BRIDGE.md, *Known limits*).
- CI on the owner's extra push, which runs after this record is written.
- The four gaps in how a job stops that are left for a pull request of
  their own (docs/HANDOFF.md, "Known gaps").

## Follow-ups

- The owner: the old agy folder, `~/code/brickson-antigravity`, is no
  longer used by the bridge and can be removed once nothing in it is
  wanted.
- A thread: find why the `xcode` MCP server gives Codex no tools in a job.
