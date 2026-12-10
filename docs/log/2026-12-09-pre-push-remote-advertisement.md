# Verify which commits the push destination holds

*2026-12-09. Codex, codex/verify-push-destination.*

## What changed and why

Nothing in the app changes.

The mandatory privacy check used local remote-tracking refs as evidence
that the push destination already held a commit. Those refs are mutable:
local automation could point one at an unpublished commit containing a
protected personal detail, then make a new-branch push omit that commit
from inspection.

The hook now passes the exact destination location Git is about to use.
The checker asks that destination for its advertised refs from an isolated
bare Git directory that retains connection and authentication settings but
cannot apply repository aliases, includes or URL rewrites a second time. It
excludes only advertised object IDs that exist locally and resolve to
commits. Local `refs/remotes/*` names no longer enter the pre-push revision
set. Failed or malformed advertisements add no exclusions. Existing tips
supplied by Git still count when they resolve locally to commits. See
“Personal details stay out of the repository” in docs/DECISIONS.md.

## Commits

The commit introducing this entry includes the fix and tests.

## Verified

On the Mac over #142, 155 privacy tests, 232 hook tests and nine focused
bridge tests passed. Restoring the ordinary lookup in a control copy let
the protected push through and failed the regression. With the fix, Git
refused that push and accepted a clean branch.

On the final branch, all 954 repository tooling tests passed, including
the full 190-test bridge suite. The iPad simulator unit suite passed.

## Not verified

The local regression does not exercise hosted authentication failures.

## Follow-ups

Reviewers should check CI before merge.
