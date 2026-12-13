# Clean up the app and the checks around it

*2026-12-12. This pull request (`codex/repository-cleanup`). Codex on
the owner's Mac, from `331f9d7`.*

## What changed and why

- Voice Settings still offers seven fixed speeds. One type now defines
  their order, saved rates and preview identities. Removed the unused
  Slower and Faster stepper and its tests. Tests now exercise all seven
  live choices through the speech service. Repeating a sample while it
  plays still leaves the preference alone. A different choice takes
  effect immediately. The sample sentence is in the String Catalog.
- Voice labels keep their order and numbering without a forced unwrap.
  The audio coordinator keeps the notification adapter alive. Removed
  redundant references in the app and the test harness, unused probe
  properties, test arguments and helpers, and an uncalled Claude hook
  helper. Guard decisions, hooks and permissions are unchanged.
- The check for clearance around Stop used to accept a synthetic layout
  missing Yes and assume other frames existed. Its test said it covered
  a missing Stop but supplied a zero-sized frame. Now both inputs must
  contain the required controls. A phrases-only layout can still omit
  both mode buttons. No complete layout or activation rule changed.
- Added [source checks](../GETTING_STARTED.md#source-checks) in the
  existing unit job. App targets gained no packages. Formatting stays
  optional. The unit runner also tests the reviewer settings, lint
  command and design report. A contrast reading just below a threshold
  can no longer print as passing in the sheet or keyboard table.
- The shared briefing was only nine bytes inside Codex's default limit
  and too long for Antigravity. It now fits both. The 12 invariants and
  Code Review Rules match the base byte for byte. See the
  [snapshots](../archive/README.md). Claude imports the same file.
  The reviewer settings preserve the author's description, leave
  approval to the owner and follow the existing review schedule.
- The accessibility guide had five speeds and the handoff still listed
  #142 as open. Corrected those and the old CI and setup instructions.
  The site explains the speeds and locates Get Attention by window
  width. Shared styles replace duplicated rules. The website tests now
  parse each document once and check missing links and duplicate IDs.
- Two of 35 hosted simulator jobs inspected across `main` and #143–146
  stopped before any app test. The logs on
  [main](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48429760596/job/148753049826)
  and [#146](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48996932613/job/150704255749)
  showed new processes after five passes. [#144](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48876920048/job/150308097016)
  needed exactly five. Allow at most ten, ending as soon as no new
  processes need attention. Keep the readback and stop on failure.
  Neither the UI time limits nor the GitHub job limits changed.

## Commits

- `1ebfbe9` replaces the old speech controls with the fixed choices.
- `ab08aba` checks both sets of Home frames.
- `6d9a7f3` removes unused probe and test helpers.
- `3d60f11` corrects the design reports.
- `1b4d300` updates the site and its tests.
- `f742ae0` aligns the briefing and reviewer files.
- `b7af15c` adds source checks and handles simulator startup bursts.
- This record and the updated setup, decisions and handoff follow them.

## Verified

- Mac with the current released Xcode. Both Brickson and BricksonProbe
  compiled in Release for a generic simulator and an unsigned iOS
  device destination. Xcode's metadata tool reported no App Intents
  dependency, as [before](2026-10-30-xcode-27-2.md). No compiler warnings.
- The full unit run on the iPad simulator passed. Of 1,121 cases, 1,107
  passed, 13 had their recorded expected failures, and the SwiftData
  crash reproduction for [#19](https://github.com/MiddleAgedBanana/Brickson/issues/19)
  remained disabled. No unexpected failures or unit runtime warnings.
  The String Catalog was current. The pull request records the complete
  UI run and the hosted checks separately.
- Three focused Voice Settings UI tests passed on each of the iPad Pro
  13-inch and iPhone 17 simulators in portrait. Checked the screenshots
  at default and AX5 text in light and dark. Selecting 60% kept all
  seven frames relative to the Speed heading within half a point.
  Selecting 70% twice kept it selected on return. The light appearance
  passed Apple's accessibility audit. No keyboard in these tests.
- Compared the old and new code on 10,001 candidate stored rates,
  1,080 synthetic voice lists and 5,002 complete frame pairs. Matching
  rates, voice rows and clearance decisions agreed. A missing required
  frame, a shuffled button, a changed saved rate, a duplicate label or a
  shared preview key breaks the associated regression.
- Reproduced the design report showing 4.4986 as 4.50, the briefing
  exceeding 24,000 bytes, missing reviewer and tool settings, and the
  failure to finish a finite burst of simulator processes. The tests
  now reject a missed threshold, absent tool, skipped check, changed
  review schedule and a simulator still starting children at the limit.
- All 981 Python tests across ten suites passed. SwiftLint, Ruff,
  ShellCheck and Xcode's formatter configuration check passed. Read
  back CodeRabbit, cubic and Claude settings against their
  schemas. Checked the four workflows with actionlint using the runner
  label confirmed by GitHub's job records. Its built-in list lacked
  that label. No action reference, lock entry or job permission changed.
- Compared the home and privacy pages against the base in Chromium at
  320, 390, 768 and 1440 CSS pixels, light and dark. All 16 captures
  matched byte for byte. The updated accessibility page passed keyboard
  skip navigation, anchors and horizontal fit at those widths, including
  200% text with forced colors.

## Not verified

- A simulator cannot confirm audible speech or alarm output, physical
  dwell, gaze comfort or Snap to Item. No signed build or hardware test.
  The [existing audio activation notice](2026-10-23-warnings-as-errors.md)
  appeared when a sample played. Audio-session timing is unchanged.
- No live reviewer account settings, publishing or actual conversion of
  old device data. A local simulation of startup activity does not
  establish the frequency of future GitHub failures.

## Follow-ups

- The owner reviews the workflow and reviewer-file changes. Future
  agents should read the simulator activity record if the priority
  check fails again. Leave the independent backup work in #144 and
  bridge work in #143, #145 and #146 on their own branches.
