# A resource budget before backup restore planning

*2026-12-09. Backup recovery in pull request #144.*

## What changed and why

Every version 1 backup Brickson writes through 8 MiB opens with the usual
Add and Replace choices. On a new phone, Replace can bring back a family's
categories even when Add would exceed Home's four everyday categories.
The byte index checks the minimum size of Brickson's JSON and the shared
phrase limits before decoding a snapshot. The writer checks the exact
encoded size. See docs/DECISIONS.md, "Backup file format".

Typing, editing and restoring share a 2,000-character limit and a 64 KiB
UTF-8 ceiling for extreme combining sequences. A file beyond the writer's
limits keeps its original bytes. Recovery isolates and refuses an overlong
phrase, leaving neighbouring parts available. Valid extra fields are
ignored at every level and an optional leading UTF-8 mark is accepted.

Home lays out ordinary messages in one scrolling Text, including a
2,000-character paragraph. Only exceptionally long unbroken flag or
joiner runs use deferred passages, with one type size across them.
Older text beyond the editor limits gets an ellipsis on tiles and
spoken-message previews. Speech and Again retain the complete words.

`LibraryImport.merge` indexes the first matching emergency,
identity-and-name and byte-exact name instead of searching the growing
category array for every incoming category. `RestoreChoices` plans on the
concurrent pool, reduces each initial plan to availability before building
the other, and recreates only the activated plan. Request identities discard
late results after navigation or another selection; `LibraryEditor` keeps its
before-snapshot check immediately before the atomic save.

The recovery fixture uses the same reader and planner as a file from
Files. ChainEngine follows Restore, paging through the first, middle and
last parts, Add This Part and the return to Library. The negative control
places Add under Restore and must detect a data-changing chain.

Restoring the largest backup the writer allowed then froze Home for half
a minute, so this pull request also keeps a large library responsive
(docs/DECISIONS.md, "Large libraries stay responsive"). A category holds
at most 500 phrases, and a character at most 32 Unicode scalars. Home and
Settings lay out only the rows they show once a category passes 64
phrases, a tile sets only the lines that can show, Settings shows a
120-character preview of each phrase, and the library's reads and saves
run on one queue away from the main thread, in the order asked. Restore's result lines no
longer name words from the file, so their reserved space is a fixed list.

## Commits

- `8c04c52` applied saved revision 4 after #142.
- `5e3377c` preserves matching identities and complete
  accessibility labels, corrects version and scalar refusals, invalidates
  pending reads on navigation and checks the entire reopened snapshot.
- `1a3bc62` indexes baseline identities once per recovery session off the main thread.
- `a383a59` restores one-step Replace at the export boundary and adds the
  shared phrase rules, Home layout and recovery tests.
- `88f9914` keeps ordinary messages flowing, unifies the category-name
  limit and makes legacy long phrases movable.
- `eafc9c9` keeps large libraries responsive and answers the open review
  comments; `5ee45c3` tests a save the queue refuses.
- `619ec6e` gives each of the Move question's places the whole phrase
  for VoiceOver and Voice Control.
- `0fd2e35` reads the library only away from the main thread (Phrases
  and Categories opens the Library once the read has answered), numbers
  the queue's steps so the Library keeps only a later step's answer, and
  fixes the Family Setup row, which still called the read the old way
  and stopped `eafc9c9` from building.
- `9675738` answers the rest of that review: words
  over 64 characters drawn cut, every word kept in an older phrase's
  accessibility label, a preview's byte check that never walks the
  whole text, idle holds for every library save, a new category's name
  field closed while it saves, a failed restore's notice kept over a
  refusal, each older oversized character compared on its own, an
  Emergency of a new identity compared with the library's, the largest
  sample's slowest tiles, and tests for the gaps the review named. It
  also fixes a test `eafc9c9` added, which inserted an oversized
  character and expected the field to be told to update, though a
  refused insert changes nothing in the field; it now replaces the
  draft, as pasting does.
- `f478398` answers CodeRabbit's review of the same commits: Export
  refuses a picture name restore would refuse, Add This Part reads the
  library again after a failed read, a recovery part already added says
  so of the part, `compactFileMustFitAfterFormatting` now reaches the
  writer's exact size check, and `LibraryEditorTests` fills a category
  to the 500-phrase limit rather than past it, which `eafc9c9` left
  failing.
- `3a074ee` answers the two findings in the body of that review.
  Recovery tells the phrases a file's own parts added
  from the library's other words by a mark the file's identities carry
  (`RecoveryMark`), not by the library as it was when the file was
  opened, so a phrase the file repeats in a later part is kept after the
  file is opened again, and adding a part again after an edit brings its
  words back once rather than once for every Add. A restore test also
  now refuses a character only the per-character scalar limit catches.
- `c36a994` answers CodeRabbit's review of
  `f478398`. The store queue was an actor, which promises no order: a
  later request from a task of higher priority ran first, so of two
  quick picture or move choices the earlier could be the one stored. It
  is now one worker fed in the order the requests were made, and every
  control that saves starts its request inside its own activation. The
  library as last read or written is one record for every visit to
  Settings, so a save a closed visit still makes (a restore planned
  before the family left) reaches the visit open now and Export. A new
  category's save opens the category only from the screen that asked,
  so a later New Category screen keeps its words. The test of two
  callers waiting for one read now holds the read until both are inside
  `load`.
- The commit that adds this line answers CodeRabbit's follow-up on
  `c36a994`. The Move question's own place ("Leave … Here") answered at
  once without asking the queue, so choosing it while a move chosen just
  before it waited to save let that move stand. It now names the item
  stored after it and joins the queue like every other place, so the
  last choice stands.

## Verified

The disputed `aMergeWhoseResultCannotBeReexportedIsRefusedWhole` test
passed unchanged on a clean `a383a59` checkout. Its first export fits.
Adding the incoming phrases crosses the boundary and the plan refuses the
merge. The proposed lower phrase count would leave enough spare room for
the merge, so the fixture stays as written.

On December 11 the original branch returned `.recoveryRequired` for a
600-phrase family category and an exact 8 MiB library. The new tests use
the share-sheet encoder, prepare Replace against the bundled starter, apply
the plan in SwiftData, reopen and compare the complete export byte for byte.
The largest fixture reaches 2,000 characters and 65,536 UTF-8 bytes in one
phrase. The tests also exercise a UTF-8 mark with extra fields, escaped
text, overlong parts and a compact file that grows past 8 MiB on export.

### Restore timing on a Mac

Native optimized Swift on an M4 Pro with 24 GiB of memory. Each fixture
appends unique IDs to Basics until its 5,034-byte starter export reaches
8,388,608 bytes. For each width, divide the spare bytes by 102 plus that
width and distribute the remaining bytes one at a time. Each measurement
is a median in milliseconds across five trials after a warm-up. The reader
uses a local file. Prepare checks both choices. Add and Replace each rebuild
the selected plan. Both plans matched the source in every trial.

| Total phrases | Added phrase lengths | Read and decode | Prepare | Add | Replace |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 81,427 | 1–2 | 1,323 | 360 | 205 | 262 |
| 78,385 | 5–6 | 1,123 | 372 | 176 | 164 |
| 46,097 | 80–81 | 569 | 231 | 138 | 93 |
| 4,024 | 1,999–2,000 | 125 | 137 | 69 | 53 |

In the final run, the slowest preparation took 3,507 ms and the slowest
Replace took 2,511 ms. An earlier run recorded one 3,115 ms Replace.
The app runs the planning work off the main actor. The
harness used the production reader and planners with existing category
names. These timings exclude new-name font checks, persistence and layout.

### Home timing on the same Mac

The iPhone 17 simulator hosted Home with simulated speech. ContinuousClock
measured the speech request through the first appearance of laid-out
scrolling content. Each row is the median in milliseconds of ten trials
after a warm-up, with 2,000 characters. The slowest of all 60 was 34.13 ms.

| Message | Default text, light | Largest text, dark |
| --- | ---: | ---: |
| Ordinary words | 5.17 | 10.05 |
| One unbroken word | 4.01 | 5.79 |
| Joined family emoji | 11.92 | 31.61 |

The iPhone 17e and iPad Pro 13-inch simulators passed the sample restore
and recovery at default text in light and the largest text in dark. Each
recovery run refused the 2,001-character part, added the 2,000-character
part, reopened Needs and checked the complete phrase and the chains.

The broader chain check at the largest text size in a 375-point iPad
window caught an extra line on the picture question. “Keep Picture” fits
the asking row. The original exact-frame assertion passed on that window.
The existing and recovery chain checks also passed at both text sizes on
the full-size 11-inch iPad Pro and iPhone 17e simulators.

Before `a383a59` was pushed, the iPhone 18 Pro simulator run passed
1,144 tests in 95 suites with 178 known issues. All 952 Python tests passed. The String
Catalog matched the strings extracted from the final unit build.

### Final push message layout measurements

The 2,000-character paragraph test failed on `a383a59` and passed after
restoring the single Text path. A second test compares width, line breaks
and chosen type size against the old fit with several scripts and widths.

On the M4 Pro with an iPhone 17 simulator, a 300-point SwiftUI Text and
the production font fitter took a warm median of 2 ms at default text
and 7 ms at the largest text for 2,000 English characters. Arabic prose
took 14 ms and 19 ms, down from 457 ms and 1,470 ms with the eager fitter.
Spaced flags took 9 ms and 12 ms. Spaced family emoji took 5 ms and 16 ms.

At the largest size, a single Text with 512 unbroken flags took 129 ms
median and 768 took 316 ms. A run of 1,024 family emoji took 130 ms and a
run of 2,000 took 425 ms. Runs above these, more than 512 flags or more
than 1,024 family emoji, use passages of up to 128 whole characters, with
one fallback size throughout; a run at either count stays whole. First
viewport draws for the 2,000-character unbroken flag and family cases
took at most 89 ms on four trials each. One cold draw of a shorter
flag fixture was 299 ms while the host was busy with other builds.
These were layout probes on a simulator. The single-character and
large-restore cases are below, under "A responsive large library".

Before `88f9914` was pushed, the unit run passed 1,154 tests with 178
known issues on the iPhone 18 Pro simulator. The three affected UI tests passed on
each of iPhone 17e and 11-inch iPad Pro, covering phrase editing, recovery
and typed-message persistence. Recovery used the largest text size in
dark appearance on iPad.

### A responsive large library

This work was done in a cloud session that cannot build the app; GitHub
CI is its build and test run, and its results are in PR #144. Before the
push, a Linux Swift 6.4 toolchain built the pure-Swift parts with the
app's concurrency settings (the main actor by default, strict checking)
and ran their tests, with SwiftData replaced by an in-memory stand-in for
the queue's tests. Rules were taken out to check their tests:
`RestoreResultLineTests` failed when one refusal's result line named the
category again, `LibraryMovePlaceTests` failed when a place's
accessibility label used the preview, and `LibraryModelTests` failed
when the model kept every answer, cleared the lines for an earlier
step's answer, read again while a read was under way, or read whenever
asked. For the push that ended at
`f478398`: `HomePhraseLabelTests` failed when a run of
oversized characters became one ellipsis per character, either byte
check cut a text of exactly 64 KiB, or the accessibility label fell
back to the preview; `WordFitTests` failed when a word was cut at 63
characters, a word of 65 was left whole, a space was dropped, or every
extra character added an ellipsis; `DraftStoreTests` failed when a
refusal replaced "Message not restored"; `MessageComposerTests` failed
when older oversized characters were compared by their total or by the
largest alone, or a new one was let in beside them; and `CategoryLimitTests` and `LibraryEditTests`
failed when Emergency was matched by identity alone or the limit was
off by one; `BackupCodecTests` failed when contents skipped the
writer's exact size check, the writer kept a 257-scalar picture name,
or a restore into a library holding one gave another reason. For the
push after `f478398`, the queue-order test failed on the actor (both of
its checks), and the others failed with `load` returning before the
read, each visit keeping its own record, a visit opening without
reading, and any New Category screen leaving clearing the one showing.
The main-thread test could not fail on Linux, where the main actor does
not run on the main thread; it first checks that it runs there, so on
the simulator it means what it says.

CI on `c36a994` was the first complete run with Settings reading the
library as it opens; the runs of the commits between `88f9914` and it
were cancelled. Its unit tests passed: 1,208 ran on an iPad simulator,
1,194 passed, one was skipped and 13 failed as expected, the same skip
and expected failures as on `88f9914` (1,154 ran). Five of its six UI
test parts passed. On iPhone, part 1,
`HomeSizesTests.testHomeIsLargestUntilAnsweredAndTouchsOnceTouchIsChosen`
failed Apple's accessibility audit on Family Setup: "Dynamic Type font
sizes are partially unsupported" on all five of the screen's texts at
once. The audit of Settings' first screen just before it passed, and so
did the audits of Family Setup six minutes later in the same job
(`testFamilySetupGuidesPassTheAccessibilityAudit`,
`testSettingsScreensPassTheAccessibilityAudit`) and this test on iPad,
all with the new read. The failing capture's elements and frames match
the passing ones, and the simulator's load record shows a load average
of 166 to 204 on three processors at the time, while iOS restarted its
lock-screen wallpaper extensions. This change touches none of the
screen's texts or the views that draw them. The audit was not run again
to make CI green (AGENTS.md, *Gotchas*); the run on the next push checks
it again, and its result is in PR #144.

The measurements this answers, moved here word for word from
docs/HANDOFF.md's Known gaps, where this change ends both entries:

**Main-thread cost of maximum-size one-step restores** *(follow-up PR)*.
On an M4 Pro Mac, an optimized build on an iPhone 17e simulator ran
the exact 8,388,608-byte fixtures against the bundled starter. The
harness drove the real Replace plan and disk-backed SwiftData writer,
and mounted the actual Home and Settings category views with the largest
category selected. All intervals below start on the main thread.

| Phrases in export | Apply including save | Home first layout | Settings category first layout |
| ---: | --- | --- | --- |
| 4,024, added phrases of 1,999–2,000 characters | 2,338 ms, including 203 ms in `ModelContext.save` | 28,196–31,523 ms across two runs. Display callback at 35,239 ms on the repeat. | Over 94,220 ms without completing, then stopped |
| 81,427, added phrases of 1–2 characters | Over 177,280 ms in apply, then stopped before `ModelContext.save` | Aborted before first frame, detected at 11.05 s | Aborted before first frame, detected at 10.67 s |

The 81,427-phrase drawing runs used a disposable copy of the SQLite
store populated from the exact export because the normal save did not
finish. A readback compared all fields, order, IDs and words to the JSON,
and SwiftData fetched the full snapshot. Both aborts
were on the main thread in SwiftUI AttributeGraph. The 4,024-phrase
Settings run was still in SwiftUI layout when stopped. The category
times exclude Library refresh, which separately took 436 ms and
2,273 ms respectively. These observations exceed the
[250 ms main run loop hang threshold](https://developer.apple.com/documentation/xcode/understanding-hangs-in-your-app).
These are optimized simulator measurements under concurrent Mac load,
at default text size in light appearance and a 390 × 844 point window.
A 634-phrase sample with short phrases took 414 ms for Home layout and
825 ms for category layout. With long phrases it took 5.30 s and 26.52 s.
Even 24 long phrases plus the starter took 955 ms for category layout.

**Proposed shared limit.** In a follow-up, make both views lay out
visible rows only, avoid measuring all the hidden deletion sentences,
and move database preparation off the main actor. Benchmark a single
whole-library budget starting at 131,072. Count each phrase as 64 plus
four times its decoded UTF-8 byte count. This accounts for both the
fixed cost of rows and text size and fits 600 short phrases plus the
starter. Enforce the same budget for the editor, exporter and final
restore snapshot so every new export remains restorable. The proposed
number is a calibration point. Confirm it on supported hardware and
provide a path for existing larger libraries before enforcement. This
push adds no whole-library limit.

**A single exceptionally large grapheme on Home** *(follow-up PR)*.
A synthetic 65,535-byte character made of a letter and combining marks
did not finish a SwiftUI sizing probe in 75 seconds. Splitting that
character would change what the person wrote. The final push keeps
whole characters and uses deferred layout only for splittable runs.
Measure a shared shaping budget for a single character separately from
the library size proposal.

What makes each new test fail:

- `CategoryLimitTests` and `LibraryEditTests`: an edit, move, Add,
  Replace or recovery part that fills a category past 500, or one that
  reaches exactly 500 refused; a category already past 500 losing a
  phrase it did not choose to delete; a Replace that keeps the library's
  overfull Emergency blamed on the file; Add or Replace taking a file
  with an overfull category whole; the writer accepting more than 500;
  recovery adding part of a part.
- `PhrasePreviewTests`: a preview of a phrase of 120 characters or fewer
  that differs from it, a cut inside a word or a character, or an
  oversized character in a preview.
- `FittedLabelBoundTests` and the new `WordFitTests`: a tile choosing a
  different size or line than the full measure of every line would,
  drawing lines that cannot show, drawing a word of more than 64
  characters whole, or changing a label with no such word.
- `MessageComposerTests`, `DraftStoreTests` and `HomePhraseLabelTests`:
  a character of more than 32 scalars typed, saved or drawn, a refusal
  that says nothing or replaces "Message not restored", an older draft
  holding one that cannot shrink, an edit that makes any older one
  larger (the second largest included), an accessibility label that
  drops the words around one, or a preview past 64 KiB.
- `RestoreResultLineTests`: a refusal with no result line, one whose
  result line names a word from the file, or a recovery part already
  added that speaks of the whole backup.
- `BackupCodecTests`: the writer saving a picture name restore refuses,
  or refusing one at the limit; a restore into a library holding one
  refused for another reason; a file that passes the reader's quick
  size check opening in one step though Brickson's own file of it would
  be too large; restore taking a character of 33 scalars, or refusing
  one of 32.
- `RestoreChoicesTests` (in `BackupExportImportTests.swift`): a phrase the
  file repeats in a later part skipped after the file is opened again,
  or a result that differs from the file staying open; a part added
  again after an edit adding its words more than once; words typed
  during recovery added again by a part; recovery's identities losing
  the file's mark, or two files one byte apart sharing it.
- `LibraryMovePlaceTests`: two phrases that start alike giving the Move
  question two places VoiceOver and Voice Control cannot tell apart,
  short words read differently from how they show, places that leave
  Home's order, or the item's own place naming nothing to go before (a
  move chosen just before it would stand) or only the items the list
  shows (a category's would skip Emergency and move past it).
- `LibraryModelTests`: an earlier step's answer replacing a later one's
  library or clearing its lines, the queue numbering steps out of the
  order they ran, `load` reading again while a read is under way or a
  library is kept, or never trying a failed read again, a save that
  leaves earlier result lines, a refused save showing the planned library
  rather than the stored one, or Export's check not following a change;
  the queue running a later request first (as the actor did when the
  later request's task had a higher priority), or running a step on the
  main thread; a caller of `load` returning before the read under way
  answers; each visit to Settings keeping its own record of the
  library, or a visit opening on the record without reading it; and a
  New Category screen opening a category another screen added; and
  "Leave … Here" chosen while an earlier move waits to save leaving that
  move standing.
- `LaunchOptionsTests.theLargestSampleFillsEveryCategoryInOneStep`: the
  largest sample no longer filling every category to 500 with phrases
  of 2,000 characters in one step, or not starting each category's added
  phrases with its three slowest tiles.
- `LibraryTests.testTheLargestBackupLeavesHomeResponsive` (UI): Home,
  after adding that sample, failing to show a full category, speak from
  it or switch to Emergency within an ordinary library's waits.

Mac timings to take, with the largest sample and with one category of
about 600 phrases from a build before the limit, each the median of five
after a warm-up on an iPhone and an iPad simulator, at the default and
the largest text sizes: Home's first layout of a full category and of
Emergency (each starts with the sample's three slowest tiles), a full
category's screen in Settings, the Move question, Add and Replace from
the question to the result line, an edit's save, the worst joined-emoji
tile, and a tile holding one word of 2,000 flags. Anything over 250 ms
is fixed before the merge. The first round is under *Timing the
responsive library on a Mac*; the next takes the rows that were over
or at the line, the editor's typing and Save on an iPad with the
simulator's hardware keyboard connected, and a profile of opening
Settings.
With the same build, screenshots on the same two simulators at the
default and the largest accessibility text sizes, in light and dark
(AGENTS.md, *Workflow rules*): Home with the largest sample's first
category, a full category's screen in Settings, the Move question, and
Restore's result lines.

### Timing the responsive library on a Mac

The Mac measured `bf4e9ca` on an iPhone 17e simulator (iOS 27.2,
Xcode 27.2, a Debug build with whole-module optimization), each figure
the median of five, at the default and then the largest accessibility
text size; rows marked iPad are from an 11-inch iPad Pro simulator.

- **Passed.** Home's first layout of a full category after Add, 104 and
  105 ms (28 to 31 seconds before); Emergency, 96 and 124 ms (worst
  175); the 64 KiB joined-emoji tile, 81 and 53 ms, and speaking it, 82
  and 87 ms. With about 600 short phrases, main and then this branch:
  Home 286 and 109 ms (500 and 58 at the largest size), the category's
  screen in Settings 580 and 64 ms (714 and 57).
- **Over 250 ms, with a full category of 500.** The Move question, 785
  and 1,021 ms (iPad 740); choosing a place, 309 and 313; going back to
  the editor, 274 and 288; opening a phrase's editor, 475 and 486 (worst
  648); typing in the editor, 664 and 691 (worst 1,171; iPad 1.21 s);
  Save in the editor on iPad, about 1.2 s, starting just before the tap
  as the keyboard changed mode; Add, a 368 ms stall within the 1.6 to
  1.8 s from the tap to the result line; Replace, 373 to 377 ms.
- **At the line.** A full category's screen, 271 and 259 ms (worst
  314); one edit's save, 239 and 246 (worst 251); opening Settings, 233
  to 249, and 246 to 248 on main.

What the profiles showed, and what this change does about each
(docs/DECISIONS.md, "Large libraries stay responsive"):

- The editor, the Move question, going back and choosing a place spent
  about 190 ms of each draw asking whether Delete would be refused,
  which planned the whole delete, and a plan counts what changed by
  comparing the whole library before and after. Each screen now asks
  `LibraryEdit.rejection`, the plan's check without the count, once per
  draw. Built optimized with the Linux toolchain, with the largest
  library: deleting a phrase took 24.2 ms to plan and takes 0.24 ms to
  check; a category, 19.5 and 0.20 ms.
- Add and Replace read every phrase twice on the main thread to say
  whether the result brings a name a control or a category already has
  (774 ms optimized on Linux for the largest library), and a phrase's
  Save read its category (143 ms). These now run away from the main
  thread while the choice stays dim with "Saving…".
- The Move question built all of its rows, 504 buttons with three on
  the screen, and every place's whole-phrase label: 384 ms of SwiftUI
  and 103 ms of places. Its rows are now lazy above 64, sized by a
  stand-in, and a place's label is made only for a built row; working
  out the places took 24.9 ms and takes 3.6 ms on Linux.
- Opening Settings takes as long on main as on this branch and is under
  250 ms. The next measurement profiles it with the largest library and
  with the starter one: if the library's size is the cause, the fix
  goes in this change; if not, it is recorded in docs/HANDOFF.md's
  Known gaps for its own change.

What makes the tests added for these fail. Checked by changing the code
on Linux: `LibraryEditTests.aRejectionIsThePlansOwnAnswer` fails when
the check ignores the rest board, and
`LibraryMovePlaceTests.aMoveOnlyReordersThePlaces` fails when the item's
own place names the item after it (two places then name one item, and a
move changes what the stand-in measures).
`OffTheMainThreadTests.workRunsAwayFromTheMainThread` fails when the
work runs on the main thread; like the queue's test, it first checks
that it starts there, which cannot hold on Linux, so only the simulator
shows it. These run on CI only:
`LibraryTallestPlaceRowTests.theStandInIsExactlyAsTallAsTheTallestRow`
fails when the stand-in is half a point shorter or taller than the
tallest row, at three widths and every text size, or when no place's
words decide its height; and
`LibraryTests.testTheLongestMoveQuestionBuildsOnlyTheRowsThatShow` (UI)
fails when the question builds 64 places or more at once, a built place
differs in height from the first, a place far down cannot be scrolled
to, Apple's audit finds an issue with the emoji rows showing, or a move
moves any built row or Leave It Here.

### Earlier verification

External local validation of these exact two compiler corrections on the
pinned `6e743402` checkout used the iPhone 18 Pro iOS 27.2 simulator. The full
`BricksonTests` run passed all 1,139 tests with 178 known issues; its baseline
had 1,124 tests and the same 178 known issues. The patch applied to `331f9d7`,
including #142, also passed all 81 documentation tests.

The review changes passed 143 focused tests on the iPhone 18 Pro simulator,
81 documentation tests and 7 site tests. The local full iPad unit run passed.
The local UI run on iPad and iPhone had one failure on each, waiting for
Speaking to disappear in the largest-text test. The same timeout reproduced
on unchanged main at 331f9d7 on iPad and on a fresh iPad simulator with
the changes. No assertions were relaxed.

## Not verified

Physical-device performance and hands-on assistive technology checks remain
outstanding. See PR #144 for results on the final commit. The tables under
*Restore timing on a Mac* and *Home timing on the same Mac* were measured
before the responsive large library; that change was not run on a Mac or
a device before the push. The timings listed at the end of *A responsive
large library* are still to take, and nothing in it was heard with a real
voice. The long Move question's rows are built as they show: how
VoiceOver's swipes, Switch Control's scanning, Voice Control's numbers
and Eye Tracking with dwell move past the rows built so far, and how a
real hardware keyboard and Full Keyboard Access meet the editor, are
checks on a device. Two quick-choice flows were not run in the app: a New Category
screen opened again while the first one's save is under way, and
"Leave … Here" chosen while a move waits to save. A save answers too
quickly to act during one by hand, so the rules they rest on are pinned
by `LibraryModelTests` and `LibraryMovePlaceTests`, and the screens only
call them.

## Follow-ups

Take the Mac timings listed above on a Mac and add them here. The two large-library entries are gone from Known gaps in
docs/HANDOFF.md. See the real-device checks there for what still needs
hardware.
