# A device check for a finger that rests on a button, and small corrections

*2026-12-25. Pull request #166 (`claude/wording-and-rest-check`). A Claude
project thread in the cloud. Documents only: the app, its tests and the
scripts are unchanged.*

## What changed and why

**A new device check** (docs/DEVICE-CHECKS.md, I1, step 4): a finger lands
on a button and rests there for 10 seconds before it lifts, with Touch
Accommodations off and then with its Hold Duration on. A weak hand can
reach a button and then not lift away quickly, and what Brickson does
then was not written down or tested anywhere:

- Apple's page on SwiftUI's
  [Button](https://developer.apple.com/documentation/swiftui/button)
  says that the person "taps the button", and UIKit's
  [touchUpInside](https://developer.apple.com/documentation/uikit/uicontrol/event/touchupinside)
  is "a touch-up event in the control where the finger is inside the
  bounds of the control". Of Hold Duration, the
  [iPhone User Guide](https://support.apple.com/guide/iphone/adjust-how-iphone-responds-to-your-touch-iph77bcdd132/ios)
  says that "taps and swipes within the duration are ignored". None of
  the three says what a long rest does.
- On simulators a standard Button speaks when the finger lifts
  (docs/DECISIONS.md, "Why a drag spoke"), and does so after a still
  press of up to 1.5 seconds
  ([`2026-10-23-large-content-and-iphone-duo.md`](2026-10-23-large-content-and-iphone-duo.md)).
  Nothing longer was measured.
- The other checks with ten seconds in them are about a look or a
  pointer that rests, not a finger.

So the check also asks whether anything on the screen tells the person
that lifting is what speaks.

**A second new check** (S2, step 6), left over from pull request #162: a
call stops Get Attention, a phrase is spoken, and a second call cuts that
off. `AlarmWarningOrderTests` holds the order; no real calls had been
asked for.

Two older steps could have failed an app that works, for the same reasons
(see *Verified*), and now say so: I1's step 1 asked for a half-second
press with Hold Duration on, and S2's step 2 expected "Stopped — Again"
while typing too.

**Corrections**, found while #161 and #162 were checked and kept out of
them because none changes a conclusion:

- docs/DECISIONS.md, "Get Attention and Stop on Home": a speaker's low
  volume that counts as new leads the alarm's warning without a break
  from the next phrase on, not only after each phrase. And a new screen
  that shows the line has to use the shared initialiser; nothing makes it
  do so.
- [`2026-12-24-newer-sound-problem-leads.md`](2026-12-24-newer-sound-problem-leads.md)
  said that the screens "cannot come to disagree". That holds for Home
  and Settings, the two there are.
- [`2026-12-24-ci-headroom.md`](2026-12-24-ci-headroom.md), two numbers.
  The iPad's shortest `LibraryTests` time since #144 is 19.9 minutes. The
  16.0 it gave was another run, which took 23.1: its one failed test, 7.1
  minutes, had been left out. And "within 0.02 seconds every time" was
  true of the five checks in its table, not of the whole job.

docs/HANDOFF.md also says now that checks on an iPad wait for a working
one.

## Commits

- c9ddcbf: the two new device checks and the steps corrected beside them,
  their rows in docs/HANDOFF.md, the wording corrections and this record.
- The commit that adds this line: what CodeRabbit and cubic found. S2's
  second step now says how a phrase cut off while typing comes back, and
  *Verified* says where its checks ran.

## Verified

- In a cloud session on Linux, which cannot build the app:
  `python3 scripts/test-docs.py` (84 tests, every cited title and link)
  passed, and `python3 scripts/privacy-check.py --outgoing --no-list`
  found nothing. There was no private list there, so the words only that
  list holds were not checked.
- A second reader tried to refute the change and found what the first
  draft got wrong: with Hold Duration on, a quick tap at the end would
  have failed an app that works; and a phrase cut off while typing shows
  "Stopped: Phrases", so the two calls now start from Home's phrases.
- The minutes come from GitHub's own results: runs 50940070379 (19.9) and
  50579879554 (16.0 and 7.1), and 51662226551 for the drawings.
- Read against the code: `SpeechInterruptionStatus.recordSpeechAttempt`
  clears the cut-off phrase when Again starts, so "Alert stopped" is back
  then, not when the phrase ends.
- Apple's pages were looked up on 2026-12-25: SwiftUI's Button and
  `TapGesture`, UIKit's `UIButton`, `touchUpInside` and `UIControl`, the
  Human Interface Guidelines' Gestures and Buttons pages, and the iPhone
  User Guide's page on Touch Accommodations.

## Not verified

- Neither check has been run. Both need a real device and a build on it,
  which waits for the Team ID, and an iPad check for a working iPad.
- What a long rest does with Tap Assistance on. Apple says that a tap
  then counts when the finger lifts "within a certain period of time", so
  a long rest may say nothing. The new check keeps it off.

## Follow-ups

- Two comments in code say the same too strongly, and wait for the next
  change to their files, since a change to them alone would make this a
  code change: "cannot come to show different problems" in
  `Brickson/Speech/AudioSafetyPolicy.swift`, true of the two screens
  there are; and "17 to 27 minutes" in `scripts/ui-test-parts.py`, an
  estimate, where three runs took about 16 to 23. *(Whoever next changes
  either file.)*
- The two device checks. *(The owner.)*
