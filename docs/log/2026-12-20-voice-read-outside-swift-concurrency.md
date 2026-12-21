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
  about 08.5. So its presence in two of the four crashes says little,
  and the other two had no read running.

So the change is made because it is right on its own: Apple's framework
reports the app's call as a fault, and Apple's Developer Technical
Support says the message "is not just noise" when the call comes from
the app's own code
([Apple Developer Forums, thread 802423](https://developer.apple.com/forums/thread/802423)).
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
- The commit that adds this line: docs/HANDOFF.md's state line, and
  this record's pull request number.

## Verified

- New and changed unit tests in `OffMainThreadCallbackTests`, and what
  would make each fail:
  - `theSystemVoiceListIsReadAwayFromTheMainThreadAndOutsideAnyTask`
    (renamed from `theSystemVoiceListIsReadAwayFromTheMainThread`): its
    stand-in read reports whether it ran on the main thread, inside a
    task (`withUnsafeCurrentTask`) or outside any task. Fails if the
    read runs on the main thread, inside a task (as through the
    `@concurrent` function it replaces), or if the list arrives
    anywhere but the main thread.
  - `aHeldVoiceReadHoldsUpNothing`: its stand-in read waits on a
    semaphore that the test releases only after `readInstalledVoices`
    has returned, for at most ten seconds. Fails if the caller waits for
    the read, on its own thread or through a queue's `sync`: the read
    then gives up first.
- On Linux, with Swift 6.4.2 from swift.org, a package made from this
  branch's own text of `SystemVoiceCatalog`, its protocol,
  `VoiceDescriptor` and the two tests, with a stand-in for AVFoundation
  (which Linux does not have), and the project's settings (Swift 6,
  complete strict concurrency, main-actor default isolation,
  nonisolated async functions running on their caller's actor, inferred
  isolated conformances, warnings as errors):
  - It compiled with no warning.
  - Both tests' checks of the read passed, three runs of three. The
    check that the list arrives on the main thread cannot run there:
    on Linux even a bare main-actor test reports that it is not on the
    main thread.
  - With the code before this change, the first test failed (the read
    ran inside a task). With the read made to wait in the caller
    (`voiceQueue.sync`), both failed. With the read run in a task on
    the main actor, the first failed.

- CI's run of `7db9436`, started by hand on the branch before the pull
  request opened
  ([50620082994](https://github.com/MiddleAgedBanana/Brickson/actions/runs/50620082994)),
  passed every job at its first attempt, on CI's iPhone 17 and iPad Pro
  13-inch (M5) simulators with iOS 27.2. The unit tests: 1,286 ran, the two above
  among them; 1,271 passed, 14 had expected failures (a parameterized
  test with some expected-failure cases counted once) and 1 was skipped.
  Counted the same way, pull request #154's last run (`fbc8912`) had
  1,285: 1,270, 14 and 1; the renamed test and the new one are the only
  differences.
- **Apple's warning is gone from every launch in that run:** the app's
  own log in the six UI test parts' result bundles holds 242 launches
  and no "unsafeForcedSync" line, against 133 lines in 47 launches in
  `main`'s iPad part 3 (`5ec638d`). Each launch still logs the voice
  service's answer ("VoiceDBClient"), so the read ran. In iPad part 3
  the list arrived a median 0.9 seconds after the app's first speech
  line (longest 2.7), against 1.3 (longest 3.4) in `main`'s part 3.

## Not verified

- A launch on a Mac outside CI: the Mac check had not reported when
  the pull request opened.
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
  code** over the weeks after this merges. One after it means the read
  was not the cause; its crash report then goes to Apple through
  Feedback Assistant, with this record's evidence. *(CI reliability
  work; the report is the owner's to send)*
- **On a real device, once one is available:** launches with VoiceOver,
  Switch Control and Voice Control on, reading the device's log for
  the warning and for a crash. *(the owner, with docs/DEVICE-CHECKS.md)*
