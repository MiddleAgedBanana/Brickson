# VoiceOver says every answer in the Library, even the same words twice

*2026-12-31. Pull request #174 (`claude/project-thread-pnzdyh`). The "Make
VoiceOver say repeated results" thread, in a cloud session that cannot
build or run the app.*

## What changed and why

In Settings' Library, where the phrases are edited, a line of words says
what each choice came to: Saved., why a save was refused, what was deleted.
VoiceOver, Apple's screen reader, is told those words when they change. So
when two choices in a row came to the same words, the second changed
nothing, and VoiceOver said nothing. Someone who cannot see the screen then
does not know whether the second choice did anything. The Move question has
counted its answers since pull request #144; the other lines did not.

Now every line that answers a choice counts its answers (`LibraryAnswer`),
and one more answer is a change even when it reads the same. That covers:

- Change Picture's Saved.;
- a phrase or a name saved again, refused again, or refused again at the
  length limit while typing;
- a delete refused again;
- the Restore question's results, including two parts of a large backup
  refused for the same reason;
- the lines on the Library and on a category's screen.

One answer was never said at all, the first time or the second. A category
just added opens its own screen with "Added … Add its phrases here."
already in place, and a line that is there from the start is no change to
announce. Greptile and cubic found it once the pull request was open; it
was so on `main` too. The model now keeps that line for the screen, which
says it once as it opens and never on a later visit.

The announcement is Apple's own, `AccessibilityNotification.Announcement`,
as before. No word, look, place or size on the screen changed, but for one
case: if a chosen backup was read and the library itself could then not be
read, with no reason recorded, the line went empty. It now says that the
library could not be read.

The reasons, and what deliberately does not count, are in
docs/DECISIONS.md, "The Library in Settings", *VoiceOver says every answer,
even one that reads as the last*.

**A second fault was checked and left.** While "Alert stopped" or "Alert
failed" shows on Home, "Message not saved" waits behind it. VoiceOver says
it at once; a person who reads the line may miss it. Letting it take the
line would hide, for as long as saving fails, that the call for help went
silent. It needs a place of its own, which is the new design's work
(docs/DECISIONS.md, "Get Attention and Stop on Home", which gives the
reason under what it does not cover).

## Commits

- `d57bd4c`: the code, its unit tests and the documents.
- The commit after it, with this line: what the reviews found. A category
  just added says so; a test now checks that emptying a line keeps its
  count; and the device check covers the editors, Restore and a new
  category.

## Verified

- On Linux with Swift 6.4.2, the files without a screen (`LibraryAnswer`,
  `LibraryModel`, `LibraryEditorWords`, `MessageComposer` and what they
  use) with stand-ins for SwiftData and the screens' types: they compile
  with no warnings under Swift 6, and 43 of the 44 tests of
  `LibraryAnswerTests`, `LibraryModelTests` and `LibraryEditorWordsTests`
  pass. The other, `stepsRunAwayFromTheMainThread`, asks whether the main
  actor runs on the main thread. There it does not, and it fails the same
  way on `main`'s code.
- 23 deliberate mistakes were made there one at a time, and each made at
  least one of the ten new tests fail: an answer that does not count,
  words shown that do count, a count started again, a refusal shown and not
  counted or dropped, new words that leave the old answer up, a field's
  echo that empties the line, a dimmed control's reason covering an answer,
  one count shared by every line, a late line that counts though it was not
  shown, and a new category's line that is not kept for its screen, is said
  on every visit, or is said after a change has cleared it.
- What would make each new test fail is written beside it.

## Not verified

- What VoiceOver says. No test here can hear it: the unit tests show that
  the line's value changes, and that SwiftUI then posts the announcement is
  from a reading of the code. docs/DEVICE-CHECKS.md, B2, step 4, now
  listens for it on a device.
- Whether a new category's line waits until VoiceOver has read the screen
  that opens. It is posted with Apple's low priority, which its
  documentation says is queued until other speech has finished. The same
  step listens for it.
- Whether VoiceOver also says the line of the screen a question covers. A
  delete and a restore leave their outcome there, so the same words may be
  heard twice; that could already happen before (docs/HANDOFF.md, *Known
  gaps*).
- The screens themselves were built only by GitHub's CI, and the
  interface tests ran only there.

## Follow-ups

- The device check above. *(The owner, once there is a build on a device.)*
- A place of its own for a message problem on Home. *(The new design's
  build.)*
