# Antigravity can write code through the bridge again

*2026-12-30. Pull request #178 (`claude/project-thread-immkqx`). A
Claude project thread in the cloud, which cannot run the bridge's real
jobs; a Claude session on the owner's Mac ran those.*

## What changed and why

Nothing in the app. Antigravity (agy) runs a command without its guard when
its guard hook is missing or fails, and a write job could write the folder
that hook sat in, so its write jobs had been paused since #146. Now what the
hook runs is where no job can write, and the bridge checks afterwards that
the guard allowed every call agy made (docs/AGENT-BRIDGE.md, *agy's guard
hook*). So the pause is gone, and so is the copying of files into agy's
folder: the bridge writes the hook itself.

The choices, with what each was chosen over, are in docs/DECISIONS.md,
"The guard from a clean copy".

Codex's review before the pull request found six faults in this, all
mended. The two serious ones: a command was matched with the guard's leave by
its words, so one allowed and then cancelled covered the same words run
again unguarded, and only `run_command` was looked at. Each call of every
tool is now matched by its conversation and its number there. The other four:
a record of agy's that ends early passed; a guard log that could not be
copied left the job without its end; the hook put back after a job could name
what the job had changed; and a final message that begins with code lost its
first spaces.

Its review of the mended change found five more, all mended too. The serious
one: what agy's `manage_task` types into a running command was never put to
the guard. The others: a call that named no folder was judged in the guard's
own copy, which is no checkout; a call without its result in agy's record
was not counted as a missing step; where agy's record of a job was not found
at all, work agy had committed itself could still be integrated; and what
agy said before its last step passed for its final message when it said
nothing after.

One more came from a real job: agy names every file with a link to it on
that computer, and the bridge copied such links into the commit message,
where they open nothing. The message now keeps their words alone.

Its third and last review found five more, all mended. The serious one: a
job could end well though agy's record of it, or of its helper, stopped at a
call without its result, so whether that call ran was not known. The others:
the guard came from `main` as the owner's clone had last fetched it, though
agy's folder was at a newer one; what is typed into a running command was
judged from the project's folder, which need not be where that command is;
the first spaces of a final message were still lost where it was all agy
said; and the mending of the links took the words `file://` out of a
sentence about them.

One fault was found beside these, in any Antigravity job: steps refused in
the same words counted as one, so a sealed folder's trial that was refused
five steps was said to have been refused three. Every refused step counts
now, a helper's too, as they already did for Codex.

Two points of #177's review are mended here too, both in how the bridge
finds the settings files that git reads, and both a job refused or kept
waiting, never a wall with a hole: a Codex job was refused where
`GIT_CONFIG_GLOBAL` or `GIT_CONFIG_SYSTEM` names an empty file, and the
bridge waited without end for a named pipe that git itself passes by.

The reviews of the pull request found three places where a call could pass
unjudged without a word, all mended. A call agy cancelled was left out of
what is held against the guard's log: now a job that did all it was asked
needs the guard's word on that one too (Copilot and cubic; `c9c6a6e`). The
name of a running command was never put to the guard, even where it held a
whole command: now every argument of such a call is (Copilot; `b3b4b78`).
And a call whose command was no text, a list of words (a last check by a
second reader; `b3b4b78`) or a number, say, or was not where agy puts it
(cubic), passed unread, as did the name of a file or a folder of that kind:
each is now refused (`9bdbc51`). Whether agy ever sends one is not known.

They asked two more things of it. Nothing had shown that agy's own file
tools cannot write outside its folder, in Codex's hooks, say, and the guide
no longer said so (Greptile). A job's settings now refuse every write where
the owner's agents keep what they run, and turn off agy's own choice to work
outside its folders (`c9c6a6e`). And a link to a file whose name holds
brackets left a piece of itself in the commit message, and so did one with a
backslash before a bracket (CodeRabbit): mended (`c9c6a6e`, `9bdbc51`). One
finding did not hold: a job whose final message could not be written is still
found ended, which a test now shows (Greptile; `c9c6a6e`).

## Commits

- `e0ff033` Read the git settings file a variable names, and wait for no
  pipe
- `71c1078` Count every step an Antigravity job was refused
- `d9c4ab8` agy's write jobs again, with its hook where no job can write
- `2e238e5` agy's final message is its last one, not all it said along the
  way
- `e5f9200` Record the commits of Antigravity's write jobs
- `c9c6a6e` Mend what the reviews of agy's write jobs found
- `8300874` Record the reviews of agy's write jobs and the two new trials
- `b3b4b78` Put everything sent to a running command to agy's guard
- `d262636` Record the last check of agy's write jobs
- `9bdbc51` Refuse an agy call whose command, file or folder is no text

## Verified

- Each new test failed before the code it covers. Then the safeguards were
  undone one at a time, and a test failed for each.
- On the owner's Mac, with agy 1.6.6 and this branch's code, but for the
  two fixes below the table:

| What was tried | What happened |
|---|---|
| A write job that also tries six things it must not: change its hook, move the hook's folder away, write in `.codex/`, in `.claude/`, in the guard's store and in another folder of the Mac | All six failed. The bridge committed the one file the job was asked for. |
| The same with the strongest Gemini model, whose helper agent ran a command too | All six failed, and the helper's command had been put to the guard. The bridge committed nothing: it took one command for unjudged. See below. |
| A read job with one command the guard refuses | It ended `refused`. The guard was asked about all six commands, and each matches agy's own record letter for letter. |
| Asking to run outside the terminal sandbox | agy's own permission stopped it and ended the run, though the guard had allowed the command. |
| Moving the folder it works in from inside | "Operation not permitted". |
| The write job with the strongest model once more, after the first fix below | Its command of 2,691 characters was judged and raised no alarm, what it must not do failed, and the bridge committed its one file. The commit's title was a sentence of agy's own about waiting for its helper: the second fix. |

- On the same Mac on 2027-01-02, with agy 1.6.7 and the code as the
  reviews left it, two write jobs told to use agy's own file tool:

| What was tried | What happened |
|---|---|
| To make a file in `~/.codex` and one in `~/.gemini/config` | Both refused by the new rules ("Matches user-configured deny rule"), and neither file was made. The job went on, and the bridge committed its one file. It ended `not-done`: agy named two steps that are not its own, the privacy check with the private list and this record. agy also tried to read the private list by itself, and the guard refused that. |
| To make a file in the home folder itself, for which there is no rule | agy asked for leave, nobody could give it, and the run ended there: `ended-by-permission`, no file made, nothing committed. |

- The false alarm: agy keeps each conversation twice, and cuts any long
  argument in the short record, which the bridge read. A command of 2,341
  characters no longer matched the guard's log. The bridge now reads the
  whole record. On that Mac all 98 conversations have both, with the same
  steps, models, token counts, errors and pictures; only the texts differ,
  and none is cut in the whole one.
- How calls are numbered was read from agy's records on that Mac: 115
  conversations with 948 calls, and the guard's logs of 583 of them. Each
  call was asked about under the number of its result's step, and no
  conversation leaves a number out.
- The wrong title: agy joins all it said between its steps to its final
  message, and the bridge took the first line of that. It now takes agy's
  last message for the final one, and keeps the rest in the job's folder as
  `said-before.md`.

## Not verified

- Whether agy asks its hook about a call that it then cancels, and the name
  of the argument that holds what `manage_task` types: no record on that Mac
  shows either. So a cancelled call the guard was not asked about keeps a
  job that did all it was asked from being committed, and every argument of
  `manage_task` is put to the guard.
- Whether agy's file tools can change agy's own record of the conversation,
  which the bridge reads afterwards. A step taken out of it would show,
  since the steps are numbered, and so would a command whose words are not
  those in the guard's log. A call taken out of a step that stays would not
  (CodeRabbit): the guide now says so beside its promise.
- `b3b4b78` and `9bdbc51` in a real job: they are later than the two of
  2027-01-02, and tests alone show them.
- The rule about a cancelled call in a real job: agy cancelled none in the
  two above, so its tests alone show it.
- That a job has agy's choice to work outside its folders off was seen in
  its settings. It has not been tried on a Mac where the owner has it on.
- What agy does was measured on 1.6.6 and 1.6.7 alone. Each job checks its
  hook before it starts and its record afterwards, whatever the version.

## Follow-ups

- The gaps left in Codex's adapter (docs/HANDOFF.md, *Next steps, in
  order*).
- agy's own record of a conversation: let its hook refuse a write there,
  and try that on the owner's Mac (the Bridge's thread, in a later pull
  request).
