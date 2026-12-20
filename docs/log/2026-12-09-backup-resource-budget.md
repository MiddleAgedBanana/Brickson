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
at most 500 phrases, and a character at most 32 Unicode scalars. Once a
category passes 64 phrases, Home lays out only the rows it shows, and
Settings shows its phrases, and the Move question's places, 64 at a
time (docs/DECISIONS.md, "Long lists show a page at a time"); a tile
sets only the lines that can show, Settings shows a 120-character
preview of each phrase, and the library's reads and saves run on one
queue away from the main thread, in the order asked. Restore's result
lines no longer name words from the file, so their reserved space is a
fixed list.
Every Settings row keeps a one-line row's corner however tall it grows,
and its words keep room inside that corner, so no row's words or icon
fall off its fill.
Apple's contrast check passes over colour emoji in a person's own
words, and nowhere else, because no fill gives every emoji 3:1
(docs/DECISIONS.md, "Colour emoji in a person's words"), and over a
person's words that start under the navigation bar, which the system
fades (docs/DECISIONS.md, "Words under the navigation bar"); the owner
agreed to both on 2026-12-19.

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
- `d06b324` answers CodeRabbit's follow-up on
  `c36a994`. The Move question's own place ("Leave … Here") answered at
  once without asking the queue, so choosing it while a move chosen just
  before it waited to save let that move stand. It now names the item
  stored after it and joins the queue like every other place, so the
  last choice stands.
- `849142e` brings in main at `1998fa4`, and `32c88d8` answers the
  Mac's timings of `bf4e9ca` (*Timing the responsive library on a
  Mac*). `b3c82a1`, `e4de3e0`, `823a997` and `f55b337` answer its
  timings of `32c88d8` (*The Mac's timings of `32c88d8`*), and what
  CI's iPhone audit and CodeRabbit found on `32c88d8` (*CI and the
  review of `32c88d8`*). `39e5f37` answers CI's iPad audit, which the
  corner alone did not, with the words' room, and moves the device-only
  items of the Mac's third block to the device checks (*The Mac's third
  block on `32c88d8`*). `b3b130f` answers CodeRabbit's review of
  `39e5f37` (*The review of `39e5f37`*), and `6ba04a6` records the
  Mac's timings of it. `abc5448` stops the Move question's test
  outlasting Settings' idle reset on CI's iPad, `d2d91fd` takes the
  words' room down to what the corner needs, and `fadcc91` records the
  Mac's timings of the rest of `39e5f37`'s flows (*CI on `39e5f37`*).
  `7a88711` fixes the build CI stopped at on `fadcc91` (*CI on
  `fadcc91`*), `9358db6` takes the corner, the room and their checks
  out again, so Settings' rows look as they do on `main` (*Settings'
  rows as on `main`*), `6ed1dc5` records the Mac's last block on
  `39e5f37` (*The Mac's timings of `39e5f37`*), `bd7d1b1` answers two of
  CodeRabbit's findings on `fadcc91` and `004929b` the third (*The
  review of `fadcc91`*), `35bebea` writes the long lists' device check
  (*The long lists with assistive input*), `a7ab0ed` checks every tile
  Home builds in a long category against the whole grid's place
  (*Home's long categories in place*), `855d252` answers CodeRabbit's
  two findings on `35bebea` (*The review of `35bebea`*), `eb83f74` puts
  the corner and the room back (*Settings' rows: one corner again*),
  lets the long Move question's rows grow with their words, and audits
  that question one kind at a time where it stands (*CI on
  `35bebea`*), `275f067` makes every held drag in the Move question's
  test move its rows only with the finger and crosses a full category's
  screen first, `d90c917` makes each held drag move the list at least a
  point and says what each moved, `cf748f3` records the Mac's walk at
  the largest text size (*Lists that move only with the finger*),
  `7a086bb` records where a place answers a tap (*Where a place answers
  a tap*), `fc32b98` records what made `35bebea`'s list jump (*Lists
  that move only with the finger*), `53ae5e0` makes every held drag at
  least 100 points long and starts it in the middle of the list,
  `243c0c4` asks the crossing for four times XCUITest's fast swipe, a
  speed XCTest refuses, `295f82a` records the rest of CI's run on
  `275f067` (*CI on `275f067`*), `b135a64` says plainly where a
  person's words are shown shortened (*Where a person's words are shown
  shortened*), `b43c45d` puts the crossing back at XCUITest's fast
  swipe (*The crossing's speed*), `888697b` records the Mac's round
  trip at the largest text size (*Lists that move only with the
  finger*), its pictures against `main` (*Settings' rows: one corner
  again*), its walk through Home's long grid (*Home's long categories
  in place*) and its run of the crossing at that speed (*The crossing's
  speed*), `42630ef` records CI's run of `295f82a` (*CI on
  `295f82a`*), `ef94888` records the Mac's pictures and walk on the
  iPad and how much of the longest phrase the iPhone's row shows at
  the largest text size (*Settings' rows: one corner again*, *Home's
  long categories in place*), and `f87c430` brings in `main` at
  `71b1a33` (*Bringing in main*, *CI on `f87c430`*).
- `635da8c` proposes the exception for colour emoji (*The owner's
  decision on colour emoji*), and `2a30e5f` the one for words under
  the bar (*The owner's decision on words under the bar*), each for
  the owner to decide; the owner agreed to both on 2026-12-19.
  `590d501` lets both audits pass whether Apple's check reports their
  findings or not (*Exceptions that do not wait for a finding*), and
  `effda5b` names the iOS and Xcode each was seen on. `14be0eb` runs
  Apple's text-clipping check last, with Dynamic Type's. `dbacd00`
  keeps the result line's tallest height only at the text size and
  width it has now, takes back `14be0eb`'s change to the Move
  question's audit and checks every kind of it strictly (*A text size
  that comes back leaves no gap*), and `c8e0a2c` audits the places of
  family emoji again, on every device (*Exceptions that do not wait
  for a finding*).
- `7af7182` says a restore's outcome just above Restore (*What the
  Library says after a restore*) and scores looks only where a row
  shows (*Looks only where a row shows*), `6f3348d` has the restore
  choices say what came of them (*A choice says what came of it*),
  `421eede` reads Home's tiles in the live window's space (*The review
  of `ef94888`*), `64ccf24` records what is over Apple's 100 ms
  (*Against Apple's 100 ms*), `5c81d68` shows where a move went in the
  place chosen (*A move shows where it went*), and `0f41bea` records
  the silent repeat on other result lines and the Move device step
  (*A move shows where it went*).
- `6b2bcd4` corrects three of the restore tests' own assumptions
  (*Tests the Mac's run corrected*), and `2092a24` calls the Move test
  by its new name (*Timing the responsive library on a Mac*).
  `6a95490` builds the Move question's places once for each library
  (*The Move question's places built once*). `22c021c` records the
  empty area above the restore questions' choices as a known gap in
  docs/HANDOFF.md, `d883743` brings those choices into view and reads
  words inside an outline (*The restore choices, wholly in view*), and
  `af2522f` records the Mac's run of them and of the places built once
  (*The Mac's run of `d883743`*). `2769e72` measures a dimmed Settings
  row's edge against the rows' corner, `1babea1` draws it with that
  corner, and `1bbb5f6` records the Mac's check of it (*A dimmed row's
  edge*).
- `193b17d` shows a long category and its Move question a page at a
  time (*Pages for long lists*), `9e428df` turns the long Move
  question's page with Previous Places in view (*The Mac's run of the
  pages*), `59f4b3f` keeps room under Previous and Next for a short
  last page, and `31c4b0d` records the Mac's run of that and the
  owner's yes to both contrast exceptions (*A turn to a short last
  page*). The merge commit that adds this sentence brings these
  commits onto this branch after `f87c430`, and the merge after it
  brings in `main` at `ecb0bdd` (*Bringing in main*). The two
  commits after those merges record the Mac's run of the short-page
  test with only the Move question's room taken out (*A turn to a
  short last page*) and the owner's yes to reporting, not failing,
  looks on the part of a row the bar covers (*Looks only where a row
  shows*).
- `62a391e` dims the rows that ask while a change waits to save,
  `45af00d` checks Home's long grid each time it comes to rest, and
  `29403d7` says which result lines count their answers (*Copilot's
  review*); `014b0c7` brings in `main` at `e3f2dcf` (*Bringing in
  main*), and `072ec10` records these here and in docs/HANDOFF.md.
  `ca44b46` says which rows dim while a save waits (cubic's review of
  `072ec10`, in *Copilot's review*), `d128aa2` audits the Restore and
  recovery questions one kind at a time, each at the question's end
  (*The audit's own moves*), and the commit after it records the
  iPad's Dynamic Type finding on the same run (*One text size missing
  on CI's iPad*).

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
  library or clearing lines newer than its change, a save leaving the
  older lines because a later read or refused change answered first, a
  save that changed nothing clearing any line, a delete naming a
  category as the screen last read it rather than as its turn found it,
  the queue numbering steps out of the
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
  it or switch to Emergency within an ordinary library's waits, or
  putting a tile it builds as the category scrolls anywhere but where
  the whole grid puts it: a lazy stack that centred a short last row,
  a row at another height or distance, or a phrase out of its place
  would fail it (*Home's long categories in place*).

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
- Opening Settings took as long on main as on this branch and was under
  250 ms. The next measurement profiled it with the largest library and
  with the starter one, to fix it here if the library's size was the
  cause: it was not (below).

What makes the tests added for these fail. Checked by changing the code
on Linux: `LibraryEditTests.aRejectionIsThePlansOwnAnswer` fails when
the check ignores the rest board, and
`LibraryMovePlaceTests.aMoveOnlyReordersThePlaces` (now
`aMoveKeepsRoomForEveryLook`, *A move shows where it went*) fails when
the item's own place names the item after it (two places then name one
item, and a move changes what the stand-in measures).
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
to, a held drag moves a place or Leave It Here other than with the
finger, Apple's audit finds an issue with the emoji rows showing, or a
move moves any built row or Leave It Here; and, before the question
opens, when the full category's screen builds 64 rows or more at once,
cannot reach Rename, moves a row other than with the finger in a held
drag back from its foot, or does not bring its first rows back to
their frames at its top (*Lists that move only with the finger*).

### The Mac's timings of `32c88d8`

The Mac measured `32c88d8`, each figure the median of five (worst in
brackets where given), at the default and then the largest
accessibility text size.

- **11-inch iPad simulator, a category of about 600 places.** Every row
  passed. The Move question, 103 (109) and 95 (96) ms, building 15 of
  600 places at the default size and 1 at the largest; 8 places, 34 and
  34; choosing a place, 2 and 3; back to the editor, 35 and 36; opening
  the editor, 74 and 73; the category's screen, 59 and 58. Against
  main: Home 288 and 103 ms (416 and 75 at the largest size), the
  category's screen 494 and 58 (507 and 57), opening Settings 195 and
  176 (182 and 185).
- **11-inch iPad Pro simulator, the largest backup** (`bf4e9ca` in
  square brackets). The Move question of about 500 places, 142 (148)
  and 131 (135) ms [740 and 821]; choosing a place, 59 and 73; back to
  the editor, 40 and 36; opening the editor, 89 and 79; typing Delete
  and "!", 133 and 134 [1,209 and 946]; Save after its tap, 60 and 61;
  Add's stall, 106 and 163; Basics' screen, 79 and 82; Home with
  Basics, 122 and 166, Emergency, 130 and 177, Needs, 125 and 169;
  opening Settings, 98 and 99 with the largest library and 151 and 142
  with the starter one, so the library's size is not its cost.
- **Still over 250 ms.** The keyboard's first appearance, on the tap
  into the phrase field, 330 (349) and 351 (360) ms: 4 of about 180
  samples were Brickson's code and the rest UIKit setting up the
  simulator's software keyboard, so it is recorded in docs/HANDOFF.md's
  Known gaps for a device check. The hang the editor's Save tap lands
  in, 367 (376) and 359 (377) ms [about 1,175 and 946]: about a second
  after typing, UIKit leaves hardware-keyboard mode and every screen
  updates. About 121 to 132 of its 340 samples were Brickson's code:
  Home, alive under Settings, sorting Basics' 500 phrases again through
  each phrase's stored place (65 to 77) and comparing each phrase's
  words with the last draw's, byte by byte (about 36), and the editor's
  refusal check (2 to 8).
- **At the largest text size the Move question shows about one place a
  screen**: on the iPad Pro each place is about 730 points tall, and
  reaching the second took six slow drags (three on the 11-inch iPad).
  The places were taller still before this change, which caps their
  words at the 120-character preview; equal heights are the dwell rule,
  so a shorter preview there is a design question, recorded in
  docs/HANDOFF.md's Known gaps.

What this change does about the Save tap's share (docs/DECISIONS.md,
"Large libraries stay responsive"): Home works out the shown category's phrases where its
body starts, so a change of the window's room alone gives the grid the
very same values and sorts and compares nothing; it reads each phrase's
category once for the counts and the grid together
(`CategorySelection.Grouped`), where it read it twice; a sort reads
each item's place, words and identity once (`DisplayOrder`), where it
read them in every comparison; and words are compared as memory where
both hold their bytes in one buffer (`LibraryText.sameBytes`), with
Home's words made so (`LibraryText.contiguous`). Nothing keeps Home's
order while Settings covers it, so Home cannot show a stale order when
Settings closes. What makes the tests added for these fail, checked by
changing the code on Linux: `DisplayOrderTests.eachKeyIsReadOnce` fails
when a sort reads the keys inside its comparisons, and
`DisplayOrderTests.theOrderIsTheOneBeforeIt` when the order differs
from the comparison it replaced, ties, accents written two ways and
repeated identities included; `LibraryTextTests.everyByteCounts` fails
when the memory comparison skips the last byte, and
`equivalentTextOfTheSameLengthIsNotTheSame` when the comparison stops
comparing bytes. `textFromAFrameworkComparesTheSame` compares a bridged
string on Apple's platforms, which only CI runs.

### CI and the review of `32c88d8`

- **Apple's contrast audit failed the Move question on CI's iPhone**
  (`testTheLongestMoveQuestionBuildsOnlyTheRowsThatShow`, its first
  audit of that question): the places are about 288 points tall, as
  tall as the tallest, and the system rounded each by half its height,
  so the start of its first and last lines and its icon sat off the
  fill, white on the screen. This was not new: the places showed whole
  phrases before, taller still, with no audit, and docs/HANDOFF.md had
  recorded the icon a tall row's end cut. Every Settings row now keeps
  the corner of a row of one line (`SettingsRowButtonStyle.shape`, 39
  points; CI's tree measures a one-line row at 78), so a row of one line
  looks as it did. The failing audit is the test that fails without it.
- **CI's iPad failed the same audit** on the same places, 113 points
  tall there. Its tree, and the iPhone's, showed that the corner alone
  would not do: the icon of the place whose words fill its row sits
  beside the first line, 14 points in and 9 down, and its top corner
  lay on the 39-point curve, a tenth of a point past it, with only the
  rounded end of the icon's bar inside. So at the standard text sizes a
  row's words keep 6 more points above and below inside the label's
  least height (`SettingsMetrics.wordsRoom(at:)`): rows of one line, and
  of two at the default size, do not change; a row whose words fill it
  grows 12 points and its icon sits about 4 points inside the curve. At
  the accessibility sizes the system's own room is larger (17 points
  down and 27 in at the largest, on CI's iPad) and none is added, so no
  row grows there. `LibraryTests` now measures every built place's icon
  against Leave It Here's half height and fails within 2 points of the
  curve, which the corner alone fails; `SettingsRowLabelTests` pins the
  room by size and a one-line row's least height at every standard
  size.
- **CodeRabbit** found three things about the line a save works out
  after it answers. Save stayed on while it saved, doing nothing when
  chosen again: it is now dimmed from the moment it is chosen
  (`LibraryEditorWords.isSaving`), and
  `LibraryEditorWordsTests.saveDimsWhileItSaves` fails when Save ignores
  a save under way. A new category's line, and a restore's, could
  appear after a later change had cleared the lines, or over the line
  of a backup chosen since: `823a997` said a late line only where no
  line was set or cleared since its save answered. That rule missed
  what happened while the save was still saving, and *The review of
  `39e5f37`* says what replaced it.

### The Mac's third block on `32c88d8`

The 11-inch iPad Pro simulator, the largest backup, median (worst) of
five, at the default and the largest text size: Replace's stall was 105
(122) and 160 (163) ms, from 373 and 335; every run said "Replaced.
Your phrases now match this backup." and a phrase spoke on its first
tap. Opening Settings took 191 (206) ms with the largest library and
139 with the starter one; each later open 83 to 85 against 34 to 38.
Typing with XCTest's key events attaches a virtual hardware keyboard,
and UIKit takes it away about a second later, holding the screen 340 to
378 ms: the hang Save had landed in. About a third of that time was the
app's, as in the second block: Home, alive under Settings, sorting the
showing category's 500 phrases through each phrase's stored place, and
comparing the grid's phrases. The same sort was half of every later
Settings open. `b3c82a1` reads each phrase's place once per draw, not
in every comparison, compares words as memory, and keeps Home's list
when only the window changes; the Mac times all three again. A real
keyboard connects and disconnects only on a device, so that, the first
software keyboard and Full Keyboard Access over a real keyboard are now
steps of *A3. Hangs* in docs/DEVICE-CHECKS.md.

### The Mac's fourth block on `32c88d8`

The same simulator and backup, typing on the software keyboard's own
keys, median (worst) of five at the default and the largest text size;
all ten runs ended "Saved.". A Delete key 6 (8) and 5 (7) ms, a letter
key 5 (9) and 6 (7), Save 61 (61) and 60 (61), opening the editor 79
(82) and 77 (84), and Basics' Settings screen 74 (75) and 76 (77): all
under 100. The tap into the field that brings the keyboard up for the
first time held the screen 325 (342) and 317 (334) ms, 7 of 198 samples
Brickson's and the rest UIKit loading its text input; that is the
recorded gap, a device check. The simulator never took a hardware
keyboard, and no hang followed: the 340 to 378 ms hang of the third
block comes from XCTest's hardware key events. On a device a hardware
keyboard's disconnect does the same, so it is a step of *A3. Hangs*,
and its app part is the sort `b3c82a1` takes out.

### The review of `39e5f37`

CodeRabbit found the late-line rule of `823a997` too narrow. A backup
chosen while a restore saved says why it cannot be opened, and the
restore's answer cleared that line, or its refusal covered it; and
where a later change's answer came first, an earlier change still said
its line after it. Each change now takes a turn as it joins the queue,
a line a screen says itself takes the next turn, and a change's line,
saved or refused, is said only where no newer line stands in its place
(`LibraryModel.say`; docs/DECISIONS.md, "Large libraries stay
responsive"). `LibraryModelTests.aChangesLineNeverReplacesANewerOne`,
`aLineSaidWhileAChangeSavesOutlivesIt` (saved and refused),
`aChangeTakesItsTurnAsItIsAsked` (a line said while the change waits in
the queue) and the reverse-order case of
`anEarlierStepNeverReplacesALaterOne` pin it. On Linux each of six
changes to the rule fails at least one of them: clearing a line
whatever its turn, taking the turn as the save answers, letting a newer
line in any place block, no floor for a change that saved, a floor
raised by every answer, and a reset that leaves the floor. The tests
that hold a read now let it go even when they stop early, so one that
times out cannot leave the shared queue's worker waiting, which
CodeRabbit also found. On Linux the library model's tests pass except
`stepsRunAwayFromTheMainThread`, whose first line checks that the test
runs on the main thread, which Linux's test runner does not use; CI
runs it.

### The Mac's timings of `39e5f37`

The 11-inch iPad Pro simulator, three opens of Settings in one launch,
median (worst) of five, in ms. With the starter library: 140 (176), 36
and 34 at the default text size, and 136 (152), 37 and 35 at the
largest. With the largest library: 144 (180), 45 and 42 at the default
size, against 191, 85 and 83 on `32c88d8`, and 173 (354), 47 and 45 at
the largest. Every median passes. The one 354 ms open used as much of
the main thread as the others, about 145 ms, but from 250 ms on the
simulator gave the app only 1 to 18 ms of every 25, with no lock or
wait in the app, so that set was run again (below). Home's part of a
later open fell from 49 of 85 samples to about 10 of 44: one pass over
every phrase's category each time Settings opens
(`CategorySelection.Grouped`), about 10 ms with 2,500 phrases. A first
open takes about 140 ms with either library, building Settings and
fitting its words.

The rest of the flows, median (worst) of five at the default and the
largest text size: Add's stall 73 and 135; a full category on Home 90 to
93 and 135 to 145; that category's Settings screen 79 and 81; opening
the phrase editor 89 and 84; opening the Move question 137 and 130;
choosing a place 5 and 5; going back 40 and 36; typing 134 and 134; and
Save 0. All pass. The software keyboard's first appearance, 318 and 344,
is UIKit's, a device check as before (docs/DEVICE-CHECKS.md, A3). The
hang Save's tap lands in when XCTest's hardware keyboard detaches had a
median of 259 and 249, at the line; with hardware keys, attaching and
detaching took 261 and 256 and Save's own stall 9 and 9. How much of
that detach is Brickson's was measured next (below): on `32c88d8` it was
131 of 353 samples, mostly Home's sort, which `b3c82a1` took out. The Move
question's places measured 150 points at the default size, up from 138
without the words' room, and 730 at the largest.

The Mac's last block on `39e5f37`, on the same simulator, median (worst)
of five at the default and the largest text size, in ms, all under 250.
Replace with the largest backup stalled 74 (80) and 131 (132), against
105 and 160 on `32c88d8`, and Basics showed on Home after 93 (103) and
134 (135); in all twelve runs a phrase spoke on its first tap and the
line read "Replaced. Your phrases now match this backup." Save's tap
held the main thread 35 (39) and 10 (17); Save was on before every tap
and dimmed after "Saved." in all twelve runs. From a tap to its result
line, which counts XCTest's own round trip and polling, Add took 2.01 s
and 1.56 s with stalls of 78 and 139, and Replace 1.57 s and 1.55 s with
78 and 138. Opening Settings at the largest text size again took
147 (148), 46 and 44: the 354 ms open did not come back. Of the detach,
Brickson's code was 22 of 245 profile samples at the default size and
19 of 240 at the largest, 8 of them through Home each time, small and
spread across the editor, Home and Settings; on `32c88d8` it was 131 of
353. So both holds over 250 ms on the iPad are the system's: the
software keyboard's first appearance, 311 to 344, and the detach, 249 to
261, which a person meets only when a real keyboard disconnects. Both
are device checks (docs/DEVICE-CHECKS.md, A3), not passes.

### CI on `39e5f37`

On the iPhone, Apple's contrast check failed the Move question again,
now with every word on its row's fill. A run on the Mac's simulator
found the cause: the place whose words are a long run of flag emoji
fails whenever it shows, and the same layout with plain words passes.
The full audit reports it on no element, because it rebuilds the rows
as it changes the text size; a contrast-only audit names the place. A
flag's red measures 1.58:1 on the rows' fill and 1.52:1 on Home's
phrase tiles, and no one fill gives every emoji 3:1. What the check
does with colour emoji in a person's own words is the owner's decision;
until then this test fails.

On the iPad the test failed before that check could run. Three live
queries for each place's icon took 86 seconds, past Settings'
90-second idle reset, which went back to Settings' first screen in the
middle of the audit, so the next scroll found no question. The icon
check now reads every place and its icon from one snapshot.

The unit tests ran out of their job's 60 minutes before they finished,
with no test failed. The same layout tests, unchanged here, took about
40 percent longer than on `main` (`HomeLayoutEngineTests` 483 seconds
against 346, `LateStageProfileTests` 282 against 199), and the
simulator took 14 minutes from starting to running the tests, against
7 on `main`. The next push runs them again.

So the words' room of `39e5f37` was not what the audit needed: the
audit's failure came from the flags, not the rows. The room stays for
its own reason, at the least that reason needs. With the corner alone,
a row whose words fill it puts its icon on the corner's curve, and,
worked out from the same geometry, a full last line can end past the
bottom corner. Four points above and
below, the least step of the spacing scale that keeps the icon 2 points
inside the curve, replace the 6 points: such a row is 8 points taller
than before this pull request, not 12. The Mac measured the Move
question's places at 150 points at the default size on its iPad, up
from 138; they should now measure 146. Rows of one line, and every row
at the accessibility sizes, do not change (docs/DECISIONS.md,
"Concentric corners").

### CI on `fadcc91`

Every job stopped at the build: the delete question passed its line,
which is `nil` when the item has left the screen's library, to
`LibraryModel.say`, which takes words (`b3b130f`). The library's model
and its tests build and run with Swift on Linux, but its SwiftUI screens
do not, so this push was the first build of that screen. The question
now says its line only when it has one, and its words come from the
library its own plan was made from, which holds the item whenever the
delete saved (*The review of `fadcc91`*).

### Settings' rows as on `main`

The corner and the room are out again, with `SettingsRowLabelTests` and
the Move question's icon check, so every Settings row, its dimmed look
and the filled choices of Voice Settings and setup are drawn exactly as
on `main`, at every text size. Asked plainly which defect they cure,
the answer is one this pull request did not bring: the system's capsule
cutting the ends of a row several lines tall. That was on `main` already
and worse there, where the Move question's places showed whole phrases
(docs/HANDOFF.md had recorded the cut icon), and the 120-character
preview makes those places shorter, not taller. No audit ever needed
either change: the contrast failure they were made for is the flags'
(*CI on `39e5f37`*). How a row is shaped is the look's to choose, and
the look is being redone from Apple's own components, so a restyle does
not belong in a pull request about restores. The cut ends are a Known
gap in docs/HANDOFF.md for the design work, with
[CI's iPhone capture](ui-test-evidence/iphone-move-question-capsule.png)
of `32c88d8`, before the corner. Kept from the change: `SettingsRowLabelLook`,
which draws nothing differently and lets the Move question's stand-in
measure a place's words through the row's own look. The Move question's
places go back to the height of their tallest preview in the system's
look, 138 points at the default size on the Mac's iPad. (Reversed the
same day: *Settings' rows: one corner again*.)

### The review of `fadcc91`

Beside the build error (*CI on `fadcc91`*), CodeRabbit found:

- A move that changes nothing, such as a category's own "Leave …
  Here" chosen with no other move waiting, saved an empty plan, and the
  model cleared every older line for it, so a new category's "Added"
  line went away though nothing had changed. On `main` the item's own
  place answered without saving. It still joins the queue, so it puts
  the item back where the list showed it when a move chosen just before
  has not saved (*A responsive large library*), and the model now
  clears lines only for a save that changed something: an empty plan
  makes no line untrue, and a line still waiting for its words is said
  after it.
- The model cleared the older lines only for an answer whose library it
  kept. A read asked after a save, such as Settings' read as a restore
  opens, could be kept first if the answers reached the main actor out
  of order, and the save would then leave a line it had made untrue: a
  new category's "Added" line, still waiting for its words, could be
  said under the category's new name. Lines now follow their turns
  alone, as the library follows its steps: a save clears every line
  older than its own turn whichever answer came first, and lines newer
  than it stay. Two tests had handed an earlier step's answer over in a
  newer turn than a later change's, which the app cannot do, since a
  change takes its turn as it joins the queue; they now hand it over in
  its own, earlier turn, and still check that it clears no line said
  since.
- Delete for Good named a category from the library as the screen last
  read it, before the delete joined the queue, so a rename asked just
  before it and still saving would leave the line naming the old name.
  The words now come from the library the delete's plan was made from
  (`LibraryDeleteWords.line`, moved to a file of its own so it builds
  without SwiftUI), which is the library its turn found, and a phrase's
  line goes to the category that held it there.
  `aDeleteNamesTheCategoryAsItsTurnFoundIt` holds a rename in the queue,
  asks the delete while the screen still shows the old name, and checks
  that the line names the new one. The screen's own use of it builds
  only on CI.

`aSavedChangeClearsTheOlderLinesWhicheverAnswerCameFirst`, with a later
read and with a later refused change, and
`aChangeThatChangesNothingKeepsTheLines` failed before the change and
pass after it with Swift on Linux; the rest of `LibraryModelTests` pass
there too, except the main-thread control of
`stepsRunAwayFromTheMainThread`, which cannot hold on Linux, where the
main actor is not the main thread.

### The long lists with assistive input

The Mac checked the long Move question on `39e5f37` as far as a
simulator can show what a person using assistive input meets (the
11-inch iPad Pro simulator, the largest library). Across 156 slow
drags, the accessibility tree read after each drag and again 0.7
seconds later held every place from the first to the 500th, in order
and with no gaps, 8 to 19 rows built at a time. Every row was 150
points tall at the default size, at one x and width, and no row moved
while nothing touched the screen, apart from rounding to a third of a
point. It could not show the rest: with Full Keyboard Access turned on
in the simulator's Settings, XCTest's Tab presses moved no focus (it
was turned off again after), and Apple says VoiceOver, Voice Control
and Switch Control each "isn't available on Simulator". So whether a
real keyboard's focus, Switch Control's scan and VoiceOver's cursor
reach every place, and whether any of them skips a place or loses its
own as rows are built, is device check B3 (docs/DEVICE-CHECKS.md). It
covers Home's long grid and a category's long list too, which are built
the same way, and passes before any build goes to TestFlight.
docs/DECISIONS.md, "Large libraries stay responsive", records why the
lazy lists were still chosen, what Apple's pages say about lazy rows,
and what changes if B3 fails; docs/HANDOFF.md, *Known gaps*,
docs/ACCESSIBILITY.md and the website's accessibility page say the
lists are not yet checked on a device.

In the same session one screenshot drag resized the iPad window to 834
by 486 points, so the voice-speed and dark screenshots taken on
`39e5f37` after it were set aside. Every timing in *The Mac's timings
of `39e5f37`* ran before it, at the full window.

### Home's long categories in place

Home's phrase grid is built as it scrolls only in a category of more
than 64 phrases. At 64 or fewer, the path every starter library and
nearly every family's library takes, it is the same stack of rows
`main` uses, which `HomeLayoutEngineTests` and `HomeLayoutTests` pin.
Until this commit the running app checked only the first tile of a
long category. `testTheLargestBackupLeavesHomeResponsive` now reads
every tile the accessibility tree holds with a category of 500 phrases
on Home: at its top, at its end, back at its top, and on the iPad in
landscape and back in portrait. It fails unless every tile is one
height; in each row the first tile sits in the first lane, at the
lane's leading edge and width, the second in the second, and so on;
every row is full but the one with the category's last phrase; rows
start a whole number of rows apart; each added phrase sits in the lane
and row its place in the category gives it (the largest backup starts
each with its category's number and its place); and the tiles that
showed whole at the top come back to the same frames after the trip to
the end and after the turn. Since the place check counts from each
phrase's own number, it holds whether or not SwiftUI keeps rows built
after they scroll far away.

Before the push, the check's arithmetic ran on Linux against five
right grids (a top with every row built, the end with and without rows
kept from the top, three lanes with a short last row of two, and a
single row) and ten wrong ones (a short last row centred, a tile
missing, a row missing, a row half a row off, two tiles swapped, a
taller tile, narrower or moved lanes at the end, rows packed tighter,
and a starter's row shifted). Every right grid passed and every wrong
one failed. The test itself runs only on CI's simulators; the pull
request says what it adds to the UI tests' time.

The Mac then walked Home's long grid by hand on `eb83f74`, with the
largest library on an iPhone 17e simulator at the default text size:
152 slow drags through Basics' 500 tiles and back. Each drag moved
every built tile together by 191 points (76 at the grid's foot, where
it ran out), and nothing moved at rest. All 500 phrases were seen, in
three columns of 78-point tiles, 23 to 39 built at a time, and no tile
changed height; the tiles that showed first came back in identical
frames. No drag spoke: the message area kept "Choose a phrase to speak
it." and Again stayed disabled throughout. With the starter library,
Home did not scroll. On the 11-inch iPad Pro simulator, at the default
text size with the machine's load at 10 to 40, 70 slow drags of 409
points each moved every tile together by 393 to 397 points, never
further than the finger, and nothing moved at rest. All 500 phrases
were seen, in four columns, the tiles that showed first came back in
identical frames, and no drag spoke; with the starter library Home did
not scroll and no drag spoke. The walks stand for the commits after
`eb83f74`, which change no app code.

### The review of `35bebea`

CodeRabbit found:

- A line a screen set again in the words it already had took no new
  turn, since the Library's line and the line under Restore took one
  only when their words changed. If the same backup failed twice, the
  second time while a Move waited in the store's queue, the Move's save
  cleared the line under Restore as older than itself, though it had
  been said since, and the family saw no reason for the second failure.
  Each time either line is set or cleared it now takes a turn, and
  `LibraryModel.say` gives its place a turn even in the words it had. A
  category screen's line still takes a turn only where a write changes
  it, so the lines a saved change keeps as it clears the rest keep their
  own. `aLineSaidAgainWhileAChangeWaitsOutlivesIt` sets the same words
  before and after a Move takes its turn and checks that the line
  outlives the Move's save; `aChangesLineSaidAgainTakesItsTurn` says a
  change's line in the words already there, in each of the three
  places, and checks that a change asked before it, answering after
  it, neither clears it nor says its own line over it. Both failed
  before the change and pass after it with Swift on Linux, with the rest
  of the 293 tests the harness builds there, except the main-thread
  controls, which cannot hold on Linux, where the main actor is not the
  main thread.
- B3 failed a row that "says other words than it shows", but a row that
  shows only a long phrase's start says the phrase whole
  (`PhrasePreview`, `HomePhraseLabel.accessibleText`), and every phrase
  the largest backup adds is that long, so nearly every row would have
  failed. A row now fails when it says nothing or other words than its
  own, and a long phrase said whole passes.

### CI on `35bebea`

- **On the iPhone, Apple's contrast check failed the Move question
  again**, on no element. The Mac ran the same audit on CI's simulator:
  the contrast check alone names place 8, the long run of flag emoji,
  and its icon and first letters sat outside the system's capsule,
  white on white. The full audit passed on a run where the list
  scrolled during it, since its Dynamic Type check regrows the rows,
  so that pass was no evidence of anything. The Move question's test
  now audits one kind at a time, as Change Picture's does, and every
  kind but Dynamic Type runs on the list as the test left it: the
  places then showing whole are named in each kind's failure, and the
  test fails if any of them moved or went during the kind, so no kind
  can pass on rows it did not name. Dynamic Type's check runs last,
  and after it every row built must be one height again, the one it
  had. Each kind runs even after another fails, so one run reports
  them all. On CI the whole audit took 11 seconds on the iPad and 9 on
  the iPhone, inside Settings' 90-second idle reset; a reset during
  the kinds would fail the test by name, as a place gone.
- **On the iPad, Apple's Dynamic Type check failed a Move place**:
  "Dynamic Type font sizes are partially unsupported", on a place 113
  points tall. Past 64 places every row took the stand-in's height
  exactly (`LibraryTallestPlaceRow`), and when the check changed the
  text size the stand-in's new height reached the rows an update after
  their words grew, so for that moment each row held its words to the
  old height. Each row now takes that height as its least: at rest
  every row is exactly as tall as the stand-in, since no place's words
  need more, and while the text size changes a row grows with its
  words instead of squeezing them. The failing check is that test's
  audit; neither change had run in the app before the push.

### Settings' rows: one corner again

The corner and the room are back as `d2d91fd` left them
(`SettingsRowButtonStyle.shape`, 39 points; `SettingsMetrics.wordsRoom(at:)`,
4 points at the standard text sizes), with `SettingsRowLabelTests` and the
Move question's icon check. *Settings' rows as on `main`* took them out
on the view that a row's shape is the look's to choose, and that the cut
was older than this pull request. The first part was wrong. On the
Mac's contrast-only audit of `35bebea`, place 8's icon and first letters
lay outside the system's capsule, white on white, on the screen a family
uses to move a phrase, and words and an icon no one can see are a
defect whoever chooses the look (AGENTS.md, invariant 6, and *Words
never break*). This pull request is what puts up to 500 places of long
previews on that screen, so the fix belongs here, shaped the way
Apple's guidelines shape a taller button: the same corner as a regular
one (docs/DECISIONS.md, "Concentric corners"). A row of one line is the
capsule it was; a taller row is a rounded rectangle.

The corner needs the room. In CI's trees, with the corner alone, the
icon of a row whose words fill it sat 14.3 to 14.5 points in and 8.5 to
8.7 down, from on the 39-point curve to 0.25 points past it, and a full
last line's end, 14 points in from the trailing edge and 7 up from the
foot, works out 1.6 points past the bottom corner's curve. With 4
points of room the icon sits about 2.9 points inside and that line's
end about 1.5. A row whose words fill it is 8 points taller than on
`main`, so the Mac's iPad should measure the Move question's places at
146 points at the default size, not 138; rows of one line, and every
row at the accessibility sizes, do not change.

Most of these lines built and ran on `39e5f37`. The room's step from 6
points to 4 and the icon check read from one snapshot (`abc5448`,
`d2d91fd`) build for the first time with this push, since CI stopped at
the build on `fadcc91` and `9358db6` took them out. The flags' contrast
is a separate cause: `39e5f37` had the corner and the room and still
failed it (*CI on `39e5f37`*), and the Mac measures it again on this
head with the contrast-only audit on a list that stays still. Before
and after pictures of the Move question, a Settings row of several
lines, Voice Settings' speeds and setup's choices go to the owner with
the merge.

The Mac then took the same screens' pictures on this branch and on
`main` at the default text size on an iPhone 17e simulator. Of the
controls in the same frames on both, 120 crops were identical and 6
differed, all six the Back button's glass over different content. Rows
of one line (Settings, Family Setup, Voice speeds, setup's buttons and
the Move question as it opens) are the same capsule on both, 78 points
tall, with the icon in the same place. At the smallest text size, in
light and dark on the same simulator, 122 controls were identical and
6 differed, the Back button's glass again, and rows of one line are
the same. There `main` shows Basics blank under the navigation bar;
its row for the longest phrase is a capsule 1,486 points tall whose
first line and speech icon sit above its rounded top, on the bare
background, where this branch's row is 108 points, four lines ending
in an ellipsis inside the fill; its row of flags is 3,400 points
against 218; and its Move places are 14,642 points each against 240.
At the largest accessibility text size, on the same simulator, every
control in view stood in the same frame on both, with the same line
breaks and icons and no words cut; `main` draws its taller rows as
half-circle capsules, where this branch draws them as rounded
rectangles. There Basics' screen opens on both with no phrase row in
view: the line kept for a save's result above Add a Phrase is 366
points tall, Add a Phrase starts 631 points down and "Maybe." 792.
That is not new, and docs/HANDOFF.md, *Known gaps*, now records it.
Further down, this branch's row for the longest phrase is 1,510 points
tall and keeps its words inside the fill, but not all of them: it shows
the phrase's first 120 characters, about 23 lines of one word each, and
an ellipsis, as at every size (docs/DECISIONS.md, "Large libraries stay
responsive"). `main`'s row shows all of its 400 or so words in 25,950
points.

The Mac took the same pairs on the 11-inch iPad Pro simulator. At the
default and smallest text sizes the rows of one line were identical on
both (157 and 152 controls), and only the Back button's glass and
scroll offsets of a point differed. At the largest accessibility size
every frame was the same on both, with rows of two lines drawn as
capsules on `main` and rounded rectangles here. On neither was anything
cut off, overlapping or below its floor. The Move question's places
measured 146 points at the default size, as the room above predicted.
The tall phrases, in points at the default, smallest and largest text
sizes:

| On the iPad | `main` | This branch |
| --- | --- | --- |
| The longest phrase's row in Basics | 738, 562, 5,215 | 78, 78, 340, ending in an ellipsis |
| The flags phrase's row | 1,738, 1,398, 11,845 | 121, 108, 730 |
| Each place in the Move question | 7,138, 5,513, 64,820, with no place reachable | 146, 109, 730, each as tall as the tallest |
| Add a Phrase in Basics, from the top | 5,730, 4,030, 41,475, under a blank top | 252, 249, 430 |

### CI on `eb83f74`

Every job passed but the second part of the UI tests on each device,
and each of those failed one check: Apple's contrast check in the Move
question's audit where it stands. Every other kind of that audit
passed on both devices, Dynamic Type's included, which failed on
`35bebea`'s iPad; every place was one height after it, the icons
cleared their corners, and a move kept every row in place.

- **On the iPhone, the flags place**, as on `39e5f37` (*CI on
  `39e5f37`*). What the check does with colour emoji in a person's own
  words is the owner's decision.
- **On the iPad, place 0, "Leave “Maybe.” Here"**, which the
  screenshot shows under the navigation bar, faded by the system's
  scroll edge effect, while places 1 to 8 showed whole below the bar
  and passed. An Apple engineer reproduced the same on iOS 27.2.1
  ([Apple Developer Forums, thread 854036](https://developer.apple.com/forums/thread/854036)):
  the check failed rows under the navigation bar and behind a search
  field at the foot, and none between them. On the iPad no scrolled
  position keeps every built place's words out from under the bar,
  since the bar's band is about 200 points and the places are 137
  apart; on the iPhone the place under the bar sat behind its opaque
  top and was not reported on that run, though the Mac's iPhone later
  reported one (*The crossing's speed*). Excusing a row the system's bar covers
  would change how invariant 6 is checked, so that too is the owner's
  decision; until then this test fails on both devices.
- **Home's long grid** (*Home's long categories in place*) passed on
  both devices: `testTheLargestBackupLeavesHomeResponsive` took 138.5
  seconds on the iPhone and 139.6 on the iPad, against 33 and 61 on
  `35bebea`.

### Lists that move only with the finger

On `35bebea` the Mac's simulator saw the Move question's list jump in
both runs of one recipe: a 26-point drag, pressed 6 points from the
trailing edge within about half a second of the last scroll, moved the
places about 4,150 points. In the recording the scroll indicator is
drawn as a thick knob in the same frame as the jump. On `eb83f74` the
same recipe did not jump: a 26-point slow drag moved the places 16
points, pressed at the edge, away from it, or 2 seconds later, and
every reading at rest held 6 or 7 places built, in order, 312.3 points
apart.

The code rules out one cause. On `35bebea` every lazy place was
already exactly the stand-in's height, and the stand-in is measured
behind the stack before any place exists, so no place could change
height as it was built; the least height `eb83f74` gives them changes
nothing at rest, and stays only for a text-size change
(docs/DECISIONS.md, "Large libraries stay responsive"). On `eb83f74`
the Mac then pressed the scroll indicator itself nine times on two
iPhone simulators, for 0.05 and for 1 second, and each time it stayed a
thin bar and the list did not jump, so `275f067` said the cause was not
known.

The Mac's next run found it: the press took hold of iOS's own scroll
indicator. Built again on the iPhone 17 simulator the audits use, with
every run recorded, `35bebea` jumped again with the same numbers under
the old recipe (place 8 asked for, a press 6 points from the trailing
edge, a 26-point drag at 250 pixels a second): place 8 gone, places 18
to 24 built, place 20 at the top. The same drag pressed in the leading
gutter never jumped, in 6 drags over two runs; each moved the list 16
points, and nothing moved in the 0.7 seconds after. The recording
shows the hold: the list is still until 62.7 seconds; by 62.9 places 8
and 9 are replaced by 22 and 23; in the frames at 62.9 and 63.1 seconds
the indicator is the wide knob iOS draws while it is held; by 63.3 it
is the thin bar again. About 4,140 points of list moved for 16 points
of finger, about 260 to 1, the ratio of a list about 152,000 points
tall to an indicator track about 600 long. So the list itself never
moved further than the finger: a press within a few points of the
trailing edge of a very long list can take hold of the system's
indicator and scroll the list fast, as on any long list, `main`'s
included, and the nine presses on `eb83f74` simply never took hold of
it. docs/HANDOFF.md, *Known gaps*, records what that means for a
pointer or dwell press on a long list.

The test's drags then started in the leading gutter, 8 points from
the window's edge, taken to hold no control and no indicator. It holds
no indicator, but it is part of a place (*Where a place answers a
tap*), and on CI's iPad short drags there did not hold up (*CI on
`275f067`*). Each held drag now runs down the middle of the list's
width, starting a fifth of the band it moves in from the end the
finger leaves and staying inside the band, as far as it can be from
the screen's edges, where the system's own gestures can take a touch
first: the scroll indicator along the trailing edge, the way back
along the leading edge, the Home indicator at the foot. It starts on
whatever row lies there, as any drag on these screens must, and a drag
that moves the list chooses nothing: none of the Mac's hundreds of
drags across Basics opened a phrase. Each drag is at least 100 points
long, and `showWhole` aims each at bringing the control to the middle
of the band rather than just inside its edge, so every drag it makes
is long; a drag asked for shorter than that, or longer than the band
allows, fails as written. Each held drag reads the controls before and
after it: every one must have moved by the same distance, at least a
point in the finger's direction and no further than the finger went,
and kept its height (`heldDrag`). That fails a jump whatever its cause
and names the rows, and starting away from the edges keeps the test's
own press off the indicator that made `35bebea`'s list jump. How close
to the finger's distance the list comes is not checked: a drag's first
points go to the system deciding it is a drag, about 10 on the Mac's
simulators and about 13 in one drag on CI's iPad, and how many on a
busier machine is not measured. Each drag prints `HELD-DRAG` with both distances for this
log instead. Each part of the check fails on a change it guards
against, reasoned from the code and not run: a drag of 8 points, too
short to start a drag, leaves the rows where they were, short of the
point the check asks for (the check before `d90c917` let such a drag
through, so a drag that moved nothing passed, as eleven did on CI's
iPad); a drag asked for under 100 points fails before it is made; rows
that jump past the finger fail the most distance, rows that move apart
fail the same distance, and a row whose height changes once built
fails the height.

A category's screen is the one lazy list whose rows are as tall as
their own words, so the stack's guess for the rows not yet built is an
average, corrected as they are built, and Apple's stack keeps the rows
that show where they are while it corrects (WWDC26, "Dive into lazy
stacks and scrolling with SwiftUI"). `crossTheFullCategory` checks it
in the app before the Move question opens: with the largest backup,
Basics' screen builds fewer than 64 of its 500 phrase rows at once,
reaches Rename at its foot by fast swipes, takes two held drags back
up from there, each moving the phrase rows and the rows below them
only with the finger, and comes back to its top with the rows that
showed whole there in the same frames. Add a Phrase is left out of the
drags, since it sits above the lazy rows and moves by whatever the
stack corrects. The swipes each crossing took go to the test's log as
`CATEGORY-CROSSING`; what both checks cost on CI is under *CI on
`275f067`*. Neither had run in the app before `275f067`'s push.

The Mac walked the same screen on `eb83f74`, with the largest library
on an iPhone 17e simulator at the default text size in light
appearance: 216 slow drags of 388 points in the leading gutter to the
foot and 216 back, reading the whole accessibility tree at once and
0.7 seconds later after each. Every drag moved every built row by the
same 378 to 379 points, no frame changed at rest in any of 433
readings, and the 9 rows that showed at the top came back to the same
frames. All 500 rows were seen, in order, with 5 to 13 built at a
time, at heights of 78, 146, 171 and 296 points, and no row changed
height once built.

The Mac walked it again at the largest accessibility text size, on the
same simulator and library, in phases, since rows there are 80 to
1,965 points tall: slow drags at the top, flicks through the middle and
slow drags again. Each of 123 slow drags of 307 points moved every
built row together by 297 to 298 points, and no frame changed at rest
in 142 readings taken again 0.7 seconds later. Rows 0 to 84 were
visited, each reading's rows in order with gaps only where a flick
skipped, 1 to 9 built at a time, at heights of 80, 145, 210, 1,120,
1,510 and 1,965 points, and no row changed height once built. A third
walk, at the same size on the same simulator and library, answered
whether the first rows come back to exactly their starting frames: 60
slow drags of 307 points from the top reached row 18 and 63 brought the
list back. All 123 moved every built row together by 297 to 298
points, no frame changed at rest in 124 readings taken again 0.7
seconds later, rows 0 to 18 were seen in order with 1 to 9 built at a
time and no height changed, and the 3 rows in both the first and the
last reading were in identical frames. The Mac's walks ran on
`eb83f74`, and they stand for `275f067` and the commits after it,
which change no app code.

### Where a place answers a tap

A press 11 points right of a Move place's fill once put that place in
its pressed state on the Mac, so the Mac measured where a place
answers, on an iPhone 17e simulator at the default text size in light
appearance, on `eb83f74` and on `main` (`1998fa4`), which answered the
same at every point. A place is a standard `Button` whose label fills
the row and whose style is the system's bordered prominent one; nothing
in Settings sets a hit shape, and this pull request changed only its
corner, its inner room and its least height. Every tap 1 to 15 points
beside the fill, out to the window's edge on either side, gave "Moved."
and moved the phrase; the 16-point gap between two places went to the
nearer place, split at its middle; and a place cut off by the list's
foot did not answer below the foot. `main`'s Library rows in Settings
answer the same way. That is how a standard button filling a list row
answers, so nothing changes here, but it leaves the Move question no
space where a resting pointer does nothing: docs/HANDOFF.md, *Known
gaps*, records it for the question's design.

### CI on `275f067`

On the iPad, part 2 failed in the Move question's test before its
audit, in `showWhole`, while bringing place 8 whole into view: a
29-point held drag moved the places 124 points (place 17 from 2,429 to
2,305). The result bundle's activity log and recording show why. Every
drag was pressed in the leading gutter, 8 points from the window's
edge. The app was idle before every press (XCUITest's wait for it took
3 milliseconds), but making each 29-point drag took XCUITest 2.8 to
3.8 seconds, for a gesture of well under one, and the recording shows
the touches arriving late and bunched together. The 77-point drag
before them moved the list within 0.17 seconds. Each of the next
eleven 29-point drags moved nothing and only flashed the scroll
indicator, which the check on `275f067` let through. In the twelfth
nothing moved for 2.4 seconds; then the list set off at about 575
points a second and slowed smoothly to a stop 124 points on, the way a
list coasts after a flick, though the drag asked for a hold. The list
followed the touches it was given: a short drag on a machine this busy
is not a held drag. Drags of 77, 448 and 653 points in the same run
moved the list no further than the finger. So every held drag is now at
least 100 points long, `showWhole` aims each at the middle of the band,
and each starts in the middle of the list's width (*Lists that move
only with the finger*).

On the iPhone, part 2 passed everything up to the Move question's
audit, `showWhole`'s drags included, and failed there on Apple's
contrast check of the flags place, as on `eb83f74` (*CI on
`eb83f74`*): the owner's decision. Its crossing took 87 fast swipes to
Basics' foot and 87 back (`CATEGORY-CROSSING`); the iPad's took 58 and
57. Both crossings passed, every row coming back to its frame. That is
what the crossing costs: the Move question's test took 837
seconds on the iPhone against 104 on `eb83f74`, and the part 60 minutes
of its 90 against 35, of which about 5 more minutes went to other tests
and 6 to the build on a busier machine. Each fast swipe took about 3.3
seconds on the iPad, two thirds of it waiting for the list's coast to
end. The swipes only carry the screen to the places the crossing
checks, so `243c0c4` asked for four times XCUITest's fast speed, a
speed XCTest refuses (*The crossing's speed*).

On the iPad, part 1 failed one test,
`testQuickControlsComeFirstInEveryStateAtDefaultText`: "Timed out while
launching application via Xcode", before the app showed anything, the
slow-launch failure `docs/log/2026-11-08-copilot-right-after-opening.md`
records. `275f067` changes no app code, and the same app passed that
part on `eb83f74`.

The unit tests all passed: 1,230 ran on the iPad and none failed. The
job still ran out of its 60 minutes, 8 seconds before its test step
ended, while the simulator shut down. The machine was busy again: the
Python checks, unchanged here, took 26 minutes, the build 8, and waiting
for the machine to settle 4.5, which left 20 minutes for tests that took
18 on this machine and a simulator that took more than a minute to shut
down. That is the fourth run on which this pull request's unit job ran
out of time with no test failed (*CI on `eb83f74`*). The time goes to
steps this pull request does not change, so the job is not run again: a
change for `main` moves the Python checks into a job of their own, and
this pull request brings in `main` once it merges.

### Where a person's words are shown shortened

The Mac measured `main` with the Move question test's longest phrase on
an iPhone 17e simulator: each of the Move question's places, showing
every word, stood 16,663 points tall, place 8 about 134,000 points down
the list, and Basics' screen in Settings opened blank at its top. On
`eb83f74` each place is 271 points tall and Basics' rows 146 and 296.
The difference is that Settings now shows a phrase longer than 120
characters by its start and an ellipsis (docs/DECISIONS.md, "Large
libraries stay responsive"). Those are a person's own words shown
shortened, so the decision now says plainly where it happens (a
category's phrase rows, the Move question's places and its own
sentence), where the cut falls (at the last space in the first 120
characters, if that space comes after the 60th), that the stored words,
speech, VoiceOver and Voice Control keep every word, and where the whole
phrase shows: in the phrase's editor, which its row opens, and in Home's
message area once it is spoken. On Home a tile draws a word over 64
characters as its first 64 and an ellipsis, and a phrase with more words
than the tile holds ends with an ellipsis where the tile's room ends, as
on `main`.

### The crossing's speed

`243c0c4` asked the crossing's swipes for four times XCUITest's fast
speed,
`XCUIGestureVelocity(rawValue: XCUIGestureVelocity.fast.rawValue * 4)`,
taking the raw value for a speed. Apple gives a gesture's speed
in pixels a second (`XCUIGestureVelocity`) but publishes no number for
`.slow`, `.default` or `.fast`, and they are markers: `.fast` reads
-30. So the swipe asked for -120, and XCTest refused it at the
crossing's first swipe ("-120.00 is an invalid velocity. Velocity must
be a value greater than 0."), on the Mac's iPhone 17 and iPad Pro 13
simulators and in CI's run of `295f82a`, before any check of the test
ran. Nothing in the cloud runs a UI test, and the change went up
untried; for the rest of this pull request, a change to a UI test runs
on the Mac, on its own, before its push.

A number in Apple's unit was tried that way first. At 10,000 pixels a
second, 150 swipes left Rename about 66,000 points down the iPhone's
window and 49,000 down the iPad's, far less ground than 87 and 58
swipes covered at `.fast`. Its swipes came about 0.44 seconds apart,
which the Mac read as each touch stopping the last one's coast, so
what carries the list is how far each swipe goes before the next
touch, not how fast it leaves the finger. The crossing is back at
`.fast`, the speed CI measured (*CI on `275f067`*), with every check
kept. A family crosses the whole category, and only the whole crossing
fails if Rename cannot be reached past 500 rows of estimated heights;
the held drags at the foot and the first rows' frames back at the top
would also fail on a shorter crossing, but over a fraction of the list.
It costs about twelve minutes of the iPhone's second part, which took
60 of its 90 minutes on the busiest machine seen; if a run comes near
the limit, the crossing is the first cost to cut.

The Mac then ran the test at `.fast` on `295f82a`, on its own, on the
iPhone 17 and iPad Pro 13 simulators. The crossing took 87 swipes down
and 87 back on the iPhone and 58 and 57 on the iPad, as on CI. Every
held drag moved every row it read by one distance, in the finger's
direction, a fixed amount short of the finger and never further: on
the iPhone two drags back up from Basics' foot of 239.3 points moved
the rows 229.3; to bring place 0 whole, drags of 339.8 and 223.3
moved them 329.7 and 213.3, and to bring place 8, six of 339.8 moved
them 329.7 each and one of 201.3 moved them 191.3. On the iPad drags
of 448.0 moved them 432.0 at the foot, and 652.8 and 530.75 moved them
637.5 and 515.5 to place 8. The
10 points on the iPhone and 15.25 to 16 on the iPad are a drag's start,
which goes to the system deciding it is a drag. So `53ae5e0`'s drags
have now run in the app. The test reached the Move question's audit
after 538 seconds on the iPhone and 380 on the iPad and failed there
only, on Apple's contrast check, the owner's decision (*CI on
`eb83f74`*), with the two findings the other way round from CI's. On
the iPhone it named place 7, "Before “Goodbye.”", from 54.67 to 351
points down, under a bar whose foot is about 206, so the iPhone too can
report a place under the bar; on CI's iPhone place 7 started 173.67
points down, with its centred words below the bar's foot. On the iPad
it named the flags place, 714.5 points down, with places 5 to 11
showing. On the iPhone the flags place, 16 points below place 7 as on
CI's iPhone, stood whole from 367 to 663 points down, the size it was
on CI's iPhone, and the check did not name it there. Apple does not
say how its contrast check picks the colours it compares, so why the
same place at the same size fails on one machine and passes on another
is not known.

### CI on `295f82a`

Both second parts failed in the Move question's test at the crossing's
first swipe, on the speed XCTest refuses, before any check of the test
ran (*The crossing's speed*); `b43c45d` puts the crossing back at
`.fast`. Every other test in those two parts passed.

On the iPad, part 1 failed its first test,
`testQuickControlsComeFirstInEveryStateAtDefaultText`, at "Basics was
not selected (default text, portrait, iPad)", a 10-second wait that ran
out though Basics was already the category showing. The simulator had
just started, and the machine's load rose from 116 to 179 while the app
opened (`simulator-load-ipad-part1.txt`). XCUITest's first steps took
11 to 18 seconds each and its first two taps 13.6 and 14.8, so the wait
ran out in the middle of a read. From about 105 seconds into the test
every tap took under half a second; the test's later steps and the
part's other 24 tests passed. No app code has changed since `eb83f74`,
on which the same test passed. The iPhone's parts 1 and 3 and the
iPad's part 3 passed.

The unit job ran out of its 60 minutes again with no test failed: 471
tests had passed, and none had failed, when it stopped. The Python
checks took 27.5 minutes, the simulator 9 to start (its data migration
ended in a failure after almost 9 minutes, and the run went on), the
build 3 and waiting for the machine to settle almost 4, which left
under 14 minutes for tests that took 18 on `275f067`'s run. That is the
fifth such run (*CI on `275f067`*), and, as there, the job is not run
again: this pull request brings in `main` once the change that moves
the Python checks into a job of their own merges.

### Bringing in main

`main` moved to `71b1a33` with #145, #148 and #143. None of the three
changes the app, its tests or `project.yml`: they change the workflows
(#148 runs the Python checks in a CI job of their own, so the unit job
no longer spends its 60 minutes on them, *CI on `295f82a`*), the
bridge, the privacy check and the scripts' own tests. The only conflict
was `docs/HANDOFF.md`'s state line and its list of open pull requests:
the merge takes `main`'s newer line and corrects it, since #143 had
merged as `71b1a33` while `main`'s line still listed it as open.
`docs/DECISIONS-INDEX.md` merged to 15,364 of its 15,360 bytes, so its
opening sentence on the archive says the same in fewer words.

The merge changes nothing in the app, its tests or `project.yml`
(checked with `git diff` against `ef94888`), so its CI run is this pull
request's first unit run in a job without the Python checks. Checked in
a cloud session, which cannot build Swift: the documentation, hook,
privacy, forbidden-code, runner, site and Xcode-selection tests pass on
the merged tree, and the source check finds nothing.

`main` then moved to `ecb0bdd` with #150, which records the move to
Xcode 27.3. It changes documents only: not the app, its tests,
`project.yml`, the workflows or the scripts. The only conflict was
`docs/HANDOFF.md`'s state line and list of open pull requests again:
the merge says `main` is at `ecb0bdd` with #150 merged, and lists #137,
#144, #147 and #151 as open, as GitHub showed them on 2026-12-19.
`docs/DECISIONS-INDEX.md` merged at 15,331 of its 15,360 bytes, and
`AGENTS.md` at 32,765 of its 32,768.

`main` then moved to `e3f2dcf` with #151, which records that agent
skills now live once on the owner's Mac, and #152, the record of issue
#149's Dynamic Type finding. Both change documents only. The only
conflict was the same state line and list: the merge says `main` is at
`e3f2dcf` with both merged, and lists #137, #144 and #147 as open, as
GitHub showed them on 2026-12-19.

### CI on `f87c430`

The unit tests passed in 38 minutes, in their own job now that the
Python checks run in another (*Bringing in main*). Four of the six UI
parts passed. Each second part failed on one finding of Apple's
contrast check, and on nothing else: on the iPad, a colour emoji in a
person's words in the Move question (*The owner's decision on colour
emoji*); on the iPhone, a place of the Move question whose words
started under the navigation bar (*The owner's decision on words under
the bar*). `f87c430` came before both exceptions, which reach this
branch in the merge after it.

### The owner's decision on colour emoji

This proposed, and the owner agreed on 2026-12-19, that Apple's
contrast check may pass over colour emoji in a person's own words, and
nowhere else
(docs/DECISIONS.md, "Colour emoji in a person's words"). A test whose screen shows them says
so, and its audit runs the contrast check alone first. There a finding
is passed over only on a phrase tile, a Library phrase row or a place of
the Move question whose words hold a colour emoji. Any other finding, or
one on no element, still fails. The audit's other checks then run on the
same screen with no exception.

CI on `eb83f74` showed what the rule has to match. Apple reported the
flags place on the iPhone on its words, an element with no identifier
and the place's own frame, so the finding is matched by frame, to within
half a point on every edge, to the buttons on screen as the audit
starts. The same run passed the same place on the iPad, 1,000 points
wide against the iPhone's 370, and the Mac's iPad later named it (*The
crossing's speed*), so a rule that every declared audit excuse
something would fail on some runs; it is not kept.

The rule is one plain type, `ColourEmojiContrast`, in the UI tests'
folder and compiled into the unit tests (`ColourEmojiContrastTests`).
It was written test first with a Linux Swift toolchain: its tests failed
against a stand-in, then passed, and each of these changes to it failed
at least one of them: every emoji-capable character counted as colour;
no variation-selector case; any text after a control's prefix; any
digits rather than 0 to 9; any control matched; words with no colour
emoji matched; a finding with no frame matched; only the frame's corner
compared; any one edge allowed a point. The Move question is now also
audited in full on the starter library, whose places are plain words, in
light and dark (`auditTheScreens`). To make room for its index line, the
lines of "Background audio" and "Reviews, updates and GitHub settings",
two of the earliest decisions, moved to the archive (docs/DECISIONS.md,
"When the index reaches its limit").

### The owner's decision on words under the bar

This proposed, and the owner agreed on 2026-12-19, that Apple's
contrast check may also pass over a person's words under the navigation
bar
(docs/DECISIONS.md, "Words under the navigation bar"). CI's iPad on `eb83f74` reported the
Move question's first place, which started 118 points above the bar's
foot with its words under the bar, and passed every place whole below
it. The list shows 64 points under the bar there and the places stand 16
points apart, so no scrolled position keeps every place clear of it.
The Mac's iPhone later reported a place under the bar as well (*The
crossing's speed*), so the rule names no device. An audit that declares its list under the bar passes over a contrast
finding only on a control of a person's words whose top is above the
bar's foot, matched by frame like the colour emoji; the bar's own
controls and every place below it are still judged.

The rule is `BarCoveredContrast`, beside `ColourEmojiContrast`, with
its tests in `BarCoveredContrastTests`, written test first on Linux:
they failed against a stand-in, then passed, and each of these changes
failed at least one of them: any control excused; any frame matched; a
place whose top is at the bar's foot excused; one up to 30 points
below it excused; no bar check; a bar assumed where none was declared.
Both rules' tests hold each finding as each device reported it: the
flags place as CI's iPhone and the Mac's iPad did, and a place under
the bar as CI's iPad and the Mac's iPhone did; a rule that matched only
one width fails them.
To make room for its index line, the line of "App identity", one of the
earliest decisions, moved to the archive.

### Exceptions that do not wait for a finding

`635da8c` also showed the place of family emoji after the audit and
failed if Apple's check reported it, to show that the exception is not
what lets a row of colour emoji through. That check is gone. Apple's
check reports the same rows on some runs and not others (*The
crossing's speed*), so it would have failed whenever Apple happened to
report the family place, a row the decision says to excuse, and a test
that fails at random gets retried or switched off. Both exceptions now
pass whether Apple reports their findings or not, and stay narrow in
what they may excuse: a contrast finding on a control of the person's
words, matched by frame, whose words hold colour emoji or start under
the bar. The Move question's own colours are audited with no exception
on the starter library, in light and dark. What keeps the exceptions
from outliving their reason is a record, not a test: each decision
names the iOS it was seen on, and with each new major iOS the move to
its Xcode runs the Move question's test without them
(docs/ACCESSIBILITY.md, "Keeping this list current").

With that check went the only audit of the place of family emoji in
lines of their own (place 10) on an iPhone: on the Mac's iPhone 17 the
audit's screen showed the place of flags whole and not place 10, where
its iPad Pro 13-inch showed places 5 to 11. So the test brings the
place of family emoji whole and runs every kind of Apple's audit again,
the same exceptions allowed (`auditWhereItStands`). Words of family
emoji are audited on both devices, every kind of check with no
exception but the contrast check, where a finding on them passes as one
on flags does.

### A text size that comes back leaves no gap

On the Mac's first run of `590d501` on an iPhone simulator, the Move
question's contrast check passed with both exceptions used: the place
under the bar excused as under the bar, the place of flags as colour
emoji. Element detection, hit regions and element descriptions passed.
Then the test failed: place 8 was gone after the text-clipping check
(kind 131072). The Mac's screen recording showed that check growing
the text through several sizes, as Dynamic Type's check does, with
every row regrowing at each size. The test stopped there, since a
failure stops it, though `auditWhereItStands` said each kind runs
after another fails.

The Mac then changed the text size to the largest and back by hand
(`simctl ui content_size`) on an iPhone 17 simulator, on this branch
with the largest backup (a list built as it shows), on this branch
with the starter library (a list built at once) and on `main`
(`1998fa4`) with the starter library. All three came back the same
way. The list's offset came back exactly (Leave It Here at 142.7
points before and after), but every place stood about 659 points
lower than before: place 0 went from 473.3 to 1132.3, below the
874-point screen, and was still there 13 seconds later; on `main`,
unscrolled, from 910 to 1569. Opening the screen again put it back.

The cause is the line above the choices that says what a change did
(`LibraryResultLine`). It kept the tallest height it had had since its
screen opened (`settingsKeepsItsTallestHeight()`): 42.3 points at the
default size, 373.3 at the largest, and still 373.3 once the size came
back. A question screen puts its choices far enough below the words
that every point on them is nearer the way back
(`LibraryQuestionPlace`), so the choices move about twice as far as the
words grow: a copy of that layout code run on Linux moved them 661 to
662 points for the line's 331. So what a person sees, on `main` too,
is a blank band under the words of any Library question, and its
choices pushed down, after the text size changes and comes back while
it is open, until it is opened again. The same keeper holds Voice
Settings' Personal Voice card.

The kept height is now the tallest at the text size and width the view
has now (`SettingsKeptHeight`). A new text size or a new width starts
again from the view's next measurement, and until then the view takes
its own height. At one text size and width it keeps its tallest height
as before, so words that get shorter still pull nothing up under a
resting pointer, the reason it is kept (docs/DECISIONS.md, "The
Library in Settings" and "Voice Settings keeps its places while it is
open"). Each measurement carries the text size it was taken at, so
none is kept for another. The view fills its width, so the width
measured is the room it is given, never its words' own; the three
views that use it already filled theirs. The width counts as well as
the text size because an iPad turned, or a window made narrower, makes
the same words taller and leaves the same gap when it comes back.
`SettingsKeptHeightTests` pins it; on Linux, with a copy of the type
and Swift's default main-actor isolation, all eight tests passed, and
each failed under the change its comment names. The Move question's
equal rows (64 places or fewer) keep their tallest row too, per width
(`LibraryEqualRowsLayout`); SwiftUI calls a layout's `updateCache`
"when your layout or its subviews change", and its default makes the
cache again
([`updateCache(_:subviews:)`](https://developer.apple.com/documentation/swiftui/layout/updatecache(_:subviews:))),
so their height starts again too, as the starter library's even drop
above suggests.

The Mac ran the fix (`dbacd00`) the same way on the iPhone 17
simulator, and every frame came back exactly. With the largest backup
the result line went from 42.3 points to 373.3 at the largest size and
back to 42.3, and place 0 stood at 486.3 before and after, still there
13 seconds later; with the starter library place 0 stood at 473.3
before and after, and every row went from 78 points to 274.7 and back
to 78, so the equal rows start again too. Voice Settings, scrolled half
a screen, read the same before and after in every frame, the Personal
Voice card included (the simulator has no Personal Voice, so the card
showed its words for a device without one). On the iPad Pro 13-inch
simulator, Move Phrase on the starter library came back to every frame
after landscape, portrait and landscape again, at the default size and
at `accessibility-extra-large`. There `main` kept the result line at
its portrait height, 96 points instead of 48, and place 0 came back 90
points lower, so a width that comes back left the same gap.

The Move question's audit is strict again, and stricter than before:
after every kind, the two that change the text size included, every
place that showed whole must stand where it stood. Dynamic Type's check
had been let off that check because it "has left the list scrolled
elsewhere", which was this same gap. `14be0eb` had instead run the
text-clipping check last and compared the places only with one
another, which would have passed over the gap; that change is taken
back. The audit still runs with `continueAfterFailure` on and puts it
back after, so one run reports every kind, as its comment says.

### Looks only where a row shows

CI's iPhone at the largest text size failed the recovery's chain check
on `ef94888` (run 49168677474). With the Library scrolled so that
Restore from a Backup's centre lay under the navigation bar, a look
there chose Restore; the Recover question's Back to Talking lay under
the same look, and Home's No under that, which speaks. The chain engine
took its looks across a control's whole frame, the part the bar covers
included, though a tap there meets the bar.
`LibraryChains.starts(in:showing:in:)` now splits them. A look across
the part of a row that shows, from the bar's foot to the scroll view's,
is scored as before, and so is every look on the bar's own Back and
Back to Talking; a look on a covered part, a hidden centre included, is
reported with its chains in the UI test's attachment and not failed on.
Whether Dwell or Snap to Item can reach a row through the bar is
unproven: the new device check B4 answers it before any build goes to
TestFlight, and if a look can, placement or a cure as good is required
for the Library and Voice Settings before release (docs/DECISIONS.md,
"The Library's question screens"). The owner accepted that rule on
2026-12-19.
`aLookIsScoredOnlyWhereARowShows` pins the split on a modelled Library
with one row wholly under the bar, one half under it, one whole and one
past the foot. On Linux it failed when every look was scored, when the
bar's own controls lost theirs, and when a look outside the window was
kept as unproven.

### What the Library says after a restore

The line that says what a restore did moved from under Restore from a
Backup to just above it, its words at the line's foot beside the row,
and it now keeps room only for short words (`LibraryBackupLines`): what
a restore did, why a file could not be opened or read, a failed save's
own short reason, and after a refusal on the question only the outcome,
"This backup wasn't restored. Nothing was changed." or "This part
wasn't added. Nothing was changed." Why a choice was refused, and the
note on a name two of Home's controls now share, stay on the question.
Two read failures were shortened so that no line is longer than Add's
at its largest (docs/DECISIONS.md, "Exporting and restoring a backup",
which lists both wordings and what is lost).

Why: the line under Restore kept room for every refusal the question
can give. At the largest text on CI's iPhone 17 that was 1,241 points
of empty room, so the Library scrolled on until Restore lay under the
bar, which is how a look met the chain above. Restore is now the
Library's last content, so scrolled to its end the Library rests with
Restore a gutter above the screen's foot (on CI's frames, from 479 to
689 points down, the bar's foot at 241), and the question it opens
takes its place there. Why not keep every refusal on the Library: a
refusal on the question is in sight only when the question's words
are; at the largest text they sit below its way back and run on past
the screen's foot, far from its choices, so that line was the place a
family read the reason after leaving. That reason is now read on the
question, which VoiceOver announces at once; the owner decides whether
that cost stands.

`noLookOnRestoreEndsInSpeechAtAnyScroll` replays CI's frames at every
half point of the Library's scroll that shows Restore, 482 positions,
with Home and the Recover question placed from Restore: no look on
Restore, scored or not, ends in speech, and no scored look in any
hazard. Run with Restore free to scroll under the bar, as the old line
let it, on Linux it failed at 26 positions with a look ending in
speech (Restore's top 101 to 107 and 205 to 211 points down, every one
a look on a part under the bar) and at 18 with a scored look on the
question's words reaching a phrase on Home (its top 32 to 41).
`LibraryBackupLineTests` fails if a line longer than Add's joins the
Library's, if a refusal or the shared-name note comes back to it, if a
line the Library can be left with is not reserved, or if a save the
store refused with words it has no room for is passed through. The UI
tests check, after Add on the sample backup and after a refused part
and an added one on the recovery backup, that the words sit at the
line's foot a row's gap above Restore and that the room between Export
and Restore did not change, and that Restore at the Library's end is a
gutter above the screen's foot.

### A choice says what came of it

On the Mac's simulators (2026-12-14), after Add This Part saved a part
and was pressed again, nothing in sight said what had happened: the
result line, "Everything in this part is already in your phrases.", lay
below the screen on the iPhone and the iPad, at the default and the
largest text, and so did the first save's "Added." line. The only sign
in sight was the brief dimming of all three choices while it planned.

So each restore choice now says, in its own row, what came of it on this
visit: Add This Part reads Part Added, Part Not Added, or Already in
Your Phrases; Add to My Phrases reads Added to My Phrases or Already in
Your Phrases; Replace My Phrases reads Phrases Replaced or Phrases
Already Match. Each is a standard `Button` in its standard dimmed state,
so VoiceOver reads the new words and that the row is dimmed, while only
the result line announces what happened. Each row lays out every label
it can show, hidden and left out of the accessibility tree, so it is as
tall as its longest label at every text size and nothing moves. A save
the store refused wrote nothing, so the choices stand as they were, to
try again (docs/DECISIONS.md, "Exporting and restoring a backup").

`RestoreChoiceRowTests` pins which label each outcome shows, that each
row lays out every label it can show, that a refusal when pressed shows
what the same refusal shows at open, that a failed save leaves the
choices as they were, and that each part shows its own outcome. The UI tests check, at the
default text in light and the largest in dark: every label's words and
dimming; that no element outside the row reads its words, with none
of its hidden labels in the tree; that each row keeps one height in
every state; that the drawn words are whole (`RenderedWords`); that
every control keeps its place, relative to the question's words, as a
choice saves, is refused, and as the family pages away and back; and
Apple's audit in the saved, refused and paged states.

An older observation, unchanged here: a choice refused when the
question opens for any reason other than having nothing to do keeps
today's form, its words dimmed with the reason beside it, and that
reason is not always in sight. On the sample backup with Add refused
("Everything in this backup is already in your phrases."), it was in
sight only on the iPad at the default text; on the iPhone at both sizes
and on the iPad at the largest it was below the screen. That refusal now
reads Already in Your Phrases on the row itself; the other reasons stay
as they were.

### The review of `ef94888`

CodeRabbit found that the test of Home's long categories read its tiles'
frames from a snapshot and compared them with the grid's frame from a
live query. On a windowed iPad a snapshot's frames can start from the
window's own corner while a live query's start from the screen's, as
`screenControls` and the phrase drag test already allow for, so a tile
in plain sight could be left out and the test fail. Home's tile reader
now moves each tile by the live window's corner, as `screenControls`
does, so every frame the test compares is in the same space. On a
full-screen simulator, as CI runs, both corners are the same and
nothing changes.

### Against Apple's 100 ms

This pull request's timing bar has been Apple's 250 ms hang line, on the
Mac's simulator: anything over it was fixed before the merge. The
quality bar has a stricter number for the same gate (docs/DECISIONS.md,
"Every release passes the quality bar", Q5): no activation keeps the
main thread busy for more than 100 ms, measured by device check A3 with
Instruments' Hangs instrument on the oldest device at hand, once with
the starter library and once with the largest one-step backup, which
includes a full category's screen and its Move question. A simulator
cannot pass that gate, since simulator evidence never passes a gate the
owner checks, and the oldest device is expected to be slower than the
Mac. On 2026-12-14 the Mac timed opening the Move question again, on
the commit before this pull request's restore labels, on the 11-inch
iPad Pro simulator with the largest backup, six runs a size, the median
of the first five with the worst in brackets: 147 (148) ms at the
default text size and 138 (142) at the largest; the category's screen
86 (88) and 89 (91); choosing a place 5 and 6; going back to the editor
43 and 38. With the other readings above (*The Mac's timings of
`39e5f37`* and *Timing the responsive library on a Mac*), these
activations are over 100 ms even there: opening the Move question,
Settings' first open (with the starter library too), typing in the
phrase editor, Home showing a full category at the largest size, and
Add's and Replace's stalls at the largest size. They are now listed in
docs/HANDOFF.md, *Known gaps*, and in A3's third step, and the work to
bring them under is R0 item 14 in docs/ROADMAP.md.

The Move question's opening is this pull request's own: with 8 places
it took 34 ms, with a full category about 140, so most of its time grows
with the category. The long-list design chosen here has to open in the
same time at any category size, with its places kept one height
without measuring every place.

### A move shows where it went

The Move question stays after a move and redraws its places in the new
order in the same frames, with Moved. in the line above them. Read from
the code (2026-12-14), a move down left nothing in sight changed at the
largest text size: the place chosen kept its words (Before “Y” stayed
Before “Y”), and the item's own place, Leave … Here, came one row above
it, off the screen where one place fills it. A move up put Leave … Here
on the place chosen. `main` does the same; the long list did not
cause it. It is the gap the restore choices had (*A choice says what
came of it*).

Places below the item now read After “…”, with a downward arrow, and
the separate At the End place is gone, its place taken by After the
last item. The rows are the same places in the same frames, one fewer,
so the place chosen always becomes Leave … Here, with the pin, moving up
or down, and a repeat there changes nothing (docs/DECISIONS.md, "The
Library's question screens"). Each item is named once, above or below
the pinned row, so no name reads both ways in one list. Each row keeps
room for both its looks, hidden and left out of the accessibility tree,
and the long list's stand-in measures every look of every place, so
words trading sides move no row. That stand-in now measures about twice
the labels it did, a cost the long-list design still to come has to
pay down; every timing of the long Move question above was taken
before it. Whether VoiceOver reads the place's new words as a second
result is a new step of device check B2. The result line now counts its answers
(`LibraryAnswer`): a second Moved. compared equal to the first, so
SwiftUI saw no change and VoiceOver heard nothing.

`LibraryMovePlaceTests` pins the places in both directions, that every
place chosen leads to an order in which it is the item's own place, for
every phrase of a category and every category, and that each item's
room is the same in every order. On Linux, each test failed with the
change it guards undone: After going where Before went, one look per
row, and an answer compared by its words alone. `LibraryAnswerTests`
pins the counted answers. `LibraryTallestPlaceRowTests` checks that a
place is one height before and after the item moving and that the two
looks alone differ somewhere, and the UI tests check the place chosen
reads Leave … Here after a move up and after a move down in the full
category. The chain model needs no change: the places keep their names
and frames, each moves things, and a repeat on one changes nothing.

### Tests the Mac's run corrected

On the owner's Mac, on an iPhone 17 and an iPad Pro 13-inch (M5)
simulator, the restore and recovery UI tests of `0f41bea` ran for the
first time. They failed on three assumptions of their own, not on what
the app did:

- Each choice's words were found twice while it was on and three times
  while dimmed, on both devices at both text sizes. XCUITest's tree
  lists the elements inside a button as well as the button, and the
  dimmed look draws the words again over the system's
  (`SettingsRowButtonStyle`); VoiceOver reads a button as one element.
  The tests now require that no element outside the choice reads its
  words, keep every other check (the choice's words, its dimming, none
  of its hidden labels anywhere in the tree), and print what is inside
  each choice (`RESTORE-TREE`).
- At the largest text on the iPhone, the Restore question's choices
  start below what first shows: Restore is the Library's last row, and
  where they do not fit above its place, `LibraryQuestionPlace` puts
  them below every point down to the screen's foot. The check of drawn
  words only swiped toward the top, so it captured them off screen and
  read nothing. It now drags either way until each choice shows whole,
  a gutter clear of the navigation bar and of the screen's foot.
- On the iPad at the default text the whole Library shows without
  scrolling, so Restore rests 127.5 points above the screen's foot
  rather than a gutter above it: the Library ends where its content
  does. Where the Library does not scroll, the test now requires only
  that Restore shows whole, a gutter or more above the foot; where it
  scrolls, the exact gutter, as before.

One reading is not explained yet: after Replace, at the largest text in
dark on the iPhone, the dimmed Add to My Phrases was read as "OAddtoMy"
and "Phrases", its first line's words run together. Apple's audit of
the same screen found no clipped text. A rerun with each choice wholly
in view, and its capture, settles whether the capture's place or the
drawing was at fault: neither was (*The restore choices, wholly in
view*).

### The Move question's places built once

On 2026-12-18 the Mac timed opening the Move question of a full category
again, with the Move wording (`0f41bea`), in a Debug build optimized as
a whole module, under Time Profiler with the Hangs instrument at 33 ms,
six openings at each text size, the median of the last five with the
worst in brackets. On the 11-inch iPad Pro simulator it took 238 (241)
ms at the default text size and 225 (226) at the largest; on the iPhone
17e simulator, 222 (227) and 316 (319), the one reading over 250 ms.
On the iPad, about 100 ms of each opening was SwiftUI's layout, about
52 ms building the places, and about 50 ms Swift comparing strings,
called from `LibraryMovePlace`'s `==` through `Array`'s, from
AttributeGraph's comparison of a view's inputs. The question built its
places again each time it drew (`LibraryMoveContent.places`) and handed
the stand-in (`LibraryTallestPlaceRow`) a new array each time, so
SwiftUI compared every place of the new array with the last one's to
learn that nothing had changed.

The places are now built once for each library kept and each item
(`LibraryModel.movePlaces`), and handed out as the same array until a
save keeps a new library. Two arrays that share their storage are equal
at once: with the Linux toolchain, comparing an array of 1,000 elements
with a copy of itself called the elements' `==` no times, and with an
equal array built apart, 1,000 times. Each ask still reads the library
kept, so the question draws again after a save. The rows now count
through the places' indices, the same identities as before, where each
draw made a copy of the places paired with their numbers.

`LibraryModelTests.aMoveQuestionsPlacesAreBuiltOnceForEachLibraryKept`
fails when each ask builds the places afresh, or when another item, or
the library a save keeps, is given the places built before;
`placesBuiltBeforeStillFollowTheLibraryKept` fails when places built
before are handed out without reading the library kept. Both need
SwiftData, so they run on CI and the Mac, not on Linux. A copy of the
model's memo, built with the Linux toolchain outside the app, shared one
array between asks, built again after a new library, and stopped telling
its watcher of a new library once a hit skipped reading it.

### The restore choices, wholly in view

On 2026-12-18 the owner's Mac ran the four restore and recovery UI tests
of `6b2bcd4` on an iPhone 17 and an iPad Pro 13-inch (M5) simulator.
The words found more than once are gone on both: nothing outside a
choice reads its words, and inside it they are read once while it is on
and twice while dimmed (`RESTORE-TREE`). Each choice kept one height in
every state: 78 points at the default text on both, and at the largest
209.7 points on the iPhone and 80 on the iPad. All four tests passed on
the iPad and three on the iPhone. The fourth, at the largest text in
dark, failed nine times, in two ways:

- Eight times a choice never came between the gutter under the
  navigation bar and the one above the screen's foot: after 40 drags
  each, the choices lay 2,844 to 3,661 points down a screen 874 points
  tall, and their captures read nothing. Those drags were pressed 6
  points from the trailing edge, so as to touch no row, which is where
  a press can take hold of the system's scroll indicator (*Lists that
  move only with the finger*). After Replace My Phrases was tapped,
  which XCUITest does by first scrolling it into view, both choices
  showed whole and Replace's words read whole. So the choices are within
  a person's reach; how far a person scrolls to them at the largest
  text is the empty area above them, a known gap in docs/HANDOFF.md.
- Once, after Replace, the dimmed Add to My Phrases showed whole and its
  capture drew every word whole, yet it read as "OAddtoMy" and
  "Phrases". The dimmed look strokes an outline round the choice
  (`SettingsRowButtonStyle`), and in dark mode the screen beyond it is
  as black as the choice's fill, so the outline's marks lie inside every
  row of the capture rather than at the row's ends, where
  `RenderedWords` passes over a button's edge. They joined the two
  lines of words into one, so the crop past the icon that reads words
  of more than one line (`pastItsIcon(of:)`) was never taken, and the
  whole capture ran the icon and the first line together.

The choices are now brought into view as the Move question's places
are: held drags down the middle of the list, each aimed at bringing the
choice to the middle of the band and each requiring the choices and the
way back to move only with the finger (`heldDrag`). At the largest
text on the iPhone the first choice starts about 2,500 points from the
band's middle, about ten drags of at most 259 points. A drag that moves
the list chooses nothing wherever it starts (*Lists that move only with
the finger*).

`RenderedWords` now passes over an outline drawn round the whole
capture: drawn pixels joined to each other, side to side or corner to
corner, that reach across three quarters of its width and of its height
(`outline(width:height:drawn:)`). The Mac's capture is kept as
`BricksonTests/RenderedLabels/addtomyphrases-outlined.png`, its pixels
and colour space as captured and its metadata left out.
`RenderedWordsTests.wordsInsideAnOutlineAreReadPastTheirIcon` reads all
four words from it, and `onlyWordsOfMoreThanOneLineAreCutPastTheirIcon`
requires its crop between the icon's last marked column, 240, and
"Add"'s first, 288. A copy of the crop's code built with the Linux
toolchain, run on the pixels of every kept capture, found no crop on it
without the outline rule and one 264 pixels in with it, and the same
crop as before on every other kept capture drawn whole. On the clipped
Again, inside an outline of its own, it now finds a crop 215 pixels in,
past the icon, where before it found none; `aClippedLabelIsRejected`
must still reject it. Built without optimization, the outline took that
copy 20 to 180 ms more on each capture, about twice what the crop took
before.

### The Mac's run of `d883743`

On 2026-12-18 the owner's Mac ran `d883743` on simulators. The word
reader's eleven unit tests and the two tests of the places built once
passed on an iPhone 17, `aClippedLabelIsRejected` among them for all
four of its words. The four restore and recovery UI tests passed on the
iPhone 17, and the one at the largest text in dark on an iPad Pro
13-inch (M5). On the iPhone that test took 49 held drags to bring each
choice into view, each moving the list 104.7 to 249.3 points with the
finger, and every choice read whole. Each choice kept one height in
every state, as on `6b2bcd4`.

The Move question of a full category, timed as before (*The Move
question's places built once*), now opens in 135 (135) ms at the
default text size and 124 (125) at the largest on the 11-inch iPad Pro
simulator, and in 118 (119) and 214 (214) on the iPhone 17e simulator,
down from 238, 225, 222 and 316. In none of the 24 openings did a
sample of Time Profiler fall inside a comparison of `LibraryMovePlace`
values, where each opening had 48 to 56 before, and building the places
took 0 to 5 samples, where it took about 52. What is left is SwiftUI's
layout and measuring text, about 10 ms an opening at the default size
and 29 on the iPhone 17e at the largest. Each opening is now under
250 ms, and none under Apple's 100 ms (*Against Apple's 100 ms*).

### A dimmed row's edge

On 2026-12-18 the owner's Mac captured the dimmed Add to My Phrases at
the largest text, 209.7 points tall on an iPhone 17 simulator. Its edge
was drawn as a capsule, its icon within about 2 points of the curve,
while the filled choice kept the rows' 39-point corner (*Settings'
rows: one corner again*). The dimmed look stroked the system's border
shape on its own (`ButtonBorderShape.roundedRectangle(radius:)`), which
drew a capsule there; Apple's pages for the shape and its radius do not
say how it draws outside a button. It now strokes a `RoundedRectangle`
of the rows' radius (`SettingsRowButtonStyle.cornerRadius`), Apple's
continuous curve, as the filled row has.
`SettingsRowEdgeTests.aDimmedRowsEdgeHasTheRowsCorner` draws a dimmed
row 160 points tall with `ImageRenderer`, as `CornerShapesTests` draws
its shapes, and fails unless the edge matches a continuous corner
within half a point of 39 better than a capsule or any other radius
from 35 to 43. On the Mac's iPhone 17 simulator it failed on the commit
before the fix, matching a capsule pixel for pixel, and passed with it.
There the two restore tests passed again, and the dimmed choice's edge
at the largest text followed the filled choice's corner to within a
pixel on every row of the capture below its top two.

### Pages for long lists

On 2026-12-18 the owner chose to show a long category 64 phrases at a
time (docs/DECISIONS.md, "Long lists show a page at a time"). A
category's screen in Settings and the Move question of a phrase in it
now show, past 64 rows, a line such as "Phrases 65 through 128 of
500." (on the Move question, "Places"), Previous and Next above the
page, and the page's rows, every one built at once. The Move question
opens on the page that holds the phrase. Home, the starter library and
every category of 64 or fewer are as they were. The stand-in that sized
the long Move question's rows (`LibraryTallestPlaceRow`) is gone, and
with it `SettingsRowLabelLook`, which only it used, so `SettingsRowLabel`
differs from `main` only by its words' room.

The lazy rows were given up because no way of keeping them in place
through a change of text size held on the Mac's simulators, with the
largest backup:

- **As they were, on `dbacd00`** (a category's rows as tall as their
  own words, the Move question's as tall as one stand-in measured in a
  second pass), by hand on an iPhone 17: after a round trip to the
  largest text and back, Basics' screen stood 271 points higher than
  before; after one to the smallest, 476 points lower, and the Move
  question's places 56 points lower.
- **Each row sized by a stand-in in one pass**, a trial never part of
  this pull request: by hand on the iPhone 17, the Move question came
  back 249 points off from the smallest text, 1,179.7 from the largest,
  and 510.6 further after a run of sizes; on the iPad Pro 13-inch (M5),
  Apple's Dynamic Type and clipped-text checks did not finish in their
  time.
- **SwiftUI's `List`**, plain, with the same rows, another such trial:
  the long-list test failed all three runs on the iPad Pro 13-inch,
  with Basics' rows moved or gone after the Dynamic Type check and the
  Move question's places gone after every audit kind, and its one run
  on the iPhone 17, with Basics' rows 28 to 31 gone after the check.
- **The lazy stack kept at its top row** (`ScrollPosition`,
  `scrollPosition(_:anchor:)` and `scrollTargetLayout()`), a third:
  the test failed on both devices, and by hand neither list stayed
  put through one round trip: Basics' rows 221 points up, the Move
  question's 413 points up and off the screen, and every row drawn 16
  points left of its place afterwards.

Home's grid is the one lazy list left. Its tiles take the layout
engine's size before any is built, rather than growing with their
words, and a scratch test on the same simulators ran Apple's Dynamic
Type check on Home with a full Basics at its top and past its 200th
phrase: no whole tile was gone or moved, of 40 on the iPad and 12 and
then 9 on the iPhone.

`LibraryPagesTests` pins each page's rows, its line (one row reads
"Phrase 449 of 449.", not "449 through 449"), its ends, the page that
holds a row, and the widest line the screen keeps room for. A move
from another page brings the item's words onto the page and pushes one
of its rows' items off, so the page's first row keeps hidden room for
those looks (`LibraryMovePlace.room`);
`aMoveFromAnotherPageKeepsThePagesHeight` tries every list of one to
seven places, pages of one to three, every page, every place on it and
every second move. `LibraryChainsTests.turningAPageChangesNothing`
checks that Previous and Next leave the screen's state as it was. These
ran with the Linux toolchain,
outside the app, before the push, and each failed when the rule it pins
was broken by hand: a list of 64 paged, pages counted without the empty
list's one, lines counted from zero, a page's end taken from its own
size, the page holding a row rounded up, Next past the end, Previous on
the first page, no clamp, a narrower widest line, room missing the
item's own look or the pushed-off item, room for every place off the
page, and a page turn that changes the chain's state or moves things.
`LibraryMovePlaceRowTests` now checks, with SwiftUI's renderer, that a
row is as tall as the tallest look it keeps room for; it runs on CI and
the Mac only.

`testLongListsShowAPageAtATime` replaces
`testTheLongestMoveQuestionBuildsOnlyTheRowsThatShow`. With the
largest backup it opens Basics and turns through its eight pages and
back, checking each page's line, that it shows exactly its own rows,
that Previous and Next dim only at the ends, and that Add a Phrase,
Previous, Next and each page's first row keep their frames. It crosses
the second page to Rename by swiping and comes back with held drags
(`crossThePage`), keeps a row of that page in its frame through Apple's
Dynamic Type check, then opens the Move question of the 65th phrase,
which must open on the second page with that phrase's own place
reading Leave … Here. It moves the phrase within that page, turns to
the first page, audits the places of flags and of family emoji where
they stand, and moves the phrase there from the second page; each move
keeps every place's name and frame, and the line says Moved. It then
comes back to Basics on the page it left. It ran on no simulator before
the push.

### The Mac's run of the pages

The owner's Mac ran the commit that brought pages on 2026-12-18 and 19,
with the largest backup restored and added:

- **Unit tests.** All 1,275 ran on the iPhone 17 simulator and none
  failed, `LibraryMovePlaceRowTests` among them. The String Catalog did
  not change.
- **The long-list test on the iPad.** `testLongListsShowAPageAtATime`
  passed three runs of three on the iPad Pro 13-inch (M5), each with
  all 15 of its audits clean; in each contrast audit the test's handler
  read one element, the place of flags, and nothing failed.
- **The long-list test on the iPhone.** In its one run on the iPhone
  17 it stopped at the turn to the Move question's first page: Next
  Places stood 506 points higher than the test had read it. The turn
  moved nothing. At the question's top on a phone, Previous Places
  starts below what shows (`LibraryQuestionPlace`), so before tapping
  it XCTest scrolled the list 506 points to bring it in, and the test
  compared frames it had read before that scroll. XCTest's activity log
  records the scroll before the tap, the point it tapped (y 645.3) is
  Previous Places' centre after those 506 points, and the recording's
  last frame shows the first page turned to. The
  test now brings Previous Places into view with its own held drags,
  reads Leave It Here, Previous and Next there, and then turns the
  page, so it compares only what the turn did. No iPad run scrolled
  there. So changed, it passed three runs of three on the iPhone 17,
  the first to reach its end there, and one of one on the iPad Pro
  13-inch (M5), each with all 15 of its audits clean; in each iPhone
  run XCTest scrolled the list itself before a tap once, at the first
  tap on Basics in the Library, and never before Previous Places.
- **Timings.** With part I's method (Instruments, hangs from 33 ms),
  the longest time each step held the screen, median of runs 2 to 6
  of one launch, worst of those in brackets, in ms:

  | step | iPad Pro 11-inch, default | iPad Pro 11-inch, largest | iPhone 17e, default | iPhone 17e, largest |
  |---|---|---|---|---|
  | Open Basics, its first page | 99 (107) | 124 (134) | 101 (102) | 130 (133) |
  | Open the Move question on its second page | 124 (125) | 134 (135) | 118 (120) | 142 (144) |
  | Next Phrases | 53 (55) | 64 (65) | 56 (57) | 80 (81) |
  | Previous Phrases | 60 | 85 | 66 | 96 |

  The first run of each launch was slower, at most 166 ms (the Move
  question, iPhone 17e, largest text); no step reached 250 ms. Opening
  Basics took longer than when its rows were built as they showed (62,
  64, 52 and 36 ms in the same four places), since it now builds its
  first page whole.
- **Pictures.** On the iPhone 17 and the iPad Pro 13-inch, at the
  default text in light and the largest in dark, every page line read
  true, and the second page offered Leave … Here only on the 65th
  phrase's own place. At the Move question's top the iPhone showed
  Leave It Here in the place of Move Phrase, low on the screen, the
  question's words under it, and no place or paging control: the
  choices start below what shows, as on the restore questions
  (`LibraryQuestionPlace`; docs/HANDOFF.md, *Known gaps*). At the
  largest text the line naming the page stood 2,290 points above
  Previous Places on the iPhone, so with Previous in view the line was
  not.
- **A round trip of text sizes, by hand.** With AXe and `simctl` on the
  iPhone 17, the 95th phrase of Basics and the 95th place of its Move
  question, both on the second page, came back to their frames to the
  point after Large, the largest size and Large again. At the largest
  size each was far below the screen, 41,643 and 28,356 points lower,
  on the same page: the list kept how far it was scrolled (about 5,017
  points on Basics at both sizes) while rows grew about 10 and 7 times
  (docs/DECISIONS.md, "Long lists show a page at a time").
- **Settings' idle reset** fired in no test or measured run; the
  longest stretch without input in them was 32 seconds.

### A turn to a short last page

The largest backup's last page has 52 rows, so no run had turned to a
short one. On 2026-12-19 the owner's Mac did, by hand with AXe, at the
default text in light, on a build that filled Basics to 65 phrases:
held drags brought Next's top to 30 points under the navigation bar's
foot, where Next still showed whole, and Next was tapped there, so the
page of one row showed.

| screen | iPhone 17 | iPad Pro 13-inch (M5) |
|---|---|---|
| Basics' screen | nothing moved | everything above the page 247 points down |
| its Move question | everything above the page 312 points down | everything above the page 701 points down |

A scroll view keeps how far it is scrolled when its content shrinks
only while that stays within the new end; past it, the list is brought
back to its end. Previous and Next sit above the page, so a short page
shortened what lay under them. The iPhone's Basics stayed still because
its short page, with the rows under it, still reached 48 points past
the foot of what showed. Where the finger had been there then lay Add a
Phrase (the iPad's Basics), where a repeated activation would have
opened New Phrase, or empty space (both Move questions). Previous then
turned back to the first page and moved nothing, leaving the list where
it had been pulled. Settings' idle reset fired in no run; the longest
stretch without input was 31 seconds.

So each page now keeps room under its turns (docs/DECISIONS.md, "Long
lists show a page at a time"; `LibraryPages.roomUnderTheTurns`):
everything under Next, the page's rows and what follows them, is at
least as tall as the screen shows its content, plus a gutter, less the
rows' gap. While any of Next shows, the list is scrolled at most a
gutter past Next's foot, and with that much under Next its end lets it
stay there. A full page is far taller, so only a short last page gains
room, at the screen's end.

- `LibraryPagesTests.aTurnToAShortPageKeepsTheListWhereItWas` works out,
  on the screen's own frames (`SettingsScreenFrames`), how far the list
  can be scrolled with no page, one row and five rows under Next, and
  Next's foot 94, 450 and 2,000 points down: always as far as Next can
  be chosen from, and not with no room. It fails if the room leaves out
  the gutter or keeps the rows' gap.
- `LaunchOptionsTests.theOnePastAPageSampleLeavesOneRowOnTheLastPage`
  checks the new sample backup, `--restore-one-past-a-page`: the starter
  library with its first everyday category, Basics, filled with short
  numbered phrases to 65, which adds phrases and no category.
- `testATurnToAOneRowPageMovesNothing` (UI) adds that backup and turns
  to the page of one row on Basics' screen, then, after Previous Places,
  on its Move question, each from Next with a strip of only 36 to 60
  points of its foot showing under the bar: held drags bring the list
  there, and the strip is tapped by its point, so XCTest scrolls nothing
  first. Add a Phrase, Previous and Next, or Leave It Here, Previous and
  Next, must keep their frames once the list comes to rest, and the
  point chosen must lie on Next, dimmed.

None of the three had run on any machine when they were pushed. The
owner's Mac ran them on 2026-12-19, on the iPhone 17 and iPad Pro
13-inch (M5) simulators:

- **Unit tests.** All 1,277 ran on the iPhone 17 and none failed, the
  two new ones among them. The String Catalog did not change.
- **The new UI test** passed three runs of three on each device, in 22
  to 25 seconds a run. Its held drags left 58 and 48 points of Next
  showing on the iPhone and 42.5 to 47.5 on the iPad, and XCTest
  scrolled the list itself before neither turn.
- **Without the room.** With both screens put back as they were before
  it, the test failed on both devices at its first turn, on Basics'
  screen: Next Phrases moved 24.3 points down on the iPhone and 307.5 on
  the iPad, the 247 points above plus the 60.5 by which the test's
  drags start the list higher. The test stops at its first failure, so
  that run did not reach the Move question. With only the Move
  question put back as it was, Basics' turn passed on both devices and
  the test failed at the Move question's turn: Next Places moved 440.3
  points down on the iPhone and 763.5 on the iPad. On the iPad that is
  the 701 points above plus the 62.5 by which the drags start the list
  higher. On the iPhone the drags started it 60 points higher, and the
  last page's one place was a shorter row than in the run by hand, so
  Next came to rest 68.3 points lower. The point tapped then lay on the
  question's words on the iPhone and on empty space on the iPad, not on
  Next.
- **The long-list test** passed once on each device, with all 15 of its
  audits clean.
- **By hand, at the largest text in dark,** with AXe on both devices, a
  tap on a third of Next showing turned to the page of one row on
  Basics' screen and on the Move question, and Add a Phrase or Leave It
  Here, Previous and Next moved 0.0 points; Next lay dimmed under the
  point. On the iPhone's Basics the rows under the one phrase already
  fill what shows at that size, so the room was not needed there; on
  the other three screens it was, and the list's content then ended
  exactly a screenful under Next. At the page's end 46 points of empty
  room lay under Rename on the iPhone, as on a full page, and 585 on the
  iPad; 238 and 969 points lay under the Move question's one place.
- Settings' idle reset fired in no run; the longest stretch without
  input was 32 seconds.

### Copilot's review

Copilot reviewed `eb4d7a4` on 2026-12-19 with three findings. Each was
checked against the code, found right and fixed:

- **A question could open on a library a save was about to replace.**
  Since saves wait their turn off the main thread (*Large libraries stay
  responsive* in docs/DECISIONS.md), a screen answers while its save
  waits. Move Phrase, chosen right after Edit Phrase's Save, opened the
  question on the phrase's old words; when the save answered, the
  question's words and its places took the saved words, and a phrase
  saved longer grew them under a look resting on a place. The same could
  happen after Rename and Back, to Move Category, Delete Category or
  Change Picture, whose words name the category; to Leave It Here or
  Move Phrase again while a move waited; and to any question opened
  while a restore that a closed visit chose still waited. On `main` none
  of this could happen, since every save held the screen until it was
  done: it came with the queue. Copilot suggested dimming Edit Phrase's
  Move Phrase while it saves. The fix covers every path: the model
  counts each change asked for, in this visit or one that closed, until
  it answers (`LibraryModel.isSaving`), and every row that opens a
  question about a phrase or a category is dimmed while any has yet to
  answer (docs/DECISIONS.md, "The Library's question screens", *Rows
  that ask about a phrase or category dim while saving*). Restore from a
  Backup stays on: a restore planned on a library that has changed since
  is refused. `everyChangeUnderWayDimsTheRowsThatAsk` holds two
  renames inside their reads, one from a visit that closed, then replays
  a plan the store has moved past. On Linux it failed against a model
  that never dims, and against a count that never comes down, one that
  leaves out a restore's save, one counted only once the save answers,
  and a yes-or-no flag in place of a count. No UI test holds a save open,
  since nothing in the app can delay one; the UI tests that tap a row
  that asks after a save already wait for the save's result line or the
  next screen, by which time nothing waits.
- **The long Home grid was checked only at its ends.**
  `testTheLargestBackupLeavesHomeResponsive` checked the tiles at the
  end of Basics and back at its top, not each time the grid came to rest
  on the way. `swipeHomeGrid` now checks every tile built, at every
  rest, against the whole grid's frames before it swipes again.
- **docs/ACCESSIBILITY.md said too much.** Its row for announcements
  said every Library result line is said once for each answer. Only the
  Move question counts its answers; the other result lines are said as
  their words change, so a repeat with the same words is not said, as
  docs/HANDOFF.md's *Known gaps* records. The row now says so.

cubic's review of `072ec10` found that docs/HANDOFF.md said every row
that opens a question is dimmed while a save waits, though Restore from
a Backup, which opens one too, stays on. It was right, and the decision,
its line in docs/DECISIONS-INDEX.md, these notes and the two comments in
the code said the same: each now says the rows that ask about a phrase
or a category. The same index line's neighbour said the app keeps one
library record for each visit to Settings; it keeps one for every visit
(`LibraryModel.Kept.app`), and the line now says so.

### The audit's own moves

On CI's run of `072ec10` on 2026-12-19, `testRecoveryAtTheLargestTextInDark`
failed on the iPhone's iOS 27.2 simulator: Apple's contrast check,
auditing the recovery question paged away from its refused part,
named the question's own words "Brickson saves backups up to 8 MiB.
Each phrase can have up to 2,000 characters and 64 KiB of text." The
test had passed on `eb4d7a4`'s run, and nothing on that screen changed
between the two. The result bundle shows what the check judged:

- The test's capture just before the audit has the question where
  XCTest had scrolled it to tap Previous Part: Previous Part at 440.3
  points, Add This Part cut off by the screen's foot at 705, the
  question's words about 4,900 points above the screen and nothing under
  the navigation bar. On `eb4d7a4`'s run every control stood in the
  same place.
- When the contrast check reported, about 2.5 seconds later, with
  nothing done by the test in between, the list rested about 4,990
  points nearer its top: Cancel at -364.3 points where it had been at
  -5,356, and Previous Part at 5,432. The words it named start at 64.7
  points, above the top of Settings' screen at 177, and run under the
  navigation bar, whose edge effect fades them; its screenshot shows
  "MiB. Each" faded there. *Words under the navigation bar* in
  docs/DECISIONS.md excuses only a person's own words, so nothing was
  excused.

So the audit judged a screen it had moved itself, not the one the test
had left. At the largest text the recovery question is about 6,500
points long, most of it the room kept above its choices
(`LibraryQuestionPlace`; docs/HANDOFF.md, *Known gaps*). The likely
cause is the two kinds of the audit that change the text size while
they run, Dynamic Type's and text clipping's (*A text size that comes
back leaves no gap*): at a smaller size the question is far shorter,
so the list cannot stay that far down, and when the text comes back it
rests where the shorter question left it. The bundle cannot say which
kind moved it, and whether the contrast check judges before or after
the move varies by run, so on earlier runs it may never have judged the
choices at this size, here or on the Restore question, whose test
audits the same way.

The fix follows the Move question's (*CI on `35bebea`*). Both questions
are now audited one kind at a time (`auditTheQuestion`), each kind on the
question resting at its end, its last choice whole, brought there by
held drags (`showWhole`). There, on the iPhone at the largest text, only
the top of Previous Part's row reaches under the bar, not its words. The
two kinds that change the text size run last (`auditKinds`). Every other
kind fails if a choice or the way back moves or goes while it runs, so
none can judge a moved screen; after each of those two the move is
printed (`AUDIT-MOVED`), and held drags bring the end back, before the
next kind and once more after the last, so the test goes on from the
question's end. No kind runs twice and no finding is excused: each kind
runs once on the screen the test set up, and every finding fails as
before. One call over every kind, as `audit` makes, would let the
contrast check judge the moved list again; without the frame check, a
kind could judge a moved list unnoticed. Bringing the end back after
such a move takes about 20 held drags of at most 259 points on the
iPhone, so the two tests at the largest text take longer; CI's run of
this push is the first to time it.

### One text size missing on CI's iPad

On the same run of `072ec10`, UI test part 2 failed on the iPad in
`testLongListsShowAPageAtATime`, in the Dynamic Type kind of the Move
question's first audit (*the Move question of a full category*), and
nowhere else in that part. Apple's check reported "Dynamic Type font
sizes are partially unsupported" on all eight places showing, each about
121 points tall, and on nothing else. The same test passed on the iPhone
in the same run, and on both devices on `eb4d7a4`'s run; the app's only
change between the two heads dims the rows that ask (*Copilot's
review*), which are not on this screen. docs/HANDOFF.md, *Known gaps*,
says what to read first when this finding comes back
(docs/log/2026-12-19-step-4-dynamic-type-audit.md, *If it happens
again*), and each step was read:

1. **The screen recording.** The Dynamic Type sweep shows eleven text
   sizes and then the default size again, from 491.3 to 499.1 seconds
   into the test. Matched frame by frame with the text clipping sweep
   of the same audit, which shows all twelve sizes, the missing one is
   the eleventh, the second largest: the screen went from the tenth size
   to the twelfth in one step, 1.1 seconds apart where the other steps
   were 0.5 to 0.9. Every word the recording shows grew with each size
   it shows.
2. **The app's own output.** It has 18 lines "does not support these
   font sizes", all within about 30 milliseconds at 18:54:29 UTC, the
   moment the screen returned to the default size after that sweep, and
   none anywhere else in the part.
3. **The machine.** Its load was 48 to 52 on 3 processors, with
   Brickson itself at 76 to 99 percent of one, and iOS's lock-screen
   wallpaper extensions started in a burst during the sweep: two at
   18:54:23 and two at 18:54:25 UTC, paused after 0.7 to 1.1 seconds of
   processor time each.

That is a second sample of the race the Step 4 record describes: the
check measured one size before the app's redraw reached the screen, so
every text showing looked unchanged at that size. It fits, as there,
but is not proven; a burst of wallpaper extensions came during the sweep
again, which strengthens that lead. Unlike Step 4's few lines, this
screen redraws eight tall places of a person's words, two of them
lines of colour emoji, so the app's own share of a late redraw on a
starved machine is not ruled out either. Nothing found says a person
using large text is affected; no device was measured (*Not verified*).
The finding is not re-run away or excused, and no test changes for it.
The same push does change the order in which the Move question's
audit runs its kinds (*The audit's own moves*): Dynamic Type's now runs
sixth, where it ran second. So CI's run of that push audits the same
screen, but not in the same way (*CI on `07e401e`*).

Every other failure of that test followed from this one. Reporting the
eight findings took about 31 seconds, so the second audit, of the
places of family emoji, ran past Settings' 90-second idle reset: the
last touch was the held drag that ended 479.4 seconds into the test,
and the recording shows Settings' first screen from 570.7 seconds. The
places were then gone after every kind, the question had built no
places, and the move that followed found none. On every earlier
passing run of this test both audits ended before the reset.

### CI on `07e401e`

CI's run of `07e401e` on 2026-12-19
([run 50528773812](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50528773812))
passed every job: UI test parts 1 to 3 on the iPhone and the iPad, the
unit tests (1,278 ran on the iPad Pro 13-inch (M5) simulator, iOS
27.2: 1,264 passed, none failed, 1 skipped, 13 expected failures), the
script checks and the privacy check. It is the first run of the Restore
and recovery questions' audits one kind at a time, at their end (*The
audit's own moves*).

- **What moved the list.** On the iPhone at the largest text, at all
  five audited places, only Dynamic Type's and text clipping's kinds
  moved a question, each time about 5,150 to 5,950 points toward its
  top (`AUDIT-MOVED`). The frame check after every other kind passed,
  so each of those judged the screen the test had set up. On the iPad
  no kind moved either question.
- **What it costs.** On the iPhone,
  `testRestoreChoicesSayWhatCameOfThemAtTheLargestTextInDark` took 782
  seconds (239 on `072ec10`) and `testRecoveryAtTheLargestTextInDark`
  698 (61 on `eb4d7a4`, its last pass), with 216 more held drags
  between them than before, each about 3 to 4.5 seconds. UI test part 2
  took 70 of its 90 minutes on the iPhone, up from about 50; on `main`
  it takes about 28. On the iPad the two tests took 66 and 120 seconds,
  close to before. No faster way back to the question's end has been
  tried (*Follow-ups*).
- **The iPad's Dynamic Type finding.** `testLongListsShowAPageAtATime`
  passed on the iPad with no Dynamic Type finding (*One text size
  missing on CI's iPad*). That is not a re-run of `072ec10`'s audit:
  the Move question's kinds ran in their new order, Dynamic Type's
  sixth where it ran second, so the pass says nothing about the race
  either way.
- **Words the contrast check no longer reaches.** At their end, at the
  largest text, the Restore and recovery questions' own words stand
  thousands of points above the screen, so no audit judges them there;
  at the default size, at their end, most of them are below the screen.
  Before this change the audit judged them at the largest text only
  when its own move brought them into view, which is how `072ec10`'s
  run found that Apple's contrast check reads the app's own words under
  the navigation bar as failing, as it reads a person's
  (docs/HANDOFF.md, *Known gaps*).

### CodeRabbit's review of `07e401e`

CodeRabbit reviewed `07e401e` on 2026-12-19 with seven findings. Each
was checked against the code and found right:

- **A page turned while a move saved could take an item with no room
  kept.** A page of the Move question notes its items as it is turned
  to, from the places as they stand, and keeps room for those a move
  pushes off it (docs/DECISIONS.md, "Long lists show a page at a time",
  *A move from another page moves no row*). The places change only when
  a move saves. In a category of more than 64 phrases, a phrase on the
  first page moved to the last place of the second, and Previous Places
  pressed before that move saved, the first page noted its items from
  before the move; when it landed, the second page's first phrase came
  onto the first page with no room kept, and its look could make every
  row taller under the look just activated. Previous Places and Next
  Places now dim while any change of the library waits to save, as the
  rows that ask do (`LibraryMovePlace.canTurn`), and a press that
  reaches one anyway does nothing. `aTurnWaitsUntilNothingIsSaving`
  fails if a turn can be made while a change saves. The UI tests that
  turn a page after a move already wait past its save: the place chosen
  reads Leave … Here only once the move has saved.
- **The decision said an older phrase may keep or shrink an oversized
  character; its save refuses one.** docs/DECISIONS.md, "Large
  libraries stay responsive", said a phrase saved before the limit of 32
  Unicode scalars in a character keeps such a character and may shrink
  it. Typing may (Home's draft and the phrase editor's field), but a
  phrase saves only with every character within the limit
  (`LibraryRules.phraseText`, "Remove it, then save."). The decision now
  says so. Chosen over saving a phrase that keeps or shrinks one, which
  would keep a phrase Export, Add and Replace refuse, so the library
  could not be backed up; no phrase Brickson has saved holds one.
- **A recovery part refused for what the library held stayed refused
  after another part changed it.** The family restores a file in parts,
  chooses one of its categories for Home's rest board, then deletes it
  and opens the file again: its parts bring the category back under the
  same identity, so it is the board again. A last part of one phrase,
  tried first, is refused, since it would bring the board back with
  fewer than four; once a part of sixty-four has brought it back, the
  same part fits. The question kept the refusal for the whole visit, so
  the family had to leave and open the file again. Now a part that
  saves offers again every part refused for what the library held, to
  be planned against the library as it now is
  (`RestoreChoices.Refusal.standsAfterAnAdd`); a refusal of what the
  file holds, or of a part with nothing to add, stands, since an add
  brings in only what fits and takes nothing away.
  `aPartRefusedForTheLibraryIsAddedOnceAnotherPartChangesIt` follows
  the family's steps through the planner, which needed no change, and
  `aSaveOffersAgainEveryPartRefusedForTheLibrary` checked every refusal
  (narrowed after cubic's review of `96ba297`, below).
- **A refused part's reason was gone when the family paged back.**
  Paging cleared the result line, so the part showed Part Not Added,
  dimmed, with nothing to say why. Each part now keeps its refusal
  (`RecoveryPartOutcomes.refusal(of:)`), and paging to it puts the
  reason back on the result line, which says it as it says any new
  words and already keeps room for every reason.
  `aRefusedPartSaysWhyWhenTheFamilyComesBack` pins it, and the recovery
  UI tests now wait for the reason after paging back and for it to be
  gone from the part paged to. On Linux the unit tests above failed to
  build against the type as it was, which kept no reasons.
- **Device check B3 could not load the largest backup on the build that
  ships**, which reads no launch arguments. The library now comes from
  a file the debug build's run exports, with the steps to keep the
  device's own library and bring it back. A run on Linux of the export
  of the library after that Add wrote 5,733,685 bytes, under the 8 MiB
  a backup holds, and read it back the same.
- **B3's moves left a gap for the next input.** The phrase each input
  moves to the last place now goes back to its own place before the
  next input crosses the list.
- **The work file's preview rule left out the character limit.**
  docs/work/library-screen.md now says a phrase holding a character of
  more than 32 Unicode scalars also gets shortened previews.

### cubic's review of `96ba297`

cubic reviewed `96ba297` on 2026-12-19 with three findings. Each was
checked against the code and found right:

- **A save offered again parts no add can lift.** `96ba297` offered
  again every part a rule of the edit had refused once another part
  saved, but only the rest board's rule refuses for what the library
  lacks. Every other rule refuses a count past its limit (a category's
  500 phrases, Home's four everyday categories, a backup's size), which
  an add only grows further, or a count taken down, which an add never
  does; so a part refused for a full category was offered again only to
  be refused the same way. `RestoreChoices.Refusal.standsAfterAnAdd` now
  lifts only `restBoardComesBackShort`, through a switch that names every
  rule, so a new rule is judged when it is added.
  `aPartRefusedForAFullCategoryStaysRefusedOnceAnotherPartIsAdded`
  follows a full category through the planner: a part of sixty-four is
  refused, a part of six is added, and the first is refused again.
  `aSaveOffersAgainOnlyAPartAnotherAddCanLift` checks every refusal; on
  Linux it failed before the change for each rule it had offered again.
- **B3 had the owner delete Brickson without checking the backup.**
  Export refuses, with a reason, a library a backup cannot hold, and
  deleting Brickson then loses it. B3 now goes on only once Files shows
  the backup and Restore from a Backup opens it.
- **The decision on oversized characters read as if a phrase that
  shrinks one never saves.** It now says the edit saves once the
  character is within the limit, and that the choice was over saving a
  phrase that still holds one.

These came after the pull request's last planned push. One more push
carries them, chosen over merging with them open, because the first
corrects a fault the push before it brought in and the second keeps the
device's own library safe before B3 runs; the third rides with them. The
cost is one more full CI run.

### CI on `96ba297`

CI's run of `96ba297` on 2026-12-19
([run 50549652750](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50549652750))
passed every job but one: UI test parts 1 and 3 on the iPhone and the
iPad and part 2 on the iPhone, the unit tests (1,282 ran on the iPad
Pro 13-inch (M5) simulator, iOS 27.2: 1,268 passed, none failed, 1
skipped, 13 expected failures), the script checks and the privacy
check. UI test part 2 took 62 of its 90 minutes on the iPhone, against
70 on `07e401e`. It failed on the iPad, in
`testLongListsShowAPageAtATime`, with no finding from Apple's audit:
the next held drag after the Move question's two audits found no
control to move.

- **What happened.** The test audits the Move question twice where it
  stands, the full category with its flags showing and then its places
  of family emoji, every kind of Apple's audit one at a time, with
  nothing used between the two. The last scroll before them began 369
  seconds into the test; the run's screen recording shows the Move
  question at 460 seconds and Settings' first screen by 463, and the
  next drag began at 467. Settings had gone back to its first screen
  after 90 seconds without use (`SettingsIdleClock`), as it does for a
  person left alone in it; the app did nothing wrong.
- **Why now.** On `07e401e`'s passing run the same two drags began 89
  seconds apart, against 98 here, and the wait counts from a scroll's
  end, a moment after it begins: that run passed by a few seconds. The
  two audits took 34 and 40 seconds there and 40 and 40 here. Nothing
  `96ba297` changed is on that screen. Every other stretch between two
  touches was under 66 seconds, in every UI test part of this run and
  in `07e401e`'s part 2 on both devices.
- **Not the iPad's Dynamic Type race.** No audit reported anything, the
  job's log has none of the "does not support these font sizes" lines
  (*One text size missing on CI's iPad*), and the run's only other
  issues are the five runtime warnings `07e401e`'s run had too.
- **The fix.** A held drag between the two audits (`scrollAsUse`), the
  shortest the tests make, which Settings counts as use as it counts a
  family member's scroll; `showWhole` then brings the places of family
  emoji back whole if the drag took them. Each stretch without use is
  then about one audit long, under a minute on this run. Chosen over a
  longer idle limit for the test, a launch option the app would carry
  only for tests, under which this test would no longer run Settings as
  it ships; over fewer or shorter audits, which would audit less; and
  over running the job again, which would fail the same way on any run
  as slow as this one.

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
before the responsive large library, and nothing in it was heard with a
real voice. What the commit that adds *The Mac's timings of `32c88d8`*
does for the Save tap was not run on a Mac before the push; the Mac
times that hang again, with typing and opening the editor and Home.
Past 64 rows, Home's grid is built as it shows, and a category's list
and the Move question show a page at a time: how VoiceOver, Switch
Control, Full Keyboard Access, Voice Control and Dwell move past the
rows built so far, and across a page turn, and what VoiceOver says when
a page turns, is device check B3, which passes before any build goes to
TestFlight (*The long lists with assistive input*, *Pages for long
lists*), and how a real hardware keyboard and
Full Keyboard Access meet the editor is A3's. The held drags and the
category's crossing (*Lists that move only with the finger*) first ran
in the app on CI's run of `275f067` (*CI on `275f067`*). `53ae5e0`'s
longer drags first ran in the app on the Mac after their push, and
`243c0c4`'s faster swipes failed at the first swipe (*The crossing's
speed*). The colour-emoji exception, the bar's exception and the
Move question's full audit are checked only by CI; the rule under them
ran on Linux, not on a Mac. `SettingsKeptHeight` ran on Linux only
until the Mac's run (*A text size that comes back leaves no gap*), and
the audit of the places of family emoji had not run in the app. Two
quick-choice flows were not run in the app: a New Category screen opened again while
the first one's save is under way, and "Leave … Here" chosen while a
move waits to save. A save answers too quickly to act during one by
hand, so the rules they rest on are pinned by `LibraryModelTests` and
`LibraryMovePlaceTests`, and the screens only call them.
The line above Restore, its shorter words and its UI checks had not run
in the app when they were written; the Mac runs the changed UI tests,
and measures the line and Restore at the default and largest text on
an iPhone and an iPad (*What the Library says after a restore*). The
replay of Restore at every scroll uses CI's frames from the old layout,
with Restore's place at the Library's end worked out from them.
The Move question's After places, the rows' room for both looks and the
counted result line ran on Linux only, as pure types and unit tests,
until the Mac's run (*A move shows where it went*); whether VoiceOver
hears a second Moved. is a device check.
The places built once, the restore choices' held drags and the
reader's outline ran on the Mac after they were written (*The Mac's run
of `d883743`*).
The pages for long lists ran on Linux only, as pure types, unit tests
and the chain model, when they were written, and then on the Mac (*The
Mac's run of the pages*). The room under the turns, its unit test and
`testATurnToAOneRowPageMovesNothing` ran on the Mac after they were
pushed (*A turn to a short last page*), and with either screen's room
taken out the test failed at that screen's turn on both devices. No
new chain sweep
of real frames covers the paged screens: every control on them
navigates or moves an item in place, the UI test checks that Previous,
Next and everything above the page keep their frames, and the chain
model scores Previous and Next; the sweep of real frames
(`checkTheChains`) starts from a short category, which shows whole.
The rows that ask are dimmed while a change waits to save by a rule
`LibraryModelTests` pins on Linux; no run has seen a row dimmed in the
app, since no save can be held open there (*Copilot's review*). The
Home grid's check at every rest had not run when it was written: CI's
run of the push that adds it is its first. The Restore and recovery
questions' audits one kind at a time, at their end (*The audit's own
moves*), ran first on CI's run of `07e401e`, on its iPhone 17 and
iPad Pro 13-inch (M5) simulators, and passed again on CI's runs of
`96ba297` and `4f5421e`, never on a Mac; at the largest text
no audit judges those questions' own words (*CI on `07e401e`*). The
fixes for CodeRabbit's review of `07e401e` ran on Linux as pure types and
unit tests before their push; no run has seen Previous Places or Next
Places dimmed while a move saves, since no save can be held open in the
app, or a recovery part offered again after another part saved, which
needs the steps that test follows. The narrowing after cubic's review of
`96ba297` ran on Linux in the same way. The scroll between the Move
question's two audits (*CI on `96ba297`*) passed on CI's run of
`4f5421e`, the push that added it.

## Follow-ups

Add here what the Mac measures on the head after `f55b337`. The
two large-library entries are gone from Known gaps in docs/HANDOFF.md,
and two take their place: the long Move question at the largest text
sizes, a design question for the owner, and the first software
keyboard's load, a device check. That load, a hardware keyboard's
disconnect and reconnect, and Full Keyboard Access through the Move
question are steps of *A3. Hangs* in docs/DEVICE-CHECKS.md. B3 crosses
the long lists, and their page turns, with each input before any build
goes to TestFlight. A recovery part of one phrase still reads "Phrases
1 through 1 of 1."; the long lists' pages read "Phrase 449 of 449." in
that case, and the recovery line could follow them in a later change. See the
real-device checks in docs/HANDOFF.md for what still needs hardware.

Since the Restore and recovery questions are audited at their end, UI
test part 2 takes most of its 90 minutes on CI's iPhone: 70 on
`07e401e`'s run (*CI on `07e401e`*), then 61.8 on `96ba297`'s, 66.7 on
`4f5421e`'s and 71.8 on `main`'s run of the merge. A faster way back
to a question's end after the text size comes back, or `LibraryTests`
split across two parts, would give it room again; either needs its own
CI run to prove.
