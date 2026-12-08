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
- docs/HANDOFF.md: the code scanning and reviewer paragraphs, and the
  state paragraph at the top, which still read as of 2026-11-26.
- README.md: the sentence saying SonarQube Cloud analyses every pull
  request.

AGENTS.md never named either tool and is unchanged. Dated records in
`docs/log/`, the decisions' history (such as the findings Graphify and
SonarQube Cloud raised on #140) and code comments crediting them are
left as written: they say what happened then.

## Commits

- `da4796a` Record that SonarQube Cloud and Graphify are removed.
- `506e300` Keep checking what either removed app still posts.
- `023de6a` Give the ten open alerts a verdict before they go.
- `c7f0dbb` Answer cubic's review of the removal record.
- The commit that adds this line: record the simulator crash in CI's
  first run.

## Verified

- The search: `git grep -n -i -I -E 'sonar|graphify'` over the whole
  tree, before and after the change. No settings file, script, workflow
  step or other setting for either tool remains; the matches left are
  dated history, the kept section title and the documents this pull
  request writes (the new decision, the handoff's pointers to it, this
  record), and code comments that credit the tools or cite *SonarQube
  Cloud's alerts*.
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
- CI's first run, on `da4796a`: every job passed except "UI tests on
  iPhone, part 2 of 3". There the app crashed 8 s after a launch in
  `LibraryTests.testTheLibrarysScreensPassTheAuditInDark`, before Home
  appeared: the result bundle's crash report shows `EXC_BAD_ACCESS
  (SIGBUS)` on the `AXBinaryMonitorQueue` thread, in
  `-[NSTaggedPointerString hash]` under `AXCoreUtilities`'
  `-[AXBinaryMonitor _loadedImagePathsMatchingName:]`, the simulator's
  accessibility support loading its bundles, with no frame of
  Brickson's on that thread. The next launch, for the light version,
  took 62.4 s and Home did not appear within 90 s; the runner's three
  cores were busy throughout (`simulator-load-iphone-part2.txt`). The
  app's code is `main`'s, whose run on `a40b99f` passed every part.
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
