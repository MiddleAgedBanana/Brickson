# A resource budget before backup restore planning

*2026-12-09. Security finding remediation at the pinned revision; edits are
left uncommitted for the host to capture.*

## What changed and why

`BackupCodec` preserves version 1's original lossless 8 MiB export contract.
A byte parser now validates and indexes every chosen file before a full
`LibrarySnapshot` can be made. Files inside the one-step category, phrase and
UTF-8 budget use ordinary Add and Replace; larger valid v1 files retain their
exact bytes and open paged recovery instead of being refused. The recovery
screen explains both limits and the unchanged source file, and offers one
category with at most 64 phrases and 2 MiB of phrase text per part. Every
individual phrase remains whole, including a 65 KiB phrase; one above the
part's text budget receives its own part. Home's first activation and Again keep that
complete phrase, but its tile and spoken-message preview are bounded to 256
Unicode scalars, so Home never sends the whole oversized field through
repeated font measurement.

`LibraryEdit` re-encodes the complete result of ordinary Add, recovery Add and
Replace before persistence, including repeated parts and Emergency phrases
retained by Replace. A result crossing 8 MiB is refused atomically, while an
existing library outside the one-step limits is not deleted or rewritten.

`LibraryImport.merge` indexes the first matching emergency,
identity-and-name and byte-exact name instead of searching the growing
category array for every incoming category. `RestoreChoices` plans on the
concurrent pool, reduces each initial plan to availability before building
the other, and recreates only the activated plan. Request identities discard
late results after navigation or another selection; `LibraryEditor` keeps its
before-snapshot check immediately before the atomic save.

`BackupCodecTests` supplies valid compact JSON beyond each count and text
limit, pins every exact boundary, and checks that a 513-phrase category and a
65 KiB phrase remain exportable and recoverable without changed bytes. Backup
and library test source covers bounded parts, concurrent planning, repeated
parts, encoded-result refusal, Replace, persistence, reopen and re-export.

## Commits

None. The host requested an uncommitted working-tree patch.

## Verified

Static source inspection traces every successful file through the byte index,
ordinary budget or paged recovery, and every resulting import through the
encoded-size check before `LibraryEditor` and Home. The test source asserts
exact boundaries, lossless v1 export, recovery paging, oversized text,
atomic result refusal, concurrent planning and repeated merge/store/re-export
behavior.

External local validation of these exact two compiler corrections on the
pinned `6e743402` checkout used the iPhone 18 Pro iOS 27.2 simulator. The full
`BricksonTests` run passed all 1,139 tests with 178 known issues; its baseline
had 1,124 tests and the same 178 known issues. The patch applied to `331f9d7`,
including #142, also passed all 81 documentation tests.

## Not verified

This static source review did not itself run the repository's build, unit,
responsiveness or simulator checks. No physical-device or interactive-UI
verification was performed.

## Follow-ups

None for this finding.
