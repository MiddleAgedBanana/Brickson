# The touch guide says when to lift, as well as when to hold

*2026-12-31. Pull request #171 (`claude/project-thread-2mmzhj`). The
"Correct the app's touch guide" thread, in a cloud session that cannot
build or run the app.*

## What changed and why

Family Setup's guide to Touch Accommodations (Reaching the Screen, and Set
Up Step by Step when touch is chosen) gave one piece of advice for a tap
that does nothing: "hold the finger there a little longer, then lift it".
That is right for Hold Duration. With Tap Assistance on it can be what
loses the tap. Apple's article
[102222](https://support.apple.com/en-us/102222) (April 30, 2026) says:

- "With Tap Assistance, your device responds to a tap when you lift your
  finger within a certain period of time, called the gesture delay. Your
  device can respond to other gestures, like drags, if you wait longer than
  the gesture delay."
- "When used with Hold Duration, the Tap Assistance Gesture Delay timer
  will start immediately after the Hold Duration timer is finished."

So a person who cannot lift quickly could follow the guide, hold longer,
and still not be heard. The guide now says three things more:

1. Tap Assistance uses the first or last place touched "if the finger
   lifts in time".
2. If holding a little longer does nothing either, lift a little sooner.
   This is in the step about turning Touch Accommodations off, because
   someone whose touches have stopped working cannot open the guide to
   look up which setting is on.
3. A paragraph for every day: with Tap Assistance on, lift soon; the +
   button under Tap Assistance Gesture Delay gives more time; with Hold
   Duration on too, hold until its time is up, then lift soon; and a
   circular timer shows that wait when it is longer than 0.3 seconds.

**One more guide had the same kind of fault.** More Accessibility Settings
said that Assistive Access has its own Accessibility Shortcut setting, as
if that settled it. Apple's pages disagree about what it does. The
Assistive Access guide for
[iPhone](https://support.apple.com/guide/assistive-access-iphone/change-settings-dev073880b40/ios)
and
[iPad](https://support.apple.com/guide/assistive-access-ipad/change-settings-dev073880b40/ipados)
says "Turn on Accessibility Shortcut to enable assistive technologies from
within Assistive Access". The user guides'
[iPhone](https://support.apple.com/guide/iphone/quickly-turn-accessibility-features-on-or-off-iph3e2e31a5/ios)
and
[iPad](https://support.apple.com/guide/ipad/quickly-turn-accessibility-features-on-or-off-ipad9a245f9e/ipados)
pages say "you can't use it to turn on other features while Assistive
Access is active". Someone who counts on a triple-click for Switch Control
there could be left without a way in, so the guide now says to turn that
setting on first, then to try it inside Assistive Access before relying on
it.

The choices are in docs/DECISIONS.md, "Setup answers are kept as offered,
never as completed", the 2026-12-31 paragraph.

**A new device check** (docs/DEVICE-CHECKS.md, I1, step 5): the
resting-finger check again, with Tap Assistance on, for each of its two
touch locations, alone and with Hold Duration. No Apple page says whether a
button then speaks when the delay runs out, when the finger lifts, or never,
so the guide says only that such a touch "may not count as a tap".

## What was compared, and left as it is

What every other setup guide says a setting *does* was read against Apple's
current pages: AssistiveTouch, Dwell Control, Voice Control, Switch Control
and its timing, Eye Tracking, Head Tracking, Guided Access, Assistive
Access, Auto-Lock, Low Power Mode, Live Speech (also on Apple Watch),
Personal Voice, Vocal Shortcuts, Listen for Atypical Speech, the Action
button, the Accessibility Shortcut, the side button's click speed, Zoom and
Share Accessibility Settings. Nothing else contradicted them. The Settings
paths were checked on 2026-12-22 and were not checked again.

Apple's iPhone and iPad guides also carry a note under Tap Assistance that
"taps and swipes within the duration are ignored". It repeats Hold
Duration's note and says the opposite of article 102222 and of the same
guides' own Tap Assistance Gesture Delay paragraph, so the guide does not
follow it. The device check would show which is right.

## Commits

- 3e23d2a: the words, their String Catalog keys, the UI test's words, the
  device check and the documents.
- 594fb4b: what Codex found before the pull request opened. The guide says to
  turn on Assistive Access's own Accessibility Shortcut before testing it,
  and the device check waits for each phrase to end and covers both touch
  locations.
- The commit that adds this line: what CodeRabbit found on the pull request.
  The two rows changed in docs/ACCESSIBILITY.md now name the UI test that
  reads their setup text. Documents only.

## Verified

- Apple's pages above, read on 2026-12-31: the article, and the user guides
  for iOS and iPadOS 27, with iOS and iPadOS 26's for Touch Accommodations.
- `testFamilySetupGuidesPassTheAccessibilityAudit` reads six new phrases,
  at least one for each correction. None of the six was anywhere in the app's
  source before the change, so it fails without it. It runs on CI.
- `codex review --base origin/main` on the owner's Mac read 3e23d2a and
  made three findings, all taken but for one phrase: it asked that the
  family keep another way to leave Assistive Access during the test, and
  Apple's guide gives only the triple-click, which Keep Brickson Open
  already explains. It did not run the app.
- In a cloud session on Linux: every string in the two guide files is a key
  in the String Catalog and no key is left over; the catalog keeps Xcode's
  order and style; the repository's Python checks passed, except the
  bridge's own tests, left to CI because nothing they read changed; and
  `python3 scripts/privacy-check.py --outgoing --no-list` found nothing.
  There was no private list there, so the words only that list holds were
  not checked.

## Not verified

- What an iPhone or iPad does with a touch held past the Tap Assistance
  Gesture Delay, and whether a triple-click turns features on inside
  Assistive Access. Both need a real device.
- The words on a screen: nothing was built or run outside GitHub CI.

## Follow-ups

- Device checks I1, step 5, and G4. *(The owner, once there is a working
  iPad and a build on it.)*
- Other rows of docs/ACCESSIBILITY.md whose setup text is in place name only
  a device check, though the same UI test reads some of those guides' words.
  Each needs a look at which words the test holds before it is named.
  *(Whoever next changes those rows.)*
- Guided Access has a Time Limit in Session Settings that ends in a
  full-screen "Time Expired" message over the app until the passcode is
  entered ([111795](https://support.apple.com/en-us/111795)). Brickson's
  guide does not mention it. Nothing it says is wrong, so it was left; a
  few words to leave it off would be worth adding the next time that guide
  changes. *(Whoever next changes it.)*
