# Settings' idle reset in slow UI tests, and four launch crashes inside Apple's accessibility code

*2026-12-20. Pull request #154 (`claude/project-thread-41xkzq`). A
Claude project thread in the cloud, which cannot build or run Swift:
everything Swift here is untested until CI's run of this branch.*

## What changed and why

`main`'s first CI run after pull request #144 merged (`5ec638d`,
[run 50579879554](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50579879554))
failed in two places, for two unrelated reasons. Neither is something a
person using Brickson does wrong, and nothing here changes what a person
sees or hears.

**1. Settings' idle reset fired part way through slow UI tests.** On CI,
three tests failed the same way in two days: Settings went back to its
first screen 90 seconds after the test last touched it, as it is built
to do for a person who walks away ("Settings resets when idle and never
closes"), and the test then looked for controls on the wrong screen.
The tests were slow, not the app: one look at the app took up to 30
seconds on a loaded runner, and one test read the list 45 times in a
row (*The three failures*).

- Tests slower than the 3-second test limits now launch with idle
  limits of a day: `--long-timeouts`, `AppTimeouts.long`, chosen with
  `idleLimits: .long` in `launchedApp` (docs/DECISIONS.md, "Tests",
  2026-12-20). Every launch that asked for the real limits
  (`shortTimeouts: false`, and `SettingsTests`' `openSettings` by
  default) uses them now, but one.
- The test of the idle reset itself keeps the 3-second limit, and one
  quick test, `SettingsTests.testThePrivacyPolicyIsInsideTheApp`, keeps
  the real limits, so one UI test still runs Settings exactly as it
  ships (docs/LESSONS.md, "Machine load causes false failures").
- Settings' reset stays 90 seconds for people. Launch arguments are read
  only in debug builds (`LaunchOptions.readsLaunchArguments`), so no
  build a person installs can have the long limits.
- `LibraryTests.testLongListsShowAPageAtATime` loses the held drag
  #144 added between two audits (`scrollAsUse`) to count as use: the
  long limits make it unneeded, and it changed what the test does. This
  reverses #144's choice, for the reason in docs/DECISIONS.md.
- `keepThePagesPlaceAsTheTextSizeChanges`, in the same test, reads the
  list's bottom edge once instead of once per row: 45 looks at the app
  became one, about a minute less on the failing run.

`UITestIdleLimits` (`.short`, `.real`, `.long`) replaces the old
true-or-false `shortTimeouts`, and `LaunchOptions.timeouts` replaces
`usesShortTimeouts`. Given both `--short-timeouts` and
`--long-timeouts`, the short limits win, in either order.

**2. The app crashed 5.5 to 8.1 seconds after launch, four times since
2026-12-08, inside Apple's own accessibility code.** `main`'s iPad part
3 was one of them. Nothing in this pull request changes the app's code
for it: the evidence does not show the app at fault, and the one change
the evidence points to needs a Mac check first. Everything found, and what
that check must show, is below (*The four launch crashes*) so the next
piece of work can start from it. `docs/HANDOFF.md`, *Known gaps*, has
one entry that points here.

**3. Three corrections #144's record still needed** (listed in its pull
request under "Found after the last push"):

- `log/2026-12-09-backup-resource-budget.md` said the Restore and
  recovery questions' audits had run only on CI's run of `07e401e`,
  that the scroll between the Move question's audits had not run, and
  that UI test part 2 took 70 of its 90 minutes on the iPhone. Those
  audits passed again on `96ba297` and `4f5421e`, the scroll passed on
  `4f5421e`, and part 2 took 61.8 minutes on `96ba297` and 66.7 on
  `4f5421e`. Corrected in place, as `log/README.md` allows for a
  mistake in a merged entry. Part 2's 71.8 minutes on `main`'s run of
  the merge came after #144 merged, so it is recorded here
  (*Follow-ups*), not there.
- The comment on `BackupExportImportTests`'s
  `aPartRefusedForTheLibraryIsAddedOnceAnotherPartChangesIt` named code
  its test does not run. It now says the test runs only the restore
  planner and names the test that checks the part question
  (`RestoreChoiceRowTests.aSaveOffersAgainOnlyAPartAnotherAddCanLift`).
- `docs/HANDOFF.md`'s line on issue #149 said the issue was closed and
  lacked its second sample. It was reopened on 2026-12-20 with the
  second sample on it.

The decision index passed its 15,360-byte limit with the "Tests" line's
new words, so the line of "Minimum iOS, iPhone and iPad" (2026-10-10),
one of the earliest decisions still in it and one `AGENTS.md` already
names, moved to `docs/DECISIONS-INDEX-ARCHIVE.md`, under the same group
(docs/DECISIONS.md, "When the index reaches its limit").

## What was found

### The three failures

| | pull request #144, `96ba297` | `main`, `5ec638d` | pull request #153, `b6f2a78` |
|---|---|---|---|
| run | [50549652750](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50549652750) | [50579879554](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50579879554) | [50580794332](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50580794332) |
| job | UI tests on iPad, part 2 | UI tests on iPad, part 2 | UI tests on iPhone, part 1 |
| test | `LibraryTests.testLongListsShowAPageAtATime` | the same | `HomeSizesTests.testHomeIsLargestUntilAnsweredAndTouchsOnceTouchIsChosen` |
| the slow stretch | two audits with nothing used between them | 45 looks at the list, one per row (77 s), then a capture, a check and an audit | 17 s to see Step 1, then 66 s waiting for the previous screen's row to go |
| what it found | no control to drag | the list's rows "gone after Apple's Dynamic Type check" | "the first step does not say what the answers do", then no Touch button |

How each was read from its result bundle:

- **`96ba297`:** in #144's record (*CI on `96ba297`*): the screen
  recording shows Settings' first screen 3 seconds after the Move
  question, and the next drag found nothing.
- **`5ec638d` (times UTC, 2026-12-20):** the last held drag ended at
  about 04:49:54.6. From 04:49:58 to 04:51:15 the test read which rows
  were on screen, with 45 "Find the ScrollView" looks; the capture came
  at 04:51:16 and the check that nothing was speaking ran from 04:51:17
  to 04:51:26. 90 seconds after the drag was 04:51:24.6. Apple's
  Dynamic Type audit then ran on Settings' first screen until about
  04:51:56, when the test found its rows gone; the accessibility
  hierarchy attached to the failure shows the navigation bar
  "Settings", Settings' first screen. The looks came from
  `list.frame.maxY`, read inside the filter that picks the rows on
  screen, once for each row.
- **`b6f2a78` (times UTC, 2026-12-20):** the tap on Set Up Step by Step
  ended at 05:40:13.1. Checking that "Step 1 of 6" was showing took 17.2
  seconds, and waiting for Set Up Step by Step's row to leave took 66
  (two looks of 30 seconds and one of 6; the wait's own limit is 60).
  The test captured the screen and checked that nothing was speaking,
  and at 05:41:43.6, 90 seconds after the tap, the step's text was
  gone; the tap on Touch at 05:41:46.6 found no button. The
  accessibility hierarchy attached to that failure shows Settings'
  first screen: its navigation bar "Settings" and its Family Setup
  row.

Why now: CI's waits are scaled by 3 since 2026-11-17, so a single wait
may last 90 seconds there, the same as the idle limit, and the runners'
three cores are often fully busy (`simulator-load-*.txt` in each job's
results). A test that sits in Settings for a minute and a half
without touching it was always one slow stretch from this failure.

### The four launch crashes

| date (UTC) | run | commit | job | test | crashing thread | after launch |
|---|---|---|---|---|---|---|
| 2026-12-08 12:01 | [48042341487](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48042341487) | `da4796a` (#141) | iPhone, part 2 | `LibraryTests.testTheLibrarysScreensPassTheAuditInDark` | `AXBinaryMonitorQueue`: `EXC_BAD_ACCESS (SIGBUS)` in `-[NSTaggedPointerString hash]` under `-[AXBinaryMonitor _loadedImagePathsMatchingName:]` | 8.1 s |
| 2026-12-10 04:03 | [48465932966](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48465932966) | `fbdf1ff` | iPad, part 2 | `KeyboardProbeTests.testLandscapeAtLargestTextSize` | `AXCodeLoader`: `SIGSEGV` at address `0x10` in `strlen`, under `__CFFullMethodName` and `-[AXCodeLoader _associateAccessibilityCodeItemWithLoadedCodeItem:]` | 6.7 s |
| 2026-12-20 00:17 | [50554026594, attempt 1](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50554026594/attempts/1) | `30636f3` (#153) | iPad, part 1 | `SettingsTests.testSettingsOpensOnTheWayBackAndFamilySetup` | a thread with no frames: `SIGSEGV` at address 0, while XCTest's automation support was loading through `-[NSBundleAccessibility loadAndReturnError:]` | 8.0 s |
| 2026-12-20 05:09 | [50579879554](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50579879554) | `5ec638d` (`main`) | iPad, part 3 | `LaunchTests.testTheAppearanceSettingTakesEffect` | `AXCodeLoader`: `EXC_BREAKPOINT` in `_os_unfair_lock_unowned_abort` (a lock released by a thread that does not own it) | 5.5 s |

**Shown by the crash reports:**

- All four crashed on the queues Apple's accessibility support uses to
  load its code into an app (`AXCodeLoader`, `AXBinaryMonitor`,
  `NSBundleAccessibility`), within 5.5 to 8.1 seconds of a launch. A
  UI test turns that support on, as XCTest drives the app through
  accessibility.
- Each shows signs of memory corruption or a race: a bad address, a
  null call, or a lock released by the wrong thread.
- No frame of Brickson's is on any crashing thread.
- In two of the four (2026-12-10 and `main`'s), Brickson's launch read
  of the installed voices was on another thread at that moment, waiting
  inside Apple's speech framework (`TextToSpeech`'s
  `axUnsafeForcedSync`), and on `main`'s another thread was decoding
  the speech service's reply. In the other two the read was not on any
  thread.
- On every launch, crashed or not, the app's log has Apple's own
  warning from that read's thread: "[AXCommon] Potential Structural
  Swift Concurrency Issue: unsafeForcedSync called from Swift
  Concurrent context." Every launch also logs "[VoiceDBClient] Error
  fetching voices: DecodingError.dataCorrupted ... Using fallback
  voices", from the simulator's voice service.
- The runner's macOS image was the same on 2026-12-07 and 2026-12-08
  (Xcode 27.2, iOS 27.2 simulators), so the first crash did not follow
  an image change. At `main`'s crash the runner's load was 83 to 85 on
  3 cores.
- None appears in the failed UI test runs read from 2026-11-20 to
  2026-12-07.

**Where the blocking read is.** `SpeechService.refreshVoices()`
(`Brickson/Speech/SpeechService.swift`) starts one read at a time
through `startVoiceRead()`, from the `SystemVoiceCatalog` that
`Brickson/App/AppAudio.swift` creates. In
`Brickson/Speech/SpeechSynthesizing.swift`,
`SystemVoiceCatalog.readInstalledVoices(then:)` starts a `Task` that
awaits `readAwayFromTheMainThread`, which is `@concurrent`, so the read
runs on Swift's shared pool of concurrency threads, and
`systemVoices()` calls `AVSpeechSynthesisVoice.speechVoices()` there.
That call blocks its thread until the voice service answers (more than
a minute on a just-started simulator; docs/DECISIONS.md, "The voice list
never holds up launch"), and inside it Apple's framework waits
synchronously, which is what its warning names. Swift's pool has as many
threads as the device has cores, so a blocked pool thread is one fewer
for everything else in the app.

**Not shown:** that the voice read causes the crash. Two crashes had no
voice read running, and nothing in the reports ties the read to the
corrupted memory. **Not ruled out:** the read's share in the race; the
machine's load; a bug in iOS 27.2's accessibility loading. What is
certain is that the read blocks a Swift concurrency thread with a call
Apple warns about, and that is worth fixing on its own.

**Who could meet it.** Apple does not document when this loading code
runs, and this record found no page that says. On a simulator it runs
when XCTest reads the app through accessibility, which is how
VoiceOver, Switch Control and Voice Control reach an app on a device,
and the people Brickson is for use them. So it may be within a
person's reach; no device has shown it. On CI it came 4 times in 12
days, while each CI run launches the app well over a hundred times,
on machines whose three cores are often fully busy.

## Commits

- `4c79839` Give slow UI tests idle limits they cannot outlast.
- `4bab03d` Correct what #144's record and one test comment got wrong.
- `73b551d` Record the idle-reset failures and the launch crashes:
  this record, `docs/HANDOFF.md` (*Known gaps*, the state line, the
  open pull requests, and the first step for agents), the decision in
  docs/DECISIONS.md, "Tests", its index line, the moved index line,
  and docs/LESSONS.md, "Machine load causes false failures".
- `fbc8912` Correct the record after a check of the branch:
  corrections to this record and to the new *Known gaps* entry before
  the pull request opened (the corrections' wording, the evidence for
  `b6f2a78`, the checks' result, and what is known about when Apple's
  accessibility code runs).
- `fe819c0` Answer the first reviews of the idle-limit change: the
  answers to the first reviews of the pull request (*Reviews on the
  pull request*).
- The commit that adds this line: CI's result on `fbc8912`
  (*Verified*) and part 2's time on it (*Follow-ups*).

## Verified

- The Python checks in AGENTS.md, *Build and test*, passed in this
  cloud thread, but for three subtests of
  `test-agent-bridge.py`'s
  `test_a_codex_job_runs_a_clean_copy_of_the_guard`: they check that a
  file is read-only with `os.access`, which is always true for the
  root user this container runs as, and the test passes as an
  unprivileged user. This pull request changes nothing in `scripts/`;
  CI's "Script checks" job runs the whole suite. The privacy check ran
  with `--no-list` (there is no private list here), so it does not
  count as a pass.
- The causes above were read from each run's result bundle: its
  activity log, screen recording, attached accessibility hierarchy,
  the app's own log and its crash report, with the timings measured
  between their timestamps.
- New and changed unit tests, and what would make each fail:
  `LaunchOptionsTests.longLimitsOnlyWhenATestAsks` fails if
  `--long-timeouts` is not read, gives limits shorter than a day, wins
  over `--short-timeouts`, or is accepted with a value;
  `LaunchArgumentsTests.everyUITestIdleLimitReachesTheApp` fails if a
  test's choice of `.short`, `.real` or `.long` does not reach the app
  as that limit.
- CI's run of `fbc8912`
  ([50596145306](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50596145306))
  passed every job at its first attempt, on CI's iPhone 17 and iPad Pro
  13-inch (M5) simulators with iOS 27.2. The unit tests: 1,285 ran,
  the two new ones among them; 1,271 passed, 1 was skipped and 13 were
  expected failures, as on `main`'s run of `5ec638d` with its 1,283.
  Each UI test part skipped the same tests as on that run.
  `LibraryTests.testLongListsShowAPageAtATime` passed on both
  families without the held drag: 351.6 seconds on the iPad, and 673.9
  on the iPhone against 743.8 on `main`'s run. The idle-reset test
  (3-second limits) and the privacy policy test (the real limits)
  passed on both.

## Not verified

- Nothing Swift was built or run here; CI is this branch's only build
  (*Verified*). The push that answers the reviews changes only
  documents, and its CI result is in the pull request's conversation.
- That no other UI test sits in Settings for over 90 seconds with the
  real limits. Every launch that asked for the real limits was moved to
  the long ones, except the privacy policy test, which uses Settings
  for a few seconds; tests on the 3-second limits were already built
  for them.
- Anything about the crashes beyond the reports: no Mac or device ran
  the app for this record.

## Reviews on the pull request

- Codex reviewed `fbc8912`, code and security, with no findings.
- Copilot was asked once, on opening, and answered that it could not
  review for lack of remaining quota; it is not asked again this month
  (AGENTS.md, *Build and test*). Greptile's check said the free review
  credits for this billing period were used up, so it did not review.
- CodeRabbit, asked once, found nothing to act on.
- cubic found two things:
  - That this pull request edits
    `log/2026-12-09-backup-resource-budget.md`, an entry whose pull
    request has merged. Taken in part. `log/README.md` lets a merged
    entry's mistakes be corrected and asks for later changes in a new
    file. The three lines were untrue when #144 merged, as its own pull
    request said under "Found after the last push", so they stay
    corrected there. Part 2's time on `main`'s run of the merge came
    after the merge, so it was taken out of that entry and is recorded
    only here.
  - That "The commit that adds this record" is not the wording other
    records use. Taken: *Commits* names each commit by its hash once
    a later commit can, and the line for the newest uses "The commit
    that adds this line".

## Follow-ups

- **Move the voice read off Swift's concurrency threads, with a Mac
  check** (the next piece of work, first once `main` is green):
  - Before writing code, look up Apple's API again
    (`AVSpeechSynthesisVoice` on developer.apple.com, `.md`). On
    2026-12-20 its documentation shows only the synchronous
    `speechVoices()`; an asynchronous way, if one has come, is the
    answer.
  - If none, the read needs a thread of its own outside Swift's pool.
    A Dispatch queue or a `Thread` is a legacy framework here and needs
    its row in docs/DECISIONS.md, "Apple's current frameworks first";
    weigh first a task executor of the app's own (Swift's
    `TaskExecutor`), which still needs a thread beneath it. Keep "The
    voice list never holds up launch" whole: one read at a time, nothing
    waits for it, phrases spoken before it answers use the system voice,
    and `OffMainThreadCallbackTests` keeps its place.
  - What a Mac check must show: Apple's "unsafeForcedSync called from
    Swift Concurrent context" warning gone from a launch's log on an
    iPad and an iPhone simulator; Home drawing before the read answers
    on a just-started simulator, as now; a phrase spoken during the
    read; the unit and UI tests green. A crash seen 4 times in 12 days
    of CI runs cannot be shown gone on one Mac: CI's record
    over the following weeks is the evidence, and a crash after the
    change means the read was not the cause.
  - On a real device, once the Team ID allows device builds: launches
    with VoiceOver, Switch Control and Voice Control on
    (docs/DEVICE-CHECKS.md).
- **UI test part 2 on CI's iPhone is near its 90-minute limit:** 61.8
  and 66.7 minutes on #144's last two runs, 71.8 on `main`'s run of the
  merge, 62.0 on #153's run of `b6f2a78` and 74.3 on this pull request's
  run of `fbc8912`. On that run the long-list test took 70 seconds less
  than on `main`'s, but the part's tests took 5.4 minutes more in all,
  under a heavier load (a mean of 90.8 against 73.0 in
  `simulator-load-iphone-part2.txt`); the largest increases were in
  tests this pull request changes only by their idle limits, a change
  that can only stop Settings going back part way: the recovery and
  restore tests at the largest text in dark (135 and 88 seconds) and the
  rest board of eight's audit (95). Spreading `LibraryTests` over more
  parts (`scripts/ui-test-parts.py`) or a faster way back between its
  screens would give room. *(the next thread on CI)*
- **Lines in the app's log not yet traced**, each to check before
  blaming the machine: CoreText's "Client requested name
  '.SFUI-Semibold', it will get TimesNewRomanPSMT", 40 to 46 times a
  launch (no font is asked for by name in the app's code); a warning
  that a method "can lead to UI unresponsiveness if called on the main
  thread. Consider using the asynchronous activate/deactivate API",
  likely the audio session's `setActive`, which the app calls on the
  main thread; and the simulator voice service's decoding error above.
  *(the next thread on CI)*
