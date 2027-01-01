# A Codex job reads this repository, and no other folder of the owner's

*December 31, 2026. Pull request #177 (`claude/project-thread-immkqx`).
The thread that finishes the agent bridge, in a cloud session.*

## What changed and why

The bridge gives jobs to Codex on the owner's Mac. Codex's own sandbox
kept a job from writing where it should not, but let its commands read
the whole Mac: sign-in files, documents, other projects. Nothing shows a
job ever did. But what a job has read can end in its answer, in its
commit or in a web search, so this was a real risk and not one on paper,
which is the line the owner drew for the bridge's limits that day
(docs/DECISIONS.md, "The agent bridge").

- **Each Codex job now runs behind a wall**: a permission profile of
  Codex's own that lists what its commands can reach. That is this
  repository (its checkout, and git's folder to read), git's settings,
  the skills Codex offers and the folders the owner's own are in, the
  programs Codex brings, and what is at the top of the disk, where
  programs and Xcode are. Every other folder of the owner's stays shut,
  and none of them is named anywhere.
  The system's folders for temporary files and caches stay open, and the
  owner's own programs leave some of theirs there.
- **Its commands are not told the variables whose names the bridge knows
  for a key's or a password's**, of those the terminal or app it was
  started from holds. Codex gives its commands all of them unless told
  otherwise. No list knows every such name (docs/DECISIONS.md). The names
  it goes by, an Antigravity job's too, now take one that goes on after
  the word, such as `SERVICE_SIGNING_KEY_JSON` (CodeRabbit, on #175), and
  `DB_PASS`, `SSH_PASSPHRASE` and the like.
- **The wall is asked for and tried before each job, with no model**, and
  compared with Codex's own record after it. Where Codex has other
  settings than the bridge gave, or the wall does not hold, no job
  starts; where the record shows more, the job ends `unsafe-settings`
  and nothing is committed.
- **A room's wall and a job's are tried and read back by the same code.**
  Before, only a room had one.
- **What a job may notice:** it cannot read a file in another of the
  owner's folders. A thread puts what it needs in the brief, or copies the file into
  `build/` of the job's checkout (docs/AGENT-BRIDGE.md, "Writing a
  brief"). The job is told so, and says what it lacked.
- **Room in the decision index.** It had 16 bytes left, so nine of its
  lines are shorter now, as docs/DECISIONS.md, "When the index
  reaches its limit", has it. None is gone and none says less of a rule.

## Commits

- `b753e9f` Hold a Codex job's commands to its repository and what it needs
- `c254fb8` Say what a Codex job can read, and why
- `e42ed77` Let a Codex job read a skill by the link that leads to it
- `60fe9cb` Close three ways round the wall of a Codex job
- `d77b5fa` Ask Codex for the wall before every job, and tell a job no key
- `65edab0` Try the temporary folders too, and say when a job's wall cannot be
  read back
- `76b99e8` Say what the wall's last changes showed on the Mac
- `7f494a9` Keep back a key whose name goes on after the word, whatever its kind
- `b313534` Make room in the decision index, with no line lost
- `d5bbac4` Record the pull request of the job wall and its commits
- `aaf648e` Let git read its own settings files that say nothing
- `89e6b1a` Start no Codex job whose commands the owner's settings tell a key
- `63de4d7` Record what the reviews of the job wall found, and what was
  decided
- `41a5be3` Know the names of passwords that end in PASS or PASSPHRASE
- The commit that adds this line: say no more of the wall than was measured

## Verified

In a cloud session (Linux), which cannot run the bridge's real jobs:

- The tests that run a Codex job or a room, by name, as a user who is
  not root: all pass. The new ones are `JobWallTests`.
- Each part of the wall broken on purpose, 46 ways (a folder more or
  less open, a trial left out, the record not read): every one fails a
  test.
- The bridge's own code with the real Codex (codex-cli 0.180.0) and a
  stand-in for its model, in a made-up home folder: a read job, a write
  job and a review, in a clone and in a worktree. The wall's trial held,
  a private file in the home folder stayed shut, git worked, and Codex's
  record matched the wall. With a folder or a website added to a profile
  of the same name in the owner's Codex settings, no job started. Three
  made-up keys and passwords in the bridge's environment reached a command
  before this change and do not now, and git still worked.

On the owner's Mac, with the real Codex and the change as it stood before
Codex's review of it:

- Five small jobs: one that only reads, one of those with a plugin, one
  that writes, one in a room, and the review. In the first, the home
  folder, its documents, its sign-in folders, the other projects and the
  network were shut, and git and python3 worked; the second used its
  plugin; the third's work was committed.
- The first showed a fault: it could not open a skill that is only linked
  into Codex's folder. Mended; a sixth job, which only read, opened that
  skill, and the same folders and the network were still shut.
- The same folders by macOS's other path to them, `/System/Volumes/Data`,
  are shut to a job that reads and cannot be written by one that writes
  (Codex's own sandbox, with the wall's list).

With the change as it stood before the third review below:

- Two more small jobs, one that reads and one that writes. Of the
  variables named as keys and passwords are, a command was told git's own
  `GIT_CONFIG_KEY_0` to `_6` and none of the owner's. The guard refused a
  command that named a folder it keeps shut, and the job went on. In the
  job that writes, `test-docs.py` passed and the owner's documents were
  shut; its work was committed. Both ended `not-done`, as they should:
  each left out a step its brief asked for, and said so.
- Each job's own list of folders, tried in Codex's sandbox with no model:
  the home folder, the documents, the sign-in and settings folders, the
  other projects and other disks were shut to both, and git worked. The
  job that reads could write in none of the temporary folders, and the one
  that writes only in `/tmp` and its own `TMPDIR`.

Codex reviewed the change three times on the owner's Mac before the pull
request. None of what it found was met by a job. First, three ways round
the wall: a skill of the checkout's that is a link out of it
opened what it led to; so did a link at the top of the disk into people's
folders; and a record that said a reading job's commands had the network
was not looked at. Then, three more: the folder of git's own settings was
open whole, where git may keep sign-ins; what the owner's settings add to
the wall was found only after the job; and a link at the top of the disk
was known by its letters' size. Last, three points: that a job that only
reads could write in the temporary folders, which does not happen on the
owner's Mac (above) and is now tried before every such job; that a file
git's settings bring in only for a checkout with a certain remote was kept
from git; and that a job whose record is missing did not say that its wall
could not be read back. Each is mended, with a test that failed first.

With these last three mended too, on the owner's Mac (2027-01-01):
`JobWallTests` pass there, and a job that reads, one that writes, the same
one going on, and a review each started, which a job does only once its wall
has held in the trial, temporary folders included.

Codex's review of the pull request found one more: a settings file that
git's own settings bring in, but that is empty or not there, was kept from
git, which then ends, so no job could have started on such a Mac. It is
open now, with a test that failed first; one that only another checkout or
branch would bring in, and that holds a setting, stays shut.

The reviewers of the pull request found three more, each mended with a test
that failed first (cubic, Copilot and CodeRabbit). Codex adds the variables
that the owner's own settings name for every command after it takes out those
a job is not told, so a key set there reached a job: now no job starts, and
the message names the setting. A name that begins with `KEY_` was not known
for a key. And the hundredth of git's own settings in variables was taken
for one, which git answers by ending. All three were tried with the real
Codex in the cloud (codex-cli 0.180.0, a stand-in for its model), with the
code before and after: a job was told the two keys before and is told
neither now, and git works with 101 such settings. Every record of the trials
there, and of the jobs on the owner's Mac, names the checkout by its path, as
the bridge compares it, and never as `project_roots`.

The bridge with those four mends, before they were pushed, on the owner's Mac:
the nine tests of `JobWallTests` that the pull request had then pass, and a
job of the real Codex that reads started. Its command was told neither of two made-up
keys and both of git's own settings it was asked for, git worked, and the
owner's documents were shut. It ended `not-done`: it said that it had left
out two words of its command's output, which the bridge keeps.

A last check of the whole change, by an agent that had not made it, found
names of passwords that the list did not know (`DB_PASS`, `SSH_PASSPHRASE`).
It knows them now, with two tests that failed first, and the real Codex in
the cloud tells a command none of them. It also found four sentences here and
in docs/DECISIONS.md that said more than was measured; they are mended.

## Not verified

- On the owner's Mac, with the last mends: a job that writes, a review and a
  job in a room; that no job starts where Codex's settings there tell every
  command a key; and git with an empty settings file or more than a hundred
  settings in variables. These were tried in the cloud only.
- What the owner's programs leave in the system's folders for temporary files
  and caches, which a job can read: nobody has looked.
- A job whose record is missing, on the owner's Mac: none has lost it there.

## Follow-ups

- If a job ever needs a whole folder of the owner's from elsewhere, a
  line in its brief could open that one folder for that job. None has
  needed it. Owner of this: the thread that meets the need.
