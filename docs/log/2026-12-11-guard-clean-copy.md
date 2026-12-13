# Codex's bridge jobs run the guard from a clean copy

*2026-12-11. Pull request #146 (`claude/project-thread-9ov2jl`). Claude,
in a thread on the owner's Mac, after #142 merged.*

## What changed and why

Three pieces of work, in one pull request as the owner asked: the six
gaps CodeRabbit found in #142's last push, the guard's wrong refusals,
and the guard that Codex's bridge jobs run, taken from a clean copy no
job can write to (the owner's choice of 2026-12-08; Codex's security
review, on #140). The plan for the bridge's later stages is written
down too, with nothing of it built.

### The guard from a clean copy

Codex's hook runs the guard outside Codex's sandbox, and the guard's
code lived in the checkout the job worked in, where a Codex write job
can write (Codex keeps `.git`, `.agents` and `.codex` read-only, not
`.claude/`). A job that changed that code would have been judged by its
own change for the rest of the job, and the change could be committed
with its work. Now (docs/DECISIONS.md, "The guard from a clean copy"):

- **A clean copy for each job.** Before every Codex job, the bridge
  copies the guard's code (`.claude/hooks/guard.py` and the
  `privacy-check.py` it loads) from `origin/main`, never from the branch
  or files the job works in, into a read-only folder of its own outside
  every checkout, and registers it for the checkout. `status` does the
  same for the moment it asks the guard.
- **The adapter runs the registered copy.** The guard adapter Codex's
  hook runs looks for a registration first, before the checkout's own
  guard, so a job that deletes or moves that guard cannot switch it
  off. A registration it cannot follow refuses every call.
- **The folder Codex was started in chooses the guard.** The adapter
  chose the guard from the folder a call names, which is the folder a
  command runs in, and so the agent's choice. It now uses the folder
  Codex was started in, where Codex runs the hook. This was found while
  building the copy, by asking the adapter directly, not with a real
  job. A session started outside every Brickson checkout has each call
  whose folder, as Codex gives it, is in one judged by a copy the bridge
  keeps for that (*Codex sessions started outside Brickson*, below).
- **The guard runs isolated** (`python3 -I`), for Codex and agy alike,
  so a module left beside it never loads in the standard library's
  place.
- **Checked before, read back after.** Before the job, the bridge asks
  the adapter which guard it would run for a call in the checkout and
  for one naming another folder made to look like a checkout, then asks
  the guard through that second call, before it asks through a call in
  the checkout itself, which may hold a thread's own guard code: both
  must be the copy, and the other folder's code must never run. After a
  write job it puts back the checkout's guard code (as it already did
  for agy) and clears the bytecode caches beside it; after a read job
  or a review it leaves both as they are, since a change there may be a
  thread's own (it clears the caches only where Codex's record does not
  show the read-only sandbox the job was given, and settles the
  registration only once it has read that record). It then checks the
  copy is unchanged, and removes
  the registration, keeping it while something the job started may
  still run, while the guard's code or a cache beside it could not be
  put right, while a change to that code a read job or a review left is
  unread, or when one was there before the job, whose reason the job
  cannot tell has passed. The guard checks and Codex's hook check now run inside the
  job's set-up, after the copy is registered, for every kind of Codex
  job: before, they ran the checkout's own code.
- **Nothing that runs outside the sandbox is committed.** A Codex or agy
  job of any kind that changes anything in `.claude/hooks/`,
  `.githooks/`, `.codex/` or `.agents/`, or Claude Code's settings
  files, ends `guard-changed`, with nothing of a write job committed; a
  thread can still make such a change after reading what the job
  proposes. git ignores `.agents/` and `.claude/settings.local.json`, so
  the bridge reads those files itself, with their permissions, before
  and after every job, read jobs and reviews too, as well as asking git after a write job, and
  its commit step refuses to stage one whatever was read before it.
  Such a file left in agy's folder does not yet hold the next agy job
  back (*Known limits* in docs/AGENT-BRIDGE.md).
- **Where a job's sandbox may write.** Every Codex job now passes
  `sandbox_workspace_write.writable_roots=[]`, so Codex's own settings
  cannot add folders its sandbox may write. After the job, the bridge
  reads where each turn's sandbox let commands write from Codex's
  record: one that could write the copy's folder, by any spelling of
  its name, ends the job `unsafe-settings`, and a write job whose record
  does not say is not committed.
- **The adapter's source is in the repository**, at
  `scripts/agent-hooks/brickson_guard_adapter.py`, first exactly as
  installed on the owner's Mac (3174159), then changed, so every change
  to it is reviewed and tested in CI. Installing it stays the owner's
  step (docs/AGENT-BRIDGE.md, "Installing the guard adapter"); until it
  is installed, every Codex job is refused before it starts.

Codex's own review of this branch, before it opened, found six things
to put right, all done here: the copy was taken from the commit the job
started at, which for a read job or a review is a branch's, not
`origin/main`'s; a read job put back a guard edit a thread made while it
ran; a registration was taken away when a cache beside the guard could
not be removed, or when an earlier job's was there before; two jobs
making the same copy at once could remove it under each other, and a
copy in use for days could be pruned; and a change to a file's
permissions alone was not seen.

Its second review found six more. Five are done here: the bridge's own
git now runs with git's replacement objects off, so the copy always
holds what `origin/main` names; a read job or a review that leaves the
guard's code changed keeps the copy registered until a thread has read
the change; a job refused because Codex's hook check may have left
something running keeps its registration, and says so with the command
that removes it; the check of where a job's sandbox may write compares
folders by what they are on disk as well as by name, since macOS's file
system does not tell capitals apart; and a read job or a review leaves
a thread's bytecode caches alone. The sixth asks how far the guard's
narrowed refusal of `.*` (below) should go, which is the owner's to
decide: the owner kept the narrowing, with checks for what it freed
beyond the folder a command runs in (*The guard's wrong refusals*).

Its third review found five. Three are done here: every turn of Codex's
record counts, a subagent's too, not only the first, so a read job
whose later turn could write is not taken for read-only; a write job
whose sandbox would write where the copies are kept, or whose `$TMPDIR`
is not set, is refused before anything is made for it; and agy's
adapter never loads a module from its own folder, which an agy job can
write (below). That last one is older than this pull request, but it is
of the same kind, and the owner installs this pull request's adapter
anyway. The other two go to the bridge's next pull
request: the adapter knowing a registered checkout by its registration
as well as by its guard, and the bridge reading the hook folders
without following a link anywhere in their path.

### Codex sessions started outside Brickson

This pull request first refused a call whose folder is a Brickson
checkout from a Codex session started outside every one, since the
adapter no longer runs the guard code of the folder a call names. The owner would then
have had to start Codex inside the checkout to work there, a workaround
for the bridge's sake, so that is reversed. Such a call is now judged by
the clean copy of `origin/main`'s guard that the bridge keeps for these
sessions, which it makes again and notes on every Codex job and every
`status` run. `status` asks the installed adapter,
from a folder outside every checkout, which guard such a call gets, and
says when it is not that copy. With no copy kept (a Mac where the bridge
has never run, or whose cache was cleared), the call is refused, and the
refusal says to run `python3 ~/code/brickson/scripts/agent-bridge.py
status` in Terminal, and which of its lines shows it worked. The adapter only reads which copy to run and
never makes one; docs/DECISIONS.md, "The guard from a clean copy", says
why.

This pull request also first changed agy's hook line to run the adapter
isolated (`python3 -I`), for the third review's finding. That is
reversed too, so nothing in agy's folder changes: the adapter takes its
own folder off Python's search path before it imports anything, however
its hook line runs it, and before the bridge runs agy's adapter it runs
the same file from a folder of its own, beside a stand-in for each
module it imports, and refuses the job while any of them loads, as it
would from an adapter older than this pull request's.

This covers the Codex jobs the bridge starts. A Codex session started
by hand in a Brickson folder, and agy's hook, still run the guard code
of their own folder:
moving them to a clean copy is the bridge's next pull request, after #143
and #145 merge (docs/HANDOFF.md, *Next steps, in order*).

### Codex's fourth review

Codex's fourth review, on the code above, found that the copy kept for
sessions started outside Brickson came from `origin/main` in whatever
checkout a job or `status` ran in, which could be a worktree of another
clone, a fork's say: that clone's guard would then judge every such
session on the Mac, and a job run there would run that guard too. Every
copy, a job's included, is now taken from `origin/main` in the owner's
own clone, `~/code/brickson`, which the bridge first checks is the
folder that name gives, reached without a link, a Brickson checkout, a
repository of its own and a clone of the public repository. `status`
fetches `main` there first, within 20 seconds, and when it cannot, says
so and makes the copies from `main` as last fetched, so it works
offline; the fetch moves only `origin/main` there, never the owner's
branch or files. `status` now makes the copy and asks the adapter from
any folder, so the command the refusal names works from the home folder
or the owner's own checkout, and a copy that went is made again before
anything says it works; the refusal names that command with its full
path and the line of `status` that shows it worked. Its last finding: a
file that only begins like one that runs outside the sandbox, such as
`.claude/settings.json.example`, stopped a write job's work being
committed; files now count by their exact names, and a folder by its
name or as the folder a file sits in. Its other finding, on the guard's
`.*` narrowing, is the owner's decision (above).

### Codex's fifth review

The last review, on the code above, before this pull request opened.
The bridge checks the origin the owner's clone names, not the address
git would fetch from after a rewrite in git's settings; that is kept,
and docs/DECISIONS.md, "The guard from a clean copy", says why. A
command from a Codex session started outside Brickson, run in a job's
worktree whose guard file the job has removed, is not checked, as on
`main` (the installed adapter and this one answer it alike): the
adapter knowing a checkout by its registration stays with the bridge's
next pull request, as after the third review. The `.*` narrowing went
to the owner, who kept it with checks for what it freed (*The guard's
wrong refusals*); those checks came after this review. And the bridge's tests failed on a machine
whose temporary folder is `/tmp` (on Linux, say), where every write
sandbox may write, so the bridge rightly refused to keep its copy in the
made-up home there: the tests now make that home in `/var/tmp` when the
temporary folder is `/tmp`, and nothing in the bridge changed.

### Codex's sixth review

After the owner's checks on `.*`, a sixth review found nothing in them,
and three things in the code before them. A command from a Codex session
started outside Brickson that moves into a Brickson folder itself (a
`cd` inside the command) is not checked: the adapter goes by the folder
Codex gives a call, as the adapter installed before this pull request
did, and this record, and `status`'s line for such sessions, said
their commands in a Brickson folder were checked. Following such a move
changes the adapter, which the bridge's next pull request changes
anyway, so the adapter stays as installed, every sentence and that
line now say what is checked (3e654fd for the line), and the gap is that
pull request's first item (docs/DECISIONS.md, "The guard from a clean
copy"). A Codex record whose approval policy is an object (a granular
policy, which Codex's schema allows) ended the job with no summary, as
the bridge told each turn's settings apart with a set; they are now told
apart by their JSON text, and the job ends `unsafe-settings` (e858ed3).
And a stopped check's group, waited for until it is gone, would hold
that wait forever where nothing reaps its ended members, as in some
Linux containers; the bridge runs only on the Mac, where launchd reaps
them, so that is recorded and left (docs/DECISIONS.md, "The agent
bridge", *Stopping names only what a signal reached*).

### The six gaps from #142's last review

- **A stop while output waits.** A stop that came while `status`, or a
  job printing its folder, waited to write to an output nobody read
  waited with it, and `status` kept agy's folder meanwhile. Lines are now
  written a little at a time, each once the output has room, and once a
  stop is noted an output with no room ends the line (bf4156d).
- **The whole group after KILL.** The take-back after a stopped check
  waited for the check, not the rest of its group. It now waits until
  the group is seen gone, with no time limit, sending KILL again each
  time the group is seen left (20dddc9).
- **A git that may fetch on demand.** Only a git with the fixes of git's
  April 2024 security releases obeys `GIT_NO_LAZY_FETCH` on every path.
  The bridge now tests the git it runs, once a run, in a throwaway
  partial clone, and refuses each step no stop cuts short in a partial
  clone when that git was not seen to refuse (db92397), counting a
  `remote.<name>.partialCloneFilter` as git does (9898fc2). The test
  reads what git does, not its version: the refusal git added is in
  some point releases and missing from others.
- **The fetch test's clean-up** now ends its stand-ins whatever fails
  (8d77550).
- **`left-running`** is said to apply only when no outcome ranked before
  it applies, in the decision, the guide and #142's record (bd7463b).
- **#142's record** names its pull request in its header (bd7463b).

### The guard's wrong refusals

The guard refused three kinds of harmless commands (71b32c1):

- **A here-document after a quoted word that spans lines** crashed the
  guard with a Python error: it read the line that starts the
  here-document on its own, and that line closes a quote opened lines
  before it. It now reads that line with the lines its quote opened on.
  A shell given such a here-document (`bash -s "` and so on) stays
  refused, as one the guard cannot inspect.
- **A quoted command substitution whose command quotes a word**
  (`echo "left: $(ps -A | grep "a b" | wc -l)"`) was split at the space
  and refused as unreadable. It is now kept whole, as an unquoted one
  already was, and the command inside is checked.
- **A regular expression's `.*`** was taken for a glob of the folder
  that holds the private list wherever it ran (in `grep`, `sed`, Python
  and prose). Such a glob, alone at the start of a relative word,
  matches only the names in the folder it is used in, so it is now
  refused wherever a part of the command runs near a config folder or
  in a folder the guard cannot tell, and allowed elsewhere. Every glob
  with a folder after it, and every word that names `.config` itself,
  stays refused. While writing this record, the guard on `main` refused
  three more commands of this kind.

  Codex's second review found what this freed beyond the folder a
  command runs in: code that moves itself to another folder before it
  globs (`os.chdir` in Python, and the same in Ruby and Perl). Trying
  the guard on such commands found a second kind: a word that hands a
  program the home folder to search (`find ~ -name '.*'`,
  `rg -g '.*' word ~`). The owner kept the narrowing with a check for
  both (*Owner's call, 2026-12-11*, docs/DECISIONS.md, "Personal
  details stay out of the repository"): where code an interpreter, or
  since the first review round another program that runs code (awk,
  php, lua, make, GNU sed's `e`), runs in the command holds a word that
  moves it, or a program it starts, to another folder (`chdir`, a
  shell's `cd`, or a folder it gives a call) or names the home folder
  (`expanduser`, the word `HOME` on its own in the code, and the like),
  or a word names the home folder, a folder above it or a config
  folder, the glob is judged by its text again, as before.
  Words count by their case, so the app's Home screen and a CD are
  text. Code the guard is not shown (a script's file, a pipe) cannot
  be judged, so since the first review round a command that hands such
  code the glob as a word of its own (`python3 names.py '.*'`,
  `./lister '.*'`), or reads its code from a pipe while it holds the
  glob, is refused as before; a script given text that holds `.*` in a
  here-document, such as `privacy-check.py --text -`, still runs. Three stricter
  designs were measured on a set of real commands and set aside, as
  each would refuse again commands the narrowing freed:
  judging all such code (45 of them), every word the guard cannot
  place (41), and any mention of a home or a tilde in code (16).

What stays refused on purpose: writing a file and publishing or
committing it in one command; a push or a published file after a `;`
that follows a `cd`; a `cd` to a folder the shell computes; a shell
script read from a file; a gh extension; and prose that names `.config`
itself.

### The first review round

The reviews of the opened pull request, a measurement of agy and the
verifier found six things. Each is fixed here with tests that failed
first, or, where only a test was missing, with tests that a breakage
of the code makes fail, except two changes to the adapter, which wait
for the bridge's next pull request so the owner installs the adapter
once.

- **agy write jobs are paused.** agy runs a command when its hook is
  missing or fails: on agy 1.5.29 a hook that exits with an error,
  cannot be found, runs past its timeout or answers with something that
  is not JSON lets the command run, and only an answer that refuses
  stops it (agy 1.5.3 refused in each of those cases on 2026-11-08, as
  [that day's record](2026-11-08-codex-antigravity-setup.md) says; the
  later measurement is recorded here, not there).
  Through the installed adapter, a guard that exits with an error,
  answers with something unreadable, answers "ask" or hangs is still
  refused, each with the adapter's reason. But a write job's sandbox
  lets agy write its hook folder: with the bridge's write-job settings
  a session that removed agy's hook folder then ran a command the guard
  refuses, while with read-job settings the sandbox stopped the removal
  and the next command was refused. The bridge now refuses every agy
  write job before it makes anything (docs/AGENT-BRIDGE.md, "agy write
  jobs are paused"); the tests run every agy write case through a copy
  of the bridge with only that switch changed.
- **Every commit a write job makes is read** (Greptile and cubic). A
  write job could commit a change to a file that runs outside the
  sandbox and then put it back: in a later commit, on a side branch a
  merge takes nothing from, or in one merge commit and then another.
  The files and the branch's last tree are then as they began. The
  bridge now reads every commit the job added, each merge against each
  of its parents, and holds such a job `guard-changed`, as it already
  did for the guard's own code.
- **The guard's check on `.*` looks further** (Copilot, Codex and
  cubic). Besides the interpreters' code, it now judges by its text the
  code that awk, php, lua, make and similar programs run, and GNU sed's
  command that runs a shell command; it sees more ways code names the
  `HOME` variable (below, *What the verifier found*); and where a
  command holds `.*` alone it refuses,
  as `main` does, a command that hands it to code the guard cannot read:
  a script or a program run from its file and given the glob as a word
  of its own, or code read from a pipe. Reading a program's options by
  a list of the ones that load code left one spelling or another out,
  so the guard now reads the options of sed, awk and the script runners
  the way each program does, and lets the glob through only where it
  knows every option as one that loads no code; any other counts as
  one that may, and the command is refused as on `main`. A script
  runner's code counts as read only where its first word is that
  program's own inline-code option, no option follows it, and any word
  after that code is one the program's own documentation says it hands
  to the code (php, julia and Rscript; lua and luajit run such a word as
  a script's file, and bun's and deno `eval`'s documentation do not say,
  so their word counts as one too). The guard knows each of these
  programs, and each interpreter, by its name with or without a version
  on it (`perl5.34`, `lua-5.5`, `python3.14t`). sed's
  shell command is found wherever a command can start, after any
  address, whether or not a space comes before its command, and a sed script
  that runs one is refused wherever the command holds `.*` alone, since
  the command may be built from text the guard cannot read; a sed
  script with no such command runs nothing (macOS's own sed has none).
  Programs the system and Homebrew install count as installed, since
  Codex runs its own copy of `rg` from Homebrew's folder (*Not
  verified*); a program run by its path from anywhere else counts as
  code the guard cannot read, whatever its name says it is.
- **The clean copy is checked for links and permissions** (Copilot and
  cubic). A copy already made is used only when it is reached from the
  bridge's store with no link on the way and its files and folders are
  still read-only (0444 and 0555); otherwise it is removed and made
  again, and after a job one that fails the check ends the job
  `guard-changed`. The adapter's side of the same check, and its
  refusal of a call whose input is not an object (Copilot), change the
  installed adapter, so they come with the bridge's next pull request.
- **Smaller ones** (cubic): a test case that used a name Python does not
  define now reads `HOME` from the environment; HANDOFF's summary of
  when `.*` counts now names a folder the guard cannot tell; and this
  record is dated the day the pull request opened. One case cubic asked
  to allow, `ls ~ && grep -n 'ran .* tests' log.txt`, stays refused on
  purpose: `main` refuses it too, and this pull request narrows that
  refusal only where nothing in the command hands a program the home
  folder (the owner's call above).
- **What the verifier found** before the round's push, in four checks.
  Node's `process.env['HOME']` and Python's
  `os.path.expandvars('$HOME')` named the home folder unseen; once the
  guard listed more spellings, others in Perl, Ruby, Tcl and JavaScript
  still did. So the guard now takes the word `HOME` on its own anywhere
  in the code as naming the home folder, however the code around it is
  spelled. A variable whose name only ends in `HOME` (`JAVA_HOME`), a
  word that only begins with it and the app's Home stay text. A
  command whose code holds `$HOME` only as text, in a regular
  expression, is refused, as on `main` (*Verified*); `$HOME` after a
  backslash cannot be told from a name, since awk, Perl and Ruby drop
  the backslash before a shell they start reads it. Of the `HOME`
  variable, the guard sees only `HOME` written out as it is, in capitals
  and as a word of its own (*Not verified*). A Codex write job's own commits, the only write
  jobs that run while agy's are paused, had no test; they have the
  same cases as agy's now. The clean copy's test spoiled it only by its
  bytes; it now also changes a permission alone and puts a link to the
  same bytes in its place. Its third check found that lua and luajit,
  given code on the command line and then a word, run that word as a
  script's file, so a glob alone handed on after it reached code the
  guard cannot read, which `main` refuses; such a word now counts as a
  script the program may run, for every script runner whose own
  documentation does not say it hands the word to the code. Its fourth
  found that the guard knew these programs and the interpreters only by
  their plain names, so a glob alone handed to one installed under a name
  with a version on it, as the system installs Perl and Homebrew installs
  Lua and LuaJIT, reached code the guard cannot read, which `main`
  refuses; the guard now knows each by every such name, while a name
  with more after the version stays another program's. Each of the 24
  names on the Mac's `PATH` that the guard now knows a program by was
  then refused when given a script and the glob, as itself and as its
  full path (48 commands). The 62 other names on it that hold such a
  name, most of them other programs, are judged by the folder alone, as
  a program the guard does not know is; a few are a known program under
  a second name, or a program a known one runs for it (*Not verified*).
  It also found that deno's own page for `eval` does not say
  where a word after the code goes, so that word now counts as a script,
  as bun's does.
- **Found after the verifier's fourth check**: a program run by its
  path from outside the folders installed programs live in, under the
  name of a program the guard knows, was taken for that program, so a
  glob alone given with its inline code reached code the guard cannot
  read, which `main` refuses. The guard as this pull request opened let
  such a command through, and this round's fix for names with a version
  on them (178c65d) let one more kind through: a known name with a
  version, run that way, which the commit before it refused. The
  guard now checks where such a program is run from first, so knowing a
  name only adds checks. A narrower reading of a version, with a build
  letter only after a dotted one, was tried and left out: with the
  path checked first it would only let more through, and an older
  Python's own name (`python3m`) would no longer count as Python.
- **The verifier's last check**, at 4dcc09c, found this round's claims
  held, and three things this record now says rather than fixes, since
  none is a regression of this branch or a known program reached by a
  version on its name or by its path: a known program installed under a
  second name, or a program a known one runs for it, is judged by the
  folder alone, as a program the guard does not know is; the owner's
  account can write two more of the folders the guard counts as
  installed programs', besides Homebrew's (both *Not verified*); and its
  own session was refused on one more command, which `main`'s guard
  refuses too (*Verified*).

### The second review round

- **The guard reads a sed script as GNU sed does.** Greptile, then
  CodeRabbit and cubic, found that the first round's check for a sed
  script that runs a shell command (GNU sed's `e` command, or the `s`
  command's `e` flag) took about four times as long for each two more
  escaped characters in an address: half a second at 22 and, at that
  rate, past the adapter's 20 seconds near 28, in a command that also
  holds the glob alone. Reading GNU sed's own parser (`sed/compile.c`) for the fix
  showed the pattern also missed scripts GNU sed runs: a bracket
  expression holding the delimiter, a backslash as the delimiter,
  blanks between an `s` command's flags, and a command after a label
  with only a blank before it. The pattern is replaced by a reader that
  follows that parser one character at a time (`sed_runs_shell`):
  regular expressions, bracket expressions and escapes as
  `match_slash` and `snarf_char_class` read them, an `s` command's
  flags as `mark_subst_opts` does, and a label's end as `read_label`
  does, at every place a command may begin. Compared release by
  release, every release the GNU sed repository tags (4.1.5, the test
  releases 4.1a to 4.1f, and 4.2 to 4.10) and its current source find
  the commands of a script of tabs, new lines and printable ASCII
  characters at the same places, but for three differences, each
  confined to a range of releases: in 4.10 and the current source, in
  releases before 4.2.1, and in releases before 4.6 built with Perl's
  regular expressions, which take more flags. The reader takes those
  flags as flags; a script where either of the other two differences
  shows counts as running a command, and so do one it
  cannot read within its allowance (100,000 characters, and ten more
  for each of the script's) and one holding a character whose meaning
  the locale decides (one outside ASCII, or a control character other
  than a tab or a new line, which a locale may count as a blank).
  Checked against a separate reading of the whole parser written for
  this round, in the current source's reading (which 4.10 shares) and
  those older releases', over 2,939,815 scripts (every script of up to five
  characters from four alphabets of 13 or 14, 400,000 longer random
  ones, and 400,000 `s` commands heavy with brackets): the reader
  missed none that any of those readings runs (as first committed, it
  missed 71 that a release built with Perl's regular expressions runs,
  and 811 that such a release before 4.2.1 runs); the 75,774 the
  pushed pattern refused and the reader allows are all ones none of
  them runs; and the pushed pattern missed 18,843 that the current
  source runs. Over every script of up to six characters from two
  alphabets built around the `L` command, which releases before 4.10
  have, it missed none that a reading of those releases runs. An
  ordinary script of a million characters is read in under a fifth of a
  second, and one built to use the reader's whole allowance in 1.6
  seconds.
- **The background job's folder** was taken from its log before the
  line was whole: since the first round the job writes a long line in
  parts (write_line), so a folder over about 116 characters could come
  back cut (CodeRabbit). It is now taken only from a whole line
  (`announced_folder`).
- **A group left with only ended processes.** `end_group` waits, with
  no time limit, until a stopped check's process group is gone. A group
  whose members have all ended, but whose parent, still running, never
  reaps them, answers as present for as long as that parent runs, on
  macOS too (measured: `killpg` answers EPERM, and `ps` lists the member
  as `Z`), so the wait could last for ever (CodeRabbit). Such a group
  now counts as gone once `ps` shows nothing of it still running; a
  process list that cannot be read, or a member in any other state, is
  still waited for.
- **Fetching `main`.** `status` fetched `main` and then read
  `origin/main`, which a clone whose own fetch settings leave `main` out
  does not move, and still said "fetched just now" (CodeRabbit). Every
  fetch of `main` the bridge makes now names `origin/main` in full
  (`FETCH_MAIN`); three of the four were there before this pull
  request.
- **A kept registration whose copy went.** `status` said an earlier
  job's registration left Codex running its clean copy without looking
  for the copy; where it is not all there, the adapter refuses every
  Codex call in that checkout (CodeRabbit). `status` now makes the copy
  again from the commit the registration names, in the owner's clone,
  keeping the registration, or says the hook is not ready until the
  next Codex job there makes and registers its own, which the test
  checks a job does.
- **Three tests that could not fail.** They checked that no branch
  reached the remote with a `git ls-remote` that left out the fixture's
  settings; once this pull request pointed the owner's clone at the
  public repository's address, they asked the public repository, and a
  query that failed passed them (CodeRabbit). They now ask through the
  fixture's git, which reaches the made-up remote and fails when it
  cannot, and check that `main` is there.
- **Records.** The note on agy 1.5.29 that this pull request added to
  [the 2026-11-08 record](2026-11-08-codex-antigravity-setup.md) is
  taken back out, since a merged record keeps what it said and later
  changes go in a new one (cubic and CodeRabbit); this record holds the
  measurement. The index line for "What the job-giver may grant without
  asking" now says it covers switching a tool on, not what a tool does
  off the Mac (CodeRabbit). `docs/HANDOFF.md`'s line on
  `CornerShapesTests` failing on this pull request rests on the "Unit
  tests" job of
  [the run on 6d4852f](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48777363643),
  which measured 26 points where the rule gives 30, after the
  renderer's "image provider ... timed out", and was not run again
  (cubic).
- **CI on 67a187c.** Every job passed, "Unit tests" and
  `CornerShapesTests` with it, but "UI tests on iPhone, part 2 of 3",
  which stopped at the simulator's start check before any test ran
  ("after 5 passes new processes were still appearing"), and with it
  the required "UI tests" job. The same check stopped a unit job once
  before ([the 2026-12-07 record](2026-12-07-bridge-every-time.md)),
  and stopped "Unit tests" on iPad in `main`'s newest run, on 331f9d7;
  this pull request changes no app code, and the round's push runs it
  again.

### The plan, and a decision for later

[`work/agent-bridge-next.md`](../work/agent-bridge-next.md) holds the
bridge's next stages, one pull request each, and docs/DECISIONS.md, "What
the job-giver may grant without asking", the owner's rule for them.
Nothing of either is built here.

## Commits

- bf4156d, 20dddc9, db92397, 8d77550, bd7463b, 9898fc2: the six gaps.
- 71b32c1: the guard's wrong refusals.
- 3174159: the adapter, as installed.
- 2ca12e8, ffedaf7: the adapter chooses by the folder Codex started in,
  runs the guard isolated, and runs a registered copy first.
- The commits after them: the bridge's side of the clean copy, the
  files that run outside the sandbox, and these documents.
- 990f501, 1ac8ed3, b727057: Codex sessions started outside Brickson
  run the copy the bridge keeps for them; the adapter never imports
  from its own folder, and the bridge refuses an agy adapter that does.
- 806df3c: Codex's fourth review: every clean copy from the owner's
  clone, `status`'s fetch, the refusal's command, and hook files by
  their exact names.
- cec22a0, 7a99a6e: the bridge's tests on a machine whose temporary
  folder is `/tmp`.
- c035366: a test that a tool the guard never judges goes through for a
  session started outside Brickson while no copy is kept, as it does
  everywhere else.
- 4e22ff5, 853e82c: the owner's checks on a lone `.*` where a program
  may match it in another folder.
- e858ed3, 3e654fd, 94380a7: Codex's sixth review, an approval policy
  recorded as an object, and `status`'s line for sessions started
  outside Brickson.
- 70e0e27, 528cffa, 828fcd6, e0e4706, 262b29c, 3014e8c, ddfd81b,
  a6d9ec0: the first review round: agy write jobs paused, every commit
  a write job makes read, the clean copy checked for links and
  permissions, the guard's check on `.*` widened and its reading of
  program options turned around, two stop tests pointed at the unpaused
  copy, and the pause's citation kept on one line; then this record
  (b7bf55e).
- c01491c: what the verifier found: more ways code names `HOME`, a
  Codex job's own commits, and the clean copy's link and permission
  cases; then this record's results for it (1baf3d3).
- f1f4abe: what the verifier's second check found: the word `HOME` on
  its own in code counts, however the code around it is spelled.
- 38af5b4: what its third check found: a word after lua's inline code
  counts as a script it may run; then this record's results for both.
- 178c65d: what its fourth check found: the guard knows a program by
  its name with a version on it, and a word after deno `eval`'s code
  counts as a script.
- d9b2b81: what was found after that: a program run by its path from
  outside the installed programs' folders counts as code the guard
  cannot read, whatever its name.
- 4dcc09c: a test case for an option right after php's inline-code
  option, which no case held once deno's word counted as a script; then
  this record's results for the round (4e03606), and the round's
  declined and deferred findings in docs/DECISIONS.md (67a187c).
- 7720e74: the second review round's reader of sed scripts.
- d2b9281: the second review round's findings on the bridge.
- 4585e5f: the reader, for what GNU sed's releases read differently;
  then this record's results for the round, and its findings on the
  records (6507795).
- 70759db, cdf6daf: test cases for the parts of the reader that no test
  held, and the guard's comment naming the releases read; then this
  record's last results, in the pull request's last commit.

## Verified

On the owner's Mac, with `/usr/bin/python3` (3.9) and codex-cli 0.175.0,
0.177.1 for the real jobs after the first review round, and 0.177.4 for
the second's:

- **Failing first.** Each change above has tests that failed on the code
  before it: the two stop-while-output-waits tests (both hung); the
  group wait (the group was asked once); the partial clone tests; the
  three guard tests (a traceback, a refusal, and six refusals of `.*`);
  six adapter tests on the adapter as installed, and five more once a
  job could delete the checkout's guard; the ignored settings files
  (three cases), and the same files left by read jobs and reviews (four
  cases); the Codex settings file that adds a folder its sandbox may
  write; Codex's six findings (a read job, a review and `status` on
  a branch whose guard lets everything through; a read job's guard edit;
  a cache that stays and an earlier registration; a copy another job
  made; a permission change); and the five of its second review done
  here (a replaced object, for the guard's file and for main's commit; a
  guard edit a read job leaves; a hook check that may still run; a
  folder spelled with other capitals, on this Mac's own disk and with a
  stand-in; a thread's own caches; and a read job or review that ends
  in an error before its record is read); and the three of its third
  (a later turn that could write, for a read job and a review, and
  later turns with the network on or approvals asked for; a `$TMPDIR`
  that holds the copies or is not set; and a module beside agy's
  adapter); and those for sessions started outside Brickson (their calls
  into a checkout, into a look-alike folder and into a folder inside a
  checkout, with the copy kept and with none, each way it can be
  missing; the copy noted by `status` with an old adapter and a new one,
  and by a Codex job, and kept when old copies are pruned; the adapter
  run plainly, isolated and through a link beside modules planted in its
  folder; an agy adapter older than the bridge; and `status` asking the
  adapter rather than saying what it does); and those for Codex's
  fourth review (a `status`, a review, a read job and a write job in a
  worktree of another clone, where the read and write jobs ran that
  clone's own guard; `status`'s fetch online, offline and hanging; each
  check on the owner's clone; the refusal's command; a copy removed
  under a kept record; `status` run from the home folder and from the
  owner's checkout; and files beside the hook files); and, for the
  fifth, three of the bridge's tests run with `TMPDIR=/tmp`, which failed
  at the check that keeps the copies out of a sandbox's reach (one
  passes on `main` that way) and pass now, and, with the whole suite
  run that way, a fourth, the store's own check of what reaches the
  copies, in two of its cases, which passes now too; and, for the owner's call
  on `.*`, 31 of the 32 refusals its test pins (the other names a
  config folder outright and was refused already), and two rows a
  first version got wrong (a child sent to `/` by `--chdir` in the
  code, allowed, and a variable named `cwd`, refused); and, for the
  sixth review, a write job whose later turn's approval policy is an
  object, which ended with no summary and now ends `unsafe-settings`
  (putting the set back is the breakage, and the test fails again), and
  `status`'s line for sessions started outside Brickson, which the three
  tests that read it now pin word for word (six cases fail on the line
  before).
- **Breakages caught.** Each part undone on purpose, one at a time, in a
  copy of the code, failed a test: each part of the git test, the
  eight of the guard's fixes, 29 of 29 of the owner's checks on `.*`,
  8 of 9 of the adapter's first change (the
  one left is a defence the adapter's own paths never need, since both
  already come resolved), 4 of 4 of its second, 19 of 20 of the
  adapter as it now stands (the one left is that same defence), and
  76 of 76 of the bridge's side, the findings of Codex's four reviews
  included. Four of those first survived: each led to a new test,
  and one of the new tests found that the guard was asked through a call
  in the checkout before the look-alike question, now the other way
  round.
- **The guard's fixes on real commands.** Eighteen commands that move to
  the home folder before such a glob (`cd`, `pushd`, `env -C`, `git -C`,
  `sudo -D`, `bash -c` with a `cd` inside, a Python glob after `cd ~`)
  are all refused, except where the command itself points `HOME`
  elsewhere first. Each command the guard wrongly refused in the thread
  that found them, run again: all allowed but one, which names `.config`
  in prose and stays refused.
- **The owner's check on `.*`, on real commands.** A set of 172 real
  commands, each holding such a glob alone, run through the guard on
  `main`, this branch before the check and this branch after it:
  `main` refuses all 172, and refuses every row the check's test
  refuses; this branch allows 151 of them before the check and 150
  after it. The one taken back is inline Python whose own text named
  the words the check looks for, which `main` refuses too. The other
  21 stay refused by all three, for rules the check does not touch.
- **Codex's settings.** With no model call and a throwaway Codex folder,
  `codex debug prompt-input` showed a folder that Codex's settings add
  among the places its sandbox may write, gone once the bridge's
  `writable_roots=[]` was given.
- **The real guard through the changed adapter**, with the session in a
  checkout and a call naming a look-alike folder: `git add -A` refused
  with the guard's own reason, `git status` let through, and the
  look-alike's code never ran.
- **Real git.** Homebrew's git and Apple's git both refuse a fetch on
  demand, in about a tenth of a second each.
- **The refusal's command, as the owner would run it.** This branch's
  `status`, run with Homebrew's Python in an interactive shell from the
  home folder and from `~/code/brickson`: it fetched `main` there
  ("fetched just now"), kept the copy at 331f9d79184b, said the
  installed adapter (main's) does not use it yet, and left
  `~/code/brickson` on its branch with nothing changed.
- **Real jobs.** Through this branch's bridge at 94380a7, before the
  first review round, with
  the adapter as installed (the same file as this branch's, byte for
  byte): `status` said every line ready, with the clean copies from
  `main` at 331f9d79184b, fetched just now. A Codex read job, a review
  of this branch's changes after Codex's sixth review (it found
  nothing) and a write job each ran Codex's hook through that copy,
  left the guard's code unchanged and removed their registration; the
  read job first saw Codex refuse `git add -A` through its hook, since
  Codex's hook settings had changed since it last had, and the bridge
  committed the write job's change on its own branch. A bytecode cache
  beside the guard, made before the read job and the review, was left
  as it was. An agy read job finished, and `status` then said agy's
  hook refuses `git add -A`. A real Codex session started in an empty
  folder outside every checkout, giving its two commands a Brickson
  worktree as their folder: `git status` ran, and `git add -A
  --dry-run` was refused with the guard's own reason; `status`, run
  just before, had asked the installed adapter which guard such a
  command gets, and it named the clean copy. The same session with a
  `cd` inside the command was not refused, as *Not verified* says;
  Codex's read-only sandbox stopped that command before it changed
  anything. Codex ran the installed hook in every one without asking
  for it to be trusted again, and the write job's worktree and branch,
  and the folders the outside session used, were removed.
- **The suites.** `scripts/test-agent-bridge.py` whole: 242 tests pass,
  with the Mac's own temporary folder and with `TMPDIR=/tmp`.
  `scripts/test-hooks.py` whole: 236 tests pass. The other checks in
  AGENTS.md, *Build and test*, that run on any machine all pass:
  `test-docs.py` (81 tests), `test-privacy.py` (153),
  `test-forbidden-code.py` (114), `test-runner.py` (152), `test-site.py`
  (7) and `test-select-xcode.py` (23).
- **The verifier.** The report-only verifier (`.claude/agents/verifier.md`)
  ran every check above again before the last wording changes, the
  bridge's suite three times, and `CI=true scripts/test.sh unit` on an
  iPad simulator: of 1,124 tests, 1,110 passed, 13 were expected
  failures, one was skipped and none failed. It found that this record
  said a write job always fetches `main` in `~/code/brickson`; one
  started elsewhere fetches it only where it was started, and the
  sentences now say so.
- **The first review round.** Each new test of a change to the code
  failed on the code before it: the pause (three failures), the commits
  a job makes (every case committed and finished), and the clean copy
  (all four cases used the spoiled copy). The guard's tests gain 96
  refused commands, each let through by the guard as this pull request
  opened, and 27 allowed ones, each passing there and here; one earlier
  refused case now reads `HOME` from the environment. Each later change
  was also run against the guard just before it, as committed: the five
  refused commands added for the word `HOME` on its own were let
  through by c01491c's guard, the three for a word after a script
  runner's inline code by f1f4abe's, the fourteen for names with a
  version on them and deno's word by 38af5b4's, and three of the five
  added with d9b2b81, each a known program run by its path from outside
  the installed programs' folders, by 178c65d's (the other two, a sed
  script run that way and an older Python's name, hold what it already
  did). Each
  of the 24 names on the Mac's `PATH` that the guard knows a program by
  was then refused when given a script and the glob, as itself and as
  its full path; the 62 other names that hold such a name are judged by
  the folder alone (*Not verified*). A known program with its code on
  the command line, run from a
  folder whose name only begins like an installed programs' folder, or
  that reaches one only through `..`, is refused; the same from an
  installed programs' folder goes through.
  Each new check was then broken on purpose, one way at a time, in a
  copy of the final code (d9b2b81, with 4dcc09c's case): 68 breakages
  of the guard and 11 of the bridge, and all but one made a test fail.
  The one left takes a program run by a relative path, from a folder
  the guard cannot follow, for an installed one; every such command
  tried was refused anyway, since a glob alone in a folder the guard
  cannot follow is refused for that folder alone. One more first
  survived: once deno's word counted as a script, ignoring an option
  right after the inline-code option broke no case, and 4dcc09c adds
  one that it breaks. The clean copy's permission and link cases are
  each the only one of that test's cases that fails when its own check
  is broken, and each breakage of the rule for words after inline code
  that changes one program fails only that program's cases. Fifteen
  earlier breakages of the guard, each of which removed one listed way
  of naming `HOME`, no longer apply now that the rule is one word;
  removing that word, either of its edges or its case each makes a test
  fail instead, and those four are among the 68, as are four earlier
  ones aimed again at lines later commits rewrote; one more, which kept
  a version on a program's name, gave way to the breakages of the rule
  for names with a version on them. The tests for the two gaps that
  needed only a test (a Codex job's commits, the copy's permission and
  link) pass on the bridge as it was, and fail when the check they
  cover is broken. On a set of 197 real commands, each holding such a
  glob alone, `main` refuses all 197; the guard as this pull request
  opened allows 143 and this branch 141, and the guard before d9b2b81
  judges all 197 as this branch does. The two taken back, refused by
  `main` too and by this branch since c01491c, are commands whose code
  holds `HOME` only as text (in a regular expression, and in words the
  code writes to a file; *What the verifier found*). The verifier's own
  session, which runs `main`'s guard, was refused on nine distinct
  commands: searches of the repository's files, writes of probe and
  note files, an archive of the repository into a scratch folder, small
  Perl, Ruby, Node and Python programs, runs of the guard's tests on a
  scratch copy and a run of the privacy check. This branch's guard lets
  six of them through and refuses the other three, as `main` does: a
  probe file written from a here-document that holds such a glob, a
  search for a pattern that names a config folder, and a short Python
  program reading a file of test commands, which both guards took for a
  push they could not inspect (*Follow-ups*). Through the real
  bridge on the Mac, an agy write job was refused with exit 2 before
  anything was made (the worktrees, agy branches and job records
  numbered the same before and after), and `status` said agy write jobs
  are paused. At the round's last code (4dcc09c),
  `scripts/test-agent-bridge.py` whole passes, 245 tests, on
  `/usr/bin/python3` (3.9) with the Mac's own temporary folder and with
  `TMPDIR=/tmp`, and on Homebrew's Python; `test-hooks.py` (236),
  `test-privacy.py` (153), `test-forbidden-code.py` (114),
  `test-runner.py` (152), `test-site.py` (7), `test-select-xcode.py`
  (23) and `test-docs.py` (81) pass on both, and `test-docs.py` again
  on both at this record's last commit. Through this branch's bridge at c01491c,
  f1f4abe, 38af5b4 and again at d9b2b81, with the adapter as installed
  and codex-cli 0.177.1, a real Codex read job and a write job each
  registered the clean copy of `main`'s guard (331f9d79184b) for Codex's
  hook, left the guard's code as it was and removed their registration,
  and the bridge committed the write job's change on its own branch;
  `status` there said agy write jobs are paused. Each write job's
  worktree and branch were removed; the worktree the proofs ran from,
  with their job records, is kept until this pull request merges.
- **The second review round.** Each new test of a change to the
  bridge failed on the code as the round began (67a187c), in a copy:
  five failures and one error: the background job's folder, the group
  left with ended processes, the kept registration, and three on the
  fetch of `main`; the three tests that asked the remote the wrong way
  pass on both, as that fix is to the tests. The guard's tests
  gain 45 sed commands, 34 refused and 11 allowed: the guard as the
  round began judges 31 of them wrongly, 4 of those by giving no answer
  within 30 seconds, and the reader as first committed (7720e74) lets
  through 6 of the 11 refused ones added after it. Each part of the
  reader and of the bridge's changes was then broken on purpose, one at
  a time, in a copy of the final code: 24 breakages of the reader and 6
  of the bridge, and each made a test fail, one of the bridge's (a
  group counted as ended whatever its members do) only once its test
  also checked a group with a member still running and a process list
  that cannot be read, and five of the reader's (a `v` command's label,
  a tab before a label, a `[` in an `s` command's replacement, a form
  feed, and a `[` inside a class) only once 70759db added a case for
  each. On 209 distinct real commands
  from this Mac's Claude Code and Codex sessions that hold a glob alone,
  `main` refuses all 209, and the guard as the round began and the final
  guard each allow the same 147. From the worktree the proofs ran
  from, at cdf6daf, through this branch's bridge: `status` fetched
  `main` and said Codex's hook refuses `git add -A` through a clean copy
  of `main`'s guard; a read job started with `--background` printed its
  folder whole and finished in 13.1 seconds; a write job committed its
  change on its own branch in 11.3 seconds; each ran the clean copy from
  331f9d79184b with the checkout's guard code unchanged and its
  registration removed, and `status` afterwards said Codex was seen
  refusing the canary. At the round's last code (cdf6daf),
  `scripts/test-agent-bridge.py` whole: 247 tests pass on
  `/usr/bin/python3` (3.9) with a temporary folder outside every
  checkout and with `TMPDIR=/tmp`, and on Homebrew's Python (3.15);
  `test-hooks.py` (236), `test-privacy.py` (153),
  `test-forbidden-code.py` (114), `test-runner.py` (152),
  `test-site.py` (7), `test-select-xcode.py` (23) and `test-docs.py`
  (81) pass on both.

## Not verified

- A Codex session started by hand and agy's hook still run their own
  folder's guard code (above, and docs/AGENT-BRIDGE.md, *Known limits*).
- Codex's sandbox still lets a write job change `.claude/`; the bridge
  finds the change afterwards and commits nothing, but does not stop it
  while the job runs.
- A managed Codex setting outranks the bridge's switches; a sandbox one
  gives that could write the copy is found after the job, from Codex's
  record, not prevented.
- The copy kept for sessions started outside Brickson is one per Mac,
  from `main` as last fetched in `~/code/brickson`: between a merge and
  the next `status` run, which fetches `main` there (as a write job
  started from `~/code/brickson` or one of its worktrees does), it is
  the guard `main` had before.
  `status` names its commit.
- A command from a session started outside Brickson, run in a job's
  worktree whose guard file the job has removed, is not checked, as on
  `main`; the bridge's next pull request (*Follow-ups*).
- A command from a session started outside Brickson that moves into a
  Brickson folder itself (a `cd` inside the command) is not checked, as
  with the adapter installed before; the first item of the bridge's next
  pull request (*Follow-ups*).
- The command the refusal names runs the bridge in `~/code/brickson`,
  so it makes the copy only once the owner has pulled `main` there
  after this merges; until then the copy this branch's own `status`
  made (from `main` at 331f9d79184b) is there.
- The guard is a guard against mistakes, not a sandbox: a program that
  matches `.*` in a folder the command does not show the guard (code
  that lists another folder itself, or a folder a variable holds) was
  refused before only where the command's text held `.*` alone, and now
  is not. Code written in the command that moves a program or names the
  home folder, a `cd` to the home folder, a word naming it, and a glob
  handed to a script or a program run from its file, or to code read
  from a pipe, are still refused, and so is such code whose own text
  only mentions those words. Code that the code the guard reads loads
  in turn (an import, a require, or a module an option names, such as
  Ruby's `-r` or Perl's `-M`) is not read. A program run by its bare
  name, or by its path from a folder the system or Homebrew installs
  programs in, is taken to be the installed program and is not judged,
  though an agent can write Homebrew's folder; refusing every such
  program handed a glob would refuse ordinary searches again (the
  owner's call above). The owner's account can also write two more
  folders the guard counts as installed programs', which that call did
  not cover. A program the guard does not know as one that runs code
  (a known program installed under a second name, or a program a known
  one runs for it, among them), or one started through a program it
  does not know as a wrapper, is judged like any other, by the folder
  alone, where `main` refuses a glob alone; the bridge's next pull
  request takes this up.
- agy write jobs stay paused until the bridge's next pull request; an
  agy session started by hand in agy's folder can still remove its own
  hook (docs/HANDOFF.md, *Known gaps*).
- The adapter still follows a link above a clean copy's files and lets
  through a call whose input is not an object; the bridge's check after
  each job removes such a copy, and the adapter's own fixes come with
  the bridge's next pull request, so the owner installs it once.
- Code that names the home folder in a way the guard does not list: by
  the `HOME` variable written other than as `HOME` itself, in capitals
  and as a word of its own (a name the code builds from pieces or spells
  another way), by a tilde in code, or found some other way, such as
  from the account's record.
- A glob alone in code is not always seen as one, on `main` too; the
  bridge's next pull request takes it up.
- The guard's reading of a sed script rests on the parser of every
  release the GNU sed repository tags (4.1.5, the test releases 4.1a to
  4.1f, and 4.2 to 4.10) and of its current source, read for this
  round, and on a second reading of it written for the round by the
  same hand as the reader, not on runs of GNU sed, which is not
  installed on the Mac. Releases 4.1 to 4.1.4, published but not
  tagged, releases before them, and builds others have changed, were
  not read.
- An empty registration file, which only damage from outside the bridge
  leaves (a job's registration always names a commit), reads to
  `status` as no registration, so `status` registers a clean copy over
  it and removes it, while the adapter refuses every command there as
  naming no commit until then; the bridge's next pull request
  (*Follow-ups*).

## Follow-ups

- The bridge's next pull request, after #143 and #145 merge: the clean
  copy for every Codex session started in a Brickson folder, and for
  agy's hook (docs/HANDOFF.md, *Next steps, in order*), with the two
  answers to Codex's third review left for it (above), and first, a
  command from a session started outside Brickson that moves into a
  Brickson folder itself (*Codex's sixth review*), a glob alone in code
  that the guard does not always see, programs the guard does not know
  as running code and the folders it counts as installed programs'
  that an agent can write (*Not verified*), the guard's other checks
  knowing a program by its name with a version on it, as the checks on
  a glob alone now do, and refusals this branch's guard makes, as
  `main`'s does, that were not needed (a short Python program reading a
  file of test commands, taken for a push the guard could not
  inspect; and a command or a here-document whose text only quotes the
  glob, which kept the agent answering this pull request's reviews from
  posting four of its replies the plain way), and an empty registration
  file read the same way by `status` and the adapter (*Not verified*). Owner:
  a thread on the Mac, once the owner says to start it.
- Then the stages in
  [`work/agent-bridge-next.md`](../work/agent-bridge-next.md), in order.
