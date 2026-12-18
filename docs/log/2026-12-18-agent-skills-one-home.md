# Agent skills in one place on the owner's Mac

*2026-12-18. Pull request #151 (`claude/agent-skills-one-home`). Claude,
in a thread on the owner's Mac.*

## What changed and why

Nobody using Brickson notices anything. For people working on it, the
agent skills on the owner's Mac (folders of instructions that Claude
Code, Codex and Antigravity load when a task needs them) were tidied in
that thread, outside this repository, and two documents said things that
were no longer true.

- Brickson's skills had been copied by hand into ignored folders of the
  main checkout only (`.agents/skills`, with links in `.claude/skills`,
  and Apple's export in `xcode-skills`). Agents in `~/code`, in the
  other Brickson folders and in cloud sessions never saw them. They are
  now installed once for all three agents in `~/.agents/skills`, with
  the skills tool's links for Claude Code and Antigravity, and the
  ignored copies are in a backup on the owner's Mac.
- Before the move, nothing tracked in this repository read those ignored
  folders while running: the bridge uses only `.agents/hooks.json` and
  `.agents/hooks/` in agy's folder, and `scripts/test-docs.py` builds its
  own `xcode-skills` in a temporary folder.
- `docs/GETTING_STARTED.md` gains *Agent skills on your Mac*: where the
  skills live, how they stay pinned and are updated, that cloud sessions
  have none, and where Apple's skills are exported after a new Xcode.
- `docs/HANDOFF.md`, next step 6, said the `xcode-skills` folder could be
  deleted. It is gone, so the step now says there is nothing to do.
- `AGENTS.md`, *Skills*, is unchanged: it names no folder, and the file
  has 9 bytes of room under the 32 KiB Codex reads.

## Commits

One commit on `claude/agent-skills-one-home`.

## Verified

- On the owner's Mac, each agent's own list of skills, read in `~/code`,
  `~/code/brickson` and a Brickson worktree: Claude Code lists each
  installed skill once, and so does Codex, apart from six App Store
  Connect skills its own settings turn off. Antigravity lists all but
  the two App Intents skills from Apple, whose descriptions are longer
  than the 1,024 characters the Agent Skills standard allows.
- `python3 scripts/test-docs.py` and the privacy check, on this branch.

## Not verified

- No app code changed, so nothing was built or run.
- What Antigravity's editor (as opposed to its app and command line)
  lists: it reads only `~/.gemini/config/skills`.

## Follow-ups

- The two App Intents skills in Antigravity: the owner chooses whether
  to leave them to Claude Code and Codex (Apple's text is not shortened).
- Cloud sessions have no third-party skills; committing them to this
  repository was decided against for now.
