# Verify which commits the push destination holds

*2026-12-09. Pull request #145 (`codex/verify-push-destination`). Codex.*

## What changed and why

Nothing in the app changes.

A stale or forged local tracking ref could hide an unpublished commit
from the check. The hook now asks the destination which refs it holds.
It uses Git's resolved location without applying URL rewrites again.
For network pushes that adds a network call. Git can run connection
programs, including those set by included configuration files.

On 2026-12-11 we changed both parsers to use Git's byte separators so
Unicode in a ref name cannot split a record. We also kept valueless Git
settings, disabled Git's terminal prompt, limited the lookup to ten
seconds and batched the object checks. A failed or malformed lookup
now warns that already-published history may be checked. Only existing
tips supplied by Git can still exclude history in that case. See
docs/DECISIONS.md, "Personal details stay out of the repository".

## Commits

- `c4aa351` Verify which commits the push destination already holds.
- `8badba4` Read Git's byte separators and bound the destination lookup.
- `7e8f288` Record the decision, the review evidence and the remaining
  gaps.
- `8378755`, documents only, restores the decision index line, which
  says what the decision chose, over what and why; the decision itself
  records the destination lookup and the `--outgoing` gap. It also
  records the hook's limits in docs/HANDOFF.md, *Known gaps*.
- `0f87aaf`, documents only, corrects that record: the assumption that
  reads and writes at the push address reach one repository does not
  fail closed, so it is the owner's to accept in the security review,
  not ours to call harmless.
- `da0690e`, tests only, pins three behaviours that no test failed
  without: a bare connection setting such as `http.sslVerify` reaches
  the lookup as true (passed on empty, Git would read it as false and
  stop checking certificates), the lookup's ten-second limit, and a
  push URL that differs from the fetch URL.
- `bb1423c`, a merge commit, brings in `main` at `1998fa4` (#146). Only
  the opening of docs/HANDOFF.md needed a hand; git merged
  docs/DECISIONS.md and `scripts/test-hooks.py`, which #146 also
  changes, on its own, in separate places.
- The commit that adds this line names each push above by its hash,
  and says that neither iPad simulator run below recorded its Xcode or
  iOS version.

## Verified

On the Mac over #142, 155 privacy tests, 232 hook tests and nine focused
bridge tests passed. Restoring the ordinary lookup in a control copy let
the protected push through and failed the regression. With the fix, Git
refused that push and accepted a clean branch.

At `c4aa351`, all 954 repository tooling tests passed, including
the full 190-test bridge suite. The iPad simulator unit suite passed;
its record names neither the Xcode version nor the simulator's iOS
version.

On 2026-12-11, the two real Git pushes with Unicode in ref names
succeeded on `c4aa351` when they should have stopped. The bare Git
setting lost the published tip, the failed lookup gave no warning,
and malformed hook records were skipped. A loopback HTTP 401 with a
controlling terminal elicited a username prompt. These checks all
passed after the fixes. The 160 privacy tests passed on both the
Mac's system Python and Homebrew Python.

Separate control copies showed that skipping just the malformed
advertisement record, retaining inherited URL rewrites, or refusing a
push for an unrelated error each failed the corresponding test. A
local destination with 147 refs took one batch check. Only the locally
available commit counted. A real push with a separate push URL stopped
when only the fetch repository held the protected commit. All test
repositories used made-up list words.

At `7e8f288`, all 959 tooling tests and the iPad simulator unit suite
passed; that record, too, names neither the Xcode version nor the iOS
version. The first bridge run under heavy load reported a job-start
timeout, failed process-list reads and later failures in the same
temporary checkout. All 190 bridge tests passed in a full rerun with no
changes to code, test limits or environment settings.

For the tests-only push, in a cloud session on Linux: each new test
failed against a control copy that broke its behaviour (a bare setting
passed on empty, no time limit, the remote's fetch URL asked instead of
the push URL), and the older valueless-setting test still passed with
the bare setting passed on empty. A connection command that never
answered ended the lookup after ten seconds, the push was refused with
the warning, and the command was still running afterwards, as
docs/HANDOFF.md, *Known gaps*, records.

## Not verified

The local push tests do not establish which ref names GitHub accepts
or how a hosted credential helper behaves.

## Follow-ups

- The owner reviews the privacy changes and CI results before merge.
- The next privacy check thread should cover agents relying on
  `--outgoing --no-list`. That command still trusts tracking refs. Making
  it contact a remote would also affect local bridge jobs.
- The same thread can revisit cleanup if interrupted checks leave
  temporary folders. A TERM signal during lookup can leave a
  `brickson-privacy-*` folder in the system temporary directory.
