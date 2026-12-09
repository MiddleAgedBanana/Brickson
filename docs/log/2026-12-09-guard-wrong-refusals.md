# The guard stops refusing three kinds of harmless commands

*2026-12-09. Pull request not opened yet: it opens after #142 merges
(`claude/project-thread-mfxcz1`). Claude, in the thread that finished the
agent bridge's stop fixes.*

## What changed and why

The guard (`.claude/hooks/guard.py`) refused commands an agent runs every
day while it worked on the agent bridge (#140 and #142): 51 refusals in
one thread, most of them right. These three kinds were wrong, and each
one cost a turn and a rewrite of a command that did nothing the guard
exists to stop:

- **A here-document after a quoted word that spans lines.** A command
  such as `python3 -c "` on one line, its code on the next lines, then
  `"; python3 - <<'EOF'` ended the guard in a Python error ("No closing
  quotation"): the guard read the line that starts the here-document on
  its own, and that line closes a quote opened lines before it. Claude
  Code then blocked the command with a traceback in place of a reason.
  The guard now reads that line with the lines its quote opened on, and
  checks their commands with it. Where a shell is given such a
  here-document (`bash -s "` and so on), the guard still refuses it as
  one it cannot inspect: it reads a shell's here-document as the line's
  command run with `-c`, and a line read with others cannot be rewritten
  that way.
- **A quoted command substitution whose command quotes a word.** In
  `echo "left: $(ps -A | grep "a b" | wc -l)"` the shell reads the
  command inside `"$(...)"` afresh, so its own quotes do not end the
  outer ones. The guard ended them there, split the command at the space
  and refused it as one it could not read ("cannot inspect this
  push/sync destination"). It now keeps a `$(...)` in double quotes
  whole, as it already kept an unquoted one, and reads the command
  inside: what that command runs is still checked (a `git add -A` in it
  is refused as staging everything).
- **A regular expression's `.*` taken for a glob of dot folders.** The
  check that refuses a read of the folder holding the private list
  (`names_config_folder`) took `.*`, `.*?` or `.**` standing alone in a
  word for a glob that could match `.config`: in `grep 'ran .* tests'`,
  in `sed 's/<details>.*//'`, in a regular expression in Python, and in
  prose written to a file through a here-document. Fourteen of the
  thread's refusals were this one. Such a glob, at the start of a
  relative word with nothing after it, matches only the names in the
  folder it is used in. So the text check now leaves that one case to
  the guard's placed check (`reaches_list`), which already follows every
  folder each part of a command runs in (after a `cd`, `pushd`, `env
  -C`, `git -C`, `sudo -D` and the rest): where the command holds such a
  glob, any part that runs in a folder that holds a config folder, is
  one or is in one, or in a folder the guard cannot tell, is refused.
  That keeps refused what the text check caught before, including a
  program's own glob after `cd ~` (`cd ~ && python3 -c "...glob('.*')"`)
  and a regular expression used in the home folder. Everything else
  stays refused as before: `~/.*`, `$HOME/.c*`, and `'~/.*'` or
  `'/.c*'` in a program's own text; every glob with a folder or file
  after it (`.c*/b*/*`); and a word that names `.config` itself,
  wherever it stands.

What stays refused, on purpose, from the same thread: writing a file
and publishing or committing it in one command; a push or a published
file after a `;` that follows a `cd` (if the `cd` fails, the rest runs
in the first folder, where the privacy hook may be off or the file
missing); a `cd` to a folder the shell computes; a shell script read
from a file; a gh extension; and prose that names `.config` itself.

## Commits

- The commit that adds this file: the three fixes and their tests

## Verified

On the owner's Mac, with `/usr/bin/python3` (3.9):

- Three new tests, each failing on `main`'s guard first: the
  here-document test with the guard's "No closing quotation" traceback;
  the substitution test with a refusal of `echo "left: $(ps -A | grep "a
  b" | wc -l)"`; and the dot-glob test with six refusals (`grep`, `sed`,
  Python in `-c` and in a here-document, prose in a here-document, and
  `ls .*` in the repository).
- Eight mutants, each undoing one part of the fix, and each failing its
  test: the here-document line read alone again; a shell given a
  here-document after a line read with others rewritten with `-c`; a
  quoted substitution left to the lexer; a glob alone judged by its text
  again; the folders a part runs in not counted, or the glob never
  noticed; a folder inside a config folder counted as far from it; and
  a glob after `~/` or `/` counted as alone.
- Eighteen commands that move to the home folder before such a glob
  (`cd` with no folder, `cd ~/`, `(cd ~ && ...)`, `pushd`, `env -C`,
  `git -C`, `sudo -D`, `bash -c` with a `cd` inside, a Python glob after
  `cd ~`, three `cd ..` from the repository): all refused, except where
  the command itself points `HOME` elsewhere first, and `ls ~ .*`, which
  lists the home folder's names and the repository's dot files only.
- `scripts/test-hooks.py` whole, `scripts/test-agent-bridge.py` whole,
  and the other checks in AGENTS.md, *Build and test*, that run on any
  machine: all pass (the counts are in the pull request).
- Each refused command of the thread above that was wrong, run again
  through the fixed guard in the repository: all allowed but one, which
  names `.config` in prose and stays refused.

## Not verified

- The guard is a guard against mistakes, not a sandbox: a program that
  changes folder itself (`os.chdir` in Python) and then globs `.*` from
  a repository was refused before only by the text check, and now is
  not. The same program run in or after a `cd` to the home folder is
  still refused.
- A command that holds such a glob in one part and moves to the home
  folder in another is refused as a whole, even where the glob runs
  elsewhere (`cd .. && cd .. && cd .. && ls .*` from a repository two
  folders below the home folder): as before the fix, by design.

## Follow-ups

- The rest of the guard pull request planned after #142: the guard that
  Codex's hook and `status` run comes from a clean copy no job can
  write to, and a Codex job that changes the guard's code is refused
  (docs/HANDOFF.md, *Repository, CI and website*, the agent bridge).
