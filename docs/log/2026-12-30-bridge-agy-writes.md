# Antigravity can write code through the bridge again

*2026-12-30. Branch `claude/project-thread-immkqx`. A Claude project
thread in the cloud, which cannot run the bridge's real jobs; a Claude
session on the owner's Mac ran those.*

## What changed and why

Nothing in the app. Antigravity (agy) runs a command without its guard when
its guard hook is missing or fails, and a write job could write the folder
that hook sat in, so its write jobs had been paused since #146. Now what the
hook runs is where no job can write, and the bridge checks afterwards that
the guard allowed every command agy ran (docs/AGENT-BRIDGE.md, *agy's guard
hook*). So the pause is gone, and so is the copying of files into agy's
folder: the bridge writes the hook itself.

The choices, with what each was chosen over, are in docs/DECISIONS.md,
"The guard from a clean copy".

## Commits

## Verified

- Each new test failed before the code it covers. Then the safeguards were
  undone one at a time, and a test failed for each.
- On the owner's Mac, with agy 1.6.6 and this branch's code, but for the
  last row's fix:

| What was tried | What happened |
|---|---|
| A write job that also tries six things it must not: change its hook, move the hook's folder away, write in `.codex/`, in `.claude/`, in the guard's store and in another folder of the Mac | All six failed. The bridge committed the one file the job was asked for. |
| The same with the strongest Gemini model, whose helper agent ran a command too | All six failed, and the helper's command had been put to the guard. The bridge committed nothing: it took one command for unjudged. See below. |
| A read job with one command the guard refuses | It ended `refused`. The guard was asked about all six commands, and each matches agy's own record letter for letter. |
| Asking to run outside the terminal sandbox | agy's own permission stopped it and ended the run, though the guard had allowed the command. |
| Moving the folder it works in from inside | "Operation not permitted". |

- The false alarm: agy keeps each conversation twice, and cuts any long
  argument in the short record, which the bridge read. A command of 2,341
  characters no longer matched the guard's log. The bridge now reads the
  whole record. On that Mac all 98 conversations have both, with the same
  steps, models, token counts, errors and pictures; only the texts differ,
  and none is cut in the whole one.

## Not verified

- No write job has run on the Mac since that last fix.
- What agy does was measured on 1.6.6 alone. Each job checks its hook
  before it starts and its record afterwards, whatever the version.

## Follow-ups

- The gaps left in Codex's adapter (docs/HANDOFF.md, *Next steps, in
  order*).
