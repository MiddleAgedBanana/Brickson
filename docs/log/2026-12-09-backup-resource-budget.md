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

## Commits

- `8c04c52` applied saved revision 4 after #142.
- `5e3377c` preserves matching identities and complete
  accessibility labels, corrects version and scalar refusals, invalidates
  pending reads on navigation and checks the entire reopened snapshot.
- `1a3bc62` indexes baseline identities once per recovery session off the main thread.
- `a383a59` restores one-step Replace at the export boundary and adds the
  shared phrase rules, Home layout and recovery tests.
- The commit that adds this line keeps ordinary messages flowing, unifies
  the category-name limit and makes legacy long phrases movable.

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

The final pre-push iPhone 18 Pro simulator run passed 1,144 tests in
95 suites with 178 known issues. All 952 Python tests passed. The String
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
run of 2,000 took 425 ms. The cutoffs keep these slower runs in passages
of up to 128 whole characters, with one fallback size throughout. First
viewport draws for the 2,000-character unbroken flag and family cases
took at most 89 ms on four trials each. One cold draw of a shorter
flag fixture was 299 ms while the host was busy with other builds.
These were layout probes on a simulator. See Known gaps in
docs/HANDOFF.md for the exceptional single-grapheme case and the
large-restore measurements.

The final pre-push unit run passed 1,154 tests with 178 known issues
on the iPhone 18 Pro simulator. The three affected UI tests passed on
each of iPhone 17e and 11-inch iPad Pro, covering phrase editing, recovery
and typed-message persistence. Recovery used the largest text size in
dark appearance on iPad.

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
outstanding. See PR #144 for results on the final commit.

## Follow-ups

See Known gaps in docs/HANDOFF.md for the large-library measurements and
shared budget proposal. See the real-device checks in the same document
for what still needs hardware.
