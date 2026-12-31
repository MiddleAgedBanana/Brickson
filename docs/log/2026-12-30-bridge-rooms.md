# A Codex job in a room of its own, which sees nothing of the project

*2026-12-30. Pull request #169 (`claude/project-thread-immkqx`). A Claude
project thread in the cloud, which cannot run the bridge's real jobs; a Claude
session on the owner's Mac ran those.*

## What changed and why

Nothing in the app. `python3 scripts/agent-bridge.py codex --room NAME`
runs a Codex job in a folder that holds only its brief and what earlier
jobs in that room made (docs/AGENT-BRIDGE.md, *A room: a job that must
see nothing of the project*). The new design comes first and must not
grow out of today's screens (docs/DECISIONS.md, "Design comes first"),
and a designer who can open the repository will. An ordinary bridge job
is told to read `AGENTS.md`, and Codex's read-only sandbox lets its
commands read every file on the Mac.

The choices, with what each was chosen over, are in docs/DECISIONS.md,
"The agent bridge", *A room, for a job that must not see the project*.

It also closes a gap #168 left: where the copy of the owner's list of
Antigravity plugins, set aside for a job that was then cut short, cannot
be read, the next job stops and names the file. It used to go on, and the
list was lost.

### What Codex does, measured

With codex-cli 0.180.0:

| What it does | What the bridge does about it |
|---|---|
| Its older sandbox (`--sandbox read-only` and `workspace-write`) limits writing, not reading. | Uses Codex's own permission profile, which names what a command may read. |
| The profile's `:minimal` set, meant for the system's own programs, leaves `/tmp` and `/var/tmp` open to read and write on the Mac. | Shuts both by name, tries both before each job, and gives the job a temporary folder on its desk. |
| A profile switch it does not understand is taken without a word. | Tries the wall with `codex sandbox`, which needs no model, before every job, and reads the job's own record after it. |
| Adds what a table of the owner's settings holds to the same table of a switch: a folder in a profile by the room's name there would have been open. | Asks Codex for the settings it has, and refuses the job unless those that make the wall are exactly the bridge's. |
| Runs the hooks of the owner and of each plugin that is on, outside the wall. A run can switch one off for itself alone (`hooks.state`), and the owner's settings and their trust in it stay. | Asks Codex for every hook, switches off all but the guard's for the job, asks again, and refuses the job if one is still on. |
| On the Mac the record of a turn names its folders in one form, in the cloud in another. | Reads both. |
| Offers a job every skill on the Mac, some of which describe the owner's projects. | Switches off each skill the brief's plugins do not bring, then asks Codex which are on. |
| Gives the model an `AGENTS.md` it finds in the job's folder. | Turns that off: one there is an earlier job's work, not a rule. |
| Starts the program its settings name for the end of a turn (`notify`), outside the wall, and tells it what the job said. | Switches it off for the job, and refuses the job if Codex says it is still on. |
| Its picture maker saves outside the job's folder. | Copies each picture to the desk while the job runs, once it is whole. |
| To open a picture on the desk it starts itself again, by the path it was started by; on the Mac that was a link the wall shuts. | Starts Codex by the program's own path, and tries that behind the wall before each job. |
| zsh keeps a here-document in `/tmp`, and Codex's node will not start without a settings file the wall shuts, nor find the libraries beside it. | Points each to its place (`TMPPREFIX`, `OPENSSL_CONF`, `NODE_PATH`). |
| Swift runs its macro helper in a sandbox of its own, which cannot start behind the wall, so no code with `@State` or `@Observable` compiles. | Says so in docs/AGENT-BRIDGE.md, with the word that turns the inner sandbox off (`-disable-sandbox`); the wall stays. |
| A SwiftUI drawing made behind the wall crashes, or has boxes for letters, without the system's fonts and one of its bundles. | Lets a room read those two folders. |

### What the reviews found

Codex reviewed the change three times through the bridge, the last time
after the trials on the Mac. Everything it found was right and is fixed.
The last round, after which there is none:

| Finding | Now |
|---|---|
| The owner's MCP servers were switched off, and nothing asked whether the switch took. | Codex must say each one is off, and each feature the job has not, or no job starts. |
| The check that Codex runs the guard's hook could write on the desk. | It runs with the desk only to be read. |
| Looking for new pictures could hold up a stop or outlast the time limit. | It gives way to both between one file and the next. |
| A job that removed its own desk ended with no summary. | The bridge says the desk could not be tidied and writes the rest. |
| A file of any size on the desk was read whole into memory. | It is read a piece at a time. |
| An empty folder by the room's name, made by someone else, was taken for a room. | Only a folder the bridge itself has just made becomes one. |
| Any file that begins as a WebP picture does passed for a whole one. | Its form and its length are read. |

After the pull request opened, a last check by an agent that had not
written it, and the reviewers on GitHub, found these:

| Finding | Now |
|---|---|
| The program the owner's Codex settings name for the end of a turn (`notify`) ran beside a room's job, outside the wall. | It is off for the job. |
| Six safeguards could be undone with every test still passing: a link the last job left as `BRIEF.md`, a room that is itself a link, two jobs in one room, a plugin that does not say it brings an MCP server, a write the wall's trial let through without a word, and a record that shows a folder of Codex's own open to write. | Each has a test. The refusal after the silent write named nothing; it names the place now. |
| An empty folder a job left was not named. | It is, like a file. |
| A file on the desk with the name of one of the guard's own (`scripts/privacy-check.py`) was compared with nothing, so every later job there ended `guard-changed`. | A room's desk holds only jobs' files, and none is taken for the guard's. |
| A large file on the desk under a name hooks have in a checkout was read whole into memory. | It is read a piece at a time, in every job. |
| Lines of docs/AGENT-BRIDGE.md said more than is so. | Corrected. |

## Commits

- `5b0d043` The bridge and its tests.
- `5fd32dd` The documents, with this record.
- The commit after them, with this line: what was found once the pull
  request was open.

## Verified

- Each new test failed before the code it covers. Then 98 broken
  versions of the code were tried, one at a time, against the tests of
  what changed, and each was caught. That was not every safeguard: six
  more, found afterwards, are above, and each undone alone now fails a
  test, as do the changes made with them.
- Against the real Codex 0.180.0 in the cloud, with a stand-in for the
  model: the wall held; with `/tmp` or `/var/tmp` opened, the network
  opened or no profile at all, the trial said so and no job started; a
  job behind the wall saw its desk and nothing else, neither by a
  command nor through Codex's own picture viewer, and could not write
  beside the desk with its patch tool. With a program for the end of a
  turn in Codex's settings, the code as it first was ran it beside the
  job, and the code as it is does not.
- On the owner's Mac, `RoomTests` and the test of agy's list of plugins
  passed, and three trial jobs with the real Codex ran in rooms there.
  The last used every tool a design job needs: it drew with Pillow, with
  node and with SwiftUI, made a picture with Codex's picture maker, opened
  pictures, searched Mobbin and read a page of Apple's. The wall held in
  its record, which names neither the project nor the owner; the owner's
  settings and hooks were byte for byte as before, still on and trusted;
  eleven hooks beside the guard's were off for that job alone.
- An iPad app with `@State` and `@Observable` builds behind the same wall
  in 4 seconds with `-disable-sandbox`, and not without it; the owner's
  hooks, `~/code`, `/tmp` and `/var/tmp` stayed shut with it.
- The code as it was when this pull request opened, after the last
  review's fixes, on the same Mac: the 18 `RoomTests` passed, and a
  fourth trial job ended `finished` in 27 seconds. Codex's record shows
  its hook check with the desk only to be read, and the job behind the
  wall with no network; a file of 5,000,000 bytes it left on the desk
  was listed like the others; and the owner's settings and hooks were
  unchanged again.
- GitHub's CI runs the bridge's whole suite on this pull request.

## Not verified

- The fixes to the last review's seven findings, and those made after the
  pull request opened, had no review through the bridge of their own. The
  last ones have not run on the Mac, only in the cloud against the real
  Codex.
- Everything Codex's `:minimal` set opens on a Mac: the trial before each
  job tries named files, and nothing here lists the rest.
- That Codex's web search refuses a site but developer.apple.com: the
  setting is given and read back, and no refusal was seen.
- A stop during a real room job: tested only with a stand-in for Codex.
- What the model remembers of a public project from its training. The
  wall keeps a job from reading the project, not from having read it.
- Each measurement holds for codex-cli 0.180.0. After an update the
  trial before every job says so where the wall no longer holds.

## Follow-ups

- For the project's thread that builds the bridge: the websites a brief
  may name, Antigravity's write jobs, a room for its jobs, and what is
  left in docs/work/agent-bridge-next.md (docs/HANDOFF.md, *Next steps,
  in order*).
