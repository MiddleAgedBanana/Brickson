# The setup guides' Settings paths, checked again

*2026-12-22. Pull request #157 (`claude/project-thread-5m1gu1`). The
"Re-check the setup guides' Settings paths" thread, in a cloud session
that cannot build or run the app.*

## What changed and why

Family Setup's guides tell a family where, in Apple's Settings app, to
turn on the features a person may depend on: Switch Control, Eye
Tracking, Guided Access and others. A wrong step can stop a family
turning on the one input method the person can still use. The guides were
last checked on 2026-10-23, and iOS 27.2, 27.2.1, 27.3 and 27.3.1 came out
since, so every Settings path, name and step in the app, the website and
the current documents (63 statements) was checked against Apple's
published guides again.

**No path the guides wrote out led to a wrong screen**, by Apple's pages
for iOS and iPadOS 26 and 27. Two ended in a switch's name as if it were a
screen (Allow Apps to Request to Use, and Dwell Control, both below), and
one line without a path, "on the same screen" in Guided Access, pointed to
the wrong one. Four places left out a step or a choice Apple describes, or
named one Apple does not (docs/DECISIONS.md, "Setup answers are kept as offered,
never as completed", the 2026-12-22 paragraph):

- **Voice Control** (Reaching the Screen, and Set Up Step by Step). The
  guide said "Turn on Voice Control". The first time, Apple's guides have
  the family join Wi-Fi, choose Set Up Voice Control and wait for a file
  to download; it is not on until then. The guide says so now, and still
  fits a device where it is set up already.
- **Guided Access** (Keep Brickson Open). A triple-click can show a list
  before Guided Access starts or ends; the guide now says what to choose
  in it. After the first time a session starts at once, with the settings
  used last; the guide says that too, so a missing Start button does not
  look like a fault. It also asks for Touch, Software Keyboards and Volume
  Buttons to be on in Session Settings, since a session with one of them
  off can leave the person unable to use the app by touch, type or turn
  the sound up, says how to reach those settings again once sessions
  start at once, and says to end the session to make an emergency call.
  "Turn on Accessibility Shortcut on the same screen" came right after a
  step inside Passcode Settings, where it is not: it has its own path now.
- **Personal Voice, when it is turned off for Brickson** (Voice Settings).
  The card said "turn Brickson on in this list". Apple's guides name one
  switch, Allow Apps to Request to Use, and no list, so the card now names
  the switch, and Brickson "if it is listed". What the screen really shows
  is a device check (docs/DEVICE-CHECKS.md, P2).
- **The privacy policy's steps to take Brickson out of iCloud Backup**
  left out the device's name and the last button, and did not say that
  Apple then deletes the Brickson data already in that backup, nor that
  backup files the family exported stay where they were saved. The page
  has a new Effective date, December 22, 2026; the copy inside the app is
  the same file.

Two more readings of the same 63 statements, each made without seeing the
others' answers, agreed about the paths, except for one name below, and
found steps Apple describes that a family could be stuck without. They
are in now:

- **Touch Accommodations: the way to turn it off comes first, and is
  checked at the end.** With it on, ordinary touches can seem to do
  nothing. The guide had the family select it in Accessibility Shortcut
  *before* turning it on. Apple's article 102222 says that turning it on
  is what adds it there, and no Apple page says whether the list offers it
  sooner, so that first step may have had nothing to select. That article
  is from April 2026, before iOS 27, whose guide pages do not say either.
  So the guide leans on neither: select it there first *if it is listed*,
  learn how to turn it off, choose its settings before turning it on, as
  Apple recommends, and look in Accessibility Shortcut again at the end.
  The order the 2026-10-23 record describes stays, with the check at the
  end added. The guide also gives both
  ways in: Set Up Touch Accommodations, which iOS and iPadOS 27 offer
  first, with Settings on the same screen to change a choice later, and
  the plain list and switch of iOS and iPadOS 26; and it says to hold a
  touch longer if a quick tap does nothing, since the list a triple-click
  shows can ignore quick taps too.
- **Eye Tracking and Head Tracking on iPhone Duo** stop while it is
  partially folded, and Eye Tracking asks for calibration again when it is
  opened, closed or rotated. Both guides say so. Apple's pages for the two
  now say "closed or fully open"; its Switch Control page still says only
  fully open, of Switch Control's own Head Tracking and Eye Tracking.
  docs/ROADMAP.md, docs/HANDOFF.md and device check W3 said only fully
  open, and are corrected.
- **The Action button** does nothing until the button below Accessibility
  or Shortcut is chosen too, and an item picked there.
- **Making a Personal Voice needs a device passcode first.** Apple shows
  Create a Personal Voice only once one is set, and a voice can be made
  only while the person can still read aloud, so the "No Personal Voice
  yet" card says it.
- **Assistive Access offers a recovery Apple Account** as it is set up.
  Without one, a forgotten passcode means resetting the device. The guide
  asks for it, with an Apple Account the family already has: Apple's
  set-up page says to "create" one, but its passcode page asks for an
  existing account's email address or phone number and password. It also
  says where to add one later, and how to start Assistive Access and start
  it again, which the guide never said. On iPhone, Apple's page adds, the
  triple-click that leaves Assistive Access is also the way to an
  emergency call, without the passcode; the iPad's page does not say so,
  and the guide says "On iPhone".
- **Zoom**: three fingers do not move a Window Zoom lens; the handle at
  its bottom does.
- **Share Accessibility Settings** is chosen twice, once in Accessibility
  and again on its own screen.
- **How long a look takes** is set in AssistiveTouch "under Dwell
  Control". The guide gave Dwell Control as a screen of its own; Apple's
  pages describe a switch in AssistiveTouch with its settings after it,
  so the words now fit either. This is the one name a reading called
  wrong.

Three smaller ones: Live Speech's guide names the Speak button, the same
word on iOS 26 and iOS 27, and says how to speak a saved phrase; Voice
Settings says, in the privacy policy's words, that Apple also keeps an
end-to-end encrypted copy of a Personal Voice in iCloud "if" Share Across
Devices is on, no longer "only if", which no Apple page says; and
docs/DEVICE-CHECKS.md's Guided Access and Assistive Access steps name the
places where Apple's own pages differ or say nothing, and its Switch
Control steps say that a change of mode waits until Switch Control is
turned on again.

The guides' code comments, docs/DECISIONS.md and docs/HANDOFF.md carry
the new date and the version it was checked for, and still say to check
again when iOS changes. docs/HANDOFF.md and docs/APP-STORE.md gave an
older Effective date for the privacy policy; both are right now.

The String Catalog was brought up to date by hand, in Xcode's own format;
CI's catalog check is the proof that it matches the code.

## Apple's pages behind it

Read as published on 2026-12-22. The guide pages below are the iOS and
iPadOS 27 versions; the iOS and iPadOS 26 version of each was read too
where Apple has one (the same address ending `/26/ios/26` or
`/26/ipados/26`). A number is an Apple Support article.

| Subject | Pages |
|---|---|
| Touch Accommodations | [iPhone](https://support.apple.com/guide/iphone/adjust-how-iphone-responds-to-your-touch-iph77bcdd132/27/ios/27), [iPad](https://support.apple.com/guide/ipad/adjust-how-ipad-responds-to-your-touch-ipadc70af050/27/ipados/27); [102222](https://support.apple.com/en-us/102222) (April 30, 2026) |
| AssistiveTouch, Dwell Control | [iPhone](https://support.apple.com/guide/iphone/use-assistivetouch-iph96b21954/27/ios/27), [iPad](https://support.apple.com/guide/ipad/use-assistivetouch-ipad9a2466d3/27/ipados/27) |
| Voice Control | [iPhone](https://support.apple.com/guide/iphone/use-voice-control-iph2c21a3c88/27/ios/27), [iPad](https://support.apple.com/guide/ipad/use-voice-control-ipad4b6c9ee4/27/ipados/27) |
| Switch Control | [iPhone](https://support.apple.com/guide/iphone/set-up-and-turn-on-switch-control-iph400b2f114/27/ios/27), [iPad](https://support.apple.com/guide/ipad/set-up-and-turn-on-switch-control-ipad93dce3d5/27/ipados/27); its modes: [iPhone](https://support.apple.com/guide/iphone/select-items-perform-actions-and-more-iph8de250c54/27/ios/27), [iPad](https://support.apple.com/guide/ipad/select-items-perform-actions-and-more-ipad850ed4e3/27/ipados/27); Auto Tap: [119835](https://support.apple.com/en-us/119835) |
| Pairing a Bluetooth switch | [iPhone](https://support.apple.com/guide/iphone/connect-bluetooth-accessories-iph3c50f191/27/ios/27), [iPad](https://support.apple.com/guide/ipad/connect-bluetooth-accessories-ipad997da4cf/27/ipados/27) |
| Eye Tracking, eye trackers for iPad | [iPhone](https://support.apple.com/guide/iphone/control-iphone-with-the-movement-of-your-eyes-iph66057d0f6/27/ios/27), [iPad](https://support.apple.com/guide/ipad/control-ipad-with-the-movement-of-your-eyes-ipad2cd35723/27/ipados/27) |
| Head Tracking | [iPhone](https://support.apple.com/guide/iphone/control-iphone-with-the-movement-of-your-head-iph9c3dc17cf/27/ios/27), [iPad](https://support.apple.com/guide/ipad/control-ipad-with-the-movement-of-your-head-ipad06393f31/27/ipados/27) |
| Pointer Control | [iPhone](https://support.apple.com/guide/iphone/adjust-pointer-settings-iphec6e1e60b/27/ios/27), [iPad](https://support.apple.com/guide/ipad/adjust-pointer-settings-ipad80138591/27/ipados/27) |
| Full Keyboard Access | [iPhone](https://support.apple.com/guide/iphone/control-iphone-with-an-external-keyboard-ipha4375873f/27/ios/27), [iPad](https://support.apple.com/guide/ipad/control-ipad-with-an-external-keyboard-ipad5f765d6f/27/ipados/27) |
| Guided Access | [iPhone](https://support.apple.com/guide/iphone/lock-iphone-to-one-app-iph7fad0d10/27/ios/27), [iPad](https://support.apple.com/guide/ipad/lock-ipad-to-one-app-ipada16d1374/27/ipados/27); [111795](https://support.apple.com/en-us/111795) (July 24, 2026) |
| Assistive Access | [set up, iPhone](https://support.apple.com/guide/assistive-access-iphone/set-up-assistive-access-devcd5016d31/27/ios/27), [iPad](https://support.apple.com/guide/assistive-access-ipad/set-up-assistive-access-devcd5016d31/27/ipados/27), [enter and exit, iPhone](https://support.apple.com/guide/assistive-access-iphone/enter-and-exit-assistive-access-devdedddc678/27/ios/27), [iPad](https://support.apple.com/guide/assistive-access-ipad/enter-and-exit-assistive-access-devdedddc678/27/ipados/27), [change settings, iPhone](https://support.apple.com/guide/assistive-access-iphone/change-settings-dev073880b40/ios), [iPad](https://support.apple.com/guide/assistive-access-ipad/change-settings-dev073880b40/27/ipados/27), [passcode, iPhone](https://support.apple.com/guide/assistive-access-iphone/change-the-assistive-access-passcode-dev813e51961/ios), [iPad](https://support.apple.com/guide/assistive-access-ipad/change-the-assistive-access-passcode-dev813e51961/ipados) |
| Auto-Lock, Low Power Mode | [iPhone](https://support.apple.com/guide/iphone/keep-the-iphone-display-on-longer-iph7117338a8/27/ios/27), [iPad](https://support.apple.com/guide/ipad/keep-the-ipad-display-on-longer-ipad11dbabaf/27/ipados/27); [power, iPhone](https://support.apple.com/guide/iphone/save-battery-life-with-power-modes-on-iphone-iphcab9aecd1/27/ios/27), [iPad](https://support.apple.com/guide/ipad/use-low-power-mode-to-save-battery-life-ipadbaefc31d/27/ipados/27); [101604](https://support.apple.com/en-us/101604) |
| Live Speech | [iPhone](https://support.apple.com/guide/iphone/type-to-speak-iphcf92d2d9b/27/ios/27), [iPad](https://support.apple.com/guide/ipad/type-to-speak-ipad32ad5293/27/ipados/27), [Apple Watch](https://support.apple.com/guide/watch/type-to-speak-apd86a007717/27/watchos/27); [105018](https://support.apple.com/en-us/105018) |
| Personal Voice | [iPhone](https://support.apple.com/guide/iphone/record-your-personal-voice-iph51936468d/27/ios/27), [iPad](https://support.apple.com/guide/ipad/record-your-personal-voice-ipad474cabc0/27/ipados/27); [104993](https://support.apple.com/en-us/104993) |
| Vocal Shortcuts | [iPhone](https://support.apple.com/guide/iphone/use-vocal-shortcuts-iph7f242ea2c/27/ios/27), [iPad](https://support.apple.com/guide/ipad/use-vocal-shortcuts-ipaddc8c53732/27/ipados/27) |
| Siri, Listen for Atypical Speech | [iPhone](https://support.apple.com/guide/iphone/change-siri-accessibility-settings-iphaff1d606/27/ios/27), [iPad](https://support.apple.com/guide/ipad/change-siri-accessibility-settings-ipadd58b8673/27/ipados/27) |
| Action button | [iPhone](https://support.apple.com/guide/iphone/use-and-customize-the-action-button-iphe89d61d66/27/ios/27) |
| Accessibility Shortcut, its click speed | [iPhone](https://support.apple.com/guide/iphone/quickly-turn-accessibility-features-on-or-off-iph3e2e31a5/27/ios/27), [iPad](https://support.apple.com/guide/ipad/quickly-turn-accessibility-features-on-or-off-ipad9a245f9e/27/ipados/27); [side button, iPhone](https://support.apple.com/guide/iphone/adjust-the-side-or-home-button-iph75f461ff0/27/ios/27), [top button, iPad](https://support.apple.com/guide/ipad/adjust-the-top-or-home-button-ipad006a7eaf/27/ipados/27) |
| Zoom | [iPhone](https://support.apple.com/guide/iphone/zoom-in-iph3e2e367e/27/ios/27), [iPad](https://support.apple.com/guide/ipad/zoom-in-ipad9a245e3e/27/ipados/27) |
| Share Accessibility Settings | [iPhone](https://support.apple.com/guide/iphone/share-accessibility-settings-device-ipha21bc67e7/27/ios/27), [iPad](https://support.apple.com/guide/ipad/share-accessibility-settings-device-ipad8b6a8cd0/27/ipados/27) |
| Per-App Settings, Display & Text Size, text size | [iPhone](https://support.apple.com/guide/iphone/customize-per-app-visual-settings-iph1f48544ab/27/ios/27), [iPad](https://support.apple.com/guide/ipad/customize-per-app-visual-settings-ipad723b5a33/27/ipados/27); [text, iPhone](https://support.apple.com/guide/iphone/make-text-easier-to-read-iph3c076905a/27/ios/27), [iPad](https://support.apple.com/guide/ipad/make-text-easier-to-read-ipad9a246013/27/ipados/27); [display, iPhone](https://support.apple.com/guide/iphone/adjust-iphone-display-and-text-settings-iphd6804774e/27/ios/27), [iPad](https://support.apple.com/guide/ipad/adjust-ipad-display-and-text-settings-ipadbfb08e0a/27/ipados/27) |
| Predictions | [iPhone](https://support.apple.com/guide/iphone/use-predictive-text-iphd4ea90231/27/ios/27), [iPad](https://support.apple.com/guide/ipad/use-predictive-text-ipad736a3ca8/27/ipados/27) |
| iPad windows | [iPad](https://support.apple.com/guide/ipad/change-multitasking-gestures-settings-ipad-ipad2q9j404h2/27/ipados/27); [125309](https://support.apple.com/en-us/125309) |
| iCloud Backup | [iPhone](https://support.apple.com/guide/iphone/back-up-iphone-iph3ecf67d29/27/ios/27), [iPad](https://support.apple.com/guide/ipad/back-up-ipad-ipad9a74df05xx/27/ipados/27); [108922](https://support.apple.com/en-us/108922), [108770](https://support.apple.com/en-us/108770) |
| Share With App Developers | [108971](https://support.apple.com/en-us/108971), [102093](https://support.apple.com/en-us/102093) |
| What changed in iOS and iPadOS 27 | [iOS 27 updates](https://support.apple.com/en-us/149076), [iPadOS 27 updates](https://support.apple.com/en-us/149075) (both up to 27.3.1); [what's new, iPhone](https://support.apple.com/guide/iphone/whats-new-in-ios-27-iphfed2c4091/27/ios/27), [iPad](https://support.apple.com/guide/ipad/whats-new-in-ipados-27-ipad8d9d296d/27/ipados/27) |

Where iOS 26 and iOS 27 differ: Display Zoom, Text Size and Bold Text
moved from Display & Brightness to Appearance (Auto-Lock did not move).
No Family Setup guide names those three. Apple's lists of what each
iOS and iPadOS 27 update changed name no move of a setting the guides
use; they have no entry for 27.1.

## The Dynamic Type finding on CI, a third time

CI's run on `c5ca030`
([run 51081124714](https://github.com/MiddleAgedBanana/Brickson/actions/runs/51081124714))
failed on UI test part 2 on the iPad, and so on the required "UI tests"
job, which needs every part; every other job passed. One test of the 26
in that part failed: `LibraryTests.testLongListsShowAPageAtATime`. Apple's
audit
reported "Dynamic Type font sizes are partially unsupported" on the 12
phrase rows of Basics' screen, and again on the eight places of the Move
question's second audit (*the Move question's places of family emoji*).
This change touches neither screen, its words nor its test. It is the
finding of
[issue #149](https://github.com/MiddleAgedBanana/Brickson/issues/149),
and
[`2026-12-19-step-4-dynamic-type-audit.md`](2026-12-19-step-4-dynamic-type-audit.md),
*If it happens again*, says what to read. Each step was read:

1. **The screen recording.** Each failed sweep shows eleven text sizes
   and then the default size again, where a whole one shows twelve.
   - Basics' rows, 327.1 to 337.4 seconds into the recording: the
     seventh size is missing, the largest before the accessibility sizes.
     The height of the rows' capitals goes 25, 26, 28, 29, 32, 34, then
     44, 53, 61, 70 and 78 pixels; the missing size would be about 37 (the
     rows use Title 3).
   - The Move question, 606.8 to 615.9 seconds: the eleventh size is
     missing, as on 2026-12-19. The other three sweeps of that question in
     the same test (its first audit's two and the text clipping one right
     after the failure) show all twelve, the eleventh among them.
   - Each missing size falls in its sweep's longest gap between two
     frames, 1.3 and 1.4 seconds. That does not set them apart: a sweep
     that showed all twelve has a gap of 1.4 seconds too. Every word grew
     with each size shown.
2. **The app's own output.** It has 58 lines "does not support these font
   sizes": 40 at 15:57:31.5 and 18 at 16:02:10.0 UTC, each the moment a
   failed sweep went back to the default size, and none anywhere else in
   the part.
3. **The machine.** It was slower than usual: the load over the whole
   test had a median of 99 on 3 processors, against 40, 41 and 57 in the
   three passing runs of the same part read beside it (50940070379,
   51076806328 and 50938499977), and the test took 705 seconds, about 80
   of them saving the findings, against 391 to 523. But nothing read here
   sets the two failed sweeps apart from the ones that passed beside them:
   - *Load.* The first failed sweep ran at 104 to 106 and the second at 61
     to 64, while two sweeps that passed less than a minute before the
     second ran at 68 to 90.
   - *Wallpaper extensions.* Three were paused at 15:57:25 and 15:57:26,
     after 4.1 seconds of processor time between them, during the first
     failed sweep. **None was during the second** (none was paused between
     16:01:47 and 16:02:16), and two were at 16:01:10, during a sweep that
     passed.
   - *Brickson.* It used all of one processor in the second failed sweep,
     and in sweeps that passed.

The reading on record, that the check measured one size before the app's
redraw reached the screen, still fits and is still not proven. What is new
is that a wallpaper burst is neither needed for it nor enough: one sweep
failed with none, and one passed with one. Keeping the wallpaper extensions
from starting, the follow-up on record, would therefore not end it alone
(docs/HANDOFF.md, *Known gaps*). Nothing found says a person using large
text is affected; no device was measured.

Nothing in the app or its tests changes for it here, and the finding is
not excused: issue #149 stays open, and CI's run of the push that adds
this section is a new run of the same audit, whose passing would say
nothing about its cause. The sample is not on issue #149 yet: a comment
there goes out in the owner's name, so it waits for the owner. The run's
result bundle can be downloaded until 2027-01-05.

## Commits

On `claude/project-thread-5m1gu1`, from `main` at `5db62bd`: see the pull
request's commit list.

## Verified

- Every statement was read against Apple's page for it, on iOS and iPadOS
  26 and 27 where Apple has both, and twice more by readers who had not
  seen the first answers. Where the three disagreed, Apple's page was
  opened again and decided it. The whole change was then read once more
  against the same pages, as a family following each guide would.
- Python checks, in this cloud session: `test-docs.py`, `test-hooks.py`,
  `test-privacy.py`, `test-forbidden-code.py`, `test-site.py`,
  `test-runner.py`, `test-select-xcode.py` and `test-copilot-review.py`
  passed. `test-agent-bridge.py` was left to CI: nothing it reads changed.
- `privacy-check.py --outgoing --no-list`: nothing found. This session has
  no private list, so that is not a pass by itself.
- CI on `c5ca030`, which has every change to the guides but the last
  wording of Touch Accommodations and Assistive Access: the app built, and
  the unit tests, the script checks, the privacy check, UI test parts 1
  and 3 on the iPad and all three on the iPhone passed
  (iPad Pro 13-inch (M5) and iPhone 17 simulators, iOS 27.2), among them
  every test this change touches: `testFamilySetupGuidesPassTheAccessibilityAudit`
  ran on both. The iPad's part 2, and with it the required "UI tests"
  job, failed on one test this change does not touch (*The Dynamic Type
  finding on CI, a third time*). The pull request shows the run of the
  last push.
- Tests that would fail without the change:
  `turnedOffNamesTheSwitchAppleNames` (the card says "in this list" again,
  or drops the switch's name), `makingOneNamesThePasscodeItNeeds` (the
  card drops the passcode), and `testFamilySetupGuidesPassTheAccessibilityAudit`,
  which now also reads the main steps above on each guide, by words only
  one step has.

## Not verified

- **The app's build and its tests, by this session:** it is in the cloud
  and cannot build or run Swift. GitHub CI is the build; the pull request
  shows its result on the last push, this section's own included.
- No device or simulator was used by this session: Apple's words were
  read, the Settings app was not. Device check G1 is still the proof that
  each step matches a real iPhone, iPad and Apple Watch.
- Apple's pages do not settle, so each is a device check now
  (docs/DEVICE-CHECKS.md): whether Personal Voice's page lists apps (P2);
  what Voice Control's screen shows before and after its set-up, whether
  Accessibility Shortcut lists Touch Accommodations before it is turned on
  and, on iOS 27, by itself afterwards, whether a quick tap works in the
  list a triple-click shows while Hold Duration is on, whether Dwell
  Control is a screen of its own in AssistiveTouch, and the present name of
  Share With App Developers (G1); whether Eye Tracking and Head Tracking,
  and Switch Control's own modes with those names, work on a closed iPhone
  Duo (W3); whether Guided Access's own Display Auto-Lock still locks the
  screen, since one page says Guided Access turns Auto-Lock off (G3); and
  whether a triple-click reaches other features inside Assistive Access,
  where two of Apple's pages say opposite things, and whether an iPad's
  offers an emergency call too, which its guide does not say (G4).
- The longer guides were audited on simulators in light appearance, from
  the default text size. Nobody opened them in dark appearance or at the
  largest text size.

## Follow-ups

- **The Dynamic Type finding in CI's audits** (issue #149) has now failed
  three runs in eight days. Its cause wants its own look, with the
  wallpaper extensions set aside: what Apple's check waits for between two
  text sizes, and why each size took the Library's long lists 0.6 to 1.4
  seconds there, where Step 4's took 0.1 to 0.5. *(the next thread on CI)*
- **Add this sample to issue #149**, once the owner says yes to the
  comment. *(the next thread on CI)*
- **Check the guides again** when iOS or iPadOS changes: each new
  version, and iOS 28's first release at the latest. *(the next thread on
  the setup guides)*
- **Four lines the guides could add**, found on the same pages. They are
  advice, not steps that were wrong: Control Center's Bluetooth button
  disconnects a Bluetooth switch until the next day; Swipe Gestures, in
  Touch Accommodations, makes swiping easier while Hold Duration is on;
  Low Power Mode can come on by itself at 20 percent battery; and Live
  Speech on Apple Watch can use another voice, once it is downloaded. *(the
  next thread on the setup guides)*
