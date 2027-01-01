# A bridge job reads the websites it needs, and says what it left undone

*2026-12-30. Pull request #175 (`claude/project-thread-immkqx`). A Claude
project thread in the cloud, which cannot run the bridge's real jobs; a Claude
session on the owner's Mac ran those.*

## What changed and why

Nothing in the app. On 2026-12-22 an Antigravity (agy) job was to check 31
of Apple's support pages. Its sandbox lets it read developer.apple.com
alone, so it read none, answered "not found" 31 times, and the bridge
said `finished`. Two changes, one for each half of that:

- **`sites:` in a brief** names the websites the job may read beside
  Apple's documentation, for Codex and agy alike (docs/AGENT-BRIDGE.md,
  *Which websites a job may read*).
- **`Not done:`**, the line every job given by a brief is asked to end on.
  The bridge reads it, and a job that left something undone, or does not
  say, ends `not-done` and never `finished`. A Codex review has no brief
  and is not asked.

The choices, with what each was chosen over, are in docs/DECISIONS.md,
"The agent bridge".

What agy opens to a command was measured on the owner's Mac with agy
1.6.6: its commands go out through agy itself, which follows the same
list of websites, so an allowed one answers and any other gets 403. The
bridge does not look for those answers in the job's output, because a
website can answer 403 for reasons of its own: the `Not done:` line is
what says it. agy's own web search is apart from the list and answers
from the whole web.

One mistake was found when this met the rooms' last changes, and fixed
here: a job whose brief named only websites had Codex list its servers'
tools before the job, which starts every server the owner's settings
hold. It is now asked for its settings alone.

Codex reviewed the change, together with the emptying of a room's
temporary folder, before the pull request opened. It found five faults,
none of them P1, and all five are fixed here, each with a test that
failed first:

- The check that Codex runs its guard hook had web search on, by the
  owner's own settings, in a room too. It is now off there.
- What an agent said it left undone was repeated in the job's summary
  also when the privacy check had refused the work.
- `Not done:` with no word after it counted as "nothing left".
- `sites: ,` was read as if the line were not there, so as no limit.
- An empty folder in a room's `tmp/` that nobody may look into was no
  longer removed.

The first real jobs with `sites`, on 2026-12-31, showed that one sentence
here was not true. The guide said Codex's search answers from the named
websites alone. It does; but Codex's web tool also opens pages, and it
opened `www.w3.org`, which its brief did not name. OpenAI fetches those
pages, so no setting, wall or hook on the Mac is asked. The job is now told
not to, the bridge reads in Codex's record which websites it got pages
from, and one the brief does not name ends the job `other-website`. The
same gap was in a room, which this closes there too: before, a job in one
could have opened this public repository and still ended `finished`.

Codex reviewed the change again with that in it, and found three smaller
faults. Two are fixed here: the words of `Not done:` were still repeated in
the summary where the work of a job was not committed for another reason
than the privacy check, so had never been put to it; and a page Codex got
whose address its record leaves out counted as no page at all. The third
stays, and is written down with its reason in docs/DECISIONS.md: agy reads
a website with a command, and nothing in agy keeps that command from sending
something there too. The job is now told only to read, and it has no sign-in
to send with.

A third review named that gap again, as the one thing that needs the owner's
word: docs/DECISIONS.md says so now, and the pull request asks. Its two other
points are fixed. A write job that changed nothing repeated the words of
`Not done:` though no check had read them, and the check now reads those words
exactly as the summary repeats them. A page without an address in Codex's
record counted for nothing where another page of the same call had one. And a
real job showed two more: the words lost a backtick at their start, and a job
said that it could not run `git fetch`, which no job can; it is told so now.

A last check before the merge found a claim nobody had tried: that an
Antigravity job holds no sign-in a command could send to a website. On the
owner's Mac, with made-up names, a job's command saw no keychain, and neither
the keychains' folder nor `~/.ssh` was open to it; but it was told a variable
the bridge had been started with, in the job in which it also reached
`support.apple.com`. The bridge now keeps back from such a job every variable
named as keys and passwords are. The same check found that a Codex review was
said to be asked for `Not done:`, and CodeRabbit that a website written with
the dot that may end its name counted as another one.

Before it comes a smaller change to rooms, in its own commit. A room's
temporary folder is emptied after a job, unless one of the job's programs may
still be running; then the next job's start empties it. A job that left
folders nested deeper than Python follows ended the bridge there, before it
had a summary; the folder is now emptied however deep it goes, and through no
link that leads out of it. A folder whose permissions a job changed is named
in the summary even when it is empty.

One fix to the bridge's own tests goes with that: a run that is told to stop
twice also ends the tests it started where `ps` cannot be run, and says what
it could not look for. Before, it stopped with an error and left them
running.

## Commits

- cec7d47: a room's temporary folder is emptied however deep it goes, and
  the fix to the bridge's own tests.
- 8b7e529: `sites:` and `Not done:`.
- 759d3d4: records the pull request and these commits.
- 419dabb, after the reviews: the keys and passwords, the dot, a test for
  each switch of a room's wall, and the sentences corrected here.
- 7d00700 and 236f7b0, after the second look: four more ways a variable with
  a password or key in it is named.

## Verified

- Each new test failed before the code it covers.
- The code that names another website was broken on purpose in 13 ways, one
  at a time. A test failed for 12; the last, a page of a website under a
  named one, had no test and has one now.
- The tests for websites, for `Not done:` and for rooms pass in the cloud,
  on Linux, against stand-ins for both agents.
- Two real jobs on the owner's Mac on 2026-12-31, one of each agent, with
  the same brief: five claims about Apple's settings, to check against
  pages of `support.apple.com`, on two versions and two devices. Both ended
  `finished`, agreed on all five claims, and ended on `Not done: nothing`.
  They ran from a later state of the bridge that holds this change.
- Asked for a page of a website the brief did not name, agy was refused it
  (403) and Codex got it, as said above. A later Codex job on the owner's
  Mac, told to open one on purpose, ended `other-website` and named it.
- What an Antigravity job's commands can reach, on the owner's Mac on
  2027-01-01, with made-up names, as said above. It too ran from a later
  state of the bridge, which makes a job's environment the same way.

## Not verified

- agy's first plain `curl` to `support.apple.com` got 429, so it went on
  under the name of a Safari browser, which its brief had not asked for.
  The bridge says nothing of that.
- A program that goes round agy instead of through it.
- No real item of the keychain was asked for, only one that does not exist;
  a job's command was shown no keychain at all, where the owner's own
  terminal was shown two.

## Follow-ups

- An agent asking for a tool, or a website, in the middle of a job
  (docs/HANDOFF.md, *Next steps, in order*). *(this thread; the next pull
  requests of the bridge)*
