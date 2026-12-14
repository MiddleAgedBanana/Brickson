# Review agent work before integration

*2026-12-09. PR #143 (`codex/review-agent-integration`). Codex.*

## What changed and why

The bridge records the start and tip of an agy write job. Review shows the
incoming history and checks each job commit against every parent. This
keeps owner changes on main or the destination separate from agent changes.
It refuses changes to tracked hooks, agent settings, the bridge, its
privacy checker and paths that could shadow Python standard library imports.
Both integration commands require isolated Python. The push hook also uses it.

The bridge applies reviewed IDs with signing and hooks disabled for those
Git commands. It keeps the checkout locked until Git exits, records remaining
picks before honoring a stop, and supports continuation or rollback. A
resolved empty pick leaves a receipt. The earlier guide suggested raw Git
recovery for old reviews. No such reviews are in use and those commands
miss the bridge's collision checks, so this revision removes them. The
guide now names agy write jobs and explains how to inspect files Git
leaves out of a patch. See “The agent bridge” in `docs/DECISIONS.md`.

The bridge keeps the reviewed tip reachable, previews the result of each
step before writing files and checks a merge actually included the tip.
It recognises a commit made just before a hard stop by its parents and
tree. Ignored local state can stay through conflict resolution. The
import check also works with the system Python that CI's "Script checks"
job uses.

The last review left four gaps open, each fixed with a test first.
`review` now checks that Git can preview a step (`git merge-tree
--merge-base`, Git 2.40 or later) before it prints anything, so it never
shows a review this Git cannot integrate. The first review record is
written to a temporary file and published whole, so a full disk never
leaves half a record behind. When a finished or aborted integration
cannot remove its ref or record, `--continue` removes what is left, and
a completed review never merges, picks or resets again. An empty pick is
recorded before Git skips it, so after a hard stop `--continue` counts
it as dropped instead of applying it again.

CodeRabbit's review of the merge of `main` found four more gaps and an
unclear list, each fixed with a test first. A conflict's message now
names the files Git could not merge and the `--continue` command: Git
prints them on its standard output, which a failed command's message
left out. Review refuses a detached HEAD, and integration a record that
names no branch, so the work never lands on no branch. An abort is
recorded before Git undoes anything, so a stop part way through leaves
a review only `--abort` finishes. A file where the reviews folder goes
stops plainly instead of in a traceback. The review list shows the
job's start and marks each commit `job` or `main`. Its finding on
assume-unchanged index flags was declined (docs/DECISIONS.md, "The
agent bridge").

## Commits

- `6113af1` added review and integration on top of #142.
- `fbdf1ff` addressed the first review findings, including
  signed Git configurations, job ancestry, import names and recovery.
- `1ded9bf`, the follow-up to `fbdf1ff`, covers Python 3.9, destination
  renames, hard stops, ignored local files and the second round of
  reviews.
- `35f8642`, the final follow-up, checks ignored files at the paths in
  each preview, clears branch merge options for the command, verifies
  the complete result before advancing and restores the stop decision.
- `06c4704`, with the owner's go-ahead one more push after the final
  follow-up, closes the four findings left open on `35f8642`.
- After `06c4704`, a merge commit brings in `main` at `1998fa4` (#146).
  #146 added the guard's adapter source,
  `scripts/agent-hooks/brickson_guard_adapter.py`, which the owner
  copies from the checkout into Codex's and agy's hook folders, so
  integration now protects `scripts/agent-hooks/` too. #146 also ends a
  job `guard-changed` when its commits change a file that runs outside
  any sandbox or decides what does, before review can see it;
  `test_protected_paths` now checks that stop for those paths and
  review's own refusal for the rest. The integration tests that show
  review refusing a hook file (a merge-only change, the newer-main and
  thread-change histories, and the content, mode, link and reverted
  attacks) run their job in a copy of the bridge whose hook-change stop
  finds nothing, the one line changed, since the bridge itself no longer
  lets such a job reach review. The other conflicts were both sides'
  tests and records, kept whole.
- A second merge commit brings in #145's head, `2933ffa` (the push
  destination check with `main` merged), so the two pull requests can be
  ready together. The pre-push hook and its test keep this branch's
  isolated mode (`python3 -I`) and #145's second argument, the push
  address; the handoff says #145 merges first.
- A third merge commit brings in `main` at `51bd687`, after #145
  (`7e73c56`) and #148, which moved the Python checks out of the unit
  job into a "Script checks" job of their own; this branch's bridge
  tests had pushed the unit job past its 60-minute limit. No file
  conflicted. With #148's line, `docs/DECISIONS-INDEX.md` would have
  been four bytes over its limit, so the line for "The agent bridge"
  now says "pre-job checks" for "checks before a job" (docs/DECISIONS.md,
  "When the index reaches its limit", shorten first). The handoff's
  state and open pull requests, and the known gap that #145's merge
  accepted, now say what is true after both merges.
- The last commit, one push after that merge, closes what CodeRabbit's
  review of the merge found in the bridge, unchanged since `06c4704`:
  four bugs and the unlabelled list above, so the pull request lands
  whole rather than with known gaps.

## Verified

- On `1ded9bf` the new second-pick fixture lost its ignored notes file,
  the branch strategy silently resolved a conflict, and a changed tree
  passed after both merge and pick. The decision test caught the missing
  sentence. All five passed after the fixes. The mismatch tests also
  require a retained review and successful abort.
- In a separate fixture the owner moved ten lines into a hook folder and
  changed six. With the branch rename threshold at 30 percent, the merge
  stopped in conflict, left the owner's file intact and aborted cleanly.

- On macOS, ran `python3 scripts/test-agent-bridge.py -v IntegrationTests`
  with temporary repositories and stand-in agents. Reproduced signing,
  protected-path, history and recovery failures before correcting them.
  Confirmed TERM and INT wait for Git during merges and second picks.
- In three scratch copies, removed parent diffs, case folding or the
  fetched-tip comparison. Each corresponding test failed. The hook fixture
  now adds a previously absent post-checkout hook.
- Reproduced an ignored file being overwritten during abort. The bridge
  now checks for local collisions before restoring the base.
- On macOS, the original bridge changed the checkout in all four
  combinations of a merge or pick and an owner move into `.claude/hooks/`
  or `.githooks/`. The fixtures compare HEAD, index entries, status and
  the file bytes. They also exercise a move affecting only a second pick.
- The system Python refused review before the fallback. The new tests
  check built-ins, source modules, packages and extensions without the
  interpreter's module list. A conflict fixture keeps ignored settings,
  a Finder file and cached bytecode in place.
- Killed the bridge after Git committed the first pick. Both resume and
  abort failed before the fix. Changing the landed tree must still stop
  continuation. A separate failure to remove the record must produce a
  plain message. Other fixtures require independent review refs and
  committed merges even with squash or no-commit configured.
- In disposable copies, removing the ancestry check admitted a rewritten
  history and enabling hooks on merge continuation ran the fixture's
  post-commit hook. Each made its regression test fail.
- Removing the proposed-tree comparison made the four rename tests and
  the second-pick test fail. Switching branches during the preview must
  stop integration. Abort must leave ignored files from unselected picks
  alone.
- On December 11, all eight Python suites passed with `/usr/bin/python3`
  on the Mac, including 225 bridge tests. Earlier runs had intermittent
  job setup and process-list failures. After a build database I/O error,
  the complete `CI=true scripts/test.sh unit` run passed with fresh
  DerivedData on the iPad Pro 13-inch simulator. Xcode reported 1,110
  passed, 13 expected failures, one skip and zero failures.

The final follow-up passed all eight system Python suites (994 tests).
All 229 bridge tests also passed on Homebrew Python on an unchanged
rerun after a failed process listing affected two job setup cases.
The iPhone 18 Pro simulator reported a termination signal during
`onlyTheGridFollowsTheLibrary()`. The entire built unit suite then
passed on the iPad Pro 13-inch simulator with 1,110 passes, 13 expected
failures, one skip and zero failures.

On Linux in a cloud session (Git 2.43), each new test of `06c4704`
failed before its fix: review printed a review this Git could not
integrate, a full disk left a traceback and a partial record, the
cleanup failure named no way to finish, and `--continue` applied a
skipped empty pick again. Two new tests check the tree after
`--continue` for a merge and a pick; removing that check made both fail.
With the fixes, all 235 bridge tests passed on Python 3.13 and on
Python 3.9, and all eight Python suites passed on Python 3.13 (1,000
tests).

On the merge of `main` at `51bd687`, in the same cloud session and as a
user other than root, all eight Python suites passed on Python 3.13
(1,075 tests), and the bridge's 292 tests passed on Python 3.9; three
of them skip on a volume that tells capital letters apart.

For the last commit, in the same session, each of its five new tests
failed on the merge's code: a conflict stopped with an empty message,
review accepted a detached HEAD, `--continue` merged again after a stop
during `--abort`, a review folder that could not be made left a
traceback, and the review list had no job start or labels. All five
passed after the fixes. All eight Python suites then passed on Python
3.13 (1,080 tests), and the bridge's 297 tests passed on Python 3.9.

## Not verified

The fixtures exercise real Git with stand-in agents. No live agent,
local UI or physical-device run. See the PR for CI checks on each push.
The cloud pushes ran the Python suites here on Linux only; CI's "Script
checks" job runs them again on macOS with the system Python.

## Follow-ups

None left for this pull request: #145 and #148, which it waited on,
merged first and are in this branch (*Commits*).
