# A Codex job reads this repository, and no other folder of the owner's

*December 31, 2026. Pull request #TBD (`claude/project-thread-immkqx`).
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
- **The wall is tried before each job, with no model**, and compared
  with Codex's own record after it. Where it does not hold, no job
  starts; where the record shows more, the job ends `unsafe-settings`
  and nothing is committed.
- **A room's wall and a job's are tried and read back by the same code.**
  Before, only a room had one.
- **What a job may notice:** it cannot read a file elsewhere on the Mac.
  A thread puts what it needs in the brief, or copies the file into
  `build/` of the job's checkout (docs/AGENT-BRIDGE.md, "Writing a
  brief"). The job is told so, and says what it lacked.

Its first commit holds five small corrections to the websites of a job
([`2026-12-30-bridge-sites.md`](2026-12-30-bridge-sites.md)) that cubic
found on #175 after its last push: four sentences, and a website name
whose last part is longer than a name can be, which is now refused.

## Commits

## Verified

In a cloud session (Linux), which cannot run the bridge's real jobs:

- The tests that run a Codex job or a room, by name, as a user who is
  not root: all pass. The new ones are `JobWallTests`.
- Each part of the wall broken on purpose, 37 ways (a folder more or
  less open, a trial left out, the record not read): every one fails a
  test of `JobWallTests`.
- The bridge's own code with the real Codex (codex-cli 0.180.0) and a
  stand-in for its model, in a made-up home folder: a read job, a write
  job and a review, in a clone and in a worktree. The wall's trial held,
  a private file in the home folder stayed shut, git worked, and Codex's
  record matched the wall. With a folder added to a profile of the same
  name in Codex's settings, the bridge said `unsafe-settings`.

## Not verified

## Follow-ups

- If a job ever needs a whole folder of the owner's from elsewhere, a
  line in its brief could open that one folder for that job. None has
  needed it. Owner of this: the thread that meets the need.
