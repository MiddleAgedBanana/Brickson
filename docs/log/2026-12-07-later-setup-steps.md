# Held-look chains through setup's later steps

*2026-12-07. Pull request #139 (`claude/project-thread-tljgg9`). A cloud
thread, which cannot build or run the app; CI is its build.*

## What changed and why

Set Up Step by Step has six steps, and Next sits in the same place on
every one. The chain engine followed only the first two, so a look held
on the second step's Next walked into the voice step, the step that
turns on what was chosen, the step about keeping Brickson open and the
summary without being scored, although the voice step changes how
Brickson speaks and the next one can leave Brickson for the Settings
app. The chains now follow all four, for each way the steps open, in
the unit model (`LaterSetupStepsChainsTests`) and on the frames the app
draws on CI's iPad and iPhone (`SettingsOnHomeTests`), with Eye
Tracking alone and Head Tracking alone chosen too
(`testTheLaterStepsWithEyeOrHeadTrackingChosen`), since the step that
turns on what was chosen shows only the ways chosen.

On CI's frames they found three hazards, each through the bar: a look
held on the second step's Next meets a speed or a voice on the voice
step; one held on the voice step's Next meets Open Dwell Control
Settings; and one held on the summary's Done meets the check-in card's
rows in Family Setup. Each fix moves controls on screens whose places
wait for the new design, so they are recorded as open, not accepted
and not placed: each stays on ROADMAP Q2 until a placement removes it
or the owner accepts it (docs/DECISIONS.md, "The later setup steps,
reached with a held look"). They are named narrowly
(`SettingsChains.OpenHazard`), reported by the UI tests without
failing, and pinned as a strict known issue on the frames CI measured
on the iPhone at the default size (the iPad's are reported, not
pinned). Every other hazard still fails. The owner decides, by merging
or asking otherwise, whether they wait for the new design or are moved
now; the release gate (ROADMAP, *Release gate*, and Q2) now counts ten
open hazards, docs/ACCESSIBILITY.md's Eye Tracking and Dwell row says
which screens are scored, and the website's accessibility page names
the three in its known limits, in plain words.

The same run showed a false alarm in the model: once the check-in was
answered, Back from Family Setup led to a first screen whose row showed
the card again. It now leads to one whose row reopens Family Setup
without the card, as the app does, and chains end there.

## Commits

- `b3c32e4` Follow held-look chains through setup's later steps
- `5be1c1d` Score the later setup steps with Eye or Head Tracking chosen
- `b4f4ba7` Record the later steps' three held-look hazards as open
- `d9ab0d2` Record the later setup steps' held-look chains (this record and the documents it changes)
- `ec6b3d7` Name only the speeds and voices met under Next as open
- `2901c9e` Say what the Linux runs covered in the record
- `32723a9` Read the named open hazards without nested closures
- `514eb80` Say the three later-step hazards are open, not accepted (review round 1)
- Name the three in the website's known limits (this commit: review round 2)

## Verified

- The pure-Swift chain tests built and passed with warnings as errors on
  a Linux Swift 6.4.3 toolchain in the cloud session, the strict known
  issues as recorded: at `b4f4ba7`, `ChainEngineTests`,
  `HomeChainsTests`, `SettingsChainsTests`, `LaterSetupStepsChainsTests`,
  `HomeLayoutEngineTests` and `SettingsRowPlaceTests` (115 tests); at
  `ec6b3d7`, `SettingsChainsTests`, `LaterSetupStepsChainsTests`,
  `VoiceSettingsChainsTests`, `SetupChoicesPlaceTests`,
  `SettingsReservedRegionChainTests`, `ProfileChoiceTests`,
  `LateStageProfileTests` and `LibraryChainsTests` (73 tests, with
  Settings' SwiftUI-only metrics copied into the scratch package). The model on the frames CI measured on the iPhone finds
  exactly the five chains named in the pin. A change that would fail
  each new test: Family Setup's Back after the check-in leading to the
  plain first screen again
  (`onceTheCheckInIsAnsweredFamilySetupReopensWithoutTheCard`); the map
  or the engine no longer finding one of the three on those frames, or
  finding another (`theHazardsRecordedAsOpenAreFoundOnTheFramesCIMeasured`);
  `OpenHazard` naming a hazard met any other way, or a Personal Voice
  button met under Next (`noOtherHazardIsNamedAsOpen`).
- CI's run 47797760510 on `5be1c1d` (workflow dispatch, before this
  pull request opened): unit tests green; `SettingsOnHomeTests` failed
  on the iPhone 17 and the 13-inch iPad exactly on the three hazards and
  the model's false alarm, which is how they were found. Its iPhone part
  2 got no runner and was cancelled; it holds no Settings test.
- The UI test's new helper was type-checked on Linux beside the chain
  code; the UI tests themselves build only on CI.
- The documentation, hook, privacy and forbidden-code checks pass.

## Not verified

- Anything on a device: where a pointer rests after an activation,
  whether a pointer can rest on a control drawn under the bar (80% of
  normal speed on the iPhone lies there), and how Snap to Item picks
  (docs/HANDOFF.md, "Checks that need a real device").
- The UI tests at this pull request's head until its CI run passes.
- Family Setup reopened once the check-in was answered (not read), the
  later steps scrolled, and the step that turns on what was chosen with
  other ways chosen or at larger text sizes with Eye or Head Tracking.

## Follow-ups

- The pull request that places the later steps for the new design
  removes `SettingsChains.OpenHazard` and the strict known issue, so any
  of the three still there fails. With Head Tracking alone, the link to
  Dwell Control may be met once the voice step is placed, since a speed
  is met first today. *(the new design's build)*
