# SonarQube Cloud and Graphify removed

*2026-12-08. This pull request (`claude/project-thread-l8g79u`). A cloud
thread, which cannot build or run the app; CI is its build.*

## What changed and why

The owner decided to remove SonarQube Cloud and Graphify, because
neither gave them anything they used (docs/DECISIONS.md, *SonarQube
Cloud and Graphify removed*). Nobody using Brickson notices anything:
neither tool touched the app.

Both were GitHub apps, set up on their own websites. A search of every
tracked file for "sonar" and "graphify", in any case, found no settings
file, script, workflow step, ignore entry, agent setting or badge for
either, so nothing in the repository ran them. What changed is the
documents that told agents about them:

- docs/DECISIONS.md: a new decision, *SonarQube Cloud and Graphify
  removed*, with what covers the ground they did, what an agent does if
  either still posts before the owner uninstalls it, and the owner's
  steps outside the repository. *Code review*'s 2026-11-19 and
  2026-11-26 bullets, *Code scanning*'s AI Scan bullet and the
  *`main` ruleset* table now say both are gone. *SonarQube Cloud's
  alerts* keeps its title, which two scripts cite, and its rule for how
  a script hands a value to another program; what it said about
  answering and dismissing alerts is marked as ended, and it gains a
  verdict for each of the ten alerts still open, since deleting
  SonarQube Cloud's configuration deletes them.
- docs/DECISIONS-INDEX.md: the new decision's line, and *SonarQube
  Cloud's alerts*' line rewritten to match.
- docs/HANDOFF.md: the code scanning and reviewer paragraphs.
- README.md: the sentence saying SonarQube Cloud analyses every pull
  request.

AGENTS.md never named either tool and is unchanged. Dated records in
`docs/log/`, the decisions' history (such as the findings Graphify and
SonarQube Cloud raised on #140) and code comments crediting them are
left as written: they say what happened then.

## Commits

The commits of this pull request, from `a40b99f` (`main` after #140).

## Verified

- The search: `git grep -n -i -I -E 'sonar|graphify'` over the whole
  tree, before and after the change; what remains is history or the
  kept section title.
- The `main` ruleset, read through GitHub's API: required checks
  "Unit tests" and "UI tests", code scanning results from CodeQL only,
  conversations resolved. No classic branch protection. Neither tool
  was required.
- #140's last head, `8c5de1a`, carried check runs from both apps
  ("SonarCloud Code Analysis", "Graphify", "Graphify Formal
  Verification"), so both apps were still installed on 2026-12-08.
- GitHub's code scanning API listed ten open SonarCloud alerts on
  `main` (20 to 22, 34 to 39 and 45), all in Python scripts. Each was
  read against the code at the line it names; none is a defect (the
  verdicts are in *SonarQube Cloud's alerts*).
- After the first review: Codex found that resolving whatever either
  app posts with one line could drop a real defect; such a finding is
  now checked against the code first. The verifier found "no scanner
  reads the Swift code" true only once the app is uninstalled, and the
  ten alerts unchecked; both are fixed.
- SonarQube Cloud's public API: the organization `brickson` holds one
  project, `MiddleAgedBanana_Brickson`.
- The Python checks in AGENTS.md, *Build and test*, passed in this
  cloud thread; the privacy check ran with `--no-list`.

## Not verified

- The owner's steps outside the repository (deleting the SonarQube
  Cloud organization, uninstalling both apps, deleting SonarQube
  Cloud's code scanning configuration) are not done yet. The way to
  each comes from GitHub's and Sonar's documentation, not from opening
  the pages, which need the owner's sign-in.
- The app was not built here; nothing in it changed.

## Follow-ups

- The owner: the three steps in docs/DECISIONS.md, *SonarQube Cloud and
  Graphify removed*.
- `docs/HANDOFF.md`'s state line at the top still reads as of
  2026-11-26; the repository-wide cleanup the owner asked for brings it
  up to date.
