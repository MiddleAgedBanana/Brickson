# Review agent work before integration

*2026-12-09. Built on the job cancellation and guard checks in #142.*

## What changed and why

The agent bridge guide no longer tells a thread to fetch, merge or
cherry-pick an agent's commits by hand. `scripts/agent-bridge.py review`
now owns the fetch, resolves the job's expected tip once to a full commit
ID, and stores the target base, fetched tip and ordered commit IDs in a
private record outside every agent sandbox. It displays every commit and
the complete diff with external diff and text conversion disabled.

Before any fetched file enters the worktree, review scans every commit,
including every parent of merges and intermediate commits later reverted.
It refuses changes to `.githooks/` or the `scripts/privacy-check.py` they
run, and to the bridge that owns conflict continuation. It matches paths
as the Mac's case-insensitive filesystem sees them and compares raw trees,
so executable-mode and symlink replacements cannot hide. `integrate`
accepts only the recorded full IDs: a later
replacement of `FETCH_HEAD` is irrelevant, and cherry-picks are limited to
reviewed IDs in reviewed order. Before conflict continuation, the bridge
compares trusted entries in the index and working tree with the reviewed
base and refuses staged, unstaged, untracked or ignored replacements,
including mode and symlink changes. Merge, cherry-pick and both conflict
continuations all use the bridge's existing Git wrapper with hooks,
fsmonitor and filters off for that command, and `python3 -I` excludes
repository-local startup modules. The checkout's
`core.hooksPath` setting is never changed, so its privacy hook still checks
later pushes (docs/DECISIONS.md, "The agent bridge").

The isolated real-Git regression cases create throwaway repositories and
cover a replaced `FETCH_HEAD`, added hooks, executable-mode changes,
symlink and bridge replacements, a malicious intermediate commit later
reverted, merges, ordered cherry-picks, both normal conflict continuations,
staged and unstaged trusted-file replacements, hook suppression during
integration and privacy-hook enforcement on a later push. The
getting-started guide and documentation assertion point all integration
through that workflow.

The bridge prints terminal controls visibly. It records the branch, HEAD,
conflicting commit and remaining picks before each step, and refuses a
replacement Git sequence. The pre-push hook also runs Python in isolated
mode so a module beside the checker cannot intercept its imports.
Review shows merges against each parent. Integration rejects merge picks
before applying the first pick and checks for collisions with ignored files.
The bridge keeps #142's stop handling, adapter checks and reporting when
the branch privacy report cannot be saved.

## Commits

- Require reviewed commits for agent integration.

## Verified

- Static source inspection traces review records from the authenticated
  job summary through exact full commit IDs into merge and cherry-pick.
- The trusted-path scan reads each commit and raw final trees before the
  first integration command can write fetched files into the worktree.
- Conflict continuation compares the trusted index and working tree with
  the reviewed base before Git can commit a conflict resolution.
- Merge, cherry-pick and continuation call the existing Git wrapper, whose
  per-process `core.hooksPath=/dev/null` does not write Git configuration.
- Regression source asserts the fetched tip is stable, malicious hooks are
  refused and the configured privacy hook still refuses a later push.

## Not verified

- The tests use stand-in agents. No live agent job or app build was needed
  to exercise Git integration.

## Follow-ups

- None.
