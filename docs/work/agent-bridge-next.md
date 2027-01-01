# The agent bridge's next steps

*Roadmap: none (the owner's tooling, not the app). Owner: a Claude Code
thread. Status: building. Stage 0 is merged (#146); the first half of
stage 1, tools chosen per job, is built (2026-12-30,
[`log/2026-12-30-bridge-job-tools.md`](../log/2026-12-30-bridge-job-tools.md)),
and of stage 2 the part that needs no network for Codex's commands: a
brief names the websites its job may read (2026-12-30,
[`log/2026-12-30-bridge-sites.md`](../log/2026-12-30-bridge-sites.md));
asking for more in the middle of a job, Codex's commands on the network,
and stages 3 and 4, are a plan only.*

## Intent

- **Problem:** the owner still carries every message between Claude,
  Codex and Antigravity (agy). The bridge hands a job from Claude to
  Codex or agy one way only, with the plugins, servers and tools its
  brief names beside the agent's own (since 2026-12-30; before that, none
  beside them), Codex's commands off the network and agy in its default
  mode. When an agent needs a tool, a permission or another
  agent's help, the owner has to relay it by hand.
- **Proposed outcome:** each app works in its own harness, with the
  tools the owner added there, and the apps pass jobs and questions
  to each other the way the owner does now. The owner stops being the
  go-between, but still decides what is allowed: nothing is widened
  without an answer from whoever is allowed to give it.
- **Who and what it affects:** the owner and the threads that build
  Brickson; `scripts/agent-bridge.py`, its tests and docs/AGENT-BRIDGE.md.
  Nothing in the app.
- **Constraints:** AGENTS.md, *Guardrails for agents*, and
  docs/DECISIONS.md, "The agent bridge": the guard and the privacy check
  in front of every job, no sandbox bypass, no cloud tasks or remote
  agents, never a sign-in by an agent, quality over speed.
- **Open questions:** none open. What the job-giver may grant without
  asking was the owner's to answer, and is recorded (docs/DECISIONS.md,
  "What the job-giver may grant without asking"). Each stage finds out
  what the installed agents offer when it is built, and records it.

## Spec: three rules for every stage

1. **Find out, never pin.** At each job the bridge reads what the
   installed agent offers (its own help, its tool and model lists) and
   matches what a step needs to what it finds. A capability it cannot
   find refuses that step and says which; nothing is guessed. No
   version, model or option is written in as "the" one, so an update to
   Codex, agy or Claude Code changes what the bridge finds, not whether
   it works. Today all three can end a turn with an answer in a shape
   the caller gives them and continue a session by its id: the stages
   below are built on those two abilities.
2. **Ask, never widen.** An agent that needs more than its job gave it
   ends its turn with a request in that shape (what, why, for this job
   only). The job-giver answers, and the same session continues with
   the answer. The line is the owner's (2026-12-08): anything the owner
   has already added to that app (a plugin, MCP server, connector or
   skill they installed and signed in to), switched on or off, the
   job-giver may switch on for one job without asking; something new to
   install, or a new sign-in, goes to the owner. An agent's words never
   count as the owner's approval, and what a tool does that leaves the
   Mac and cannot be undone (sending a message, posting, paying) still
   asks the owner first, as it does today.
3. **Every new power comes behind the guard.** Each stage adds a check
   to the bridge's tests, a real job that proves it, and a line in
   `summary.json` saying what was granted and used.

## Plan: five stages, one pull request each, in order

| Stage | What it adds | What proves it on a real job | What keeps it safe |
|---|---|---|---|
| 0. Guard from a clean copy | The guard that Codex's hook and `status` run comes from a copy no job can write to; a Codex job that changes the guard's code is refused (a job can still propose a change in words); the guard's wrong refusals are fixed. | A real Codex job that edits the guard's code is refused and its change is not committed; one that only describes a change finishes. | Each refusal narrowed or added is named in the pull request, with tests. |
| 1. Tools chosen per job, and asking for more | The job-giver names the tools a job needs from everything the owner has added to that app, on or off, read from the app's own lists at the time. An agent may end with a request for another tool or a permission; the job-giver switches on one the owner already added, refuses, or asks the owner for anything new, and the session continues. | A real Codex job and a real agy job that need a tool they were not given, one the owner added but left off, ask for it by name, continue with it and finish. A request for something the owner never added reaches the owner and is not granted. A tool the app does not list is refused before the job starts. | Only tools the owner already added; switched on for one job, and the app's own settings left as they were; every grant is recorded; the guard still answers every command. |
| 2. The internet for jobs that need it | A job may ask for the network. Codex's workspace sandbox opens it for that job only (its setting is found at the time: since 2026-12-31 it is in the permission profile each job has); for agy, whatever its own settings offer when the stage is built, which that pull request finds out and records. | With the network on, a real job reads a public page (an Apple documentation page); with it off, the same job cannot. Its commit still passes the privacy check, and a push from the job is still refused. | Network only for a job that asked and was granted; pushes stay refused; no GitHub tokens in the job; never a sign-in. |
| 3. agy in Auto mode | agy jobs may run in agy's Auto mode, as the owner uses it, only while agy's sandbox is on, its guard hook is installed exactly and its adapter is Codex's own. | A real agy write job in Auto mode finishes; a command the guard refuses stays refused in Auto mode (the canary Codex's hook check uses today); the mode agy records is checked against the one asked for. | The bridge refuses Auto mode when any of the three conditions fails, and ends the job `unsafe-settings` if agy ran in another mode. |
| 4. Two-way jobs and questions | An agent can hand part of its job, or a question, to another app: it ends with a hand-off (to whom, what, why), the job-giver runs it as a bridge job of its own, and the asking session continues with the answer. Claude can be asked too. | A real chain with nobody relaying: Claude gives Codex a job, Codex asks agy a question, agy's answer reaches Codex, and Codex finishes. Each step has its own job folder, linked to the one before. | Every step is a full bridge job with every check; a limit on steps per chain and on time; no agent can hand off what it was not allowed to do itself; only the owner grants what the owner has not allowed. |

Stage 0 is the guard pull request the owner chose on 2026-12-08
(docs/DECISIONS.md, "The guard from a clean copy"). It covers the jobs
the bridge runs; the same protection for every Codex session in a
Brickson folder, and for agy's hook, is a pull request of its own after
#143 and #145 merge (docs/HANDOFF.md, *Next steps, in
order*). The first half of stage 1 went ahead of it, because it touches
neither the guard nor its hooks, and because every design job was waiting
for it. Each later stage starts only
once the one before is merged and its real job has run.

- **Files that change:** `scripts/agent-bridge.py`, its tests in
  `scripts/test-agent-bridge.py` and docs/AGENT-BRIDGE.md; for stage 0
  also the guard adapter's source in `scripts/agent-hooks/` and the
  guard itself. Nothing in the app.
- **Risks:** a stage that widens what a job can do without the guard
  seeing it. Each stage checks, in its tests and its real job, that the
  guard still refuses its canary (`git add -A`) inside the widened job,
  and `summary.json` names what was granted.
- **Proof:** each stage's row above names the real job that proves it;
  its tests fail when the stage's check is removed, which its pull
  request shows.

## Decided by the owner

- **What the job-giver may grant without asking** (2026-12-08): anything
  already added to that app, whether switched on or off, for one job;
  anything new to install, or a new sign-in, is asked of the owner
  (docs/DECISIONS.md, "What the job-giver may grant without asking").
