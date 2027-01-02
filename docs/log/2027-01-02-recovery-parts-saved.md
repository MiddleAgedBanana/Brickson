# Tests for saving a large backup part by part

*January 2, 2027. Pull request #179 (`claude/project-thread-immkqx`).
Codex wrote the tests as a job of the agent bridge on the owner's Mac;
the thread that finishes the bridge, in a cloud session, read and
prepared them.*

## What changed and why

Nothing in the app. A backup past the app's limits is opened for
recovery, and a family adds it part by part (docs/HANDOFF.md). How a part
is planned had unit tests, and a UI test adds one on the screen. That the
store then holds the right phrases, and what a save that fails leaves
behind, had none: `LibraryEditorTests` tries both for a sample of every
kind of edit, and adding a part counts there as an ordinary merge
(AGENTS.md, invariant 5). Three tests now check it, through the same two
steps the app takes, planning a part and saving it:

- **Both parts are kept whole and in the backup's order**, a phrase that
  the backup holds twice included.
- **A second part that cannot be saved leaves the first as it was**, and
  the same part can be added again afterwards.
- **A family can stop after the first part.** With the store closed and
  opened again, and the file read again, the second part gives the very
  library that both parts in one sitting give.

After every save the store is also compared with the plan, identities
included, and the backup's picture for the category is another than the
library's, which Add must keep. Both came from Codex's review of its own
tests: two runs of the same fault would have agreed with each other, and
with one picture in both places nobody would see it replaced.

Two helpers, a store with a library in it and the count of what it holds,
moved from `LibraryEditorTests` to `LibraryFixtures`, and the made-up
backup from `RestoreChoicesTests`, so that the new tests share them
instead of holding copies. That backup was also cut from 513 phrases to
129: two full parts, and one phrase over the length limit.

## Commits

- `08bd60a` Test that each part of a large backup is saved whole.

## Verified

On the owner's Mac, 2027-01-02, with the current Xcode (27.3) and an iPad
Pro 13-inch simulator on iOS 27.3:

- Each new test was seen failing once, with the app's code broken for it:
  new phrases written in reverse order; the write committed before the
  save that fails; recovered phrases stored under fresh identities. The
  code was put back after each, and this change holds none of it.
- So were the two checks that came from the review: with new phrases that
  trade identities, all three tests failed at the comparison with the
  plan, and none at the comparison of two runs; with the backup's picture
  put over the library's, all three failed.
- The whole unit suite passes with the tests as they stand here: 1,330
  tests, 1,316 passed, none failed, 1 skipped, 13 failed as expected.

## Not verified

- No UI test ran: no screen changed. GitHub's run covers them.
- A backup of exactly two parts was not tried. The made-up one has two
  parts that can be saved and a third, one phrase over the length limit,
  which is what sends a file through recovery.
- A part saved while the device is out of space, or the app closed in the
  middle of a save: the failing save here is a made-up error.

## Follow-ups

- None.
