# VoiceOver says each answer in the Library, even the same words twice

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

Some answers were never said at all, the first time or the second: those
already in place as their screen opened, which is no change to announce. A
category just added opens its own screen with "Added … Add its phrases
here." there from the start. And a delete or a slow restore that finished
after the family had gone Back left what it did on a screen they opened
only later. Greptile and cubic found the first once the pull request was
open, and the independent check the second; both were so on `main` too.

The model now remembers what VoiceOver has heard of the lines on the
Library and on a category's screen. A line asks as it changes and as its
screen opens, and gets each answer once, so a later visit does not repeat
it. Where a question still shows, it says the answer itself, and the line
it leaves on the screen underneath counts as heard.

The announcement is Apple's own, `AccessibilityNotification.Announcement`,
as before. No word, look, place or size on the screen changed, but for one
case: if a chosen backup was read and the library itself could then not be
read, with no reason recorded, the line went empty. It now says that the
library could not be read.

The reasons, and what deliberately does not count, are in
docs/DECISIONS.md, "The Library in Settings", under *VoiceOver says each
answer a line shows*.

**A second fault was checked and left.** While "Alert stopped" or "Alert
failed" shows on Home, "Message not saved" waits behind it. VoiceOver says
it at once; a person who reads the line may miss it. Letting it take the
line would hide, for as long as saving fails, that the call for help went
silent. It needs a place of its own, which is the new design's work
(docs/DECISIONS.md, "Get Attention and Stop on Home", which gives the
reason under what it does not cover).

**Two more were found and left** for the Library's next work, both as they
were before (docs/HANDOFF.md, *Known gaps*). An editor or a question keeps
its answer on its own screen, so it is lost, a refusal too, if the family
goes Back before the change has saved. And Change Picture drops its line,
with the reason in it, when the library can no longer be read. Each needs
something new on a screen, and this change leaves the screens as they look.

## Commits

- `d57bd4c`: the code, its unit tests and the documents.
- `e7df7ed`: what the first reviews found. A category just added says so;
  a test now checks that emptying a line keeps its count; and the device
  check covers the editors, Restore and a new category.
- The commit after the merge of `main`, with this line: what CodeRabbit and
  the independent check found. What was heard is remembered, which takes
  the place of the second commit's way of keeping a new category's line.
  It covers a category opened before its line is ready, which said the
  line again on the next visit, and a delete or a restore that finishes
  after its question has gone. Three sentences in docs/DECISIONS.md that
  claimed more than the code did are corrected.

## Verified

- On Linux with Swift 6.4.2, the files without a screen (`LibraryAnswer`,
  `LibraryModel`, `LibraryEditorWords`, `MessageComposer` and what they
  use) with stand-ins for SwiftData and the screens' types: they compile
  with no warnings under Swift 6, and 45 of the 46 tests of
  `LibraryAnswerTests`, `LibraryModelTests` and `LibraryEditorWordsTests`
  pass. The other, `stepsRunAwayFromTheMainThread`, asks whether the main
  actor runs on the main thread. There it does not, and it fails the same
  way on `main`'s code.
- 32 deliberate mistakes were made there one at a time, and each made at
  least one of the twelve new tests fail, or the older one for New
  Category's screen. Among them: an answer that does not count, words
  shown that do count, a count started again, a refusal shown and not
  counted or dropped, new words that leave the old answer up, a dimmed
  control's reason covering an answer, one count shared by every line, a
  line never said as its screen opens, said on every visit, or said after
  a change cleared it, and a question's answer said again behind it, or
  by nobody once the question has gone.
- What would make each new test fail is written beside it.

## Not verified

- What VoiceOver says. No test here can hear it: the unit tests show that
  the line's value changes and which words it is given to say, and that
  SwiftUI then posts the announcement is from a reading of the code.
  docs/DEVICE-CHECKS.md, B2, step 4, now listens for it on a device.
- The screens' own side of it. No test fails if a screen stops asking for
  its line as it opens, no longer tells the model that it shows, or shows
  an answer without counting it.
- Whether a line said as its screen opens waits until VoiceOver has read
  the screen. It is posted with Apple's low priority, which its
  documentation says is queued until other speech has finished, but
  VoiceOver may not have begun to read the screen by then. The same step
  listens for it.
- The screens were built only by GitHub's CI, and the interface tests ran
  only there.

## Follow-ups

- The device check above. *(The owner, once there is a build on a device.)*
- A place of its own for a message problem on Home. *(The new design's
  build.)*
- Where an editor's or a question's late answer shows, and Change
  Picture's line when the library cannot be read. *(The next Library
  thread, in the new design.)*
