# The voice list is read outside Swift concurrency's threads

*2026-12-20. Pull request #155 (`claude/project-thread-1p21jk`). A
Claude project thread in the cloud, which cannot build or run Swift:
everything Swift here is untested until CI's run of this branch and a
Mac check.*

## What changed and why

Nothing a person sees or hears changes.

Brickson reads the list of installed voices at launch and whenever it
may have changed. Since 2026-11-01 the read ran in a `@concurrent`
function, which kept it off the main thread (docs/DECISIONS.md, "The
voice list never holds up launch") but ran it on the small pool of
threads Swift concurrency runs every task on. Inside
`AVSpeechSynthesisVoice.speechVoices()`, Apple's speech framework
fetches the list on an executor of its own and blocks the thread that
asked on a semaphore until it answers. The framework checks for exactly
this, and on every launch the app's log carried its warning:
"[AXCommon] Potential Structural Swift Concurrency Issue:
unsafeForcedSync called from Swift Concurrent context."

The read now runs on a serial Dispatch queue of `SystemVoiceCatalog`'s
own, at user-initiated priority, and resumes the waiting task through
`withCheckedContinuation` (`Brickson/Speech/SpeechSynthesizing.swift`,
`readOnTheVoiceQueue`). The reasons, and why a task executor of the
app's own or a `Thread` was not chosen: docs/DECISIONS.md, "The voice
list never holds up launch", its 2026-12-20 part, and the new row in
"Apple's current frameworks first". The lesson: docs/LESSONS.md, "A
system call that waits never runs inside a task".

What stays the same: nothing waits for the list, launch included; one
read at a time (`SpeechService.refreshVoices()`); a phrase spoken during
a read goes to the synthesizer at once, in the system's voice; the list
is applied on the main actor as it arrives.

## What the evidence shows

Read again for this change from two of the four crashes in
docs/log/2026-12-20-idle-reset-and-launch-crashes.md: `main`'s run of
`5ec638d`
([50579879554](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50579879554),
iPad, part 3) and `fbdf1ff`'s
([48465932966](https://github.com/MiddleAgedBanana/Brickson/actions/runs/48465932966),
iPad, part 2): each crash report, and the app's own log from each
part's result bundle.

- **Shown:** in both crash reports the voice read's thread is one of
  Swift's pool (`com.apple.root.user-initiated-qos.cooperative`),
  waiting in `semaphore_wait_trap`, under
  `OS_dispatch_semaphore.wait(wallTimeout:)`, under the accessibility
  framework's `axUnsafeForcedSync(executorPreference:_:)`, under
  `TextToSpeech`, under `SystemVoiceCatalog.systemVoices()` and
  `readAwayFromTheMainThread`. In `fbdf1ff`'s, another thread, on a
  queue named "Concurrent Executor", was running the speech framework's
  own fetch of the list and sending its request to the voice service:
  the read waits for work on another executor.
- **Shown:** every launch logged the warning: 47 of 47 launches in
  `main`'s part 3 (133 lines) and 30 of 30 in `fbdf1ff`'s part 2 (86
  lines), each from the read's thread, none from the main thread.
- **Not shown:** that the read causes the crashes. The crashing threads
  are Apple's accessibility loaders (`AXCodeLoader` in both), with no
  Brickson frame on them. The read overlaps XCTest connecting to the app
  in most launches, crashed or not: in `main`'s crashing launch XCTest's
  connection came at 05:09:07.76, the warning at 07.98 and the crash at
  about 08.5 (the report's launch time, 05:09:02.99, plus the 5.5
  seconds between its start and exit times; the report itself was
  written at 09.37). So its presence in two of the four crashes says little,
  and the other two had no read running.

So the change is made because it is right on its own: Apple's framework
reports the app's call as a fault, and Apple's Developer Technical
Support says the message "is not just noise", since it warns of Swift's
thread pool running out and so of a deadlock, and is worth worrying
about when the backtrace leads to the app's own code, as Brickson's
does
([Apple Developer Forums, thread 802423](https://developer.apple.com/forums/thread/802423)).
The same answer calls the fix a trade-off, moving the work out by
"heroic measures" or leaving it to Apple, and leans towards leaving it
to Apple; here the move takes one queue and a continuation
(docs/DECISIONS.md, "The voice list never holds up launch").
Whether the crashes stop is shown only by CI's record over the weeks
after it merges.

Apple's documentation, read on 2026-12-20:
[`AVSpeechSynthesisVoice`](https://developer.apple.com/documentation/avfaudio/avspeechsynthesisvoice)
lists the installed voices only with the synchronous `speechVoices()`.
WWDC22, "Visualize and optimize Swift concurrency": "Avoid waiting on
condition variables or semaphores", and move such code "outside of the
concurrency thread pool – for example, by running it on a Dispatch
queue – and bridge it to the concurrency world using continuations."
Apple's [`TaskExecutor`](https://developer.apple.com/documentation/swift/taskexecutor)
is a protocol with no ready-made executor that owns a thread.

## Commits

- `e2cb3e1` Read the voice list on a queue of its own, outside any
  task: the change and its two tests.
- `7db9436` Record why the voice list is read outside Swift
  concurrency: this record, docs/DECISIONS.md (the voice-list entry and
  the frameworks row), docs/LESSONS.md and docs/HANDOFF.md (*Known
  gaps*, the off-main test line and the first step for agents).
- `95ae4cd` Record CI's run of the branch: the warning is gone from
  every launch (*Verified*).
- `b1e7740` Bring in main after #154's merge: a merge commit that
  changes none of this branch's files.
- `cbf6dec` Bring the state line and this record up to date after
  #154's merge: docs/HANDOFF.md's state line, and this record's pull
  request number.
- `ac07a7e` Make the voice-read tests hold the read and end at their
  time limit (*Verified*).
- `29abfb5` Record the Linux and Mac results, and correct what a review
  found: the Linux and Mac results below, and corrections from a review
  before the pull request opened:
  docs/DECISIONS.md and this record quote Apple's forum answer in full,
  docs/LESSONS.md's rule says only what the change shows, and this
  record gives CI's own unit-test count and how the crash time was
  read.
- The commit that adds this line: what a later crash at launch would
  show, corrected in docs/HANDOFF.md and *Follow-ups* after a review of
  the pull request found that the old words claimed more than such a
  crash could show; and the pull request's CI run (*Verified*).

## Verified

- New and changed unit tests in `OffMainThreadCallbackTests`, and what
  would make each fail:
  - `theSystemVoiceListIsReadAwayFromTheMainThreadAndOutsideAnyTask`
    (renamed from `theSystemVoiceListIsReadAwayFromTheMainThread`): its
    stand-in read reports whether it ran on the main thread, inside a
    task (`withUnsafeCurrentTask`) or outside any task. Fails if the
    read runs on the main thread, inside a task (as through the
    `@concurrent` function it replaces), or if the list arrives
    anywhere but the main thread, or never.
  - `aHeldVoiceReadHoldsUpNothing`: its stand-in read says when it has
    started, then waits on a semaphore for at most ten seconds. The test
    waits for that start without blocking the main actor, and only then
    lets the read go, from the main actor. Fails if anything on the main
    actor waits for the read (`readInstalledVoices` itself, a queue's
    `sync`, or the task that awaits the queue): the read then gives up
    before the test can let it go.
  - Both wait for the list through a stream, which a test cancelled at
    its one-minute limit stops waiting on, so a list that never arrives
    fails the test instead of holding the unit-test job to its own
    limit.
  - Their first form, which CI's run of `7db9436` and the Mac run below
    ran, waited through `withCheckedContinuation`, which ignores
    cancellation, so a list that never arrived would have hung the run;
    and the held-read test let the read go before the read could start,
    so it caught only a wait inside `readInstalledVoices` itself. A
    report-only review of the branch before the pull request opened
    found both, and `ac07a7e` rewrote the tests.
- On Linux, with Swift 6.4.2 from swift.org, a package made from this
  branch's own text of `SystemVoiceCatalog`, its protocol,
  `VoiceDescriptor` and the two tests, with a stand-in for AVFoundation
  (which Linux does not have), and the project's settings (Swift 6,
  complete strict concurrency, main-actor default isolation,
  nonisolated async functions running on their caller's actor, inferred
  isolated conformances, warnings as errors):
  - Both forms of the tests compiled with no warning.
  - With this change, both tests' checks of the read passed. The check
    that the list arrives on the main thread cannot run there: on Linux
    even a bare main-actor test reports that it is not on the main
    thread.
  - The faults each test must catch, made one at a time in the
    package's copy of the code:
    - The code before this change: the first test failed (the read ran
      inside a task).
    - The read made to wait in `readInstalledVoices`
      (`voiceQueue.sync`): both failed, after the read's ten seconds.
    - The read made to wait in the task that awaits it, on the main
      actor (`voiceQueue.sync` in place of `readOnTheVoiceQueue`): both
      failed, after ten seconds. The held-read test's first form passed
      it.
    - The list never handed over: both failed at their one-minute limit
      and the run ended. With the first form, the run was still waiting
      when it was stopped at 200 seconds.

- CI's run of `7db9436`, started by hand on the branch before the pull
  request opened
  ([50620082994](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50620082994)),
  passed every job at its first attempt, on CI's iPhone 17 and iPad Pro
  13-inch (M5) simulators with iOS 27.2. The unit tests: CI's own line
  reads "1286 tests ran …: 1272 passed, 0 failed, 1 skipped, 13
  expected failures", the two above among them in their first form
  (below). Counted from the result bundle, with
  `HomeLayoutEngineTests/theStarterLibraryFitsWhereTheTableSays(window:)`,
  a parameterized test with 9 expected-failure cases among its 19,
  counted as an expected failure rather than a pass, that is 1,271
  passed, 14 expected failures and 1 skipped; counted the same way, pull
  request #154's last run (`fbc8912`) had 1,285: 1,270, 14 and 1. The
  renamed test and the new one are the only differences.
- **Apple's warning is gone from every launch in that run:** the app's
  own log in the six UI test parts' result bundles holds 242 launches
  and no "unsafeForcedSync" line, against 133 lines in 47 launches in
  `main`'s iPad part 3 (`5ec638d`). Each launch still logs the voice
  service's answer ("VoiceDBClient"), so the read ran. In iPad part 3
  the list arrived a median 0.9 seconds after the app's first speech
  line (longest 2.7), against 1.3 (longest 3.4) in `main`'s part 3.
- **A Mac run of `95ae4cd`** (2026-12-21), whose app code and tests are
  those of `cbf6dec`, against `main` at `0cf04d1`, with Xcode 27.3 on
  iPad Pro 13-inch (M5) and iPhone 17 simulators with iOS 27.3:
  - Unit tests: 1,286 ran, none failed, 1 was skipped and 13 were
    expected failures, the two above passing in their first form.
    `main` gave the same result for every test, with one test fewer.
  - Apple's warning: none in the branch's 20 launches, 10 on each
    simulator; every one of `main`'s 20 launches logged it (30 lines on
    iPad, 29 on iPhone).
  - A sample of the running app found the read on the queue
    "Brickson.SystemVoiceCatalog", with no frame of Swift's shared pool
    beneath it (on iPad at the second try; the first came before the
    read started). On `main` the read was on Swift's shared pool.
  - Home was fully drawn five seconds after launch, with Yes, No,
    Emergency and Get Attention showing, from both builds.
- **The pull request's CI run of `29abfb5`**
  ([50834312623](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50834312623))
  passed every job at its first attempt, on CI's iPhone 17 and iPad Pro
  13-inch (M5) simulators with iOS 27.2, with no test failing and run
  again. The two tests above passed in their
  form here, among unit-test counts the same as the run of `7db9436`.
  The six UI test parts' 242 launches logged no "unsafeForcedSync"
  line, and each logged the voice service's answer.

## Not verified

- That the crashes stop (*What the evidence shows*).
- A device with VoiceOver, Switch Control or Voice Control on.
- `AVSpeechSynthesisVoice(identifier:)`, which
  `SystemVoiceCatalog.voiceIsAvailable` and `SystemSpeechSynthesizer`
  call, may wait in the same way: Apple's forum answer reproduces the
  warning with `AVSpeechSynthesisVoice(language:)` inside a task.
  Brickson calls it on the main thread from a control's action, outside
  any task, and no launch's log has the warning from the main thread. A
  call from inside a task would bring it back (docs/LESSONS.md).

## Follow-ups

- **Watch CI for another crash at launch inside Apple's accessibility
  code** over the weeks after this merges. One after it shows only
  that moving the read did not prevent the crashes, not that the read
  plays no part; its crash report then goes to Apple through Feedback
  Assistant, with this record's evidence. *(CI reliability work; the
  report is the owner's to send)*
- **The same claim in an earlier record:**
  docs/log/2026-12-20-idle-reset-and-launch-crashes.md, *Follow-ups*,
  says a crash after this change "means the read was not the cause".
  That claims more than such a crash could show, as a review of this
  pull request found; the item above and docs/HANDOFF.md, *Known gaps*,
  say what it would show. Proposed fix: the same words in that record.
  *(CI reliability work, with the item above)*
- **On a real device, once one is available:** launches with VoiceOver,
  Switch Control and Voice Control on, reading the device's log for
  the warning and for a crash. *(the owner, with docs/DEVICE-CHECKS.md)*
