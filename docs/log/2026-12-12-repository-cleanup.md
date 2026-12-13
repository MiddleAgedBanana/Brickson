# Clean up the app and the checks around it

*2026-12-12. [Pull request #147](https://github.com/MiddleAgedBanana/Brickson/pull/147)
(`codex/repository-cleanup`). Codex on the owner's Mac, from `331f9d7`.*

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
  The Greptile and CodeRabbit files request separate summaries.
  Approvals stay with the owner. See docs/DECISIONS.md, "Code review".
- The accessibility guide had five speeds and the handoff still listed
  #142 as open. Corrected those and the old CI and setup instructions.
  The site explains the speeds and locates Get Attention by window
  width. Shared styles replace duplicated rules. The website tests now
  parse each document once and check missing links and duplicate IDs.
- The briefing said the device build required a team. The runner and
  its tests show that it compiles unsigned without one. Clarified when
  signing is needed and documented how to repeat the unused-code scan.
  The full UI run also takes longer than the few minutes the guide
  suggested. Corrected the estimate, named the screens now covered by
  UI tests in the README and added troubleshooting for simulator sound.
- A bridge test checked the process result and summary but ignored
  the completion file. It now checks the file as well. In a temporary
  test job, replacing “finished” with “stopped” passed the old check
  and failed the new one. This keeps the test compatible with the
  adjacent fixture change in #146.
- Two of 35 hosted simulator jobs inspected across `main` and #143–146
  stopped before any app test. The logs on
  [main](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48429760596/job/148753049826)
  and [#146](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48996932613/job/150704255749)
  showed new processes after five passes. [#144](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48876920048/job/150308097016)
  needed exactly five. Allow at most ten, ending as soon as no new
  processes need attention. Keep the readback and stop on failure.
  Neither the UI time limits nor the GitHub job limits changed.
- When #147 opened, Xcode timed out during the first iPad launch
  in one group. For UI jobs that boot their own simulator, CI now
  waits for three quiet readings or two minutes of steady low load
  under the same twenty-minute cap. The script's introduction had
  the order backward. It restores priority before measuring load.
  See docs/DECISIONS.md, "Tests".
- Shortened seven decision summaries changed here. Combining this
  branch with #146 exceeded the 15 KiB index limit. The titles, full
  decisions and limit stay the same (docs/DECISIONS.md, "When the
  index reaches its limit").

## Commits

- `1ebfbe9` replaces the old speech controls with the fixed choices.
- `ab08aba` checks both sets of Home frames.
- `6d9a7f3` removes unused probe and test helpers.
- `3d60f11` corrects the design reports.
- `1b4d300` updates the site and its tests.
- `f742ae0` aligns the briefing and reviewer files.
- `b7af15c` adds source checks and handles simulator startup bursts.
- `48abc70` updates the setup, decisions and handoff and adds this record.
- `2a2f447` checks the bridge job's completion record.
- `01738b2` clarifies device builds, the unused-code scan and the
  simulator audio comparison.
- `0a06308` waits for sustained low load before CI's first UI launch.
- `033c975` links this record to #147 and adds the measurements.

The [complete commit list for #147](https://github.com/MiddleAgedBanana/Brickson/pull/147/commits)
includes the follow-up that shortens the decision index.

## Verified

- On December 12, 2026, the Mac ran Xcode 27.2 (27B52) with iOS 27.2
  simulators for iPad Pro 13-inch (M5) and iPhone 17. Brickson and
  BricksonProbe compiled in Release for a generic simulator and a
  generic iOS device with signing off. Xcode's metadata tool reported no App Intents
  dependency, as [before](2026-10-30-xcode-27-2.md). No compiler warnings.
- The full unit run on the iPad simulator passed. Of 1,121 cases, 1,107
  passed, 13 had their recorded expected failures, and the SwiftData
  crash reproduction for [#19](https://github.com/MiddleAgedBanana/Brickson/issues/19)
  remained disabled. The same suite passed again with the revised
  runner. No unexpected failures or unit runtime warnings. The String
  Catalog was current. The pull request records the complete UI run
  and the hosted checks separately.
- [iPad part 1 on `01738b2`](https://github.com/MiddleAgedBanana/Brickson/actions/runs/49057259097/job/150900246020)
  passed 24 of 25. Xcode timed out in `app.launch()` before the first
  accessibility order check. The recording still showed the simulator's
  Home Screen a minute in. Brickson appeared later. The simulator
  returned to normal priority in one pass. The Mac's load rose from
  125 at the end of the wait to 344 during launch. The
  [same group on main](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48429760596/job/148752888404)
  passed all 25.
- Four other jobs timed out at the first launch. One was
  [iPad part 2](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48128533434/job/147698071565).
  Three were iPhone part 3 on
  [December 8](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48113240934/job/147643670747),
  [December 10](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48435568662/job/148773342178)
  and [December 13](https://github.com/MiddleAgedBanana/Brickson/actions/runs/49053703166/job/150888511432) UTC.
  Replayed these five load records and 28 others in the runner,
  both as recorded and interpolated at five seconds. The new check
  delayed all five starts past the recorded surge in both comparisons.
  The 28 others had median added waits of 310 and 298 seconds.
  These are estimates. The records include the tests' own work.
  The new tests fail on a brief dip, an early start during a second
  surge, an extra sleep past the limit or a change to which machines
  get the check.
- The handoff still described only the first experiment. Reviewed
  GitHub's latest job results for the 21 pushes to `main` from
  `730f4d8` through `331f9d7`. Of 126 UI jobs, 93 passed, 27 were
  cancelled and six failed. The passing jobs took a median of 31
  minutes and at most 65, against a 90-minute limit. The six failures
  included two in Settings, two querying the interface, one restoring
  process priority and one during the first launch. Individual step
  stalls need a separate measurement.
- That [iPhone launch on main](https://github.com/MiddleAgedBanana/Brickson/actions/runs/47950598818/job/147087363358)
  was outside the 33 records used to choose the wait. Xcode failed to
  get launch progress. Load rose from 121 after an 11-second wait to
  417 during launch. Replaying that record with the new check started
  after 717 seconds, or 700 with interpolation, both past the surge.
  An independent calculation agreed with the script on 5,000 simulated
  waits, including readings at the thresholds and partial intervals at
  the time limit.
- Three focused Voice Settings UI tests passed on each of the iPad Pro
  13-inch and iPhone 17 simulators in portrait. Checked the screenshots
  at default and AX5 text in light and dark. Selecting 60% kept all
  seven frames relative to the Speed heading within half a point.
  Selecting 70% twice kept it selected on return. The light appearance
  passed Apple's accessibility audit. No keyboard in these tests.
- On the first full UI run the iPad had 78 passes, three opt-in skips
  and one failure. The iPhone had 74 passes, the same skips, four
  portrait-only skips and the same failure. At the largest text size,
  “Speaking” stayed on Home after Yes in both appearances. The result
  bundles show the status on screen. The simulator and host both
  reported audio start failures at the taps. The host also failed to
  start a silent audio file outside the app.
- The same iPad test failed on an unchanged copy of `331f9d7`. With
  Device Hub using a local virtual audio output it passed on that copy
  in 23.9 seconds. The audio queue errors were absent. The original
  failures stand. No accessibility finding was discarded, no wait
  changed and no speech timeout was introduced.
- With that output and the cleanup applied, both full UI suites
  passed. The iPad had 79 passes and three skips. The iPhone had
  75 passes and seven skips. The same probes and landscape cases
  were skipped. The largest-text check took 22.6 and 21.7 seconds
  respectively. Screenshots and accessibility trees showed “Speaking”
  had cleared. Both runs used already started simulators, the full
  software keyboard and the same CI wait settings. The iPad tests
  included portrait and landscape. The iPhone tests used portrait.
  Restored the original simulator outputs afterwards.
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
- All 987 Python tests across ten suites passed. SwiftLint, Ruff,
  ShellCheck and Xcode's formatter configuration check passed. Read
  back CodeRabbit, cubic and Claude settings against their
  schemas. Checked the four workflows with actionlint using the runner
  label confirmed by GitHub's job records. Its built-in list lacked
  that label. No action reference, lock entry or job permission changed.
- On #147 Greptile and Gitar appended summaries below the author's
  description. The original text and both attribution lines stayed
  intact. Testing the files alone cannot establish which settings a
  hosted reviewer used.
- Checked the decision index with each of #137 and #143–146 separately.
  With #146 at `7f48997`, the combined index fell from 15,483 to 15,342
  bytes against a limit of 15,360. All five previews passed the index
  check. Other files still overlap. The previews left those branches
  untouched.
- Xcode's formatter parsed 233 maintained Swift files. A full rewrite
  would touch 168 Swift and 19 Python files, so formatting remains a
  preview. The local Codex reviews of `48abc70` and `2a2f447` found no
  actionable defect.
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
- The open issue in docs/DECISIONS.md, "A phrase that does not start",
  still applies when speech begins and the synthesizer never reports
  completion. A functioning simulator output lets the test run to
  completion. It does not address an output failure on a real device.
