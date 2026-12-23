# Text-size audit excerpt before its cause was shown

Read-only history: the *Known gaps* entry on issue #149 as
`docs/HANDOFF.md` had it at `21b61ce`, before pull request #159 showed
the cause. Only that entry is kept, and its links point from this folder.
What replaced it is in
[`2026-12-22-text-size-check-race.md`](../../../log/2026-12-22-text-size-check-race.md).

- Apple's audit reported "Dynamic Type font sizes are partially
  unsupported" on almost every text of Set Up Step by Step's Step 4 on
  CI's iPad once, on 2026-12-15 (run 49434991681, attempt 1, on
  `194c430`, iOS 27.2;
  [issue #149](https://github.com/MiddleAgedBanana/Brickson/issues/149)),
  once more on 2026-12-19, on all eight places showing in the Move
  question of a full category (run 50513154410, on `072ec10`, pull
  request #144), and a third time on 2026-12-22, on the Library's rows of
  phrases and on that question's places in one test (run 51081124714, on
  `c5ca030`, pull request #157, which touches neither screen;
  [`log/2026-12-22-settings-paths-recheck.md`](../../../log/2026-12-22-settings-paths-recheck.md),
  *The Dynamic Type finding on CI, a third time*). Step 4's commit
  passed on a second try, and Step 4 in `main`'s app passed 20 checks on the owner's Mac (iOS 27.3), 9 of them
  through a temporary test, idle and under load like CI's. Shown: in the
  failing test's recording, Step 4's text-size sweep has no frame at the
  largest of its twelve sizes, while every other sweep there, and six
  recorded under load on the Mac, have all twelve; the Move question's
  has none at the eleventh, both times, and the Library's rows none at
  the seventh, and the app logged its font-size lines only as each of
  those sweeps ended
  ([`log/2026-12-09-backup-resource-budget.md`](../../../log/2026-12-09-backup-resource-budget.md),
  *One text size missing on CI's iPad*). The most likely reading, not
  seen directly: the check raced the app's redraw on the fully busy CI
  machine, so at that one size every text looked unchanged. What made
  the redraw late is not known. A burst of lock-screen wallpaper
  extensions is neither needed for it nor enough: one came during three
  of the four failed sweeps and none during the fourth, and one came
  during a sweep that passed. Nor do the machine's load and Brickson's
  own processor time set the third run's failed sweeps apart from the
  ones that passed beside them.
  Nothing found says a person using large text is affected (no device
  measured).
  Nothing changed to answer it, and the finding is never re-run away.
  CI's next run passed that test, but the same pull request had
  changed the order of the audit's kinds, Dynamic Type's sixth where it
  ran second, so it was not the same audit
  ([`log/2026-12-09-backup-resource-budget.md`](../../../log/2026-12-09-backup-resource-budget.md),
  *CI on `07e401e`*), and the run after it audited that screen in the
  same order with no Dynamic Type finding either (*CI on `96ba297`*).
  If it comes back, count each sweep's frames in
  the recording first
  ([`log/2026-12-19-step-4-dynamic-type-audit.md`](../../../log/2026-12-19-step-4-dynamic-type-audit.md)).
  Keeping wallpaper extensions from starting during UI tests is untried
  and would not end it alone; it changes
  `scripts/simulator-load.py`, as #147 does. The next things to find:
  what Apple's check waits for between two sizes, and why each size takes
  the Library's long lists about a second there. *(issue #149 was closed
  on 2026-12-19 and reopened on 2026-12-20 with the second sample on it;
  the next thread on CI, after #147, for the follow-up)*
