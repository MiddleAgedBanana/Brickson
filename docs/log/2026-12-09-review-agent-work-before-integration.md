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
resolved empty pick leaves a receipt. The guide covers recovery for reviews
created before the bridge stored the job start. See “The agent bridge” in
`docs/DECISIONS.md`.

## Commits

- `6113af1` added review and integration on top of #142.
- The commit that adds this line addresses the review findings, including
  signed Git configurations, job ancestry, import names and recovery.

## Verified

- On macOS, ran `python3 scripts/test-agent-bridge.py -v IntegrationTests`
  with temporary repositories and stand-in agents. Reproduced signing,
  protected-path, history and recovery failures before correcting them.
  Confirmed TERM and INT wait for Git during merges and second picks.
- In three scratch copies, removed parent diffs, case folding or the
  fetched-tip comparison. Each corresponding test failed. The hook fixture
  now adds a previously absent post-checkout hook.
- Reproduced an ignored file being overwritten during abort. The bridge
  now checks for local collisions before restoring the base.

## Not verified

The fixtures exercise real Git with stand-in agents. They do not run a live
agent session or exercise the iOS app. See the PR for checks on each push.

## Follow-ups

If #145 lands first, merge main and reconcile the pre-push hook and its tests.
