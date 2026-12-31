# A bridge job can use the agent's own plugins and tools

*2026-12-30. Pull request #168 (`claude/project-thread-immkqx`). A Claude
project thread in the cloud, which cannot run Codex or Antigravity's
jobs; a Claude session on the owner's Mac ran the real ones.*

## What changed and why

Nothing in the app. The agent bridge (docs/AGENT-BRIDGE.md) hands jobs
from Claude to Codex and Antigravity (agy). Until now every plugin and
outside tool of both was off in every job, so a design job given through
the bridge could not use the design tools the owner has added to those
apps, and the owner had to carry such jobs by hand.

A brief now names what its job needs, in the same words for both agents:

```markdown
---
model: gpt-6.2-sol
effort: high
plugins: Product Design, Mobbin
tools: images
---
```

Everything it does not name stays off. The decision, with what each
choice was chosen over, is in docs/DECISIONS.md, "The agent bridge",
*A job's tools are chosen by name*. It follows the owner's call of
2026-12-08 ("What the job-giver may grant without asking"): only what the
owner has already added, for one job, with each grant and each tool used
written in the job's `summary.json`.

This is the first half of stage 1 of
[`work/agent-bridge-next.md`](../work/agent-bridge-next.md). An agent
asking for one more tool in the middle of its job is the other half.

### What the two programs do, measured

Each of these shaped the code, and each could have made a job look
equipped while it was not.

| Program | What it does | What the bridge does about it |
|---|---|---|
| Codex 0.180.0 | Takes `-c 'plugins."name@place".enabled=false'` without a word and leaves the plugin on; the same without the quotes works. | Gives its switches without quotes, then asks Codex what is on and refuses the job when that is not exactly what the brief named. |
| Codex 0.180.0 | `codex plugin list` did not answer in 55 seconds on the owner's Mac. | Asks `codex app-server`, which answers at once. |
| Codex 0.180.0 | With nobody to approve a step, runs a tool that changes something if the tool says of itself that it does no harm. | Holds every server and connected app to the tools marked as reading, and to the ones the brief names. |
| Codex 0.180.0 | Adds a job's switches to its settings, never in their place, and a plugin's own file can carry a yes too: a tool allowed there for good ran in a job whose brief did not name it. | Names every tool of the job's servers and apps in its switches, then asks Codex what each may do and refuses the job when that is not what it asked for. |
| Codex 0.180.0 | Works Mobbin and Figma through a connected app, not an MCP server. | Turns on the app its plugin names, that one alone, and refuses the job when the owner has not connected it. |
| agy 1.6.6 | A call to a tool that no rule names ends the whole run, with "success" and an empty answer. | Denies every tool it knows of by name, so the call is refused and the job goes on; an unknown one ends the job as `ended-by-permission`. |
| agy 1.6.6 | Does not say which tools only read. | Lets a job use exactly the tools its brief names. |
| agy 1.6.6 | Has no switch for one job. | Hides the other plugins through `.agents/plugins.json` in agy's own folder, and puts back what was there. |
| agy 1.6.6 | Makes a picture through a helper agent with a record of its own. | Reads the helpers' records too, for the tools they used, the pictures they made and any command outside the sandbox. |

### What the first review found

Codex reviewed the whole change through the bridge before it was opened
and found ten things, one of them serious; all ten were right and are
fixed, each with a test that failed first where it is code:

- **A tool the owner had once told Codex it may always use kept that yes
  in a job** (the serious one). Tried against the real Codex 0.180.0 with
  stand-in servers: the yes held whether it stood in Codex's settings or
  in a plugin's own file, and is gone in both with the fix.
- Codex's hook check ran with the job's plugins' tools on. They are off
  there now.
- A name that could mean two servers, or two of agy's plugins, went to
  whichever came last. It is refused.
- A Codex call to a server the job had off was counted only when that
  server's group was listed too. The call alone is enough now.
- agy's list of plugins, where it was a link, would have been replaced
  and then removed. The job is refused.
- A helper agent whose record is missing was passed over. The job says so
  and is not `finished`.
- A picture that could not be written, on a full disk for one, ended the
  job without a summary.
- Work was committed after three outcomes it need not have been
  (`plugin-missing`, `tool-refused`, `picture-missing`): back to the
  four the decision names.
- docs/AGENT-BRIDGE.md said agy's commands reach developer.apple.com and
  no other site as if the bridge saw to it. It says what was seen, and
  that it is not checked.
- A job that stopped for an approval was named by a lesser outcome.

### What the second review found

Codex reviewed it again with those fixed: nothing serious, and five
smaller things, all right and all fixed the same way:

- Two of agy's servers can run under one name (one the owner added and one
  a plugin brings, or two plugins'), and a yes for one was a yes for both.
  The job is refused.
- An MCP server switched off in Codex's settings stayed off for a job that
  named it, and the job ran without it. It is on for the job now, and a
  server that offers no tools refuses the job before it starts.
- Codex's hook check, once passed with a plugin on, was not repeated when
  an update to that plugin changed the hooks it brings.
- A refused tool with the word "hook" in its name was taken for a refusal
  by the guard.
- A picture's path could lead through a linked folder, inside the agent's
  picture folder, to another conversation's pictures.

The reviewers on GitHub then found three more in the code, fixed the same
way, and eight lines of these documents that said more than is so:

- A service's own no to a tool the job may use ("Permission denied for
  this workspace") was counted as the agent's permissions refusing a tool
  the brief left out.
- A server or a tool can be named as one of agy's permission rules is
  written, and the name went into the rules as it was. The job is refused
  now, or, for a server the job does not have, no rule names it, so a call
  to it ends the run.
- A brief could name two plugins of one name from two shops, and Codex's
  record of a job, which leaves the shop out, could not say that one of
  them never loaded. Such a brief is refused.

A second look by one of them, at the change with those fixed, found four
smaller things, and all four are fixed too:

- A step the guard refused inside one of agy's helper agents was blocked
  and never said: an MCP tool's was counted as a failure, any other's not
  at all, and the job could end `finished`. It is a refusal now, as in the
  main conversation.
- Where the Mac or the bridge went down in the middle of an agy job, that
  job's list of hidden plugins stayed in agy's folder, and the next job
  took it for the owner's own. The bridge sets the owner's aside first
  now, and the next job puts it back.
- Pictures were numbered the main conversation's first, then each
  helper's, while the job was told they are numbered in the order it makes
  them. They are numbered by the time in the agent's own record now.
- The guide named only the `.png` ending.

In the first round, one asked for the owner's yes to a brief switching
plugins and connected apps on. That is the owner's decision of 2026-12-08
(docs/DECISIONS.md, "What the job-giver may grant without asking"); the
entry on what Codex keeps off now points to it.

## Commits

- `ef308ec`: Codex jobs.
- `2cbe731`: Antigravity jobs.
- `fcd9181`: the documents.
- `560aaf3`: what the first review found.
- `3c9fa28`: what the second found.
- `926f644`: this pull request's number.
- `6844445`: what the reviewers on GitHub found.
- The commit that adds this line: what their second look found.

## Verified

- **A real Codex job on the owner's Mac** (Codex 0.180.0, from this
  branch): a look at reading apps with the Product Design, SVG & 3D
  Design and Mobbin plugins and the picture maker. It ended `finished` in
  87 seconds: five Mobbin searches ran, the three plugins' skills were
  offered, one picture was kept in the job's folder, and nothing else was
  on.
- **A real Antigravity job on the same Mac** (agy 1.6.6, from
  `2cbe731`): the same kind of look with the Mobbin and Stitch plugins and
  the picture maker. Twelve Mobbin searches and two Stitch calls went out,
  one search failed on the way, and the bridge's count matched agy's own
  record where agy's own summary had miscounted. Sixteen other plugins
  were hidden, nothing else was used, and `.agents/plugins.json` was gone
  again afterwards. Google's picture service had no room at that moment,
  so the picture was not made, and the job ended `picture-missing` and
  said why, as it should. A second job later that morning made its
  picture and ended `finished`, with the picture in the job's folder.
- **A brief that names Mobbin and none of its tools** was refused there
  before anything started, with the list of Mobbin's tools.
- The bridge's tests, with new ones for both agents: names matched and
  refused, what is on asked back, tools refused, pictures kept or
  missing, helpers' records read, the hidden plugins put back. The whole
  suite, 314 tests with 3 skipped there, ran in the cloud at `560aaf3`,
  before the second review's fixes; after them, the 75 that touch what they
  changed, and after the second look on GitHub, the 41 for agy, helpers and
  pictures. Three checks in one test fail there only because that container
  runs as root, which can write to a folder marked read-only
  (`test_a_codex_job_runs_a_clean_copy_of_the_guard`).
- **Against the real Codex 0.180.0**, in the cloud with stand-in servers:
  a server switched off in its settings came on for the job that named it,
  and a changed plugin hook changed what the hook check is kept for.

## Not verified

- A tool that writes to an outside service was never called: no job
  needed one.
- The fixes to the second review's findings had no review through the
  bridge of their own.
- agy write jobs stay paused (docs/AGENT-BRIDGE.md, "agy write jobs are
  paused"), so tools in one are tested only with a stand-in for agy.
- Each measurement above holds for the version it names. After an update,
  Codex's switches are checked by the job itself, before it starts; agy's
  are seen only in the job's record.

## Follow-ups

- An agent asking for a tool in the middle of its job, and the later
  stages (docs/work/agent-bridge-next.md).
- agy's hook where no job can write it, which ends the pause on its write
  jobs (docs/HANDOFF.md, *Next steps, in order*).
- Codex 0.180.0 warns that `-c model_reasoning_effort` will go and
  `--effort` replaces it: the bridge moves to whichever the installed
  Codex offers.
