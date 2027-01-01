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

The model now remembers which answers it has handed to VoiceOver for the
lines on the Library and on a category's screen. A line asks as it changes
and as its screen opens, and gets each answer once, so a later visit does
not repeat it. Where a question still shows, it says the answer itself,
and the line it leaves on the screen underneath counts as handed over.
Whether VoiceOver then speaks an answer to the end is not known here.

The announcement is Apple's own, `AccessibilityNotification.Announcement`,
as before.

**A change refused after the family went Back told nobody.** An editor or
a question kept its answer on its own screen, so a save or a delete that
was refused late was silent, to the eye and the ear, and the family could
leave believing in a change that was not made. It was so on `main`, and
was first written down here as a known gap. Codex objected, rightly: no
failure may be silent (AGENTS.md, invariant 5). Now the screen that asked
says it while it is in front. Once the family has left it, the line kept at
the foot of every Settings screen and Home's status line say "Change not
saved", and the Library's or a category's line says it in full where one is
in front. VoiceOver is given the words once, from that line or from Home.
They stay until the Library or a category opens at its top, whose line
takes them over, or until a change asked since saves.

The foot of Settings came last. Home's line is hidden while Settings covers
it, so a refusal that came over another editor was heard and not seen;
Codex found that. The same hole had a second way in: a long category
scrolled past its line, which is where one Back from an editor leads.

Change Picture also keeps its line, with the reason in it, when its
category can no longer be read.

**What changed on a screen.** No look, place or size. The words differ in
these rare cases only: Home's status line and the line at the foot of
Settings can say "Change not saved", in space each always kept (Settings'
foot may keep one line more in the narrowest window at the largest text;
*Not verified*); the Library's or a category's line can say that a
change was not saved; Change Picture's line stays when its category cannot
be read; and if a chosen backup was read and the library itself could then
not be read, with no reason recorded, the line above Restore says so,
where it went empty.

The reasons, and what deliberately does not count, are in
docs/DECISIONS.md, "The Library in Settings", under *VoiceOver says each
answer a line shows* and *A change that was refused is told wherever the
family is by then*.

**A second fault was checked and left.** While "Alert stopped" or "Alert
failed" shows on Home, "Message not saved" waits behind it. VoiceOver says
it at once; a person who reads the line may miss it. Letting it take the
line would hide, for as long as saving fails, that the call for help went
silent. It needs a place of its own, which is the new design's work
(docs/DECISIONS.md, "Get Attention and Stop on Home", which gives the
reason under what it does not cover).

## Commits

- `d57bd4c`: the code, its unit tests and the documents.
- `e7df7ed`: what the first reviews found. A category just added says so;
  a test now checks that emptying a line keeps its count; and the device
  check covers the editors, Restore and a new category.
- `0383c56`, after the merge of `main`: what CodeRabbit and the
  independent check found. What was heard is remembered, which takes
  the place of the second commit's way of keeping a new category's line.
  It covers a category opened before its line is ready, which said the
  line again on the next visit, and a delete or a restore that finishes
  after its question has gone. Three sentences in docs/DECISIONS.md that
  claimed more than the code did are corrected.
- `73f7768`: what Codex and cubic found. A late refusal is told wherever
  the family is, Change Picture keeps its line, and the words here and in
  docs/DECISIONS.md say that an answer is handed to VoiceOver, not that it
  was heard.
- `ff5a057`: what they found in that one. The
  foot of Settings shows a late refusal too, and a later save ends it; the
  test of a save refused after Settings closed now holds the save until it
  has closed.
- The commit after it, with this line: what CodeRabbit asked. A change
  refused for a visit that has closed, while the next one's Library is
  open, shows at the foot of Settings too; a test now says so.

## Verified

- On Linux with Swift 6.4.2, the files without a screen (`LibraryAnswer`,
  `LibraryModel`, `LibraryEditorWords`, `MessageComposer` and what they
  use) with stand-ins for SwiftData and the screens' types: they compile
  with no warnings under Swift 6, and 54 of the 55 tests of
  `LibraryAnswerTests`, `LibraryModelTests` and `LibraryEditorWordsTests`
  pass. The other, `stepsRunAwayFromTheMainThread`, asks whether the main
  actor runs on the main thread. There it does not, and it fails the same
  way on `main`'s code. The speech and alarm files, with Home's status
  line, compile there too, and all 176 tests of their suites pass.
- 67 deliberate mistakes were made there one at a time in the Library's
  files, and each made at least one test fail. Among them: an answer that does not count, words
  shown that do count, a count started again, a refusal shown and not
  counted or dropped, new words that leave the old answer up, a dimmed
  control's reason covering an answer, one count shared by every line, a
  line never said as its screen opens, said on every visit, or said after
  a change cleared it, and a question's answer said again behind it, or
  by nobody once the question has gone; and a refusal told on a screen
  that has gone, on no screen, in words the line keeps no room for, to
  VoiceOver twice, or after Settings closed to the visit that had closed;
  and "Change not saved" shown for ever, taken down by a change asked
  before it, or taken down by a screen still scrolled past its line.
- What would make each new test fail is written beside it.

## Not verified

- What VoiceOver says. No test here can hear it: the unit tests show that
  the line's value changes and which words it is given to say, and that
  SwiftUI then posts the announcement is from a reading of the code.
  docs/DEVICE-CHECKS.md, B2, step 4, now listens for it on a device.
- The screens' own side of it. No test fails if a screen stops asking for
  its line as it opens, no longer tells the model that it shows, shows an
  answer without counting it, or keeps a late refusal to itself.
- "Change not saved" has not been seen on Home or at the foot of Settings:
  unit tests choose when it shows, and no UI test can make a save fail yet
  (docs/HANDOFF.md, *Known gaps*).
- How tall Settings' foot is in the narrowest window, 320 points, at the
  largest text. Its room is its tallest words', and "Change not saved" is
  about as long as the longest sound warning, so the room stays as it was
  elsewhere; there, by an estimate from typical letter widths, the new
  words take three lines and the warnings two. The chain tests already
  reckon with three.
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
- A launch argument that refuses saves, so a UI test can see a late
  refusal told. *(The next UI test work.)*
