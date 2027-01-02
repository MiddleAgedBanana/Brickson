# Decisions

Binding choices for Brickson, with the reason for each. Code comments point
here by section title, so keep titles stable. A settled decision is not
reopened without new evidence; to change one, edit its entry, say what
changed and why, and keep the old reasoning in a "Before" line.

"Owner" means the repository owner decided; "default" means an agent chose
a reasonable default that the owner can overrule.

## Waiting on the owner

*2026-10-21.* On 2026-10-21 the owner asked to focus on building the app
and to leave the logistics to the project. These are the only questions
of logistics left for the owner, because each is personal, sets a price,
or cannot be taken back; every owner question a release needs, these
included, is listed in docs/ROADMAP.md, *The quality bar*, Q24. Until
one is answered, nothing hard to undo is done under it.

| Question | Recommended | Why |
|---|---|---|
| Is "Brickson" the final name, and so what is the bundle identifier? | Keep Brickson (retained publicly on 2026-10-12), with a bundle identifier that contains no personal name | The bundle identifier is public and can never change after the first upload; today's `family.avery.brickson` contains the owner's first name (*App identity*) |
| What does Brickson cost? | No recommendation: the owner's call, before the first submission | Until then nothing anywhere states a price (*Price not decided*), and no purchase code is built |
| How is "Brickson" said? | Tell an agent how it sounds; it sets a sound-alike spelling in `APP_SPOKEN_NAME` | VoiceOver and Siri say the name; only the owner knows how it should sound |
| Is the owner a "trader" under the EU's Digital Services Act? | Decide when the App Store Connect record is made; if yes, publish a dedicated contact rather than a home address | App Store Connect asks before the app can be offered in the EU, and a trader's contact details are shown publicly |

Owner steps that are actions, not decisions: the Team ID in
`project.yml`, device runs, committing workflow files (docs/SDLC.md,
*Deploy*), keeping the private list and its copies (*Personal details
stay out of the repository*), and every step in App Store Connect.

## Brickson's code is all rights reserved

*Owner, 2026-10-27.* Keep Brickson's original source code and accompanying
documentation proprietary. The root `LICENSE.md` records the copyright notice
and reservation of rights. Reuse, modification and redistribution require
the copyright holder's prior written permission, except as permitted by
applicable law or the GitHub Terms of Service. Permitted viewing and
forking on GitHub do not grant an open-source license or general reuse
permission. Third-party material retains its applicable terms.

The owner wants to retain control over reuse of Brickson's code. The
README explains the notice and how to request permission; adding an
open-source license is not authorized by this decision.

**Before:** no license file, with all rights reserved by default, and the
licensing question still listed as waiting on the owner. The owner now
explicitly chose the all-rights-reserved notice, rather than granting a
general reuse license. Record:
[`log/2026-10-27-all-rights-reserved.md`](log/2026-10-27-all-rights-reserved.md).

## Design comes first

*Owner, 2026-12-23. What counts as the old look, what carries over and
what work goes on meanwhile are the project's reading of that decision,
reversible if the owner objects
([`log/2026-12-23-design-comes-first.md`](log/2026-12-23-design-comes-first.md)).*

**Decision.** The design phase is the whole queue. Brickson gets a new
design, drawn from the ground up with everything the project has learned
except its earlier designs. Today's screens are **the old look, not the
target: do not extend them, do not copy them**. Once the owner has chosen
the new design, the app's code changes to match it. The website gets its
own fresh design after the app's.

**Why.** The owner finds today's screens too busy with buttons and their
default text too small on iPad, and work kept polishing them. An app for
someone who cannot speak can also be good to look at. This is also the
cheapest time to change: Brickson has not been released, so nobody has to
learn it twice, which is what fixed places protect (AGENTS.md, *What this
is and what's at stake*).

- **What the old look is.** The app's screens on `main` until the new
  design is built, and every picture of them;
  [docs/DESIGN.md](DESIGN.md), [work/design-screens.md](work/design-screens.md)
  and the Figma file they link; and today's choices of what each screen
  holds, where it sits, and its colours, corners and text styles.
- **Which decisions here stop at the new design.** Six, and no others:
  "Home's slot plan", "Home's stand-in layout", "Settings on Home", "Get
  Attention and Stop on Home", "Typing on Home" and "Solid fills on Home,
  system glass elsewhere". Each is the project's own default, and says
  where today's controls sit or what they are drawn with. They bind a fix
  to today's app until the new design replaces it. The safety rules
  inside them are AGENTS.md's, and carry over. Every other entry binds
  the new design. In two of them only today's values are open, never the
  rule: the 12-point corner in "Concentric corners", and the present
  colours in "Colour tokens in four appearances". If the new design needs
  anything else here to change, the owner sees which entry beside the
  design, before any code.
- **What carries over.** Everything in AGENTS.md: the numbered
  invariants, and its rules for layout, for Apple's frameworks and look,
  and for dwell, switch and pointer input. So do the target floors
  ("Sizes that follow how the screen is reached"), the measured contrast
  minimums, the words of the starter library, the owner's decisions about
  what the app does, the privacy policy, and every measurement and
  lesson. Where the new design would need one of these to change, the
  owner decides that as its own question, before any code.
- **Where it is designed.** In a workspace of its own on the owner's Mac,
  outside this repository, with a brief that states what the app must do
  and nothing about how it looks today, so whoever designs never sees the
  old look. An agent asked to design in this repository points there and
  stops: this file, the handoff and the code describe the old screens.
  The chosen design is built here, as ordinary pull requests.
- **What goes on meanwhile.** Finishing pull requests already open,
  routine updates (a new Xcode, Dependabot), and fixing what fails the
  people who use the app: speech or an alarm that does not sound, words
  lost, a crash, a control nobody can reach, a failing check. A fix makes
  the smallest change that works and adds no screen, control or style.
- **What waits.** New features and screens, and changes to today's look
  for its own sake. The new design itself waits for nothing here: not for
  a device check, an experiment or a fix. What those find later corrects
  it.

**Before:** docs/ROADMAP.md's Wave 3 and R0 set the order, and
docs/DESIGN.md's drawings were a design to build toward.

## Decided by default on 2026-10-21

*Default, adopted 2026-10-21: the owner left these choices to the
project. Reversible if the owner objects.* Each was the recommended option
of the research of 2026-10-15 (`docs/recon/`) or of the work that owns it.
Decisions with their own entry are listed by title; the rest are recorded
here. Entries kept by other work arrive with its pull request: until it
merges, the entry and its reasons are in that pull request, or, where none
is open yet, in the owning thread's work, and the summary here is what
holds.

| Decision | Where it is recorded |
|---|---|
| The releases and their order: R0, R1, R2 | `docs/ROADMAP.md` |
| Layouts from the space available, with floors set without a device table | "Layouts from the space available", below |
| When Personal Voice permission is asked, Automatic keeping the person's Personal Voice, no Personal Voice without permission | "Personal Voice permission is asked at launch, for now", "Automatic keeps the person's Personal Voice", "A Personal Voice is used only while it is allowed" (Personal Voice foundation; `claude/project-thread-1ly6dd`) |
| Minimum iOS 26.0, iPhone and iPad, set by two rules: every device that can use eye tracking runs the app, and every mapped accessibility API stays reachable behind `#available` | "Minimum iOS, iPhone and iPad" (Toolchain and iOS version targets; PR #12, merged) |
| Home's slot plan with stable slot identifiers | "Home's slot plan" (Phone layout and word fitting; PR #22) |
| Solid fills on Home with one measured colour per role, and the system's Liquid Glass elsewhere once each component measures | "Solid fills on Home, system glass elsewhere" (Figma and Claude Design screens; `docs/log/2026-10-21-design-screens.md`) |
| The App Store category is Utilities, with no secondary category; the age-rating answers give 4+ | "App Store category", "Age rating answers" (App Store readiness and ASO; PR #18) |
| What the website's accessibility page says, and the privacy policy without the sections 1.0 does not ship | "The website's accessibility page and the policy's trim" (Website accessibility page and privacy trim) |
| Home's stand-in layout, labels that fit themselves and Home's button style | "Home's stand-in layout", next to "Home version 0 is a stand-in" (Phone layout and word fitting) |
| Typing as a state of Home under a band Apple's keyboard never covers, Apple's keyboard in 1.0, Writing Tools off, third-party keyboards refused, Return speaks, the typed message | "Typing is a state of Home", "Typing uses Apple's keyboard", "Writing Tools off while typing", "Third-party keyboards refused in 1.0", "Return speaks", "The typed message" (Typing foundation; its pull request from `claude/project-thread-dsbkry`) |
| Explicit saves, an Emergency category that is always there, fixed starter identities, editing, import, replace, the backup format, an unreadable library reported and never replaced | "Every save is explicit", "Starter phrases", "The emergency category is always there", "Editing the library", "Importing a backup", "Replacing the library", "Backup file format", "An unreadable library is reported, never replaced" (Library editing and backup format; PR #14, open) |
| When the audio session is released, the alarm's sound, start-only Get Attention, no automatic resume, Personal Voice never written to a file | "Background audio", "Get Attention", "A phrase the system cuts off", "Audio session notices", "Personal Voice is never written to a file" (Speech engine and Get Attention; PR #16) |
| Home first with setup as a place in Settings, the Settings root, the voice picker, the Privacy row, the largest sizes when nobody answers setup, an "Anything changed?" check-in every three months that waits 30 days after Not Now | "First launch opens Home; setup lives in Settings", "Settings is a cover with a fixed safety bar", "Settings resets when idle and never closes", "Setup answers are kept as offered, never as completed", "Check-ins come every three months", "The privacy policy ships inside the app", "Speed is a set of fixed choices" (Settings and first run; PR #23) |
| Voice Settings keeping its rows and words in place while voices change, and an explained Ask button for Personal Voice that moves nothing and adds no button on the visit that asked (switched on after device check D1) | "Voice Settings keeps its places while it is open", "Asking for Personal Voice from Voice Settings", and a paragraph in "A Personal Voice is used only while it is allowed" (Voice screen in Settings, 2026-10-22) |
| Home's scan order (Yes, No and Emergency first, regions as containers) and the names Voice Control and Full Keyboard Access use, the visible words first | "Home's scan order and names" (Accessibility implementation, first pass) |
| Home's border, pressed and selection rings under Show Borders and, by the owner's choice (2026-11-02), always in dark mode, and no Large Content Viewer on Home's controls except Settings' gear where it shows alone (with it, a slow press speaks nothing) | "Show Borders and the Large Content Viewer on Home" (Accessibility pass two; Wave 3 item 9) |
| Get Attention on Home under Emergency, Stop in a well of its own with a category under it, "Help" as Get Attention's other name, the status line's order, a silent stand-in tone for UI tests | "Get Attention and Stop on Home" (Get Attention and Stop on Home; PR #38) |
| A compiler warning fails the build in every target and configuration | "Warnings are errors" (Warnings as errors) |
| iPhone Duo: optimized by building with the current SDK, Duo screenshots in every submission, ready before the first, one layout for every pose, the hinge driving nothing, no arrangement view on Home, the system's bars in Settings, one window; and, by the owner's choice, Home's controls kept off the fold and an even column count on a display that folds | "iPhone Duo" (iPhone Duo readiness) |
| The exceptions to Apple's current frameworks first, and the moves made and planned | "Apple's current frameworks first" (the rule is the owner's, 2026-10-22) |
| The accessibility coverage list and its choices: full screen in Assistive Access and no separate scene, no programmatic Guided Access, assistive-technology flags that only suggest, phrases in the person's voice with VoiceOver on, late-stage boards as an R1 profile, and what waits or is never used | "Accessibility API coverage" (Accessibility coverage checklist) |
| Home's sizes from Family Setup's answer: four profiles' floors (switch and head proposed), the largest any answer needs, Eye Tracking's with no answer, the largest the window holds, touch's arrangement and Back to Talking, flags that only suggest; on since the owner chose the largest sizes that fit (2026-10-30), with Back to Talking at touch's frame by the owner's answer the same day | "Sizes that follow how the screen is reached" (Wave 3 item 8, 2026-10-30) |
| The rest board, chosen in Set Up Step by Step's second step, and the late stage's floors (proposed): one category's phrases and Emergency's, the other categories dimmed in place, the safety row grown toward 4 degrees while the tiles stay as tall | "The late-stage profile" (Wave 3 item 9, 2026-11-01) |
| XcodeGen stays until Xcode's JSON project format passes a trial on the owner's Mac and its gates; then one pull request switches | "Xcode's JSON project format" (Plan for Xcode's new JSON project format, 2026-10-25) |
| The quality bar's gates, their numbers and who checks each (the bar itself, that it holds every release back from App Review, and Q9's TestFlight time, answered 2026-11-01, are the owner's) | "Every release passes the quality bar" (2026-10-30) |
| The voice list read away from the main thread, one read at a time, with phrases before it arrives spoken in the system's default voice | "The voice list never holds up launch" (Fix the iPad first-launch CI flake, 2026-11-01) |

Recorded here:

- **iPhone orientations.** Portrait and both landscape orientations, not
  upside down, from the pull request whose layout tests show a landscape
  phone with no scrolling for the starter library; until then portrait
  only. A phone on a wheelchair or bed mount is often sideways, and the
  person may not be able to turn their head. That pull request updates
  *Orientations*.
- **No iCloud sync in 1.0** stands as recorded below.
- **Caregiver alerts:** 1.0 alerts only with sound in the room (Get
  Attention), and the privacy policy's caregiver-alerts section was
  deleted on 2026-10-23, with the recorded-phrases and Siri and Shortcuts
  sections, which 1.0 does not ship either (*The website's accessibility
  page and the policy's trim*). Anything that reaches another device needs network code,
  which invariant 9 forbids, so it stays the owner's decision.
- **Recorded phrases, in stages:** guidance for recording elsewhere first,
  then importing and playing recordings (R1), then an in-app recorder
  after device checks (R2).
- **No purchase code** (StoreKit) until the owner decides a price.
- **Who chooses the input profile:** the family, in Settings. Accessibility
  features the system reports may suggest a profile, never switch it.
  *2026-10-30:* through Family Setup's answer, with the flags suggesting
  an answer in its first step (*Sizes that follow how the screen is
  reached*), and since the owner switched them on the same day, the
  answer chooses Home's sizes.
- **No rating prompt on Home.** Brickson never asks for a review on its
  own; a "Rate Brickson" row, if added, lives on a family Settings screen.
- **Copilot's "Review new pushes" stays off.** Each review spends the
  owner's AI credits, and Codex already reviews every push.
- **No `REVIEW.md`.** AGENTS.md, *Code Review Rules*, is the review policy
  every reviewer reads.
- **The research is public** in `docs/recon/`, with personal details and
  local paths removed.
- **If storage cannot start at all,** the app still stops
  (`PhraseLibraryStore.openForApp`), as the reference app did: no real way
  for it to happen was found. Revisit if one is.
- **At release, Mac and Apple Vision Pro availability are switched off**
  in App Store Connect, matching *Minimum iOS, iPhone and iPad*.
- **At most three pull requests wait for the owner's review at once**
  (docs/SDLC.md, *Build*); other work continues on its branch.

## Layouts from the space available

*Default, adopted 2026-10-21: the owner left these choices to the
project. Reversible if the owner objects.* The owner's goal of 2026-10-21
asks for interfaces built from the space available with standard SwiftUI
containers, "instead of building device-specific interfaces" (AGENTS.md,
*Layout on every device and window*).

- Layout code and the layout engine take the window's size, its safe
  areas, Dynamic Type, the input profile and the library's shape, and
  nothing that names a device: no device model, no table of screens, no
  check of the screen's physical size. Size classes are hints, never the
  reason a control moves. Test matrices and dated measurements may name
  devices.
- **Floors without a device table.** iOS does not report a screen's
  physical density, so each profile's floors are physical sizes converted
  to points once, at the densest supported screens (about 163 points per
  inch, the 326 ppi screens at 2x), and used everywhere. A target is then
  at least its physical size on every screen, and larger on most. The
  reference app's gaze floors of 110, 88 and 72pt were sized on a 13-inch
  iPad (about 132 points per inch); held at the densest screen they are
  about 136, 109 and 89pt. Invariant 11 forbids shrinking a target below
  the floor of the profile a window takes, and only the owner can change
  a floor. Where a window cannot hold a profile's floors, Home takes the
  largest smaller profile the window holds, with every floor of the one
  taken, and touch's last (*2026-10-30, owner:* the owner chose the
  largest sizes that fit; *Sizes that follow how the screen is
  reached*, *Switched on by the owner*). Where even touch's do not fit,
  the starter library still scrolls at touch's floor, which for a
  dwell, switch, head or gaze answer is an invariant 11 gap
  (docs/HANDOFF.md, *Known gaps*), not part of the owner's choice.
  *Before:* the arrangement changed there (fewer tiles to a screen, a
  different split), never the floor. Switch and head floors are in the
  same entry.
- The 2026-10-15 layout blueprint
  (`docs/recon/2026-10-15/layout-blueprint.md`) keyed density, profiles and
  the keyboard band to device tables; those parts are replaced by this
  entry. Before: AGENTS.md said floors were "computed in physical size per
  device".

## One spacing scale

*Default, adopted 2026-11-16 (pull request #117): an objective call left
to the project, reversible. Nothing a person sees changed.*

The room between views, and the margins and insets around them, come
from one scale, `Spacing` (`Brickson/Layout/Spacing.swift`), instead of
numbers written into each view. A step has one name everywhere, so the
same kind of room is the same number on every screen, and the app's
coming look can change a step in one place. Gaps that should be equal
and are not are easy to miss by eye, so a test now measures them
(below).

- **The steps** are the values the app already drew, on a two-point grid:
  `xxxSmall` 2, `xxSmall` 4, `xSmall` 6, `small` 8, `medium` 12, `large`
  16 and `xLarge` 24 points. Every number that moved onto the scale moved
  onto the step of its own value, so no frame changed: Home's margins (16
  and 8), its labels' inset (4 and 6), the message's status gap (4) and
  its field's inset (6); touch's gap between controls (8), and the switch
  and head gap (12); Settings' gutter and gap between rows (16), the gap
  beside its first row (16) and under its safety bar (8); and the stacks
  and paddings of Settings, Voice Settings, the Library's editor field,
  the privacy policy, setup and the keyboard probe screen.
- **Made from steps.** Each profile's smallest gap between regions is its
  gap between controls plus `xxxSmall`, and its gap between regions where
  there is room plus `xxSmall` (10 and 12 for touch, as before).
  `HomeLayout.controlSpacing`, `regionSpacing` and `minimumRegionSpacing`
  are touch's, read from the profile instead of written again.
- **Off the scale on purpose.** Eye Tracking's and the late stage's gap
  between controls, 15 points, is the reference app's 12-point gaze gap
  held at the densest supported screen like the profiles' floors
  (*Layouts from the space available*), so it changes only with them.
  A dimmed Settings row draws its words 14 points in
  (`SettingsRowButtonStyle.systemWordsInset`), the system button's own
  inset measured on CI, so the words do not move as the row dims.
- **Not spacing, so not steps:** the distances the dwell checks keep
  between a look and a control (`SettingsRowPlace.margin`,
  `HomeLayout.wellClearance`, the half point counted as a tie), measuring
  slack (`WordFit.widthSlack`), the widths and insets of borders and
  rings, corner radii, sizes and floors; `spacing: 0` in stacks whose
  frames the layout engine sets; and `.padding()` with no value, which is
  the system's own.
- **Nearly equal values, kept for the look to decide** (docs/HANDOFF.md,
  *Known gaps*): 14 beside 16 (the dimmed row's words and Settings'
  gutter), 15 beside 16 (Eye Tracking's and the late stage's gap and the
  large step), and Home's message field at 6 against the Library
  editor's outlined field at 12. Changing any of them changes what
  people see.
- **Text size.** A step stays the same at every text size: the words and
  the controls that hold them grow (the layout engine measures one line
  of each label at the person's size), while a gap is room for a finger,
  a pointer or a look between two targets, which does not depend on the
  words. Growing gaps with `@ScaledMetric` would also take room from the
  targets at the largest sizes, where Home needs it most. The one
  spacing that grows with the words is a label's gap between its icon
  and its words, a share of the font (`LabelFont.iconSpacing(at:)`).
  Nothing in the scale names a device, a window or an orientation.

**Equal gaps measure equal.** Where the layout promises one gap, between
every two phrase tiles across and down and between the safety row's
controls, one rule judges it: `EqualGaps` (`BricksonUITests/EqualGaps.swift`,
compiled into the unit tests too) groups frames into rows, measures every
gap, and fails when two differ by more than half a point, or when there
is nothing to measure or controls touch. Half a point is the tie the
chain checks use and one pixel on a 2x screen: SwiftUI rounds each edge
to a pixel, so equal gaps can come out one pixel apart, while an uneven
gap a person can see differs by a point or more.

- `EqualGapsTests` (Swift Testing) applies it to frames made by hand,
  even and uneven, and to the layout engine's frames in
  every window `HomeLayoutEngineTests` sweeps and in every profile in a
  phone's and an iPad's windows, at the default and largest text sizes;
  each gap must also be the profile's gap between controls.
- `HomeLayoutTests` applies it to the running app on CI's iPad and iPhone
  simulators, at the default and the largest accessibility text size, in
  portrait and, on the iPad, landscape: the eight tiles of the starter
  library's largest category and the five safety-row controls, read from
  the accessibility tree. It runs inside the test that already launches
  Home in each of those, so it adds no launch. It is an XCTest UI test,
  as every UI test stays until Swift Testing's are checked for Brickson
  (*Apple's current frameworks first*, the XCTest and XCUIAutomation
  row). `EqualGaps` itself uses no UIKit type, so the unit tests run the
  same rule.
- What they cannot show: the rendered gaps of profiles other than
  touch's, which the UI tests ask for (the engine's are checked);
  windows with a reserved region, where a fold or camera widens one gap
  on purpose (`HomeReservedRegionTests`); the gaps of Settings and setup,
  which only the steps hold; and the drawn fill, since an accessibility
  frame is the button's, which Home's fills fill.
- A check that flags a new spacing number written into a view belongs
  with the look rules the forbidden-code check is gaining in pull request
  #114, beside its list of known exceptions; it is added once that merges
  (docs/HANDOFF.md, *Known gaps*).

Before: each view wrote its own numbers, with the same values repeated
in about thirty-five places.

## App identity

*2026-10-10. Name: owner. Other values: default.*

Everything that identifies the app sits in one block at the top of
`project.yml`, so changing it means changing one line:

| Setting | Value | Notes |
|---|---|---|
| `APP_DISPLAY_NAME` | `Brickson` | The name under the icon. The name retained by the owner on 2026-10-12. |
| `APP_SPOKEN_NAME` | `Brickson` | How VoiceOver and other text-to-speech say the app's name (`CFBundleSpokenName`). If they say it wrong, use a sound-alike spelling here; the name under the icon stays as it is. |
| `APP_BUNDLE_ID` | `family.avery.brickson` | The identifier the owner was advised to register for the App Store. It **cannot change after the first App Store upload**, and it is public, so any change happens before that upload. Someone building for their own device changes it locally (it belongs to one team) and does not commit that. |
| `DEVELOPMENT_TEAM` | empty | Needed only to run on a real device or upload. The owner chose the personal (individual) membership on 2026-10-10; the field stays empty until the owner enters that team's ID. A team ID is not secret; it is in every signed app. |
| `MARKETING_VERSION` | `0.1.0` | The version people see. |
| `CURRENT_PROJECT_VERSION` | `1` | Must go up with every upload to App Store Connect. |

The alternative name "Brick Son" is declared for Siri
(`INAlternativeAppNames` under the app's `info` in `project.yml`; at most
three, never another app's name), because "Brickson" is in no pronunciation
dictionary. It has no effect yet: Apple says Siri "recognizes alternative
app names only for apps that include an Intents app extension with support
for one or more intents" ("Specifying Synonyms for Your App Name", read
2026-10-21), and Brickson has none. It stays declared for when Siri support
comes (docs/ROADMAP.md, R2), and whether App Intents count is checked then.
Whether Siri, Voice Control and VoiceOver handle the name well is a device
check. Before (2026-10-10): this entry said Siri accepts "Brick Son"; the
2026-10-21 accessibility coverage check found Apple's condition.

The Xcode project, targets and folders are also called Brickson. Renaming
those is a larger change (folders, target names, `@testable import`), and is
not needed to change the name people see.

## Brand name and founder story

*2026-10-12. Owner.*

Keep **Brickson**, styled **brickson** in the website wordmark. Before:
Brickson was a working name and alternatives were being explored. The owner
chose to retain it because his brother invented the name as a teenager;
it became a family joke more than twenty years ago. His brother later died
of ALS. The owner authorized a short public founder note on the website and
README and specifically requested that it avoid a detailed backstory.

Use the concise first-person note attributed to Avery Dedmon. Do not invent
biographical details, testimonials, treatment benefits or reliability claims.
The name decision is not legal clearance or an App Store reservation; see
[the availability screen](NAME_AVAILABILITY.md).

## Generated Xcode project

*2026-10-10. Default, from the reference app.*

`Brickson.xcodeproj` is generated from `project.yml` by XcodeGen and is not
committed (it is in `.gitignore`). Every machine, and CI, generates it.
This keeps project settings reviewable as plain text and avoids merge
conflicts in the project file. Agents never open the project in Xcode
(docs/LESSONS.md, "Never open the project in Xcode from an agent").
Xcode's new JSON project format may replace this arrangement; the plan
is the next entry.

## Xcode's JSON project format

*2026-10-25. Default: the owner left routine choices to the project, and
asked on 2026-10-25 for this to be planned. Reversible if the owner
objects.*

**Decision.** Brickson keeps generating its project with XcodeGen for
now (*Generated Xcode project*, above). Xcode's JSON project format is
planned in three steps: a trial on the owner's Mac after Xcode 27.2 and
its first fix release, gates the trial must pass, and then one
pull request that commits a JSON project and retires XcodeGen. Nothing is
converted or committed before that pull request. If every gate holds,
switching is the default; the trial's record says so, or says why not.

**What the format is.** Read on 2026-10-25 in Apple's article "Updating
your Xcode project configuration file format", Xcode 27.2 RC's release
notes and the format's repository (`apple/xcode-project-format`). Inside
every `.xcodeproj` folder, one file holds the project's configuration:
its files, targets, build phases and build settings. Until now that file
has been `project.pbxproj`, a property list in which objects point at
each other by long random identifiers, so one change in Xcode edits
several distant places. That is why it is hard to review and prone to
merge conflicts. Xcode 27.2 adds `project.xcproj`, a JSON5 file that
names things instead of numbering them where it can, keeps a file's
target membership next to the file, writes only values that differ from
the defaults, and is built so that one action in Xcode makes one change
in the file. New projects use it by default from Xcode 27.2; an existing
project switches in the File inspector (Project Format: JSON), which is
new in 27.2. Apple says every Xcode 27 reads it. The format is open
source: a Swift library (version 0.1.0; first commit 2026-09-16) and a
formatter, `xcprojformatter`, that rewrites a file in its canonical form.

**Why not now.**

- Brickson does not have the problem the format solves. Its project file
  is never committed: `project.yml` is the reviewed text, XcodeGen writes
  a fresh project on every Mac and CI run, and git ignores it, so no pull
  request can conflict over it.
- Xcode 27.2 was a release candidate when this was written (27B48,
  2026-10-19, Apple's releases feed read 2026-10-25), and Brickson builds
  only with released Xcode (*Build with Apple's current Xcode*). Its
  predecessor, 27.1, reads the format but has no way to switch a project
  to it. Apple released 27.2 (27B52) on 2026-10-29, and then 27.3
  (27C47), its first fix release, on 2026-12-14; the owner's Mac had it
  on 2026-12-18. Step 1's prerequisites hold, and the trial is the next
  step (docs/log/2026-12-18-xcode-27-3.md).
- It is new. Apple's library is at 0.1.0. Tuist's XcodeProj, the library
  XcodeGen and Tuist build on, calls its own support experimental,
  checked "against Apple's own library and hand written projects, not
  against a corpus of real Xcode output". XcodeGen still writes only
  `project.pbxproj` (release 2.46.0, July 2026); its issue #1655, asking
  how the format affects it, had no answer when read.
- Sources disagree on whether Xcode 27.0 and 27.1 open the format. Apple
  says they do; Tuist's changelog of 2026-09-17, written for 27.2's first
  beta, says earlier versions cannot read it. Apple's word stands until
  the trial checks it, because a CI machine that lags behind Apple would
  stop building.
- Waiting costs nothing. Because the project is generated, converting it
  takes the same few steps however large the app grows.

**What it would give Brickson.**

- Xcode's own project editor becomes usable. Today any change made there
  is thrown away by the next `xcodegen generate`.
- Xcode's recommended settings are taken as a reviewed change instead of
  copied by hand into `project.yml` (docs/log/2026-10-21-toolchain.md,
  *Follow-ups*).
- One outside tool fewer: XcodeGen is installed from Homebrew, at
  whatever version is newest, on every CI run and on the Mac.
- With the sources in synchronized folders, which the format supports,
  adding or removing a file changes no project file, so there is nothing
  to regenerate.
- Agents edit the project as plain text, which Apple names as a goal of
  the format.

**What it would not fix, and what it costs.**

- Conflicts become rarer, not impossible: two changes to the same
  setting still conflict.
- Schemes stay separate `.xcscheme` files inside the project folder; the
  format covers only the configuration file.
- Comments do not survive. Apple's library reads comments in the file and
  drops them, and Xcode uses that library to read and write projects. The
  reasons written beside settings in `project.yml` (warnings are errors,
  background audio, Assistive Access, the test helpers compiled into two
  targets) move into this file, which already holds most of them.
- It does not bring CodeQL to the Swift code (*Code scanning*, below):
  CodeQL cannot follow a build with Xcode 27. A committed project might
  even make default setup add Swift by itself, as it once added Python,
  and fail; while the ruleset requires CodeQL results, that could block
  every merge.
- The reference app's lesson returns: an agent's Xcode tool rewrote a
  committed project and broke the build (docs/LESSONS.md, "Never open
  the project in Xcode from an agent"). Readable diffs and CI make such a
  rewrite visible; they do not stop it.
- XcodeGen learning to write the format would change nothing here: the
  generated project is not committed either way.

**Step 1, the trial.** It needs the owner's Mac (a hand-off to an agent
there), and it commits nothing but its record in `docs/log/`. It starts
only after Xcode 27.2 is released and has its first fix release, and the
current released Xcode is on the Mac. The owner set this stricter trial
timing in the 2026-10-25 Mac handoff. Apple's releases feed verifies both
prerequisites.

*Before:* the trial could begin at the initial release, to compare the
generated project with Xcode's output before deciding whether to switch;
the switch already waited for a subsequent release and the other gates.

1. Clone the repository again, into a folder of its own outside the
   owner's working checkout, and run `xcodegen generate` in it. Every
   later step works in this trial clone, so the owner's checkout is never
   touched, and the project never moves, so no path in it changes.
2. Before converting, record in the trial clone, for each target in both
   configurations, `xcodebuild -showBuildSettings -json`, the files each
   target compiles and copies (from a build's log), and a copy of
   `project.pbxproj`.
3. The owner switches the trial clone's project to JSON in Xcode's File
   inspector, because agents never open a project in Xcode; if that
   Xcode offers a command-line switch, an agent uses it instead.
4. Record the same settings and files again. They must match the first
   recording, apart from any setting that names the project file itself.
5. In the trial clone only, change `scripts/test.sh` so it skips
   `xcodegen generate`, which would replace the converted project, and
   run `scripts/test.sh` and `scripts/test.sh ui`. Every test must pass,
   with the same counts as on `main`. The change is never committed.
6. Run `xcprojformatter` on Xcode's output. Record whether Xcode already
   writes the canonical form.
7. If an older Xcode 27 is still installed, build the converted project
   with it, which settles whether earlier releases read the format.
8. In the trial clone, add one file to a target and change one setting,
   and record the diffs. Each should be one change in one place.
9. Record the JSON file's length beside the saved `project.pbxproj`'s,
   and the list of recommended settings Xcode offers for the project.

**Step 2, the gates.** The switch waits until all of these hold:

- The Xcode that CI and the Mac use is a release that writes the format,
  and its release notes list no open known issue under Project Format.
- At least one Xcode release has followed the first one that writes the
  format (a 27.2 fix release or 27.3), so the format has had one round of
  fixes.
- The trial found the same build settings and the same files, every test
  passing, and Xcode's output already in canonical form.
- No code pull request is open, because the switch changes how every pull
  request builds, and no App Store build is being prepared
  (docs/ROADMAP.md, *Release gate*).

**Step 3, the switch.** One pull request, which:

- Commits `Brickson.xcodeproj/project.xcproj` and its shared schemes, and
  stops ignoring the project folder while still ignoring each person's
  `xcuserdata`.
- Keeps the sources in synchronized folders, with the test helpers that
  two targets compile as the folders' exceptions.
- Moves every reason in `project.yml`'s comments into this file, then
  deletes `project.yml`.
- Changes `scripts/test.sh` to build the committed project, and adds a
  check that fails when the project file is missing, when a
  `project.pbxproj` comes back, or when the file is not in canonical
  form; how it checks is that pull request's choice.
- Hands the owner the `.github/workflows/tests.yml` without its XcodeGen
  steps, which the owner commits (AGENTS.md, *Gotchas*).
- Checks CodeQL's default setup the day it lands, and has the owner
  remove Swift from it if GitHub added it.
- Rewrites this entry and *Generated Xcode project* with "Before" lines,
  and updates what cites `project.yml` or XcodeGen: AGENTS.md (*Build
  and test* and the review rules), the review skill, README.md,
  docs/GETTING_STARTED.md, docs/LESSONS.md's rule and
  `scripts/test-runner.py`.

Reverting that pull request brings XcodeGen back.

**Revisit** when the first fix release after Xcode 27.2 is released
(start step 1), when a gate changes, or when the owner asks.

## Build with Apple's current Xcode

*2026-10-21. Owner.*

Brickson is built with the Xcode Apple currently recommends: its newest
release (never a beta or a release candidate) and the SDKs and Swift
compiler that come with it. Nothing in the repository pins an Xcode, SDK,
simulator or runner version the owner did not ask for. When Apple releases
a new Xcode, the build moves to it in a pull request, which also fixes
anything the new Xcode reports.

- **Two different versions.** The *toolchain* (Xcode, its SDKs and its
  Swift compiler) builds the app, and is always Apple's newest release.
  The *deployment target* is the oldest iOS and iPadOS the app runs on;
  it is a product decision with its own rules (*Minimum iOS, iPhone and
  iPad*, below). Building with a newer SDK does not stop the app running on an
  older system: the deployment target decides that.
- **Look it up, never recall it.** An agent's training data is older than
  Apple's newest release. What is current comes from Apple's releases
  page (https://developer.apple.com/news/releases/) and Xcode's system
  requirements (https://developer.apple.com/xcode/system-requirements/),
  read at the time.
- **CI** picks its Xcode with `scripts/select-xcode.py`: `choose` takes
  the newest release installed on GitHub's Mac machine, whatever the
  machine's default is, and `check` compares it with Apple's releases feed
  and puts a warning on the run when Apple has a newer one. It warns
  instead of failing because GitHub adds a new Xcode to its machines some
  days after Apple releases it, and a safety fix must not wait for that.
  Apple's feed decides whether an installed build is a release, by its
  build number; only a build the feed does not list goes by its app's
  name. GitHub's names are not reliable: on 2026-10-21 the released 27.1
  sat in `Xcode_27.1_Release_Candidate.app`, because Apple released the
  release candidate unchanged, and `Xcode_27.2.app` led to a beta. A
  version newer than the feed's newest release is never taken, whatever
  its name. When the feed cannot be read, or lists no Xcode release,
  `choose` goes by names and warns on the run, in every job.
- **Runner image.** GitHub now publishes one Mac image per major Xcode
  (`xcode-27` carries Xcode 27 on macOS 27; generally available since
  2026-10-15, GitHub's changelog). The older `macos-26` image that CI used
  until 2026-10-21 had Xcode 26.6 as its default and no iOS 27 simulators.
  `runs-on` names the image for the current major Xcode; when Apple
  releases the next one and GitHub publishes its image, the `check`
  warning says so, and a pull request moves both jobs to it. Cloud agents
  cannot change workflow files (AGENTS.md, *Gotchas*), so the owner, or an
  agent on the owner's Mac, commits that change.
- **When the Mac moves first.** Apple can release an Xcode on the Mac App
  Store before its releases feed lists it, and GitHub installs it days
  later; a release candidate can also differ from the release. Xcode
  27.2 is that case: Apple released it (27B52) on 2026-10-29, while on
  2026-10-30 the feed still listed only its release candidate (27B48)
  and GitHub's `xcode-27` image (20261026) held only that candidate,
  in `Xcode_27.2_Release_Candidate.app` with `Xcode_27.2.app` linked to
  it. CI stays on the newest release that machine has (27.1) and moves
  by itself once GitHub installs Apple's build and the feed lists it
  (`scripts/test-select-xcode.py`, the 2026-10-26 image). Building CI
  with the candidate meanwhile was rejected: it is not the build Apple
  released. Until CI moves, the owner's Mac is where the newer Xcode is
  checked, in the pull request that records the move
  (docs/log/2026-10-30-xcode-27-2.md); nothing in the repository
  changes to name it. *By 2026-11-05* CI had moved by itself: pull
  request #81's run 42042331740 built with 27.2 (27B52) and passed its
  unit and UI tests on iOS 27.2 simulators. Machines with the older
  image ran for a while longer (docs/HANDOFF.md, *Known gaps*).
- **Simulators.** `scripts/test.sh` tests on the newest iPad simulator,
  and runs UI tests on the newest standard iPhone too, each between the
  deployment target and the SDK of the Xcode in use. No version is
  written into it. A runtime made for one device, such as iPhone Duo's
  own runtime from Xcode 27.2, counts by its iOS version too, so a Duo
  simulator can be named as the destination; the default choices stay
  the iPad Pro and the standard iPhone.
- **Documents** say "the current Xcode release", not a number. A dated
  record of what something was checked on (the tables in
  docs/HANDOFF.md) keeps its version: that is history, not a pin.
- **Swift language mode.** `SWIFT_VERSION: "6.0"` in `project.yml` chooses
  the Swift 6 language mode, not a compiler. On 2026-10-21 Swift 6 was the
  newest mode in the current Xcode (its system requirements page). Move
  to a newer mode in a pull request when Apple ships one.
- **Why.** The owner asked for it on 2026-10-21, after seeing "26.0"
  throughout the repository without having chosen it. Apple's rules point
  the same way: from April 2027, App Store uploads must be built with the
  iOS and iPadOS 27 SDK or later (Apple's submitting page, read
  2026-10-21), and new Xcode releases add support for new devices.

## Warnings are errors

*2026-10-23. Default: the owner left routine choices to the project.
Reversible if the owner objects.*

Every target (the app, its unit tests, its UI tests and any target added
later) treats a compiler warning as an error, in every build
configuration: `SWIFT_TREAT_WARNINGS_AS_ERRORS` and
`GCC_TREAT_WARNINGS_AS_ERRORS` in `project.yml`'s project-wide settings,
which every target inherits. A warning fails the build on CI and on a
Mac, so the pull request that causes one fixes it before it merges.

- **Why.** A warning nothing enforces is a warning nobody reads, and
  several of Brickson's rules show up first as one: a deprecated API
  (AGENTS.md, *Apple's current frameworks first*: never a deprecated
  one), a value computed and never used, code that can never run. On
  2026-10-23 `main` built with no compiler warning (CI's run on
  `f34e8ae`, Xcode 27.1), so turning this on cost nothing. Swift 6's
  concurrency checks (`SWIFT_STRICT_CONCURRENCY: complete`) were errors
  already and are unchanged.
- **Fix the code; never silence the warning.** Never
  `SWIFT_SUPPRESS_WARNINGS`, `GCC_WARN_INHIBIT_ALL_WARNINGS`,
  `-suppress-warnings` or `-w`, never this setting turned off to get
  green (the one exception is below), and never a change whose only
  purpose is to quiet the compiler while the problem stays: discarding
  the result that says whether a save worked breaks invariant 5.
- **Deprecations follow the minimum iOS.** The compiler warns about an
  Apple API only once it is deprecated in the oldest iOS the app runs on
  (*Minimum iOS, iPhone and iPad*: 26.0). An API deprecated in a later
  iOS, such as the audio session's interruption notice that Brickson
  observes beside its iOS 27 replacement (*Audio session notices*), warns,
  and so fails the build, the day the minimum reaches that iOS; the pull
  request that raises the minimum moves off it.
- **A new Xcode.** CI moves to Apple's newest Xcode by itself (*Build
  with Apple's current Xcode*), and a new Xcode can add warnings. Until a
  pull request fixes them, every pull request fails. That is intended:
  the move to a new Xcode "also fixes anything the new Xcode reports",
  and most fixes are a line or two.
- **When a safety fix cannot wait.** If a warning a new Xcode adds blocks
  a fix people need now, and fixing the warning is not quick, that pull
  request may set `SWIFT_TREAT_WARNINGS_AS_ERRORS` to `NO` in the
  `settings` of the one target the warning is in (`project.yml`), and adds
  a line here naming the warning, the target in backticks (the check in
  *A check for code the app must never contain* reads it), why it waits
  and who turns the setting back on. Never more targets than the warning
  is in, and never longer than the fix takes. The narrower route, keeping only the warning's
  diagnostic group a warning with `SWIFT_WARNINGS_AS_WARNINGS_GROUPS`
  ("Diagnostic Groups Remain Warnings"), does nothing while warnings are
  errors on Xcode 27.1: Xcode passes the group to the compiler before
  `-warnings-as-errors`, and the later flag wins. A deliberate unused
  value in a group named there still failed CI as an error
  ([`log/2026-10-23-warnings-as-errors.md`](log/2026-10-23-warnings-as-errors.md),
  *Verified*). Use that route only after a CI run shows it working, and
  only in the target named here, like the setting above (the check holds
  `SWIFT_WARNINGS_AS_WARNINGS_GROUPS` and `-Wwarning` to the same rule).
- **Release builds.** CI builds the Debug configuration only. Code under
  `#if DEBUG` (launch options, the keyboard probe) compiles differently
  in Release, so a warning only a Release build sees would first stop an
  archive. `scripts/test.sh device -configuration Release` compiles the
  Release configuration for a device, unsigned, on a Mac.
- **Clang.** Brickson has no C, C++ or Objective-C source, so
  `GCC_TREAT_WARNINGS_AS_ERRORS` changes nothing yet; it is set so the
  first such file follows the same rule.
- **Not covered:** warnings that are not the compiler's (the asset
  catalog, the linker, Xcode's offer to update to recommended settings)
  and runtime notices printed while tests run.

## Minimum iOS, iPhone and iPad

*2026-10-10 default, from the reference app. Decided 2026-10-21 from two
rules, after the owner set the first and left the rest to the project.
Reversible if the owner objects.*

iOS and iPadOS 26.0 or later, on iPhone and iPad. Mac ("Designed for
iPad"), Mac Catalyst and Vision Pro are switched off until someone decides
to support them. Every deployment target in `project.yml` matches the
first version written "or later" in this section (*A check for code the
app must never contain*).

The number follows from two rules. Check them again when Apple's next
major release drops devices, and move the number only as they allow.

1. **Brickson supports every device that can use eye tracking** (owner,
   2026-10-21: the app has to serve every stage of ALS). That means
   Apple's built-in Eye Tracking and the third-party eye trackers made for
   iPad. Both drive the system pointer (AssistiveTouch and Dwell Control),
   which finds standard controls through the accessibility tree. No app
   code takes part: invariant 1, standard `Button`s, is what makes eye
   tracking work, and custom gaze code is a hard stop.
2. **Every accessibility API in the project's map of Apple features by ALS
   stage stays reachable.** An API newer than the minimum is used behind
   `if #available`, with a path for older systems, never by raising the
   minimum.

What the rules gave on 2026-10-21, from Apple's and the vendors' pages:

- **Built-in Eye Tracking** runs on named models, not on a chip class
  (iPhone and iPad User Guides for iOS and iPadOS 18, 26 and 27, "Models
  that support Eye Tracking"). On iPhone: iPhone 12 and later, and iPhone
  SE (3rd generation). On iPad: iPad (10th generation) and later, iPad
  mini (6th generation) and later, iPad Air (4th generation) and later,
  iPad Pro 11-inch (3rd generation) and later, iPad Pro 12.9-inch (5th
  generation) and later. Every one of them runs iOS or iPadOS 27, so rule
  1 for Apple's feature alone would allow 27.0.
- **Third-party trackers** set the floor. eyeV's Skyle 3 works with
  "iPads with USB Type C" and "an iPad Pro of the 3rd generation or
  newer" (eyev.de), which includes the 2018 iPad Pro 11-inch (1st
  generation) and 12.9-inch (3rd generation). Those run iPadOS 26 but not
  27 (Apple's iPadOS 27 compatibility list). Tobii Dynavox's TD Pilot
  ships with an iPad Pro 12.9-inch and needs iPadOS 15.1 or later (its
  user's manual). No current tracker found supports a Lightning iPad, so
  none needs a system older than 26. Hence **26.0**: 27.0 would cut off a
  Skyle user on a 2018 iPad Pro.
- **APIs in the map** that are newer than 26.0 sit behind `#available`:
  `AccessibilitySettings.canOpenSettings(for:)` and two SwiftUI display
  values (26.4), the iOS 27 audio-session life-cycle notifications and
  VoiceOver test service (27.0), and the iPhone Duo reserved regions
  (27.1). Nothing the map needs requires more than 26.0 to build on
  (re-checked on Apple's pages on 2026-10-21: docs/ACCESSIBILITY.md,
  *Newer than iOS 26.0*).
- Also gained at 26.0: iOS 26 runs on iPhone 11 and later and iPhone SE
  (2nd generation), and iPadOS 26 on iPad (8th generation) and later and
  the 2018 iPads above, so people using touch, switches or Voice Control
  on those keep the app too.

## No outside packages

*2026-10-10. Default, from the reference app and invariant 9.*

Only Apple's frameworks. No Swift packages, no SDKs. Every dependency is
code that can break, track or change under the person relying on it.

## Apple's current frameworks first

*2026-10-22. The rule: owner. The exceptions and moves below: default,
adopted 2026-10-23; reversible if the owner objects.*

The owner asked on 2026-10-22 to build on the frameworks Apple is
investing in for the future: SwiftData, not Core Data; SwiftUI, not UIKit
"unless ABSOLUTELY necessary"; Swift Testing, not XCTest; App Intents, not
SiriKit. And to do it now, because "the longer it takes to do, the harder
it will be to update everything". AGENTS.md, *Apple's current frameworks
first*, holds the rule. This entry lists every exception, and a pull
request that adds or removes one edits its row.

**The audit of 2026-10-23** read every Swift file in the app, unit-test
and UI-test targets, and `project.yml`, against Apple's documentation for
the Xcode then current (27.1, with the iOS 27.1 SDK and Swift 6.4). There
was no Core Data, SiriKit, Combine, `ObservableObject` or deprecated API,
and the unit tests used only Swift Testing. It moved:

- The UI tests' check that quick-control words are drawn whole, from
  `VNRecognizeTextRequest` to Vision's Swift API, `RecognizeTextRequest`
  (iOS 18), in one helper (`RenderedWords`) that the unit tests share.
  There `RenderedWordsTests` runs it on kept captures, so a recognizer
  that stops reading whole labels, or a match that accepts part of a
  word, fails on every run; it also pins the request's settings (fast,
  English only, no language correction, no supplied words).
- The audit runner's six tests, from XCTest in the UI tests to Swift
  Testing in the unit tests: they drive no app.
- The Personal Voice stand-in's answer, from `DispatchQueue.global()` to a
  detached task.
- Settings' inline titles, from `navigationBarTitleDisplayMode` to
  `toolbarTitleDisplayMode` (iOS 17).
- Three copies of UIKit's system background, into one: `Palette.screen`.

**Imports say what a file uses.** A file that uses UIKit's own types
imports UIKit by name, even where `import SwiftUI` or `import XCTest`
would bring it in; a file that uses none does not import it. SwiftUI's
bridges to UIKit (`UIHostingController`, `UIViewControllerRepresentable`)
and its modifiers typed with UIKit values (`keyboardType`) are SwiftUI's
own API and need no UIKit import. The table below, not a search for
imports, is the complete record. `scripts/forbidden-code.py` reads it: an
app file that uses one of these and is not named, in backticks, in the
Where cell of a row for it fails the unit tests (*A check for code the
app must never contain*).

**Kept, and why.** Each row is a legacy framework or API that no current
one replaces with no loss.

| What | Where | Why | Revisit when |
|---|---|---|---|
| XCTest and XCUIAutomation | UI tests | Until Xcode 27.3, Swift Testing could not launch or drive an app. Apple: "UI automation and performance testing APIs are only available in XCTest" (WWDC26, "Migrate to Swift Testing"), and the XCTest page says to "continue to use XCTest for user interface tests" (still so on 2026-12-18). Xcode 27.3's release notes say Xcode "now supports writing UI tests with Swift Testing and `XCUIAutomation`"; whether Brickson's UI tests can move to it with no loss is not checked yet. | Swift Testing can drive an app. *Met by Xcode 27.3 on 2026-12-18, so the revisit is due:* a pull request of its own checks whether Swift Testing does the UI tests' job with no loss (docs/log/2026-12-18-xcode-27-3.md, *Follow-ups*). |
| UIKit types in UI tests: `UIDevice` (its idiom and system version), `UIDeviceOrientation`, a screenshot's `UIImage`; in the opt-in slide probe, `UIAccessibility.isBoldTextEnabled` and `UILargeContentViewerInteraction.isEnabled` | `GetAttentionOnHomeTests`, `HeldSlideProbeTests`, `HomeAccessibilityOrderTests`, `HomeLayoutTests`, `HomeReachabilityTests`, `HomeSizesTests`, `KeyboardProbeTests`, `LaunchHelpers`, `LaunchTests`, `LibraryTests`, `SettingsOnHomeTests` | XCUIAutomation's own API uses these types (`XCUIDevice.orientation`, `XCUIScreenshot.image`) and reports no device idiom. Nor does it report whether Bold Text or the large content viewer is on, which the probe records beside each result. | With the row above |
| `UIView.setAnimationsEnabled(_:)`, and `UIView.areAnimationsEnabled` in its tests | `LaunchAnimations`, `LaunchAnimationsTests` | Only for a UI test's launch (*Tests*, 2026-11-13): XCTest waits for UIKit's animations, the keyboard's and presentations' among them, and on iPad that wait stopped being answered. It does not stop every one: a keyboard leaving with its screen still animates (*Tests*, 2026-12-22). SwiftUI's `Transaction.disablesAnimations` would have to wrap every change the app makes, and does not reach the keyboard's animation. Apple documents this method for turning UIKit's animations off (not deprecated, read 2026-11-13). | XCTest's wait is fixed, or XCTest gains a switch of its own |
| `UIContentSizeCategory.DidChangeMessage`, `UIApplication.connectedScenes`, `UIWindowScene.windows` and `UIView.layoutIfNeeded()`; in its tests, a `UIHostingController` in a `UIWindow` and the notice posted by name | `LaunchTextSizeRedraw`, `LaunchTextSizeRedrawTests` | Only for a UI test's launch (*Tests*, 2026-12-22): it draws a new text size as the fixed wait of Apple's text-size checks begins, ahead of the screen's refresh. SwiftUI has no way to ask for a redraw at once. The notice is heard through its current, typed message. The test posts it by name with the screen and the new size, because that is how Apple's check was seen to post it. | Apple's check waits until the size is drawn |
| `UIApplication.isIdleTimerDisabled` | `BricksonApp` | Invariant 12. SwiftUI has no way to keep the screen awake; Apple documents this property for it. | SwiftUI gains one |
| A `UIApplicationDelegate` answering `application(_:shouldAllowExtensionPointIdentifier:)`, given to SwiftUI with `UIApplicationDelegateAdaptor`; `UIApplication` in its tests | `BricksonAppDelegate`, `BricksonApp`, `BricksonAppDelegateTests` | Refusing other apps' keyboards (*Third-party keyboards refused in 1.0*). SwiftUI has no way to refuse an app extension; Apple documents this delegate method for it (not deprecated, iOS 8 and later, read 2026-10-23), and the adaptor as how a SwiftUI app handles app-delegate callbacks. | SwiftUI gains a way |
| `UIFont` (text-style sizes, weights, line heights), `NSString.size(withAttributes:)`, `UIImage.SymbolConfiguration` | `LabelFont` | `WordFit` measures words before layout, as a plain tested type. SwiftUI measures text only inside a view hierarchy (`Text.Layout`; `ViewThatFits` failed Apple's accessibility audit). iOS 26's `Font.resolve(in:)` gives a point size and a Core Text font, but measuring a word still needs UIKit or Core Text, and resolving a font outside a view is undocumented. | Under *Planned moves* |
| `UIColor.systemBackground` | `Palette.screen` | The colour `PaletteTests` measures as "the screen", and pins `Palette.screen` to. SwiftUI has no colour of its own for it, and its background style changes with the container. | SwiftUI gains a system background colour |
| `SFSafariViewController` in a `UIViewControllerRepresentable` | `PrivacyPolicyView` | The web version opens in Safari's in-app view (*The privacy policy ships inside the app*). SafariServices has no SwiftUI view. iOS 26's `OpenURLAction.Result.systemAction(_:prefersInApp:)` only prefers an in-app browser: Apple does not say how it is presented or when it opens Safari outside Brickson instead, and it gives Settings no state to hold its idle reset while the page is open. | Apple documents that presentation |
| `DispatchQueue.main.async` | `SpeechSynthesizing` (`forward`) | The main queue runs blocks in order; separate tasks do not. A finish that overtook the progress report before it would make a cut-off phrase read as complete (*A phrase the system cuts off*; `OffMainThreadCallbackTests`). An `AsyncStream` keeps order but changes how speech reports interleave with the session's notices. | — |
| A serial `DispatchQueue` of its own, whose work resumes the waiting task through `withCheckedContinuation`; in its test, a `DispatchSemaphore` holding the stand-in read | `SpeechSynthesizing` (`SystemVoiceCatalog`), `OffMainThreadCallbackTests` | Reading the installed voices. `AVSpeechSynthesisVoice.speechVoices()` is the only way to list them and is synchronous, and inside it iOS's speech framework blocks the calling thread on a semaphore while its own executor fetches the list. From a task, that blocks one of Swift concurrency's few threads, and the framework logs "unsafeForcedSync called from Swift Concurrent context". Apple's guidance for a blocking call is a Dispatch queue bridged with a continuation (WWDC22, "Visualize and optimize Swift concurrency"). A task executor of the app's own would still run the read inside a task, which is what the framework's check flags, and needs a thread beneath it anyway. The test's semaphore waits as the framework's read does, with a timeout on a monotonic clock, so a regression fails instead of hanging; `NSCondition` times out only at a `Date` (*The voice list never holds up launch*). | AVFoundation gains an asynchronous voice list |
| `NotificationCenter.addObserver(forName:object:queue:using:)` | `AudioSessionEvents`, `SpeechService` | Foundation's typed messages (iOS 26) exist for none of these notices: interruption, route change, media services, available voices. iOS 27's life-cycle notice has one (`AVAudioSession.DidBecomeInactiveMessage`), but Apple does not say what it does with a notice that has no context, and `AudioSessionEventsTests` posts one. | Under *Planned moves* |
| Key-value observation of `outputVolume` | `AudioSafetyMonitor` | Apple offers no other way to observe the system volume. | — |
| `UIColor` and `UITraitCollection` | `PaletteTests` | Invariant 6 measures every pair under Increase Contrast too. SwiftUI's `colorSchemeContrast` "depends entirely on user settings, and you can't change it", so SwiftUI cannot resolve a colour for Increase Contrast. | SwiftUI can |
| `UIImage(systemName:)` | `StarterPhrasesTests`, `LibraryRulesTests` | Only UIKit reports a symbol name that does not exist; SwiftUI's `Image(systemName:)` cannot fail. | — |
| `UIHostingController.sizeThatFits(in:)` | `StarterLabelFitTests` | The exact size SwiftUI gives a label, to within half a point. SwiftUI's `ImageRenderer` draws pixels, and Apple does not say its size is unrounded. | — |
| A `UIHostingController` shown in a `UIWindow` | `SwiftDataBehaviourTests` | Checks that SwiftUI's `modelContainer` leaves the library's autosave off, which happens only for a view on screen; a unit test has no SwiftUI way to put a view in a window. | — |
| `INAlternativeAppNames`, SiriKit's Info.plist key | `project.yml` | App Intents has no way to give the app other names. Apple's App Shortcuts sessions say `.applicationName` includes these names; SiriKit's article says they need an Intents extension (*App identity*). | R2's Siri device check |
| In the experiments' probe app only: `UIApplication.isIdleTimerDisabled`, `UIAccessibility.post(notification:argument:)` with `.pauseAssistiveTechnology` and `.resumeAssistiveTechnology`, and `UIAccessibility`'s status values | `ProbeSystem` | The probe measures them (*A probe app for the experiments, kept out of Brickson*). SwiftUI has no way to keep the screen awake or to pause VoiceOver or Switch Control, and none to read whether AssistiveTouch, Guided Access or Shake to Undo is on. Where SwiftUI has a value too (VoiceOver, Switch Control, Reduce Motion), the probe reads UIKit's beside it to compare the two (A-27). | With the probe |

Siri and Shortcuts (R2) are built with App Intents and App Shortcuts. A
SiriKit Intents extension is added only if R2's device check shows the
app's other names need one, with its row here.

Not legacy, so not listed: AVFoundation's speech, player and audio
session, with their delegates (Apple has nothing newer for them); the
Accessibility framework; `Logger`; Foundation, including its
`NSString`-bridged methods; Vision; SwiftUI modifiers typed with UIKit
values.

**Planned moves.** Current APIs that can replace a legacy one, each
needing a Mac or its own pull request:

- Personal Voice permission through `AVSpeechSynthesizer`'s async
  `requestPersonalVoiceAuthorization()` instead of its completion handler,
  which would retire the off-main closure `forwardingAnswer` guards. *(the
  next speech or Voice Settings thread)*
- `LabelFont` measuring with SwiftUI's resolved font (`Font.Resolved`,
  iOS 26) instead of building its own `UIFont`, which could replace the
  Bold Text guess (`boldTextUIFontWeight`) with the font SwiftUI draws;
  `StarterLabelFitTests` decides on a Mac. *(the layout engine)*
- UI tests waiting with XCUIAutomation's `wait(for:toEqual:timeout:)`
  where a wait watches one property, and AGENTS.md's gotcha with them.
  *(Test seams and CI evidence)*
- iOS 27's typed audio-session messages, once the minimum iOS is 27 or a
  Mac check shows a notice without context still arrives (*Audio session
  notices*). *(the speech engine)*

**Planned uses, not built yet.** Each gets its row when it lands, after
checking SwiftUI still lacks the API: a wrapped UIKit text view to turn
off inline predictions (*Typing uses Apple's keyboard*), and UIKit's
`prefersCrossFadeTransitions` before iOS 26.4
([`ACCESSIBILITY.md`](ACCESSIBILITY.md)).

## No servers, accounts, ads or analytics

*Invariant 9.* Everything stays on the device. The privacy manifest
(`Brickson/Resources/PrivacyInfo.xcprivacy`) declares no tracking and no
collected data; `AppBundleTests` pins it.

## Price not decided

*2026-10-12. Owner.*

The owner has not decided Brickson's price. Until they do, nothing in the
repository, the website (`site/`), the app or the project's documents
states one: not "free", not "paid", no amount. Describe Brickson by what it
does ("an iPhone and iPad app that speaks for people living with ALS").
"Free" about other things, such as Xcode, a free Apple Account or GitHub
Pages, is fine. The reference app's handoff called its successor free, and
earlier documents here copied that; the owner never decided it.

## App Store category

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

Brickson's primary App Store category is **Utilities**, with no secondary
category. Apple defines Utilities as apps that "solve a problem or complete
a specific task", which speaking for someone is; Medical is for medical
education, information management or health reference, which Brickson is
not. A primary or secondary category of Medical or Health & Fitness would
also require declaring, on the product page, whether the app is a regulated
medical device in the US, UK and EEA, a legal question an individual
developer should not answer alone. People find AAC apps by searching, so
the category costs little in discovery. The reasons and Apple's sources are
in docs/APP-STORE.md, section 5. The reference app's release checklist
proposed Medical; this replaces it.

## Age rating answers

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

Brickson answers every age-rating question No or None, which gives 4+.
The one question that needs care is Medical or Treatment Information:
the answer is None, because starter phrases such as "I need my medication."
are the person's own words to the people nearby, not guidance on managing a
condition. Infrequent would make the app 13+. The full answers are in
docs/APP-STORE.md, section 6. Re-answer when the starter phrases, an in-app
web view or caregiver alerts change what the app contains. *2026-11-19:*
Apple added two questions, Shared Location and Dating and Relationships,
asked from 2026-11-16 and due from every app by 2027-01-12; Brickson
answers No to both, since it has no location code and no such feature
(docs/APP-STORE.md, section 6). Whether US state
age-assurance laws require the Declared Age Range API is **not** decided
here; any age check must never cover or block communication (invariants 2
and 10).

## Versioned storage

*2026-10-10. Default.*

The phrase library is stored with SwiftData in a versioned schema
(`PhraseLibrarySchemaV1`) with a migration plan
(`PhraseLibraryMigrationPlan`), from the very first release. Every later
version must migrate from whatever 1.0 ships. To change a stored model:
add `PhraseLibrarySchemaV2` with copies of the models, add a migration
stage, move the `PhraseCategory` and `Phrase` type aliases, and never edit
V1. Models carry a stable `uuid` for backups, restores and (later) Siri and
Shortcuts.

Every schema version has a saved store (2026-11-12, the follow-up of
`docs/log/2026-10-21-library-core.md`). A store the app wrote with each
version is committed in `BricksonTests/SavedStores`
(`library-v1.0.0.store` for version 1) and never rewritten, and
`SavedStoreTests` opens each with today's schema and launch on every
unit run: it must open, the launch must neither seed nor repair it,
every row must come back byte for byte, Home must show every category
and phrase in its place, and an edit must save. A test fails while a
version in `PhraseLibraryMigrationPlan` has no saved store or no record
of what it holds (`SavedLibraryStore.all`). The store is made on CI, not
by hand: every unit run writes the newest version's contents with
today's models and keeps the files in its results, and the pull request
that adds a version commits the files its own run kept
(`docs/log/2026-11-12-stores-from-every-version.md`, *Making the next
version's store*). The saved store was written by its version's models
as they were, so it is also opened against any later edit of that
version, which this section forbids.

Deleting a category does not cascade to its phrases (`.nullify`); the code
that deletes a category deletes its phrases in the same save
(docs/LESSONS.md, "Never roll back a cascade delete").

## Every save is explicit

*Default, adopted 2026-10-21: the owner left these choices to the project.
Reversible if the owner objects.*

SwiftData saves a container's main context by itself ("autosave") unless
told not to. Brickson turns that off on every path out of
`PhraseLibraryLaunch.prepare` (pinned by `PhraseLibraryTests` and, through
SwiftUI, by `SwiftDataBehaviourTests`), and Home only reads through that
context. Every change to the library is planned first as plain values
(`LibraryEdit`), then written by `LibraryEditor.apply` in a context of its
own and saved once. If the save fails, that context is thrown away:
nothing reached the store, Home never saw the change, and `rollback()` is
never called (docs/LESSONS.md, "Never roll back a cascade delete"). Before
writing, the applier checks that the store still matches the library the
plan was made from, so a plan made before another edit landed is refused
instead of undoing that edit.

Screens keep identities (`uuid`) and fetch afresh across an edit, never a
model object. What SwiftData does when a held object is deleted elsewhere,
and the other SwiftData behaviours this rests on, are probed by
`SwiftDataBehaviourTests` (questions S1 to S4 in
`docs/log/2026-10-21-library-core.md`).

Home draws its phrases from a query of phrases, never through a
category's relationship (`HomeView`; `CategorySelection.phrases(of:in:)`).
Read through its category, a phrase edited in the Library's own context
kept its old words and place on Home (CI's iPad, 2026-11-05), while
added and deleted phrases and a renamed category showed: the query of
categories seems to be read again only when a category's own row
changes. Any later screen that shows
the library while it can change reads each kind of model through a
query of that kind (`SwiftDataBehaviourTests.s2bAQueryOfPhrasesShowsWordsAndPlacesSavedElsewhere`;
docs/log/2026-11-05-library-screen.md).

The launch's own writes, the seeder filling an empty store and the
emergency repair (*The emergency category is always there*), are not
edits, but follow the same rules: a context of their own, one save, no
`rollback()`, and a failure test for each save.

Rejected: editing in the main context and undoing a failed save with
`rollback()` or with hand-written inverse edits. The first crashes after
a delete, even without a cascade (S4, issue #19); the second is more code with more ways to half-change.

## No iCloud sync in 1.0

*2026-10-10. Default; recommended to the owner.*

The library stays on the device (`cloudKitDatabase: .none`). Sync brings
conflicts, account states and failure modes that a person who cannot speak
must never meet mid-sentence. The models already follow SwiftData's iCloud
rules (defaults on every property, optional relationships, nothing unique),
so sync could be added later without a migration. Backup by file comes
first (docs/PORTING.md, step 2). `PhraseLibraryTests` pins `.none` on the
app's store.

## The screen stays awake

*Invariant 12.* While Brickson is open, the screen never dims or locks
(`ScreenWakePolicy`): many people using it cannot unlock their device. It
is not a setting on the person's path. Whether touch users, who can unlock
their own device, should be able to turn this off is an open question for
the stage profiles.

## Background audio

*2026-10-10.* `UIBackgroundModes` includes `audio`, and speech uses the
`.playback` audio session, so a sentence keeps playing when the device
locks or another app opens, and the Get Attention alarm (once ported)
keeps sounding until it is stopped. App Review allows background audio
only for its intended purpose (guideline 2.5.4), so:

- never play silent audio to keep the app alive;
- in the App Review notes, give steps that show it, for example: "Choose a
  long phrase, then lock the device: speech continues."

**When the session is released.** *2026-10-21. Default, adopted
2026-10-21: the owner left these choices to the project. Reversible if the
owner objects.*

One object owns the shared audio session, `AudioSessionCoordinator`.
Speech and the Get Attention alarm each hold it while they play
(`acquire(for:)` and `release(for:)`), so neither can configure or release
it underneath the other. In 1.0 it is never deactivated
(`AudioSessionLeasePolicy.keepActive`): the next phrase never waits for
activation (invariant 2) and a release can never cut the alarm off. The
cost: music or a podcast that speech interrupted does not resume by itself.
`.releaseWhenIdle` (deactivate with `.notifyOthersOnDeactivation` once
nobody holds the session) is built and tested but unused until a device
check shows the first syllable is not lost over Bluetooth and the next
phrase does not wait.

The session is `.playback` in mode `.default`, set at launch without
activating. The reference app used `.spokenAudio`, which lets another app's
spoken prompt (a navigation direction, say) pause the person's sentence or
the alarm. When an activation is refused (during a phone or FaceTime call),
it is retried mixing with other audio, so the sound plays rather than
failing silently; a refusal of both shows "Audio failed".

*2026-11-19.* That retry mixes but does not duck other audio
(`.duckOthers`). Apple's documentation for the option says ducking lasts
from activation until the session is deactivated, and to use it only for
a few seconds at a time; with `.keepActive` the session is never
deactivated, so other audio, a call included, would stay lowered after
the phrase. Ducking is decided together with `.releaseWhenIdle`, after
that device check.

Before: "Open, decide with the Get Attention port (step 1): when to release
the audio session." The reference app activated before speaking and never
deactivated; Brickson keeps that behaviour, now in one place.

## Get Attention

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

The alarm (`AttentionAlertPlayer`, rules in `AttentionAlertStatus`) is a
looping tone, `Brickson/Resources/AttentionTone.wav`, ported from the
reference app.

- **Start-only.** Get Attention only starts it; a second activation while
  the tone really plays changes nothing. Only Stop, a separate control in a
  different place, ends it (invariant 10). On Home, Get Attention sits
  directly under Emergency and Stop in a well of its own at the top of
  the categories' leading column, with a category under it (*Get
  Attention and Stop on Home*; the slot plan put Stop directly below
  Emergency, and this said "above" under an earlier order of Home's
  regions).
- **Speaking never silences it.** While a phrase speaks, the tone drops to
  `AttentionAlertStatus.toneVolumeWhileSpeaking` (0.32, about 10 dB down),
  and comes back to full when the phrase ends, however it ends. The level
  is not measured yet: a listening check on a device sets it.
- **Never resumes by itself.** An interruption (a call, Siri, another app's
  alarm), a lost output, a media-services loss or reset, or a player error
  stops it and shows "Alert stopped"; one Get Attention activation
  restarts it (invariant 4). A lost output stops it too, as in the
  reference app, because the tone would otherwise move to a speaker no one
  chose.
- **Checked every second while it sounds, and on returning to the
  foreground.** A tone that went quiet without a report shows "Alert
  stopped" rather than "Sounding" over silence, and a repeat activation
  restarts a quiet tone instead of being absorbed. When the session could
  not be activated, the tone is tried anyway (it may still play), Home
  shows "Audio failed", and a repeat activation retries the session
  instead of being absorbed, since the tone may be muted by the silent
  switch (Codex review of PR #16). That retry replaces the tone, but the
  tone already sounding plays on until its replacement has started, so a
  retry that cannot start one never silences it (Codex review of PR #38).
  **Open:** when that retry does activate the session but its new tone
  cannot start, the kept tone sounds on under "Sounding" with no warning,
  though it was started without the session; a later phrase that
  activates the session clears "Audio failed" the same way. Whether
  activation alone makes such a tone heard with the silent switch on is
  for a device check; if it does not, the alarm needs a warning of its
  own (review of PR #38).
- **No time limit and no flashing.** It sounds until someone chooses Stop.
- **The tone itself is a placeholder.** Before release it is replaced with
  a harmonic-rich tone that carries through a closed door and is easy to
  locate, checked on a device from the next room.

## A phrase the system cuts off

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

The system can report a phrase it stopped as finished, and can do so before
its interruption notice arrives (code audit M1). Speech therefore records
how far the synthesizer said it got (`speechSynthesizer(_:willSpeakRangeOfSpeechString:utterance:)`,
generally once per word), and `SpokenUtteranceTracker` reads a finish whose
reports never reached the final word as an early ending. An early ending
alone shows nothing, because some voices skip reporting the last word; an
interruption or media-services reset within 3 seconds
(`cutOffCorrelationWindow`) confirms it, and Home shows "Stopped — Again".
A lost output confirms it too, but a phrase still speaking when the output
vanishes carries on through the new one and shows nothing. A phrase that
reported no progress at all is trusted.

If the session could not activate for the phrase, an unexpected end shows
nothing new: "Audio failed" is already showing, and replacing it with
"Stopped — Again" sent the reference app round a loop of Again activations
that failed the same way (code audit L3).

**Pause and carry-on reports are logged, not acted on yet.** *2026-11-19.
Default: an objective safety call the owner left to the project.
Reversible if the owner objects.* The synthesizer's pause and carry-on
reports (`speechSynthesizer(_:didPause:)` and
`speechSynthesizer(_:didContinue:)`) are forwarded like its other reports
and logged, without the phrase's words, saying whether each was for the
phrase still current and how long it waited to reach the main thread
(it is stamped as it arrives); nothing else changes. Brickson never calls
`pauseSpeaking(at:)`, and Apple documents the pause report for a pause
made that way, so whether the system also sends one when a call, Siri or
another app's alarm pauses speech, in which order with the interruption
notice, and whether such a pause is ever lifted a moment later, are not
known. Device check S2, step 4, reads the log for them. Until then a
paused synthesizer is found as before: by the interruption notice, or by
the speech watchdog within one and a half seconds
(`theWatchdogStopsASynthesizerLeftPaused`). Treating a pause report as a
cut-off waits for that check: acting on it now could show "Stopped —
Again" over a phrase that would have carried on, or rely on a report
that never comes.

## A phrase that does not start

*2026-11-17. Default: an objective safety call the owner left to the
project. Reversible if the owner objects.*

The system's speech service can accept a phrase and never begin it, while
the synthesizer goes on saying it is speaking. On CI (pull request #122,
run 44037184309, iPad part 3) Yes was tapped at 07:49:21; the synthesizer's
voice lookup for it did not answer until 07:52:09, no audio started before
the test relaunched the app at 07:52:49, and Home showed "Speaking" throughout,
because the missed-finish watchdog only acts on a synthesizer that has gone
quiet. On a device that would be a phrase the person never heard, with
nothing on screen to say so (invariants 4 and 5). Pull request #120's
`LaunchTests` failure at the older 30-second wait looked the same: the
same test, with "Speaking" still showing.

**The rule.** The speech watchdog (`SpeechService`) also checks each
utterance against `SpokenUtteranceTracker.startLimit`, 15 seconds from the
moment the app is asked to speak it, before it stops any earlier phrase,
activates audio, looks up the voice and hands it to the synthesizer. An
utterance that by then has sent
neither a start report (`speechSynthesizer(_:didStart:)`, which Apple
documents as the moment speech begins) nor a word report
(`willSpeakRangeOfSpeechString`) is stopped and treated as cut off, after
a second look half a second later so a report already on its way can land,
as for a synthesizer gone quiet:

- a phrase shows the existing warning that names the way back: "Stopped —
  Again", "Stopped: Phrases" while typing, "Stopped — Back" under a screen
  over Home, with their full sentences for VoiceOver;
- a Settings voice sample only clears "Speaking", since it cannot be
  repeated with Again;
- when the audio session never activated, "Audio failed" stays, as in
  "A phrase the system cuts off" (code audit L3).

A phrase that began in time is never stopped by the limit, however long
it then speaks.

**When the watchdog cannot look.** A slow audio activation or voice
lookup holds the main thread, where the watchdog runs; on CI a voice
lookup took almost three minutes. So the limit is also checked outside
the watchdog, against the start limit and its half-second second look
(`SpeechService.latestStart`, 15.5 seconds): a phrase held up that long
or longer before the synthesizer has it is never handed over, and one
whose first start or word report is stamped that late is stopped as soon
as the report reaches the main thread. Both
show the same warning as above. Without this, a phrase held up past the
limit could begin before the watchdog's next look and be kept, sounding
minutes after it was chosen (a review on the pull request found it).

**Why it is stopped, not left to sound later.** A phrase heard minutes
after it was chosen can answer a question nobody is asking any more (Yes
to a different question), and nothing may sound without the person's
action (invariant 4). Stopped, it can be said again with one activation:
Again, or the same tile, which is no longer absorbed as a repeat of a
phrase still "speaking".

**Why 15 seconds.** Long enough for a slow first phrase: in the same CI
run, on an overloaded iPad simulator, the first sound of each of five
later launches came 1.9 to 4.9 seconds after the phrase's voice lookup
and 3.1 to 5.4 seconds after the test began its tap or press (from the
app's and the test's own logs in the result bundle). The limit counts
from the moment the app asks for the phrase, which falls between the
two, so the slowest healthy start took between 4.9 and 5.4 seconds. The
2026-10-25 simulator controls
([speech diagnostic](evidence/2026-10-25-duo-design/speech-diagnostic/README.md))
reported their start 0.03 to 0.08 seconds after asking and their first
word 0.6 to 1 second after. Fifteen seconds is nearly three times the
slowest healthy start (2.8 times 5.4 seconds). Short enough that the person learns a
phrase will not be heard before the 20 seconds after which the app
already treats a synthesizer that reports nothing as possibly stuck
(`SpokenUtteranceTracker.repeatWindow`). `SpokenUtteranceTrackerTests`
pins both bounds: at least twice the slowest healthy start, and under the
repeat window.

**Why a start report or a word, not words alone.** Brickson already
trusts a phrase that reports no words at all ("A phrase the system cuts
off"); if only words counted, a voice that reports none would have every
message longer than the limit stopped while it was being heard.

**Counted from the ask, audio and voice lookup included.** Stopping an
earlier phrase, activating the audio session and looking up the chosen
voice all happen on the main thread before the synthesizer has the
phrase, and the voice lookup can wait on the system's voice service. That
time counts against the limit,
because what the limit guards is how late after the person's choice a
phrase would sound: one that has not started 15 seconds after it was
asked for is late whatever held it up, and stopping it follows the rule
above. A review on the pull request proposed starting the count after
the lookup; declined for that reason, and because the synthesizer looks
the voice up again as it takes the phrase (`SystemSpeechSynthesizer`), so
the count could not start after every lookup anyway. A later review found
that the first version started the count after the audio session
activated, contrary to this rule; it now starts before
(`SpeechServiceTests`, `aSlowAudioActivationCountsAgainstTheStartLimit`).

**Evidence kept for the limit.** A start of one second or more is
logged at notice level as "Speech began N ms after it was asked for",
whichever report shows it first (the start report, or a word from a
voice that sends no start), and
a phrase the limit stops at error level, numbers only and never the
words, so a CI result bundle or a device's log shows how close real
starts come. A start of 7.5 seconds or more (half the limit) is new
evidence to revisit the limit with. The measurement is taken from the
first report the app handles. A review proposed ordering the reports by
the time each was stamped instead, in case the start report is handled
after a word; declined, because each report is stamped as it arrives and
passed to the main queue in arrival order, so the two can differ by at
most the moments it takes to pass one along, against a log threshold of
one second and a limit of 15.

**What it does not catch.** A phrase the synthesizer begins after
`latestStart`, while its own voice lookup held the main thread, can be
heard for the moment it takes to stop it. A start report sent for speech
that is never heard, and a phrase that began and then stays "speaking" with no finish
(the 2026-10-25 diagnostic) still show "Speaking": the first is not
known to happen, and the second is the open gap the diagnostic records.

**The words on screen.** The limit reuses "Stopped — Again" and its
sentence, "Speech stopped unexpectedly. Choose Again to repeat it." A
plainer warning for a phrase that never began (such as "Not spoken —
Again") would be new words on Home, which is the owner's call; it is
recorded as a proposal in docs/HANDOFF.md, not built.

## Audio session notices

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

One adapter, `AudioSessionEvents`, observes the session's notices and hands
each subscriber (the audio warnings, the coordinator, speech, the alarm) a
plain `AudioSessionEvent`. iOS 27 deprecates the interruption notice in
favour of life-cycle notices, because the old notice can lose its ending
(Apple, "Handling audio interruptions"). Built with the iOS 27 SDK (Swift
6.4, Xcode 27) and running on iOS 27, the adapter also observes
`didBecomeInactiveNotification` and reads its `DeactivationContext`: a
deactivation the app did not ask for is an interruption. It keeps the old
notice too, which Apple still documents; every subscriber treats a second
report of the same interruption as nothing new. Only an interruption's
beginning matters, since its ending would only be a cue to resume, which
Brickson never does by itself. Drop the old notice once the minimum iOS
version is 27.

## Orientations

*2026-10-10. Default, from the reference app (its D2).*

iPhone: portrait only, for now. iPad: all four orientations (iPadOS
multitasking requires them). The reference app locked the phone to portrait
because its phone layout lost Emergency off screen in landscape at large
text sizes. Brickson revisits this when the layout engine is ported
(docs/PORTING.md, step 4); until then, `AppBundleTests` pins it.
*2026-10-23:* iPhone Duo's inner display ignores this setting ("The inner
display doesn't honor your supported interface orientations", Apple), so
Home already meets a landscape phone window there (*iPhone Duo*, below).

## iPhone Duo

*2026-10-23. Default: the owner left routine choices to the project.
Reversible if the owner objects. The two choices under* The fold *are the
owner's.* Apple's words, with dates and links, and the assessment behind
this entry are in
[`docs/log/2026-10-23-iphone-duo-readiness.md`](log/2026-10-23-iphone-duo-readiness.md).

iPhone Duo is Apple's foldable iPhone (on sale 2026-10-23): a compact
outer display with iPhone size classes, and an inner display with regular
size classes in both directions that can be partially folded. It has Eye
Tracking, so *Minimum iOS, iPhone and iPad*, rule 1, already requires
Brickson to run on it.

- **Brickson ships optimized for iPhone Duo.** Apple treats an app built
  with the iOS 27.1 SDK or later as optimized for it: the app fills both
  displays, and system bars can turn vertical. *Build with Apple's
  current Xcode* already builds that way (Xcode 27.1 on 2026-10-23), so
  there is nothing to switch on and no reason to build with an older SDK.
- **iPhone Duo screenshots in every submission**, the first one included:
  Apple requires them from April 2027, and they earn the "optimized for
  iPhone Duo" badge before then (docs/APP-STORE.md, section 9).
- **Ready before the first submission.** docs/ROADMAP.md, R0 item 13, is
  inside the release gate: the checks there are logged before a build
  goes to App Review.
- **One layout, every pose.** No layout is made for a pose (book, laptop
  or tent): Apple says "You don't want to tie functionality to a specific
  pose", and invariant 8 lets only sizes and spacing change. Home's
  arrangement keeps coming from the space it is given; a fold or the
  camera is part of that space (reserved regions), never a device check.
- **The hinge drives nothing.** `onHingeChange` reads the fold's angle
  "for driving interactions or effects" (Apple). Folding is a gesture, so
  it never speaks, alarms, changes data or moves a control (invariants 1
  and 9), and Apple itself says "For layout, use the arrangement and
  region APIs."
- **No arrangement view on Home.** `ArrangementView` can show only its
  primary view when its axis does not fit; Home's regions must all show in
  every state (invariants 2 and 10). Settings may use one later, in a
  pull request that scores it.
- **Settings keeps the system's bar placement**, as the HIG asks ("In
  general, don't override the default bar placement"): its standard Back
  may sit in a vertical bar on the outer display. Before release, item 13
  scores where Back lands and what is nearest afterwards; if that fails,
  `toolbarVerticalBehavior(.disabled)` on Settings is the fallback, in a
  pull request that records why.
- **One window.** Brickson does not ask for more than one window (no
  `UIApplicationSupportsMultipleScenes`): two windows would be two Homes,
  each with its own Emergency and its own voice. Apple: "If your app
  supports this on iPad, it will on iPhone Duo as well." Item 13 checks
  that a second window cannot open.
- **Orientations** stand as recorded above. The iPhone landscape decision
  also measures the outer display in landscape, the pose Apple describes
  as a tent on a table.

### The fold

*2026-10-23. The owner accepted both recommendations below, and has not
held an iPhone Duo yet. Reversible: look again once R0 item 13 has run
Brickson in the iPhone Duo simulator, and again on a device.*

Both change where Home's controls are on iPhone Duo's inner display, so
they were the owner's to choose, not defaults. The layout engine builds
them in R0 item 13.

1. **When the inner display is partially folded, Home keeps its controls
   off the fold.** Apple: "buttons are tough to tap when they land right
   in the fold", and its own components move theirs aside. It does this
   by widening the gap at the fold and nothing else, as Apple shows for
   a grid ("preserve the outer margins while increasing the spacing
   around the hinge"): every control keeps its region, its
   order and its neighbours, and only spacing changes, which invariant 8
   allows. The cost: folding changes frames under a resting look, as
   rotating does today, so dwell scoring covers folding first. Not
   chosen: leaving controls where they are (a gaze or a finger meets a
   curved, hard-to-hit spot), or moving whole regions to one half, as
   Apple's displacement pattern does (it moves controls).
2. **On a display that has a fold, Home uses an even number of
   columns.** The HIG: "In a grid-style layout, prefer an even number of
   columns so content divides cleanly." The slot plan has three columns
   at compact widths and five at regular ones (*Home's slot plan*), and
   the stand-in grid three where they fit, so a column can sit on the
   fold. The count is chosen from whether the window has a fold at all,
   folded or flat (Apple: "prefer even numbers of columns when a
   division region is present regardless of its active state"), so
   folding never changes a count. The cost: the inner display gets a
   different column count from an iPad window of the same width. That is
   still a layout from the space available, because a fold is part of the
   space, but it is a change to the slot plan for that display. Which even
   count comes from the space and the profile's floors, like every other
   count.

   Invariant 8 still holds. Its column counts are fixed against content,
   use and time, and the slot plan already takes three or five from the
   width. This count comes from the space too (a fold is part of it), is
   the same in every pose on that display, and keeps every control's
   order and neighbours. One piece is left to design.
   Region C is a row of five controls at regular widths, so the fold
   would cross No. How each region fills an even count is the layout
   engine's work in R0 item 13: an empty cell, or a wider control, but
   never a new order. It is scored for dwell like any other layout. A way
   of filling the count that changes a control's order or neighbours
   goes back to the owner.

## Starter phrases

*2026-10-10. Default; for the owner to review.*

New libraries start with five categories and 34 neutral, practical phrases
(`Brickson/Resources/StarterPhrases.json`): Basics, Emergency, Needs,
Conversation and Feelings. Yes and No are quick controls, so they are not
tiles too. Nothing about anyone's condition and nothing self-deprecating
(invariant 7). The wording is a draft to review with people living with
ALS and their families; the category count matters for scanning by eye.

At launch, `PhraseLibraryLaunch` fills an empty store with them. If the
store opens but cannot be filled (a full disk, say), the app speaks from a
filled in-memory library and shows that changes will not be kept, rather
than open on a Home where Emergency has nothing to show. Only an unreadable
starter file, which the tests rule out for a passing build, leaves Home
with Yes and No alone and a warning. Saved phrases that exist but cannot
be opened are never filled over ("An unreadable library is reported,
never replaced").

*Default, adopted 2026-10-21: the owner left these choices to the project.
Reversible if the owner objects.* The starter file is a backup in the
format below ("Backup file format"), and every starter category and
phrase has a fixed identity in it. Identities let a replace, a merge
and a later "Restore starter phrases" tell an untouched starter item from
the person's own words. An identity is never reused for different words:
a starter phrase whose wording changes gets a new identity, and
`StarterPhrasesTests` lists every identity ever shipped with its words.
The starter phrases also follow the editor's rules ("Editing the
library"), which `StarterPhrasesTests` checks.

## The emergency category is always there

*Default, adopted 2026-10-21: the owner left these choices to the project.
Reversible if the owner objects. Decision E1 in the editing and backup
memo.*

Every library has exactly one emergency category, and it keeps at least
one phrase. No edit can delete it, make another category an emergency
one, or delete or move away its last phrase; the family changes its
phrases' words instead, and the editor says why (`LibraryEditRejection`).
`LibraryEdit` has no case that sets or clears the emergency flag, and a
check at the end of `LibraryEdit.plan` refuses any edit, including kinds
added later, that would leave a working Emergency without phrases. Import
only adds to it: every emergency category in a backup feeds the one
emergency category, and replacing with a backup that has none keeps the
current emergency phrases.

So editing can never empty a library. An empty store can only mean a new
install or a lost store, which is why the seeder fills any empty store and
needs no stored "already seeded" flag.

*Default, adopted 2026-10-23: reversible if the owner objects.* A store
damaged so that Emergency has nothing to open is repaired at launch, by
adding what it lacks (the memo's R4; `EmergencyRepair`, written by
`PhraseLibraryRepairer`). If the library has no emergency category, the
starter emergency category is added after all the others; if the
emergency category Home opens (the first) has no phrase with words, the
starter emergency phrases are added after its own. The added items keep
the starter's identities where they are free, so they count as untouched
starter phrases, not the person's words. If an earlier category shares
the emergency category's identity, Emergency opens that earlier
category's phrases (`CategorySelection.resolve` finds a category by
identity), so the emergency category gets a new identity, which nobody
sees, chosen so it keeps its place and stays the first emergency
category. What is added goes after the last item. Nothing already stored
is moved or deleted, and nothing is changed but that identity and, in
two cases, sort orders renumbered 0, 1, 2 in the order they are shown,
which shows everything exactly as before: those of the items beside the
additions, where a hand-edited store leaves no room after the last sort
order (at or near the largest an `Int` holds), and those of the
categories, where none of the new identities tried keeps the emergency
category in its place (below). The repair is saved once from a context of its
own. If that save fails, the store is left as it was for the next launch
to try again, and the app speaks from a copy in memory holding the
person's whole library with the repair, and says changes won't be kept.
A second emergency category is left as it is, because Home opens the
first. The repair says nothing on Home: the family sees Emergency
working again.

Only categories with the same sort order and name are ordered by
identity, so only those limit the new identity: against each it must
sort as the old one did, and another emergency category with the same
identity must stay after it. The repair tries 64 random new identities.
If none fits, because the categories around the emergency category leave
too little room between their identities or none at all, it renumbers
the categories 0, 1, 2 in the order they are shown, so that none is
ordered by identity any more, and takes any new identity: Emergency then
always opens the emergency category (Codex's third review on PR #37
found the earlier version kept the old identity there; in a fuzz of
damaged stores full of such ties, 32 of 15,376 stayed broken). Brickson
keeps every identity unique and numbers sort orders 0, 1, 2, so none of
its own stores needs a new identity or a renumbering.

## Editing the library

*Default, adopted 2026-10-21: the owner left these choices to the project.
Reversible if the owner objects.*

The rules a family's edits follow live in `LibraryRules` and
`LibraryEdit.plan`, each with a test in `LibraryEditTests`:

- Names and phrases are trimmed at both ends and may not be empty.
- Category names must differ, ignoring case, accents, width, punctuation
  and spaces ("Basics" and "basics!" are one name). Symbols remain
  significant, so distinct emoji names can coexist. A category may not
  take any input name of a Home control (Yes, No, Emergency, Again,
  Repeat, Get Attention, Stop Alert, Settings, Speak): two buttons with one name
  confuse Voice Control and VoiceOver. The emergency category is exempt,
  because it has no button of its own. The fixed controls' names come
  from `HomeControlNames`, including their Voice Control aliases. This
  reservation uses Home's spoken form and also ignores symbols and spaces,
  so adding emoji does not disguise a reserved control name. Import still
  preserves names byte for byte and does not apply these editing rules.
- A category's phrases must differ, ignoring case and width. Punctuation
  counts: "Okay." and "Okay?" are different sentences.
- Pictures come from a fixed list of SF Symbols (`LibraryRulesTests`
  checks each exists).
- After every edit, each item's sort order becomes its place (0, 1, 2 and
  so on), so tied orders from an older store are settled once.
- Moves are absolute: "place before this one", or "at the end". Repeating
  a move changes nothing, so a lingering dwell cannot walk an item along
  (invariant 10).
- Deleting a category deletes its phrases in the same save.
- No edit may leave a library with no categories
  (`LibraryEditRejection.libraryNeedsACategory`). The emergency category can
  never be deleted, so this is a backstop for a store that has lost it.
- Deletes, merges and replaces ask first (invariant 3);
  `LibraryPlan.asksFirst` says which. Where each question appears is
  decided with the screens.
- No PIN or password on the family area: placement keeps family controls
  out of the person's path, and a forgotten PIN would lock a family out of
  the person's words.

*Default, adopted 2026-10-22: reversible if the owner objects.* Category
comparison also ignores standalone blank characters, so a WORD JOINER,
BOM, soft hyphen or control code cannot make a second copy of a visible
name. The check uses Swift Characters (extended grapheme clusters): a
blank-only character is omitted from the comparison key, while joiners,
variation selectors and emoji tags attached to meaningful characters
remain significant. This extends the listed comparison rules without
rewriting stored or imported names. It does not change phrase validation
or declare Unicode punctuation silent.

The editing screens live in a Library screen inside Settings for 1.0 (the
memo's recommendation; "The Library in Settings"); an edit mode on Home
may come later, for touch only.

## Importing a backup

*Default, adopted 2026-10-21: the owner left these choices to the project.
Reversible if the owner objects.*

- A backup comes in only through the system file picker, from inside the
  family area ("Exporting and restoring a backup"). Brickson registers no document type in 1.0,
  so no file can open Brickson by itself or put an import question over
  Home, where it could cover Emergency, Yes and No.
- Import keeps the backup's words exactly, byte for byte. It never trims,
  renames or drops them, even where the editor would refuse them (a
  repeated phrase, a Home control's name, an unknown picture), because
  invariant 7 forbids it. The one thing skipped is a phrase with no
  characters at all, which has no words to lose; a phrase of only spaces
  comes in as it is.
- **Add** (`LibraryImport.merge`) only adds: nothing already in the
  library moves, changes or goes away. An incoming category joins a local
  category only when their names are the same, byte for byte (first the
  one with the same identity, then any other), so no name in the backup
  is lost; a renamed category comes in as a new one at the end. The one
  exception is the emergency category: every incoming emergency category
  joins the local one, which keeps its name, because there is always
  exactly one and it has no button of its own. A phrase is skipped when
  its exact words were already in that category before the import, or
  the library already has it (same identity, same words), so adding the
  same backup twice adds nothing the second time, while a backup that
  says the same thing twice in one category keeps both. A phrase whose
  identity is already used gets a new one. A deletion made on another
  device does not travel; to make two devices match, use Replace.
- **Replace** (`LibraryImport.replace`) builds the library from the
  backup as it is: its categories, names, repeats and order. Several
  emergency categories become one, in the first one's place, and a
  repeated identity gets a new one.
- What was skipped or given a new identity is counted
  (`LibraryImportReport`) for the question and the result screen.

## Replacing the library

*Default, adopted 2026-10-21: the owner left these choices to the project.
Reversible if the owner objects. The memo's reading (a) of invariant 7;
reading (b) is the owner's to decide.*

Replace makes the library match a backup, so it removes words the backup
does not have, and invariant 7 says nothing may delete a person's own
words. So:

- Replace runs freely when it removes nothing the person wrote: the
  library is empty, or every name and phrase in it is an untouched
  starter item (known by its identity and exact words), or every word the
  person wrote is also in the backup.
- Otherwise it is refused (`LibraryEditError.safetyCopyRequired`). The
  memo's reading (b) would let it run after a safety copy of the current
  library has been written on the device (memo, section 5.5). That is an
  exception to invariant 7, which says nothing may delete a person's own
  words, so it is **the owner's decision and not adopted**; until the
  owner decides, such a replace stays refused, and a family can use Add
  instead. Safety copies are not built either. If the owner adopts (b),
  the pull request that builds safety copies records it here and in
  invariant 7, and checks the privacy policy and updates it and its
  Effective date, because safety copies keep more of the person's words
  on the device.
- A backup whose emergency category has no phrase with words keeps the
  current emergency phrases, so Emergency always opens to something to
  say.

Correction, 2026-10-22: later branch text had treated the safety-copy
exception as adopted by default. That reversed the owner-only restriction
without an owner decision. The restriction is restored here; building
safety copies alone does not authorize replacing the person's own words.

## Backup file format

*Default, adopted 2026-10-21: the owner left these choices to the project.
Reversible if the owner objects. The names become permanent once the
first backup file exists, which needs an export screen.*

One JSON file, read and written by `BackupCodec`:

```json
{
  "categories" : [
    {
      "isEmergency" : false,
      "name" : "Basics",
      "phrases" : [ { "text" : "Hello.", "uuid" : "…" } ],
      "symbolName" : "bubble.left.and.bubble.right.fill",
      "uuid" : "…"
    }
  ],
  "format" : "brickson.library",
  "formatVersion" : 1
}
```

- `format` is `brickson.library`, not taken from the bundle identifier,
  which can still change. If the app's name changes before the first
  backup exists, change this string with it; after that it stays,
  whatever the app is called. `formatVersion` is 1.
- The order of the arrays is the order on screen. Only categories and
  phrases: no settings, draft, device name or time, so the same library
  always gives the same bytes (sorted keys, one layout). A date belongs in
  the file name.
- Words go out and come back byte for byte. Nothing is normalized, and
  the tests compare UTF-8 bytes, because Swift's `==` calls "é" and "e"
  plus a combining accent equal.
- **2026-12-11. One-step restore follows the writer.** Each Brickson export
  through exactly 8 MiB (8,388,608 bytes) opens with Add and Replace.
  A family can replace the untouched starter library on a new phone even
  when adding its categories would exceed Home's four everyday categories.
  The existing checks for the person's own words, Emergency, category names
  and the rest board still govern each choice.
- The reader accepts an optional leading UTF-8 byte-order mark, counts it
  in the file size and keeps it in the source bytes. It skips unknown
  fields at the document, category and phrase levels, including nested
  values within the parser's depth limit. The writer emits the documented
  fields only. Required fields must be present once with the right types.
  The header decides whether a newer version needs an update before the
  reader applies the version 1 category and phrase rules.
- Category names may have up to 256 Unicode scalars. The editor counts
  the stored name after trimming its edges. The writer, restore reader
  and planner count the decoded name's Unicode scalars, untrimmed, for the
  name limit and its UTF-8 bytes for the file's size, keeping imported
  names unchanged. This bounds the text the restore planner may send for
  main-thread font measurement. A family can rename a longer existing
  name before exporting it.
- A category's picture name has the same 256-scalar bound
  (`LibraryRules.symbolNameFits`), shared by restore, which refuses a
  file holding a longer one, and the writer, which refuses to export
  one, so every file Brickson writes opens. Every picture the Library
  offers is far shorter; only a library saved before restore checked
  picture names can hold a longer one, and Export, Add and Replace then
  say to choose that category's picture again. Export's reason, like
  its other three, says what to fix and not which category: each needs
  a library saved before these checks, and a picture name that long is
  never one of Apple's symbols, so that category is the one the Library
  shows with no picture. A review asked to name the category; naming
  categories in Export's reasons would change all four, not this one.
- Each phrase follows the editor's 2,000-character limit. Joined emoji
  and accented letters each count as one character. A 64 KiB UTF-8
  ceiling also bounds a single character made of many combining marks,
  and no character may hold more than 32 Unicode scalars ("Large
  libraries stay responsive"). Typing, the editor, export, ordinary
  restore and recovery use all three checks (`MessageComposer.fits`).
  The editor measures the phrase after trimming its edges. Moves keep
  existing words byte for byte, including legacy phrases over the limit.
  If an existing phrase prevents Add or export, the reason directs the
  family to shorten it in the Library.
- Before allocating a full snapshot, the index counts at least 81 bytes
  for the envelope, 167 per category and 102 per phrase, plus decoded
  UTF-8 text. These lower bounds come from the version 1 writer. For a file
  that passes, the writer checks the exact size with indentation and escapes.
  This replaces the separate item counts and aggregate text limit. Four
  8 MiB exports with 4,024 to 81,427 phrases took 137 to 372 ms median to
  prepare both choices off the main actor on an M4 Pro. The measurements
  in the PR log exclude saving and screen layout.
- A file within 8 MiB that exceeds the writer's limits opens indexed
  recovery. Previous Part and Next Part select at most 64 phrases and
  2 MiB of text in one category. An overlong phrase gets its own part.
  Add This Part refuses it with a specific explanation and leaves the
  source intact. Valid neighbours stay available. Matching uses the
  identities in the original library and stable identities for new items,
  so selecting a part twice is harmless. Every identity recovery gives
  begins with a mark made from every byte of the file
  (`RecoveryMark`), and a part skips a phrase whose words its category
  already holds under an identity without that mark, as one whole-file
  Add skips words the library had before it.
  So a phrase the file says twice, in two parts, is kept twice even
  after the file is opened again, and adding a part again after the
  family edited one of its phrases brings the file's words back once,
  as one whole-file Add would, and then adds nothing. Chosen *over the
  library as it was when the file was opened*, which forgot a part's
  words once the file was opened again and kept adding a copy after an
  edit, and *over saving recovery's progress*, which would keep a second
  record of the family's words.
- Every Add, recovery Add and Replace checks the complete resulting
  library before saving, including any retained Emergency phrases.
  This also keeps a sequence of imports within the export limit.
- Home shows ordinary messages as one flowing paragraph at every permitted
  length. It measures only the font sizes needed to choose a fit, and
  reuses widths for repeated words. An unbroken word with more than
  1,024 regional-indicator scalars or 3,072 zero-width joiners uses
  passages of up to 128 whole characters, all at the same fallback size.
  The Mac simulator measurements behind those cutoffs are in the PR log.
  One character holds at most 32 Unicode scalars ("Large libraries stay
  responsive"), so no single character is too large to lay out.
  For older text beyond these limits, the tile and spoken-message preview
  end at the last whole character that fits, followed by an ellipsis.
  Accessibility labels retain the whole text through 64 KiB, except that
  each run of characters over 32 scalars becomes one "…" (drawing one
  froze Home), and use the preview above 64 KiB. Speaking and Again use
  the complete stored words.
- A file over 8 MiB, a file that is not JSON, JSON that is not a backup, a
  backup from a newer version, and a damaged backup are each refused with
  their own sentence ending "Nothing was changed." A newer version is
  never read on a best guess.
- The starter phrases are a file in this format, so one reader serves
  both.
- In 1.0 a backup is a plain `.json` file. Recordings, once built, need
  version 2 (a package with the audio files). A custom file type, if one
  is ever declared, takes its identifier from a name the owner controls.

## An unreadable library is reported, never replaced

*Default, adopted 2026-10-21: the owner left these choices to the project.
Reversible if the owner objects. Code audit M2.*

If a saved library exists but will not open (a damaged file, or one
written by a newer version), or opens but its phrases cannot be read, the
person's words may still be in it. Brickson leaves the file exactly as it
is, speaks from starter phrases held in memory so that Emergency works,
tries the file again at the next launch, and Home says: "Your saved
phrases couldn't be opened. They haven't been deleted. Restart the app to
try again. Don't delete the app: that would erase them." The file is
looked for before opening, so a failed open that leaves a file behind is
not mistaken for saved phrases. A first launch that cannot create the
store has no phrases to lose and only says changes won't be kept. Before
this, every case showed only that message, which did not tell the family
that saved phrases existed or warn them off deleting the app.

Not built: a way for the family to rescue the phrases from a file that
will not open.

## The Library in Settings

*Default, adopted 2026-11-05 by the thread that built it (R0 item 6):
reversible if the owner objects. The work file is
[`work/library-screen.md`](work/library-screen.md).*

The family edits phrases and categories, and exports and restores
backups, on screens inside Settings, a screen below Family Setup, never on
Home (invariant 2; "Editing the library").

- **The way in** is Family Setup's **Phrases and Categories**, its first
  row after Set Up Step by Step's lead-in, the check-in card and the
  setup warning. It is a button that reads the library and then opens it,
  so the Library's rows are there from its first frame.
- **Phrases and Categories** (the Library): a line kept for results;
  Home's own warnings where the store is only in memory or unreadable;
  Emergency first, then the everyday categories in Home's order, each
  opening its screen; **Add a Category**, dimmed at four with the reason
  beside it ("Three or four everyday categories"); then *Backups*: the
  privacy policy's words about a backup, **Export a Backup**, **Restore
  from a Backup** and a line kept for what a restore did
  ("Exporting and restoring a backup").
- **A category**, titled with its name: a line kept for results, **Add a
  Phrase**, a row per phrase in Home's order, then **Change Picture**,
  **Move Category**, **Delete Category** and, last, **Rename** ("The
  Library's question screens" says why last). Emergency has passive
  words in place of those four rows: it cannot be renamed, moved or
  deleted ("The emergency category is always there").
- **Edit Phrase** and **New Phrase**: the field, **Save**, a line kept for
  what Save did, then **Move Phrase** and **Delete Phrase** (Edit Phrase
  only). **Rename Category** and **New Category**: the field, Save and the
  line. Save is dimmed until the words differ from what is saved, so a
  look resting on it meets nothing to do; Return saves, as it speaks on
  Home, and a typed line break never reaches the words
  (`MessageComposer`). New Phrase empties its field after a save, ready
  for the next. New Category opens the new category's screen in its
  place, so Add a Phrase is one activation away.
- **Every change** is planned by `LibraryEdit.plan` against the library as
  stored and written by `LibraryEditor.apply` in one save, or not at all,
  through `LibraryModel`; what it did, or why not, shows as passive words
  in a line kept for it (`LibraryResultLine`), with every version the line
  can show laid out hidden and its tallest height kept at the text size
  and width it has now (`SettingsKeptHeight`), so nothing moves when
  words appear. *2026-12-13:* kept since the screen opened, the line
  stayed as tall as it had been at the largest text size once the size
  came back, and a question's choices stood about twice that gap lower
  (`LibraryQuestionPlace`); a new text size or width now starts again
  (docs/log/2026-12-09-backup-resource-budget.md). A control that would
  only be refused is dimmed in place with its reason beside it, never
  removed. A dimmed row is drawn as Home draws a control that is off,
  unfilled with primary-ink words and edge (`SettingsRowButtonStyle`):
  the system's own dimmed look measured under 4.5:1 in Apple's audit on
  CI (invariant 6).
- **VoiceOver says each answer a line shows, once, even one that reads as
  the last.** *2026-12-31, by default: reversible.* The line's words are
  announced (`AccessibilityNotification.Announcement`) when SwiftUI sees
  them change, and that missed two kinds of answer. The second of two
  equal answers was silent: a second picture chosen (Saved., Saved.), a
  save or a delete refused again for the same reason, typing refused
  again at the length limit, two parts of a large backup refused alike, a
  second file that could not be opened. Someone who cannot see the screen
  was left not knowing whether the second try did anything. And a line
  already in place as its screen opened was never said at all: "Added …
  Add its phrases here." on a new category's screen, and what a delete or
  a slow restore did when the family had gone Back before it finished and
  opened that screen only later.
  - **Each answer counts.** A line that answers a choice holds a counted
    `LibraryAnswer`, as the Move question's has since pull request #144;
    the lines on the Library and on a category's screen count in
    `LibraryModel.say`.
  - **The model remembers what it has handed to VoiceOver** of those
    screens' lines (`LibraryModel.lineToSay`), which is not proof that
    VoiceOver spoke it to the end. The line asks as it changes and as its
    screen opens, and each answer is handed out once, so a later visit
    does not repeat it. One said as a screen opens has Apple's low
    priority, which asks it to wait until VoiceOver has finished reading
    the new screen rather than be cut off by it.
  - **A question that still shows says its own answer.** The line it
    leaves on the screen underneath, for the way back, counts as handed
    over then (`LibraryScreenPresence`), so it can neither cut the
    question's fuller words short nor repeat them. Where the question has
    gone, nothing has said it, and the screen underneath does.
  - **Two things do not count as answers**, and are said only as their
    words change: the reason standing beside a dimmed control
    (`LibraryResultLine.init(standing:)`, an initializer of its own so
    that plain words cannot be passed for an answer by accident), and
    words such as "Checking the backup…", which say that something is
    under way.
  - Chosen *over clearing the line before each answer*, which SwiftUI does
    not see when both happen before it draws again; *over posting the
    announcement from each place that saves*, which would let a line show
    words nobody hears; and *over keeping track of which screen each line
    shows on*, which would rest on when SwiftUI updates a screen that is
    covered, and nothing here can check that.
- **A change that was refused is told wherever the family is by then.**
  *2026-12-31, by default: reversible.* An editor or a question kept its
  answer on its own screen, so a save refused after the family had gone
  Back told nobody: they could leave believing in a change that was not
  made, which invariant 5 forbids. A save is usually too quick for that; a
  very large library or a busy device makes room for it. The route in
  front as the answer comes decides who tells them
  (`LibraryModel.tellRefusal`). The screen that asked, while it is the one
  in front, gives the reason itself, as before, and nothing else does.
  Once the family has left it:
  - **The line at the foot of Settings and Home's status line say "Change
    not saved"**, last of everything each can say, in space each always
    kept (`LibraryModel.LateRefusals`). So the words are in sight on every
    screen of Settings, wherever it is scrolled to, and on Home; only the
    software keyboard covers Settings' foot, and they are there as it goes.
  - The Library or a category's screen, where one of those is in front,
    says it on its line too: the reason where that line already keeps room
    for it (`LibraryMessages.anyChange`), or else only that the change was
    not saved, so no words move a control. A refused restore says it above
    Restore from a Backup, where that line already did.
    A change asked in a visit to Settings that has closed is not said on
    the next visit's lines if they are open already: Settings' foot, in
    sight there, shows it and Home gives VoiceOver the words.
  - VoiceOver is given the words once as the refusal comes: from that
    line, or, where none is in front, from Home, under Settings' cover too,
    as it is for sound. Two refused within one update of the screen are
    said once, as they show once.
  - "Change not saved" ends as the Library or a category opens at its top,
    with the words on its own line, where the family can try again, or as
    a change asked since saves. One the family comes back to can still be
    scrolled past its line, so there the foot keeps them as well. A change
    already waiting as the refusal came does not end them: they would go
    before anyone had read them.
  - The line is the newest in its place even where another change has
    saved meanwhile, because nobody has been told of it yet; the next
    change that saves clears it.
  - **Not told after leaving, on purpose:** a change that saved. The screen
    in front shows the library as it now is. With a saved phrase goes its
    note, such as that Yes answers to the same name; the phrase speaks all
    the same, and no work was lost.
  - Chosen *over waiting for the next visit to the Library*, since a family
    that has closed Settings would learn of it days later or never; *over
    keeping the family on the screen until the save answers*, which takes
    away the way back; and *over an alert*, which would cover Home's
    controls.
  - Change Picture keeps its line, with the reason in it, when its
    category can no longer be read.
- **A person's words** (phrases, category names, titles) are shown with
  `Text(verbatim:)` and never translated; `SettingsScreen` gained a
  verbatim title for a category's screen.
- **Counts are written without plurals** ("New phrases: 1"), and the
  Library's rows show names only, not "Emergency, 6 phrases" as the spec
  drew them: the String Catalog's plural forms are not used yet, and a
  count must never read "1 phrases".
- **Colours:** none new. Every row is white on `Palette.controlFill`, Save
  is white on `Palette.phraseFill`, and Delete for Good is a row on
  `controlFill`, told apart by its words, its icon and its place: red
  stays Emergency's (docs/DESIGN.md's colour table).
- **The idle reset** ("Settings resets when idle and never closes"): a
  field with unsaved words, the file picker and the reading of a chosen
  file hold it. The share sheet cannot: `ShareLink` says nothing about
  when its sheet is showing, so a reset can happen under it, which only
  returns Settings to its root behind the sheet (an accepted gap). The
  Restore question does not hold it, though the spec planned that: a
  reset only forgets the chosen backup, while holding it would leave
  Replace My Phrases waiting for as long as the screen stayed open.
- **Routes** are `SettingsRoute` cases, so the idle reset and the UI tests
  treat them like every other screen. The spec's `importBackup` is
  `restoreBackup`, after the row's words.

## The Library's question screens

*Default, adopted 2026-11-05 by the thread that built them: reversible if
the owner objects.*

Delete Phrase, Delete Category, Move Phrase, Move Category, Change
Picture and a chosen backup each ask on a screen of their own, opened by
a row that only opens it (`LibraryAskingRow`). Under AssistiveTouch
Dwell, head tracking or Eye Tracking the look is still where that row
was, so each question is placed from it (`LibraryQuestionPlace`,
`LibraryQuestionLayout`):

- **The way back** (Keep Phrase, Keep Category, Leave It Here, Keep This
  Picture, Cancel) takes the row's frame in the window: the row's frame
  in its screen's content less what that screen had scrolled, and every
  Settings screen's content starts at the same place in the window. Keep
  takes the asking control's place (invariant 3), and a repeat goes back
  and forth between two controls that only open screens.
- **Every word** on a question screen, its results and refusals too, is
  in one block just under the way back. The choices hold only buttons.
  The first version put the words just above the way back where they
  fitted; on CI the chain test found a look resting on their top nearer
  Back to Talking than the way back (Change Picture, on the phone at the
  default text size and on the iPad at the largest), and Back to Talking
  closes Settings onto Home's Yes, No, phrases and Get Attention.
  Under the way back they lead away from the top of the screen, which
  the placement cannot see from the screen's content.
- **The choices** start at least a row below both, and lower until every
  point of the way back, the words and the gap around the row is nearer
  the way back than the first choice, by centre and by edge, with 8
  points to spare (`SetupAnswersPlace`). Where that is below what shows,
  the family scrolls, which costs a dwell user several activations.
  *2026-11-12:* where only the row's top showed, above the foot of what
  shows, they start clear of the whole row, since a look or a pointer
  can rest where the rest of it was (*Voice Settings, reached with a
  held look*, *A row that showed only in part*).
- **A screen's last row** is nearest every point under it, so a look
  resting anywhere below it opens its question, and a choice under the
  way back would be nearer some of those points. Its question puts the
  choices above the way back, a row and a gap clear of it, and the words
  under it; where they do not fit above, they go below every point down
  to the foot of what shows. Today that is Edit Phrase's Delete Phrase
  and the Library's Restore from a Backup. A category's screen ends with
  Rename, whose screen changes nothing until words are typed, so none of
  its asking rows is last. The chain test found the first version, which
  put Delete for Good under Keep Phrase: a phrase row lower on a category
  than Edit Phrase's Delete Phrase opened its editor, the same look met
  Delete Phrase there, then Delete for Good.
- **Choices are rows as wide as the way back.** By nearest centre, a
  button narrower than a wide row and under it is nearer the row's lower
  corners than the row's own centre is. Change Picture was drawn as a
  grid of 64-point pictures, and the modelled chain test found a look on
  Change Picture's lower corner meeting the first picture
  (`LibraryChainsTests`); its 32 pictures are rows, each with its name in
  words, which Voice Control can also say.
- **Delete for Good deletes and the screen stays.** It dims in place, the
  words say what was deleted, and Keep reads Done, which returns past the
  deleted item's screens to the one above it, where the same words show.
  The spec returned to that screen at once; a look still resting where
  Delete for Good was then met whatever row was there, on to another
  phrase's editor.
- **A move or a picture changes and the screen stays.** Moves are absolute
  ("Editing the library"), so a repeat on the same spot meets the item's
  own Leave … Here row, which a move brings to the place chosen (the
  next point), and changes nothing; a picture chosen again is the one
  the category has. That holds only while the places keep their frames,
  and their words trade rows after a move, so every place is as tall as
  the tallest and keeps room for both of its looks
  (`LibraryEqualRowsLayout`; above 64 places, the tallest on the page
  shown, "Long lists show a page at a time"). Codex found the first version, in which a
  long phrase's place taking a short one's moved every row under it,
  and a look held where the chosen place had been could rest nearest
  another place.
- **A move shows where it went, in the place chosen.** *2026-12-14,
  pull request #144: an objective fix of a defect, reversible; its words
  are listed for the owner in the pull request.* Each item above the one
  moving is a place **Before “…”** (`arrow.up.to.line`), the item itself
  **Leave “…” Here** (`pin.fill`), and each item below **After “…”**
  (`arrow.down.to.line`), the last of them going to the end; there is
  no separate At the End place. They are the places there were, one
  fewer: Before the next item down showed the same order as the item's
  own place (`LibraryMovePlace`). Choosing any place now redraws
  that row as Leave … Here, with the pin, moving up or down and at every
  text size, under the look or pointer that chose it, and the line
  above says Moved. Before, a move down redrew the place chosen with
  the words it had (Before “Y” stayed Before “Y”) and put the item one
  row above it, so at the largest text size, where one place fills the
  screen, nothing in sight changed; `main` did the same. Each item is
  named once, above or below the pinned row, so no name reads both
  Before and After in one list, and the arrows point the way. Each row
  keeps room for both of its looks, laid out hidden as a restore choice
  keeps room for its labels, so words trading sides move no row
  (`LibraryMovePlaceRow`, `LibraryMovePlaceRowTests`). The result
  line now counts its answers (`LibraryAnswer`): compared by its words
  alone, a second Moved. changed nothing SwiftUI could see, and
  VoiceOver heard nothing of it (since 2026-12-31 every result line
  counts them: "The Library in Settings"). Chosen *over going back to
  the editor after a move*, which would leave Delete Phrase or another control
  nearest the look that chose the place (invariant 10), and *over
  scrolling to the result*, which moves the list under a resting look or
  pointer.
- **Rows that ask about a phrase or category dim while saving.**
  *2026-12-19, pull request #144: an objective fix of a defect that pull
  request brought, reversible.* Since saves moved off the main thread
  (*Large libraries stay responsive*), a screen answers while a save
  waits, so Edit Phrase's Move Phrase could open while the phrase's own
  Save waited; when the save answered, the question's words and places
  took the saved words, and a phrase saved longer grew the words, and
  the rows of equal height, under a look resting on a place (Copilot's
  review). Every row that opens a question about a phrase or a category
  (`LibraryAskingRow`) is now dimmed in place while any change of the
  library, from any screen and any visit to Settings, has yet to answer
  (`LibraryModel.isSaving`, counted in the record every visit shares),
  so such a question shows only a library no waiting save will replace,
  and a repeat on the row does nothing until then. A question's own
  choices are not dimmed: its moves and pictures are each planned in
  their turn. Restore from a Backup stays on, since its question shows
  choices planned once, from the library as the backup was chosen, that
  no save redraws, and a choice planned on a library that changed since
  is refused (*Exporting and restoring a backup*). Chosen *over dimming
  only Edit Phrase's two rows*, Copilot's suggestion, which leaves
  Rename, Back and Move Category, Leave It Here and Move Phrase again
  while a move saves, and Back and a category's rows while a restore
  saves, each opening a question that a save then redraws, and *over
  keeping a question's words as first drawn*, as Delete's are, which
  leaves the places, whose words a save changes too
  (`everyChangeUnderWayDimsTheRowsThatAsk`).
- **Scored by the one chain engine** (`LibraryChains`): every control of
  every Library screen chosen, but for what the next item names, and a
  look resting across each question's words, under both nearest rules
  and both pointers, on modelled frames (`LibraryChainsTests`) and on
  the frames the app draws on CI's iPad and iPhone at the default and
  the largest text size (`LibraryTests`), of the controls the window
  shows. Every phrase's row opens the one editor read, since every
  editor is built the same way. Edit Phrase's field is not a button, so the UI test reads it
  on its own as a control that changes nothing: left out, a look over it
  met Back to Talking. The category is read scrolled so that its four
  rows that ask show together, under the navigation bar; a row the
  bar covers wholly is not a start there, since a tap on it meets the
  bar (on CI, the largest text size's Change Picture did nothing when
  tapped under the bar). A look is scored only across the part of a
  row that shows, from the bar's foot to the screen's
  (`LibraryChains.starts(in:showing:in:)`); a look on a covered part,
  a hidden centre included, is reported with its chains and not failed
  on. That is provisional: whether Dwell or Snap to Item can reach a
  row through the bar is unproven until docs/DEVICE-CHECKS.md, "B4.
  Held looks on rows the navigation bar covers", answers, before any build
  goes to TestFlight, for these screens and Voice Settings alike. If a
  look can reach a covered row, placement or an equal cure becomes
  required on both before release. The owner accepted this rule on
  2026-12-19, asked "Let the dwell-safety tests report, not fail, looks
  on the top bar?" and answering "Yes, list them".
- **Not scored:** what lies past the system's share sheet and file
  picker; where a look rests after the file picker closes on the Restore
  question, which is the system's screen; controls that show only once
  the screen is scrolled (at the largest text on the iPhone, every place
  on Move Phrase and Move Category starts below the window); and New
  Phrase, New Category and Rename Category, whose only control besides
  Back is a dimmed Save
  until a family member types.

## Three or four everyday categories

*The owner's decision, 2026-11-05 ("Yes, three is the floor"). It answers
"Get Attention and Stop on Home", *Open: fewer than three everyday
categories*, for 1.0.*

Every library keeps three or four everyday categories, besides
Emergency. `LibraryEdit.plan` refuses an add, merge or replace that would
take a library from four or fewer to more than four
(`LibraryEditRejection.homeHasRoomForFour`), and a delete or replace that
would take it from three or more to fewer than three (`.homeNeedsThree`).
Home's slot plan has no place for a fifth ("Home's slot plan", *Open*),
and fewer than three can leave Again, which speaks, nearest Stop's empty
well. A library already outside them (a damaged or hand-made store,
which no screen or backup can make) can still be edited, brought back
or left as far out as it was, but an edit that would take it farther
out is refused with the same reasons: two categories never become one,
and six never seven (2026-11-12, `docs/log/2026-11-12-no-farther-out.md`;
until then only a crossing was refused). A backup that would cross
either bound, or go farther out, is refused whole, never trimmed
(invariant 7).
The Library dims Add a Category at four and Delete Category at three,
with the reason beside each.

## Four phrases in every category

*The owner's decision, 2026-11-05 ("Yes, four is the floor"), over
accepting the hazard as a recorded exception. It closes "Typing on
Home", *a category with fewer phrases than the grid has columns*.*

A category with fewer phrases than Home's grid has columns leaves empty
cells in the grid's top row, beside the controls above it. Scored on
the engine's frames (2026-11-05), a look resting there met Clear or Put
Back while typing, by either rule, and, while browsing, the category
above, after which the phrase now under the look spoke. No placement
removes it: a new category starts with no phrases, so the grid's top row
borders the categories, or Clear and Put Back, with nothing in it
whatever the cells' order, and a decoy is forbidden (AGENTS.md, *Design
rules for dwell, switch and pointer input*). So Home never shows such a
category.

- **The floor is four** (`LibraryRules.fewestPhrases`): the most columns
  any grid has (`HomeLayout.mostColumns`: four on regular widths, two
  lanes of two either side of a fold).
  `HomeLayoutEngineTests.noGridIsWiderThanTheMostColumns` fails if any
  layout's grid has more. Every phrase counts, words or not, because
  each takes a cell. Every starter category has six or eight.
- **Home dims an everyday category with fewer**, in its place, as it
  dims the rest board's other categories (`CategorySelection.isDimmed`),
  with a VoiceOver hint that says it shows once it has four phrases. It
  never shows, even where it was chosen before: Home shows the first
  everyday category it offers, then Emergency's
  (`CategorySelection.resolve`). The one exception is a rest board
  chosen before it was short (below). The grid's rows still come from the
  largest category, so nothing moves when a category reaches four
  (invariant 8).
- **A category keeps four once it has them.** `LibraryEdit.plan`
  refuses a delete, move or replace that takes a category, matched by
  identity, from four or more phrases to fewer
  (`LibraryEditRejection.categoryKeepsFour`), takes Emergency from four
  or more to fewer (`.emergencyKeepsFour`), or leaves Home no everyday
  category with four where it had one (`.homeNeedsAFullCategory`), so
  Home always has one to show. For an everyday category Home dims, only
  an edit that crosses is refused: a new category grows from none, and
  one already under four can still be edited, its phrases deleted or
  moved out. Home shows Emergency and a chosen rest board whatever they
  hold, so neither goes farther under four: an edit that takes one
  already short of four to fewer phrases still is refused
  (`.emergencyShortOfFour`, `.restBoardShortOfFour`; 2026-11-12), and
  changing a phrase's words, adding and moving phrases in stay open.
  Deleting a board's category leaves the choice stored, so a backup that
  brings that category back under its identity makes it the board
  again: it comes back with four or not at all
  (`.restBoardComesBackShort`, which names it and says to answer Set
  Up's "Which phrases does Home show?" with Every Category or another
  category first; 2026-11-12,
  `docs/log/2026-11-12-rest-board-comes-back-full.md`). A
  backup that would cross, go farther under or bring the board back
  short is refused whole (invariant 7). The Library dims Delete Phrase and Delete Category
  with the reason beside them.
- **The Library says how many more.** A category's screen with fewer
  than four phrases says, under them, that Home shows it once it has
  four, and how many to add (`LibraryRules.shortNote`).
- **Set Up's rest board** dims a category with fewer than four among
  its choices, with a line under the question that says why
  (`CategorySelection.restBoardChoices`). The line shows wherever any
  everyday category is short, whatever is chosen, so changing the answer
  never adds it and moves the choices. A board chosen before stays the
  person's, and Home shows it whatever it holds ("The late-stage
  profile").
- **Dimmed is modelled as Snap to Item stopping on the control** and
  doing nothing, as typing's dimmed categories and phrases are
  (`HomeChains`). Whether it does is a device check
  (docs/DEVICE-CHECKS.md, B2 and I8); if Snap to Item skips a dimmed
  control, this and typing's dimming both need another answer.
- **Open: Emergency with fewer than four.** Emergency is never dimmed
  (invariant 2). Its starter phrases are six, and no edit takes it from
  four or more to fewer, or farther under four, so only a library
  already short of them, which nothing in 1.0 makes, shows its empty
  cells. Scored
  (`HomeLayoutEngineTests.aShortEmergencysEmptyCellsMeetOnlyClearPutBackAndPhrases`):
  while typing, a look on them meets Clear or Put Back; while browsing,
  the category above, and then the phrase under the look speaks, or
  Emergency's own last phrase beside them; and, by centre, a category
  chosen with the look near its lower edge is followed by the phrase
  that comes under the look. Pinned as two strict known issues, like
  "Get Attention and Stop on Home", *Open: fewer than three everyday
  categories*; Emergency's screen tells the family to add phrases.
  Out of reach is neither gone nor accepted, so it stays on
  docs/ROADMAP.md, *The quality bar*, Q2, for the owner's decision
  after the Snap to Item check.
- **Open: a rest board with fewer than four.** A board chosen with four
  keeps them, and Set Up no longer offers a short one, so no edit makes
  one, none takes one farther under four, and no restore brings a
  deleted board back short (all 2026-11-12; until then a restore could:
  deleting the chosen category leaves the choice stored, in
  `SetupRecord.restBoardCategory`, and an older backup that held it with
  fewer than four brought it back under the same identity). Only a
  damaged or hand-made store can hold one. Measured on
  2026-11-05
  (`LateStageProfileTests.aShortBoardsEmptyCellsMeetOnlyClearPutBackAndPhrases`,
  448 windows at the four profiles a board takes, every pair of category
  cell and count from none to one fewer than the columns coming round):
  while typing, a look on an empty cell meets Clear or Put Back, 622
  findings; while browsing, the board's last phrase beside it, 323
  findings (a finding is one path in one window, and many chains can
  take it). A board with no phrases meets no phrase. Nothing else, beyond
  Stop's well's finding on every board. Pinned as two strict known
  issues, and on Q2's list for the owner's decision in the same way.
- **Not covered:** a category's last row can
  still end short in a lower row, where a look meets a phrase beside it, the board itself, unscored
  as before; and where the grid scrolls (a library grown past the
  starter's largest category), a short last row can scroll up beside the
  categories, part of invariant 11's scrolling gap (docs/HANDOFF.md,
  *Known gaps*).

## Text people read is in American English

*2026-11-19. Default; reversible if the owner objects
([`log/2026-11-19-records-brought-up-to-date.md`](log/2026-11-19-records-brought-up-to-date.md)).*

Every word Brickson shows or says for itself (the String Catalog, the
starter phrases, the system's permission prompts in `Info.plist`) and
every word of its App Store text (name, subtitle, promotional text,
description, keywords, What's New and the notes for App Review) is
written in American English: "color", "center", "gray", "favorite",
"canceled". The App Store record's primary language is English (U.S.)
(docs/APP-STORE.md, section 1), the store text is drafted in it
(docs/ASO.md, *The store text*), and one spelling everywhere keeps the
String Catalog's keys stable for translation later.

- **One exception.** The English (U.K.) and English (Australia) store
  localizations name the disease "MND", "motor neurone disease", because
  that is what people there search for (docs/ASO.md, *Other
  English-speaking stores*); the rest of their text is the US text.
- **A person's own words are never respelled.** Phrases and categories a
  family writes, and everything shown with `Text(verbatim:)`, stay as
  typed.
- **Not covered:** code identifiers, comments and the project's
  documents.
- Respelling a starter phrase, even only its spelling, changes words a
  person speaks, so it goes to the owner first.

## Words wider than Home's narrowest buttons

*The owner's decision, 2026-11-05 ("Allow, with a note"), for phrases;
category names by default, adopted the same day.*

`HomeWordRoom` measures each word as Home draws it (`LabelFont`, the
default text size, Bold Text on) against the narrowest phrase tile and
category button the layout engine plans for, on the 320-point window
(99 and 110 points).

- **A phrase** with a wider word is saved, with a note that on the
  narrowest screens it can wrap onto a second line: the family's words
  come first. This makes docs/HANDOFF.md's gap about such words
  reachable, and accepted.
- **A category name** with a wider word is refused, naming the word: a
  category button has no second line to wrap onto.
- **A backup** whose new everyday category has such a name is refused
  whole, naming the word, because import never changes a backup's words
  (invariant 7). Its phrases come in as they are.

## Phrases named like Home's controls

*The names of the four controls one activation away are refused: the
owner's decision, 2026-11-06, who asked for the best choice for the
people using Brickson and their caregivers and took the thread's
recommendation. For every other name, what the editor says is a default,
adopted 2026-11-05 by the thread that built it, reversible if the owner
objects: "Home's scan order and names" left that to the editing thread,
and the owner's answer for wide words ("Allow, with a note") has the
same shape.*

When two controls on Home answer to one name, Voice Control cannot tell
which is meant. A family can write such a phrase: "Stop." or "Again!",
or two phrases said alike, "Okay." and "Okay?", which the library keeps
apart because punctuation counts (`LibraryText.phraseKey`).

- **A phrase cannot take the name of a control one activation away.**
  Invariant 10 keeps Get Attention, Emergency, Yes and No one activation
  from every Home state, and with Voice Control a phrase sharing a name
  is expected to take a second command. So the editor refuses a phrase
  it matches to "Yes", "No", "Emergency", "Get Attention" or
  "Help", whole, with case, punctuation and symbols dropped ("Yes." and
  "help!" count, "Yes, please." and "Y E S" do not), and asks for another word
  (`LibraryRules.checkSafetyControlName`,
  `LibraryEditRejection.phraseNamedLikeASafetyControl`). A wide word only
  looks odd; this touches the call for help. The cost is that a bare
  "Help" cannot be a phrase, and "Help me." can. The match is Brickson's
  own comparison, not a measurement of what Voice Control hears; that is
  a device check (docs/DEVICE-CHECKS.md, I2).
- **Other words are saved as written, with a note.** The line kept for
  what Save did adds: "Another button on Home answers to these words
  too, so Voice Control may ask which one is meant." The family's words
  come first, as in "Words wider than Home's narrowest buttons", and
  invariant 7 says Brickson never renames them. The note names no
  control and quotes no words, so its height is known and the line
  keeps it reserved (`LibraryRules.savedPhraseLines`): nothing under it
  moves. "May"
  because Stop, Speak, Clear and Put Back show only some of the time,
  and what Voice Control does is a device check (docs/DEVICE-CHECKS.md,
  I2).
- **What counts** is `HomeControlNames.collisions` over Home's controls
  while the phrase's category shows, every name each one answers to, the
  wells' controls as if each applied, the category buttons and the
  phrases beside it (`LibrarySnapshot.sharesAName`). Only the whole name
  counts: "Help me." shares nothing. Phrases in two categories never
  share a screen, so they share no name.
- **A category name** that a phrase also has is saved with the same
  note, on New Category and Rename Category. A name a control on Home
  has is still refused (`reservedCategoryName`): a category button has
  no words of its own to say.
- **A restore** keeps a backup's words as they are (invariant 7), and
  its line says so where it brought a name two controls did not share
  before (`LibraryPlan.bringsASharedName`). A backup is never refused
  for this, so it is the one way a library made from now on can hold a
  phrase with one of the five names. As with the floors, only an edit that gives a phrase
  such a name is refused: one that has it can be moved, deleted, changed
  to other words or edited and stay what it was.
- **Not chosen.** Refusing every such phrase would cost words a family
  may need, such as "Stop", for no safety control's sake. Giving a
  colliding tile another Voice Control name ("Say Yes")
  would keep both, but Apple asks apps to "Match Voice Control labels to
  the visible text"
  ([Voice Control evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/voice-control-evaluation-criteria/)),
  and it changes what "Home's scan order and names" decided.
- **The one exception to invariant 10 left: a restored backup's words.**
  The owner chose this with the refusal, 2026-11-06: a backup that holds
  such a phrase keeps it, with the note, because a backup's words are
  never changed (invariant 7). Its expected size, unmeasured until
  device check I2: while that phrase shows, one more command with Voice
  Control for that control's name; "Get Attention" still reaches the
  alarm in one where the phrase is "Help". A backup's everyday category
  can carry such a name the same way, though only a hand-made one could,
  as the editor refuses it ("Importing a backup"); its button then shows
  with every category's phrases, so the cost is there on every board.
  The question the owner answered named phrases; this case follows from
  the same rule, under their word to make the best choice for the people
  using Brickson, and the pull request that adopted it names it for them.
  Touch, Switch Control and dwell are unchanged, and the starter library
  has none (`LibraryNameCollisionTests.theStarterLibrarySharesNoNames`).
- **Not covered:** Apple's pages do not say what Voice Control does with
  two matching names; [one developer's write-up](https://www.basbroek.nl/improving-voice-control)
  says iOS overlays numbers on them. With Flexible Item Names on
  (iOS 27) it may differ. Full Keyboard Access's type-to-find reads the
  same names, and what it does with two matches is not known either. A
  library that already holds such words says nothing until they are next
  saved. Whether a dimmed phrase or category counts as a second match
  while typing is part of the same device check. `LibraryEdit.movePhrase`
  can move a phrase across categories and says nothing, but the Library
  only moves a phrase within its own, where nothing new is shared.
- **The keyboard goes when a note shows.** On a phone at the largest
  text sizes the keyboard covers Save and the whole line, so a note
  would never be read (seen on 2026-11-05, iPhone 17, AX5). So Save puts
  the keyboard away whenever its line carries a note, the wide-word note
  included, or a refusal; nothing moves. The line then starts at the screen's foot,
  with the note itself a scroll away, and a plain "Saved." or "Added"
  line stays behind the keyboard (docs/HANDOFF.md, *Known gaps*).

## Exporting and restoring a backup

*Default, adopted 2026-11-05 by the thread that built it: reversible if
the owner objects. It builds on "Importing a backup", "Replacing the
library" and "Backup file format".*

- **Export a Backup** is a `ShareLink` with one file, "Brickson Phrases
  2026-11-05.json" (the app's name as people see it and the day, never in
  the file), whose bytes `BackupCodec` makes only when the family chooses
  where it goes (`BackupFile`, a `Transferable` `DataRepresentation`).
  Nothing is written to Brickson's own storage, so no copy stays behind.
  Export is dimmed with the reason where the library cannot be read, where
  it is the starter phrases standing in for a saved library that will not
  open, when the file exceeds 8 MiB, when it contains an overlong phrase,
  or when a category has more than 500 phrases ("Large libraries stay
  responsive").
- **Restore from a Backup** opens the system file picker for `.json`
  files. The chosen file is read through its security-scoped address and
  `NSFileCoordinator`, off the main thread (`BackupReading`, which holds
  the idle reset while it reads), byte-indexed and checked without touching
  the library. An ordinary file's availability plans and activated choice's
  plan run on the concurrent pool. A file beyond the writer’s limits keeps its original
  bytes for recovery. Each activation plans just the selected part. A request identity discards a late result
  after navigation or a newer selection, and `LibraryEditor` still compares
  the plan's before-snapshot with the store immediately before its one save.
  A file that cannot be opened or read says why in the line kept just
  above the row, ending "Nothing was changed."
- **The Restore question** says what the backup holds; **Add to My
  Phrases** (`LibraryImport.merge`) and **Replace My Phrases**
  (`LibraryImport.replace`) are each planned first (`RestoreChoices`) and
  dimmed, with the reason, where they cannot run: Replace where it would
  remove words the person wrote ("Replacing the library"), either where
  it would cross "Three or four everyday categories" or bring a category
  name too wide for Home, Add where there is nothing to add. After
  checking them, only each choice's availability is kept; its full plan is
  discarded before the other is built, and the activated choice alone is
  planned again before the save. The buttons stay dim while that work is in
  flight. Once one saves, both stay dim, the result line says what
  happened and Cancel reads Done; the one that saved says so in its own
  row, **Added to My Phrases** or **Phrases Replaced**, and the other
  keeps its words. A choice with nothing to do says, dimmed, that what it
  would bring is there: Add, **Already in Your Phrases**; Replace,
  **Phrases Already Match**; alike when the question opens and when it is
  pressed. A choice refused for any other reason keeps its words, dimmed,
  with the reason beside it when the question opens or on the result
  line when pressed. A save the store refused wrote nothing, so both
  stand as they opened.
- **The Recovery question** names the file and phrase limits, says the source file stays unchanged, and gives Previous Part, Add
  This Part and Next Part as standard rows. Each part is one category with at
  most 64 phrases. An overlong phrase is isolated and refused.
  Recovery only adds, so it never removes or moves existing words. Each Add
  is planned again against the current library, checks the original 8 MiB
  re-export boundary, and uses the ordinary stale-plan save guard. Once
  its part saves, Add This Part reads **Part Added**; refused, **Part Not
  Added**, or Already in Your Phrases where the part has nothing to add;
  dimmed, for that part, as the family pages away and back on that visit,
  and a refused part's reason comes back to the result line with it. A
  part that saves changes the library, so a part refused by the one rule
  an add can lift is offered again, to be planned against the library as
  it now is (`RestoreChoices.Refusal.standsAfterAnAdd`): a part that
  alone would bring back the category Home's rest board shows with fewer
  than four phrases fits once another part has brought back the rest of
  it. Every other refusal stands, since an add only brings words in:
  each count a rule compares only grows, so a part that would take a
  category past 500 phrases, or Home past four everyday categories,
  would again, and what the file holds, or a part with nothing to add,
  is as it was. Chosen *over offering again every part a rule refused*,
  which offered parts no add can lift, each to be refused the same way.
  A save the store refused leaves it on, to try again.
- **A choice says what came of it** (`RestoreChoiceRow`,
  `RestoreQuestionOutcomes`, `RecoveryPartOutcomes`). *Why:* on the Mac's
  simulators (2026-12-14) nothing in sight said whether Add This Part had
  worked: its result line lay below the screen on both devices at the
  default and the largest text, and pressing it again, as a held look
  can, was refused out of sight. The row is a standard `Button` in its standard
  dimmed state whose words carry the state, so VoiceOver reads the new
  label and that it is dimmed, and only the result line announces what
  happened. Each row lays out every label it can show, hidden, so it is as
  tall as its longest at every text size and nothing moves as its state
  changes (`RestoreChoiceRowLabel`; `testRestoreChoicesSayWhatCameOfThem`
  measures the heights and reads the drawn words). A dimmed row is not its
  opposite: a look resting on it after a save does nothing. *Chose over:*
  scrolling to the result, since the app never scrolls by itself; a status
  row of its own, which moves the controls under it; and dimming alone,
  which says nothing about what happened. *Owner's call:* the six labels'
  words.
- **What the Library says after a restore** sits in a line kept just
  above Restore from a Backup, its words at the line's foot beside the
  row, and Restore is the Library's last content. The line says what a
  restore did ("Added. …", "Replaced. …"), why a chosen file could not be
  opened or read, the store's own short reason where a save failed, and,
  after a refusal on the question, only the outcome: "This backup wasn't
  restored. Nothing was changed." or "This part wasn't added. Nothing was
  changed." (`LibraryBackupLines`). It keeps room for those lines alone,
  none longer than Add's at its largest (`LibraryBackupLineTests`). Why a
  choice was refused, and the note on a name two of Home's controls now
  share, are shown and announced on the question, where the family chose.
  *Why:* the line sat under Restore and kept room for every refusal the
  question can give, up to 254 characters. At the largest text on CI's
  iPhone 17 that was 1,241 points of empty room under Restore, so the
  Library scrolled on until Restore lay under the navigation bar: a look
  on Restore's hidden centre (its top 101 to 107 points down, the bar's
  foot at 241) chose Restore, then the Recover question's Back to
  Talking, then Home's No, which speaks; and with Restore's top 32 to 41
  points down, a look resting on the question's words reached a phrase
  on Home through its way back and Back to Talking (`LibraryChainsTests`
  on run 49168677474's frames, 2026-12-14; the first is unproven on a
  device, *The Library's question screens*). Now, scrolled to its end,
  the Library rests with Restore a gutter above the screen's foot, and no
  look on it ends in speech or any other hazard at any scroll
  (`noLookOnRestoreEndsInSpeechAtAnyScroll`). *Chose the short outcome
  over:* repeating every refusal there, whose room is what let Restore
  scroll under the bar; rewording the question's 22 refusals longer than
  Add's line, which the editors share; scrolling the question to its
  result after a refusal, since the app never scrolls by itself
  (AGENTS.md, "Controls keep their frames across every state of a
  screen") and a held look on the refused choice would then rest on the
  next one; and redesigning where the question shows its result. *Cost,
  the owner's call:* after leaving a refused question, the Library no
  longer says why, and a shared name's note is said only on the
  question, whose result at the largest text sits below its way back,
  far from its choices (VoiceOver announces it at once). Two read
  failures were shortened to fit: "This file couldn't be read. It may be
  damaged or not a phrase backup." is now "This file couldn't be read.
  It may be damaged." ("is damaged" would be untrue of a file iCloud
  Drive could not hand over), and "This backup was made by a newer
  version of the app. Update the app, then try again." is now "This
  backup needs a newer version of the app.", each still ending "Nothing
  was changed."
- **UI tests cannot drive the file picker**, so a debug-only
  `--restore-sample-backup`, read only with test storage, opens a sample
  backup in its place: the starter library with one more neutral phrase
  ("Please open the window."). With test storage, `--restore-recovery-backup`
  opens three parts, including a 2,000-character phrase and a refused
  2,001-character phrase. Both fixtures are disabled in release builds.
- **The privacy policy** already describes backups a person exports and
  keeps; nothing it says became untrue.

## Large libraries stay responsive

*Default, adopted 2026-12-13 by the thread that built it: reversible if
the owner objects. It builds on "Backup file format" and "Exporting and
restoring a backup", and replaces the two freezes docs/HANDOFF.md listed
under Known gaps ([`log/2026-12-09-backup-resource-budget.md`](log/2026-12-09-backup-resource-budget.md)).*

Restoring the largest backup the writer allowed froze Home for 28 to 31
seconds on the Mac simulator, its category screen for over a minute, and
a category of about 600 phrases took half a second to open. The person
may be waiting on that screen to ask for help, so every screen's work is
now bounded and the library's saves run off the main thread:

- **At most 500 phrases in a category**
  (`LibraryRules.mostPhrasesInACategory`). An edit, Add, recovery part
  or Replace that would leave a category with more than 500 phrases, and
  more than it had, is refused with its reason. A category that already
  has more (possible only from a build before this rule) keeps every
  word, and may be edited or shrink without growing (invariant 7). A
  restore that would leave any category over 500 is refused, and its
  reason says whose words to fix: the file's, when it made a category
  larger, or the library's, when the category was already that full.
  Each category is compared with the one of the same identity, and an
  Emergency of a new identity with the library's Emergency, whose
  phrases Replace keeps when the file's Emergency has none. The
  writer refuses such a category, so Export says why and what to do, as
  it does for an overlong phrase, and a file holding one opens in
  recovery, which adds its parts of at most 64 phrases while each fits
  and refuses the rest with the reason, never adding part of a part. With
  four everyday categories and Emergency, a library holds at most 2,500
  phrases, plus whatever a category already held past 500.
  - *Why a count for each category.* What froze is the number of rows
    one screen lays out, and Home's grid, a category's screen and the
    Move question each show one category. A count is one rule a family
    can see and understand. Chosen *over a byte budget for the whole
    library*, which would refuse long phrases a family really uses, and
    *over lazy screens alone*, which would leave the 81,427-phrase file
    taking minutes to save and every later edit reading all of it.
  - *Why 500.* Home keeps three or four everyday categories (owner's
    call), so families put more in each. 500 is far more than a board a
    person scans by touch, switch or eyes, and bounds the work. Chosen
    *over 250*, which a family that saves many typed sentences could
    reach.
- **Home lays out only what it shows.** The phrase grid's rows are lazy
  (`LazyVStack`, same spacing and frames) when the category shown has
  more than 64 phrases. At 64 or fewer they stay eager, the path Apple's
  accessibility audit compares at larger text sizes (lazy rows disappear
  while it grows the text,
  [`log/2026-10-21-ui-test-diagnosis.md`](log/2026-10-21-ui-test-diagnosis.md)).
  Every row has the same height, so a lazy row sits exactly where an
  eager one would, which the UI test under *Evidence* checks tile by
  tile. A tile's label stops setting lines once they cannot fit and
  draws only the lines that can show, so a 2,000-character phrase costs
  about what a short one does, and it chooses exactly the size the full
  measure chose (`FittedLabelBoundTests`). A word longer than 64
  characters is measured and drawn as its first 64 and an ellipsis
  (`WordFit.drawable`): an unbroken run of flags or joined emoji takes
  time to set that grows faster than its length, and a tile sets each
  line at every size it tries, so a 2,000-flag word would hold Home for
  seconds. Such a word is wider than a tile at every size Home allows
  unless all its letters are among the narrowest, so it was cut with an
  ellipsis before too. The button still speaks the whole phrase, and its
  accessibility label keeps every word. A phrase with more words than a
  tile holds at the smallest size Home allows ends where the tile's room
  ends, with an ellipsis, as on `main`, and Home's message area shows it
  whole once it is spoken. Chosen *over 128 characters*, which would
  double what a label sets in the worst case for no word a tile could
  show whole.
- **Settings shows a preview of each phrase.** A person's phrase longer
  than 120 characters is shown shortened in Settings: a category's
  phrase rows, the Move question's places and the Move question's own
  sentence show its start, ended at the last space in its first 120
  characters where that space comes after the 60th, otherwise after the
  120th character, and then an ellipsis (`PhrasePreview`). On `main`
  they showed every word, and with a 2,000-character phrase each of the
  Move question's places stood over 16,000 points tall on an iPhone.
  Only what is drawn is shortened. The stored words never change, Home
  speaks the whole phrase, and VoiceOver, Voice Control and the UI tests
  get every word from each row's and place's label
  (`HomePhraseLabel.accessibleText`), so two phrases that start alike
  stay two places in the Move question (`LibraryMovePlace`). A person
  sees the whole phrase in its editor, which its row opens (the Phrase
  field shows four lines and scrolls for the rest), and on Home, whose
  message area shows a phrase whole once it is spoken. A phrase of 120
  characters or fewer looks as before. Two phrases whose first 120
  characters match show the same preview in both lists, and a sighted
  reader tells them apart by their place, which the Move question keeps
  in Home's order. Chosen *over showing a phrase's end, or a number, in
  the Move question's rows only* (a review asked for a visible
  difference), which would make those rows read differently from the
  category's own list. Above 64 phrases a category's screen shows them
  a page at a time ("Long lists show a page at a time").
  After a delete the screen says "Deleted the phrase." rather than
  repeating its words, so the result line no longer reserves one hidden
  sentence for each phrase.
- **The library's store work runs off the main thread, in the order
  asked.** One queue (`LibraryStoreQueue.shared`, the same for every
  visit to Settings) reads, plans and saves one step at a time, in the
  order the steps were asked for: a request joins the queue before it
  first waits, on its caller's actor, and one worker task runs the steps
  in turn away from the main thread. Each change is planned against the
  library as stored when its turn comes, with a fresh context each time
  that is dropped on a failure (docs/LESSONS.md, "Never roll back a
  cascade delete"). Every control that saves starts its request inside
  its own activation (`Task.immediate`), so of two quick choices (two
  pictures, two moves) the last is the one stored and shown. The item's
  own place in the Move question ("Leave … Here") is such a choice: it
  names the item stored after it (for a category that can be Emergency,
  which the list leaves out) and joins the queue like the others, so
  choosing it while an earlier move waits to save puts the item back
  where the list showed it (`LibraryMovePlace`). Chosen *over answering
  "It's already there." at once without asking the queue*, which a
  review showed lets the earlier move stand after the later choice.
  Screens
  wait for its answer without holding the main thread: a Delete or Save
  cannot run twice while it saves, words typed in an editor during its
  save stay in the field (a new category's name field takes no words
  until its save answers, since that save ends by opening the category),
  every editor, Move and Change Picture holds Settings' idle reset until
  its save answers, every row that opens a question about a phrase or a
  category is dimmed until every change has answered (*The Library's
  question screens*), and Restore's and recovery's choices stay dim with
  "Saving…" until the save ends. Add This Part reads the library again
  when the last read failed, and says why where it still cannot. The
  queue numbers its steps as they run, which is the order asked, and the
  app keeps the library in one record for every visit to Settings
  (`LibraryModel.Kept`) that keeps only a later step's answer: a slow
  read never replaces a later save, and a save that a closed visit still
  makes (a restore planned before the family left) reaches the visit
  open now, so no screen shows, and Export never shares, a library older
  than a save the app made. Settings reads the library as each visit
  opens, and Phrases and Categories opens the Library once that read has
  answered (`LibraryModel.load`), so the screen never opens empty and
  nothing reads the store on the main thread; a slow read only delays
  that screen. A new category's save opens the category only from the
  New Category screen that asked; if the family went Back and opened
  another meanwhile, that one keeps its words, and the category waits in
  the Library with its line. Home sees each save through its query, as
  before. Export's check (a full encode) runs in the queue once for each
  answer, not on every redraw. Chosen *over an actor*, which runs one
  step at a time but promises no order (a request from a task of higher
  priority runs first, so an earlier choice could be the one stored),
  *over a serial dispatch queue*, which keeps the order but is Dispatch
  where Swift concurrency does the job with no loss (AGENTS.md, *Apple's
  current frameworks first*), *over reading the library again before
  the Library opens*, which misses a save asked after that read, *over a
  `ModelActor`*, which keeps one context for its life and so cannot drop
  a failed save, and *over synchronous saves*, which take a third to
  half a second on the Mac at 2,500 long phrases and longer on a phone.
- **No screen redoes a whole-library check as it draws.** A screen that
  dims a control asks whether the edit would be refused
  (`LibraryEdit.rejection`), the same check a plan makes without the
  count of what changed, which compared the whole library before and
  after; the phrase editor asked it on every character typed, and on
  the Mac's simulator it held the editor about 190 ms each time, and
  over a second around Save on an iPad simulator, where the keyboard's
  change of mode redrew the editor again (on a device that is likely a
  hardware keyboard, which Full Keyboard Access uses). Each screen now
  asks once per draw, and
  `aRejectionIsThePlansOwnAnswer` pins the answer to the plan's. Whether
  a saved phrase, a new category or a restore now shares a name with a
  control or another category, which reads every phrase, is worked out
  away from the main thread (`OffTheMainThread`) while the control that
  saved stays dim (an editor's Save from the moment it is chosen,
  `LibraryEditorWords.isSaving`; Restore's choices with "Saving…"), and
  its line appears with the answer. A change's line is as new as the
  change: each change takes a turn as it joins the queue
  (`LibraryModel.perform`, `apply`), a line a screen says itself takes
  the next turn as it is said, even in the words it already had, and a
  change's line, saved or refused, is said only where no newer line
  stands in its place (`LibraryModel.say`) and is then as new as the
  change, in any words. A change that saves something clears the older
  backup and category lines, whichever answer the model kept first, and
  no change asked before it, or before Settings' reset, says a line
  after it; one that saves nothing, such as an item left where it is,
  made no line untrue and clears none. So a backup chosen while a
  restore saves keeps its own line above Restore, and a line that
  waited for its words never covers a newer one or brings back one a
  later change cleared. Chosen *over keeping each refusal in the model until the
  library changes*, which would need every change to clear it, for no
  gain once the check is cheap, *over working out the shared names
  inside every plan*, which would slow every save in the queue, *over
  leaving Save on while it saves*, which showed nothing for a repeat
  that did nothing, *over counting the lines said since a save
  answered*, which let a restore clear or cover the line of a backup
  chosen while it saved (CodeRabbit found it), *over a count for
  each place*, which would keep an earlier change's line said while a
  later change saved, *over clearing the lines only for an answer whose
  library the model keeps*, which left a line a save had made untrue
  where a read asked after the save answered first, and *over clearing
  them for a save that changed nothing*, which took a new category's
  line away when the family left the category where it was (CodeRabbit
  found both).
- **Home reads its phrases once each time it draws, and never for the
  window alone.** Home groups its phrases by category in one pass
  (`CategorySelection.Grouped`): every category's count and the shown
  category's phrases come from the same reads of each phrase's category.
  It does so where its body starts, not where the grid is placed, so
  when only the window's room changes, as when the keyboard changes mode
  while Settings covers Home, the grid keeps the very same values and
  nothing is sorted or compared again. A sort reads each item's place,
  words and identity once (`DisplayOrder`), where it read them in every
  comparison, and every list keeps exactly the order it had
  (`DisplayOrderTests`). Words are compared as memory where both hold
  their bytes in one buffer (`LibraryText.sameBytes`), still byte for
  byte, and the words Home shows are made so (`LibraryText.contiguous`).
  On an iPad simulator with the largest backup, the editor's Save landed
  in a 367 ms hang as the keyboard changed mode, and about a third of it
  was Home, under Settings, sorting a 500-phrase category again and
  comparing it with the last draw's. Chosen *over keeping Home's order
  while Settings covers it*, which could show a stale order the moment
  Settings closes, for no gain once the work is cheap and always fresh.
- **A long Move question shows its places a page at a time.** Above 64
  places (`LibraryRules.mostEagerRows`) it shows the 64 of the page that
  holds the item's own place, built at once and each as tall as the
  page's tallest ("Long lists show a page at a time"). With all 500
  places built at once, the question took 740 to 1,021 ms to open on
  the Mac's simulators. *Changed 2026-12-18:* its rows were lazy, each
  as tall as a stand-in measured with every place's words
  (`LibraryTallestPlaceRow`), and it opened in 95 to 142 ms, but the
  lazy list lost the person's place when the text size changed and came
  back. Chosen *over rows as tall as their own words*, which lets a held
  look rest nearest another place after a move, *over cutting a row's
  words to a fixed number of lines*, which Apple's audit reports as
  clipped text, and *over measuring the words with UIKit*, which does
  not match what SwiftUI draws exactly.
- **The Move question's places are built once for each library.** The
  model builds them for each library it keeps and each item
  (`LibraryModel.movePlaces`) and hands out the same array each time the
  question draws, so a full category's places are not built again, and
  SwiftUI, comparing a view's inputs, finds two arrays that share their
  storage equal at once rather than place by place. Each ask reads the
  library kept, so a save that replaces it draws the question again
  (`LibraryModelTests`). On the Mac's iPad simulator, building the places
  in every draw and comparing each new array were about 100 ms of the
  238 ms a full category's question took to open (2026-12-18). Chosen
  *over building them in the view each time it draws*, as before.
- **No lazy row changes height once it is built.** Apple asks that a
  lazy stack's rows not change their layout after they appear; the
  stack then keeps the rows that show in place while it corrects its
  guess for the rows around them (WWDC26, "Dive into lazy stacks and
  scrolling with SwiftUI"). Home's tiles, the app's only lazy rows, take
  the layout engine's size before any is built; in a scratch test on the
  Mac's simulators, no whole tile of a full category was gone or moved
  after Apple's Dynamic Type check, at its top or past its 200th
  phrase. Settings' long lists, whose rows grow with the text, show a
  page of rows built at once instead ("Long lists show a page at a
  time"). The UI tests still pin that a list moves only with the
  finger: each slow, held drag, at least 100 points long, starts in the
  middle of the list's width, away from the screen's edges and their
  system gestures, and must move every row it reads by the same
  distance, at least a point in the finger's direction and no further
  than the finger went, and leave each its height (`heldDrag`), through
  the Move question and back up across a page of a full category, whose
  rows must be back in their frames once it returns to its top
  (`crossThePage`). When a Mac's simulator saw the Move question's list
  jump on `35bebea`, the test's own press, 6 points from the trailing
  edge, had taken hold of the system's scroll indicator and scrolled the
  list fast
  ([`log/2026-12-09-backup-resource-budget.md`](log/2026-12-09-backup-resource-budget.md)).
- **Home's long grid waits on a device check.** Above 64 phrases,
  Home's phrase grid is a `LazyVStack`, SwiftUI's standard lazy stack,
  inside a `ScrollView`; at 64 or fewer it stays eager. (A category's
  screen and the Move question were lazy too and now show pages, "Long
  lists show a page at a time".) How VoiceOver, Switch Control and Full
  Keyboard Access move into rows not yet built is unproven. Apple says
  VoiceOver, Voice Control and Switch Control each "isn't available on
  Simulator" ("Performing accessibility testing for your app"), and on
  the Mac's iPad simulator XCTest's Tab presses moved no focus with Full
  Keyboard Access on. The simulator showed what it can: on `eb83f74`
  with the largest library, 152 slow drags through Basics' 500 tiles on
  an iPhone 17e simulator and back saw every phrase, 23 to 39 tiles
  built at a time, none changing height, and the first tiles came back
  in identical frames
  ([`log/2026-12-09-backup-resource-budget.md`](log/2026-12-09-backup-resource-budget.md)).
  Apple's pages say three things that bear on it. The system's rotors
  may not pick up off-screen elements "far down in a `LazyVStack` or a
  `List`", and a view can supply rotors of its own whose entries come
  from the model, which knows every row before its view is built
  ("Accessible navigation", and the example under
  `accessibilityRotor(_:entries:)`). Lazy stacks "trade some degree of
  layout correctness for performance", so a standard stack comes first
  and a lazy one only where profiling shows a worthwhile improvement
  ("Creating performant scrollable stacks"). And "a user can perform
  all tasks within your app using only Switch Control" ("Performing
  accessibility testing for your app"). The pages say nothing about how
  Switch Control's scan or Full Keyboard Access's focus reaches rows not
  yet built. Home's grid stays lazy so Home never lays out every tile
  of a 500-phrase category at once ("Home lays out only what it
  shows"), and the owner's call of 2026-12-18 kept Home as it was.
  Device check B3 crosses Home's long grid with each input, one tile at
  a time from the first through the 100th, then to the last and back,
  and passes before any build goes to TestFlight
  ([DEVICE-CHECKS.md](DEVICE-CHECKS.md)). If it fails: where only
  VoiceOver's rotors miss tiles, the grid gets rotors of its own built
  from the model, as Apple's example does; where the scan or the focus
  skips a tile, loses its place, leaves the grid or cannot go past the
  tiles built, the grid goes back to the eager stack, or shows a long
  category a page at a time as Settings does, and that comes to the
  owner as a question, because a place a person cannot reach outranks
  a screen that opens at once (AGENTS.md, *What this is and what's at
  stake*). Chosen *over keeping the eager grid until a device has
  checked the lazy one*, which lays out every tile of a full category
  on each open for a failure nobody has seen, while every simulator
  walk saw the lazy grid's tiles all present, in order and in place.
- **At most 32 Unicode scalars in one character** of a phrase or typed
  message (`MessageComposer.maximumScalarsPerCharacter`). Unicode's
  stream-safe text format allows 30 combining marks in a row, and the
  longest emoji Unicode recommends has 10 scalars, so nothing a person
  types comes near it; a run of thousands of joined emoji, which Home
  could not lay out in a minute, is one character. Typing refuses the
  change and says "Character not added" on Home's status line, announced
  like "Message full"; the editor, Export, Add, Replace and recovery
  refuse it through `MessageComposer.fits`. A draft saved before the
  limit keeps such a character, and typing, on Home or in a phrase's
  editor, may shrink it but never adds one or makes one larger, each
  compared with the one in its place, largest first, not by their total.
  A phrase saves only with every character within the limit
  (`LibraryRules.phraseText`): an older phrase holding one keeps it until
  the family edits it, and that edit saves once the character is within
  the limit, asking otherwise that they remove it ("A character in this
  phrase has too many parts. Remove it, then save."). Chosen *over saving
  a phrase that still holds one, kept or shrunk*, which would keep a
  phrase Export, Add and Replace refuse, so the library could not be
  backed up; no phrase Brickson has saved holds one, since typing never
  adds one and restore refuses them. An older phrase holding one
  shows the words before it with an ellipsis and speaks whole; its
  accessibility label keeps every word, with "…" in place of each run of
  such characters (`HomePhraseLabel.accessibleText`).
- **Restore's result lines are fixed lists.** Each refusal Restore or
  recovery can show has one result sentence with none of the file's
  words in it (`RestoreChoices.Refusal.resultLine`), so the space
  reserved for the result holds every one, and `RestoreResultLineTests`
  fails when a refusal has none. Each choice's own reason line, which
  reserves room for its one sentence only, keeps naming a word that is
  too wide. A recovery part whose words are all in the library already
  says so of the part (`Refusal.partResultLine`), since the backup's
  other parts may still have words to add.
- **Evidence.** `testTheLargestBackupLeavesHomeResponsive` adds the
  largest one-step backup (every category full, every added phrase
  2,000 characters, and the first three added to each category the
  slowest a tile lays out: one word of flags, one run of joined family
  emoji, and words of 65 such emoji, `--restore-largest-backup`) and
  then needs Home to show a full category, speak from it, put every
  tile it builds in its lane and row from the category's top to its end
  and back and, on the iPad, after a turn and back, and switch to
  Emergency within an ordinary library's waits;
  `testLongListsShowAPageAtATime` turns a full category's pages,
  crosses one and opens the Move question of a phrase in it ("Long
  lists show a page at a time"). The log has the Mac's timings
  and what is still to measure.
- **Not changed.** Everyday edits can still grow a library past the
  8 MiB a backup may hold; Export says so, as before. Home's query still
  reads every phrase on the main thread after a save, a fetch of the
  whole library rather than a layout of it. A draft or editor field
  saved before the scalar limit can still hold an oversized character,
  which the text field lays out as it always did.

## Long lists show a page at a time

*Owner's call, 2026-12-18, pull request #144: asked "may long lists show
64 phrases at a time?", with the design below described, the owner
answered yes. It replaces, on a category's screen and the Move
question, the lazy rows "Large libraries stay responsive" first chose
([`log/2026-12-09-backup-resource-budget.md`](log/2026-12-09-backup-resource-budget.md),
*Pages for long lists*).*

**Decision.** A category of more than 64 phrases
(`LibraryRules.mostEagerRows`) shows them 64 at a time on its screen,
and the Move question of a phrase in it shows its places the same way
(`LibraryPages`). Under Add a Phrase, a line names the page's phrases,
such as "Phrases 65 through 128 of 500.", then come Previous Phrases
and Next Phrases (`arrow.up`, `arrow.down`), then the page's rows, every
one built at once. On the Move question the line is among its words
and says "Places", and Previous Places and Next Places come first among
its choices, above the places. A page of one row says, for example,
"Phrase 449 of 449." A category of 64 or fewer phrases, the starter
library and Home look and work exactly as before; Home's grid keeps its
lazy rows ("Large libraries stay responsive").

- **Where a page opens.** A category's screen opens on its first page
  and keeps the page turned to while the screen is in the navigation
  stack, so coming back from a phrase's editor shows the same page; if
  the category shrinks past it, the screen shows its last page. The
  Move question opens on the page holding the item's own place, Leave
  … Here, and stays on a page the person turns to.
- **Nothing moves as the pages turn.** The line keeps room for its
  widest numbers (`SettingsReservedParagraph`), and Previous and Next
  sit above the page, apart from its rows, so everything above the page
  keeps its frame on every page (AGENTS.md, "Controls keep their frames
  across every state of a screen"). At an end, Previous or Next dims in
  place, as the Restore question's Previous Part and Next Part do. A
  row's identifier keeps its place in the whole list (`libraryPhrase64`
  heads the second page). A page turn posts no announcement, as a
  part's turn posts none; how VoiceOver reads a turn is part of device
  check B3 ([DEVICE-CHECKS.md](DEVICE-CHECKS.md)).
- **A short last page keeps room under the turns.** A scroll view
  keeps how far it is scrolled when its content shrinks only while that
  stays within the new end; past it, the list is brought back to its
  end. Previous and Next sit above the page, so a short page shortens
  what lies under them: on the Mac's simulators, a turn to a page of one
  row from Next with its top 30 points under the navigation bar pulled
  everything above the page down 312 points on the iPhone 17's Move
  question, and 247 and 701 points on the iPad Pro 13-inch's category
  screen and Move question, and the spot just activated then lay on Add
  a Phrase or empty space (the log's *A turn to a short last page*). So
  everything under Next, the page's rows and what follows them, keeps
  at least the height the screen shows of its content, plus a gutter,
  less the rows' gap (`LibraryPages.roomUnderTheTurns`): while any of
  Next shows, the list is scrolled at most a gutter past Next's foot,
  and with that much under Next its end lets it stay there, so a turn
  keeps every place from which Next can be chosen, and a repeated
  activation meets Next, dimmed. A full page is far taller, so only a
  short last page gains room, at the screen's end: under Rename, as
  under a short category, or under the last place, as under a short
  Move question, whose places have no resting space beside or under
  them (docs/HANDOFF.md, *Known gaps*).
  Chosen *over pages of even size*, which would change the 64 the owner
  chose, and which phrase heads each page whenever one is added; *over
  Previous and Next in a bar outside the list*, a new design that would
  put controls along the screen's edge; *over scrolling after a turn*,
  which moves the list under a resting look, as scrolling to a move's
  result would ("The Library's question screens"); *over room measured
  from how far the list is scrolled at each turn*, whose frames would
  depend on the scroll; and *over leaving it*, which breaks AGENTS.md,
  "Controls keep their frames across every state of a screen".
- **A move from another page moves no row.** On one page a move only
  trades words between rows that keep room for each other's looks ("The
  Library's question screens"). A move onto the page from another
  brings the item's words onto it and pushes one of the page's own off,
  which could change the page's tallest row and with it every row's
  frame. So the page's first row also keeps hidden room for the item's
  own look while the item is on another page, and for each item the
  page showed when it was turned to that a move has since pushed off
  (`LibraryMovePlace.room`; `LibraryMovePlaceTests` checks every list of
  up to seven places, every page size up to three, every page and every
  two moves on it). At most two looks are kept that way. The page notes
  its items as it is turned to, from the places as they stand, and those
  change only when a move saves, so Previous Places and Next Places dim
  while any change of the library waits to save, as the asking rows do
  ("The Library's question screens"; `LibraryMovePlace.canTurn`): a turn
  before a move from another page had saved would note the items from
  before it, and when it landed, an item the page never noted would come
  onto it with no room kept. Chosen *over noting the items again when
  the save lands*, which would let that item's look change the rows'
  height just after the turn, under a look resting on the page.
- **Chains.** Previous and Next only change which rows the page shows,
  and everything above the page keeps its frame, so the chain model has
  them navigate within the screen's own state (`LibraryChains`,
  `LibraryChainsTests`), unlike the Restore question's parts, whose Add
  This Part dims for each part and so needs a state for each.
- **Evidence.** `LibraryPagesTests` pins the lines, the pages and their
  ends. `testLongListsShowAPageAtATime` turns a full category through
  its eight pages and back, with Add a Phrase, Previous and Next in
  their frames and each page's first row in the first row's; crosses a
  page to Rename and back; keeps a row in its frame through Apple's
  Dynamic Type check; opens the Move question on the second page; moves
  a phrase within that page and then from it to a place on the first,
  with every place keeping its frame; and audits the places of colour
  emoji. On the Mac's simulators, with the largest backup, opening
  Basics held the screen for 99 to 130 ms (the median of five
  openings), opening the Move question on its second page 118 to 142
  ms, Next Phrases 53 to 80 ms and Previous Phrases 60 to 96 ms, on the
  iPad Pro 11-inch and the iPhone 17e at the default and largest text;
  and by hand on the iPhone 17 a row of each screen's second page came
  back to its frame, to the point, after a round trip to the largest
  text (the log's *The Mac's run of the pages*).
  `testATurnToAOneRowPageMovesNothing` turns to a page of one row on
  both screens from Next with only a strip of its foot showing, and
  `LibraryPagesTests` pins the room under the turns. On the Mac's iPhone
  17 and iPad Pro 13-inch the test passed three runs of three on each;
  with the room taken out it failed at its first turn on both, Basics'
  screen moving 24.3 and 307.5 points, and with only the Move
  question's taken out it failed at that turn, Next Places moving 440.3
  and 763.5; and by hand at the largest text
  in dark nothing above either screen's page moved (the log's *A turn
  to a short last page*).
- **At the new text size the list keeps its offset.** A scroll view
  keeps how far it is scrolled in points while its rows grow, so at the
  largest text that row was far below the screen (rows about 10 and 7
  times taller), on the same page; Settings' other screens are the same
  scroll view (`SettingsScreen`). Holding the row in view instead
  (`ScrollPosition`, below) lost the round trip, which pages keep.
- *Why pages.* Lazy rows, built only as they scroll into view, lost the
  person's place when the text size changed and came back. On the Mac's
  iPhone 17 simulator a category's rows ended 271 points higher after a
  round trip to the largest text and 476 points lower after one to the
  smallest, and the Move question's 56 points lower after one to the
  smallest. Three ways of holding the place failed on the Mac's
  simulators: each row sized by a stand-in in one pass (1,180 points
  off after a round trip to the largest), SwiftUI's `List` (it failed
  the long-list test and the hand check on both), and SwiftUI's scroll
  position (`ScrollPosition`; rows 221 and 413 points from their places
  after one round trip). A page of rows built at once lays out the same
  way every time, as every shorter list does, so nothing is estimated
  and nothing has to be held.
- *Why 64.* It is the most rows a Settings list built at once before
  (`LibraryRules.mostEagerRows`), and the size of a backup's recovery
  part (`BackupRecovery.maximumPhrasesPerPart`), so a family meets one
  number.
- Chosen *over lazy rows each as tall as a stand-in measured with every
  place's words*, the version before, whose rows lost their place and
  whose stand-in grew with the list; *over heights held in the layout's
  cache*, which hangs on when SwiftUI refreshes the cache and can give
  frames from another text size; *over every row built at once*, in
  which SwiftUI's layout of 500 places took 344 to 424 ms of the Move
  question's opening on the Mac's simulators; and *over at most 64
  phrases in a category*, a limit families would meet.

## Home version 0 is a stand-in

*2026-10-10. Default.*

The first Home screen (`HomeView`) proves the foundations end to end:
quick controls (Yes, No, Emergency), categories, phrase tiles that speak on
the first activation, Again, and passive warnings. Its sizes are plain
defaults, not the measured gaze, switch and touch sizes. It is replaced
when the layout engine and Home are ported (docs/PORTING.md, steps 4 and
5). *2026-10-24:* its frames are the layout engine's (*The layout
engine*, *Home on the engine*); its controls are this version's until
step 5.

How it behaves, and where it knowingly falls short:

- **One Emergency button.** The emergency category has no button in the
  category row; the Emergency quick control opens it and shows a check
  mark while it is open. Two buttons with the same name confused Voice
  Control and the UI tests, and the reference app did the same.
- **Messages shrink only for their widest word.** The message row always
  reserves two lines of its font at the person's text size; a longer
  message scrolls inside them. It steps down through Apple's text sizes
  only while its widest word is wider than the row, never below the
  default size (2026-10-21, *Home's stand-in layout*). Since 2026-10-25
  (PR #53) it is drawn at the person's own size in the lines it takes at
  that smaller size, and SwiftUI scales it down to fit (`MessageFit`),
  as labels are drawn: capping its text size instead was reported by
  Apple's audit as "Dynamic Type font sizes are partially unsupported"
  once Phrases and Type narrowed it on phones. Every phrase start,
  including Again and the same phrase chosen again, shows the message from
  the top. *Before:* it never shrank (`0260099`, which reversed shrinking
  to half), and on 2026-10-21 PR #13 gave compact widths one reserved line
  with a full-width Again below it, because at the largest text sizes on a
  phone a long word was wider than the row and broke.
- **Speech and audio share one status line that keeps its space.** The line
  under the message always holds the height of the tallest of "Speaking"
  and the short audio warnings ("Volume low", "Audio failed"), so nothing
  moves when one appears (invariant 4), and it sits in the part of Home the
  software keyboard never reaches. A warning takes the line over from
  "Speaking", because when something cannot be heard that is what the
  person needs to know (2026-10-21; before, "Speaking" sat under the
  message and the warnings in an area under the grid). The short text is
  what people see; VoiceOver reads the full sentence. The two library
  warnings are decided at launch and never appear later; they sit under
  the phrase grid, which gives up the room they need, so a long one at a
  large text size never pushes Yes, No or Emergency off the screen.
- **Quick controls in one row, at every width.** Yes, No and Emergency, with
  Emergency twice as wide, and each label fitted by the steps in *Home's
  stand-in layout*. Yes, No and Again carry no icon; Emergency keeps its
  warning symbol (a check mark while its phrases show) and drops it before
  its word shrinks, so an icon never splits a word. *Before:* PR #13
  (2026-10-21) put Emergency on a row of its own at compact widths, removed
  the icons from Yes, No and Again, and kept Emergency's in a slot above
  its word, because the labels had no way to fit themselves and broke at
  AX5. The first CI run of this layout put a thumbs-down beside No, and the
  screenshot text-recognition test (`testLargestTextKeepsQuickControlWordsVisible`)
  read it as part of the word ("g)No"), so those three icons stay off. The
  test is unchanged. *2026-10-23:* two rows on every window since *Get
  Attention and Stop on Home*: Yes, No and Emergency, then Again and Get
  Attention.
- **VoiceOver is told about audio problems.** Text appearing on screen is
  not announced, so Home posts an announcement when an audio problem
  appears (including one present at launch) and on every cut-off phrase.
  It says the full sentence, which names the control to use; the reference
  app announced the short text instead. Cut-off phrases and audio failures
  interrupt what VoiceOver is saying and cannot be cut off (high priority);
  low volume waits until VoiceOver has finished (low priority, where the
  reference app used the default). Focus does not move.
- **Accepted for the stand-in only:**
  - No Get Attention yet, so invariant 10's "reachable in one dwell" holds
    only for Emergency, Yes and No. Get Attention comes in port step 1.
    *2026-10-23:* done: Get Attention is on Home in every state (*Get
    Attention and Stop on Home*). No longer an accepted gap.
  - Again sits beside the message text the person reads, and Yes sits
    just under it: under a gaze profile a look that rests on the text could
    snap to them. *Home's slot plan* moves Again into the safety row.
    *2026-10-23:* done (*Settings on Home*); Yes, No and Again still
    border the message. Since *Get Attention and Stop on Home*, only Yes
    and No do.
  - The selected category swaps its symbol for a check mark; symbols
    differ in width, so the words beside it can shift slightly inside
    their button. The button itself does not move.
  - The phrase grid scrolls on some phone windows at large text sizes
    (*Home's stand-in layout*, "Where the grid still scrolls").
    *2026-10-24:* on fewer since Home moved onto the layout engine
    (*The layout engine*, *Where the starter library fits*).

*2026-10-21 correction:* PR #13 initially treated the iPhone's clipped-text
and Dynamic Type audit findings as strict expected failures pending a new
phone layout. That exception has been withdrawn: the owner requested a
root-cause fix without weakening tests. Labels now retain their full
vertical size, and eager phrase rows remain present while the audit
changes text size. Both device families run the same strict audits.
Those changes initially passed all 16 UI tests on each local device, but
inspection of the AX5 screenshots still found clipped quick-control
words on the phone. The accessibility labels and button frames were
complete even when their visible text was not. A new screenshot-based
text-recognition test reproduced all 24 label checks failing before the
compact arrangement was implemented. It checks Yes, No, Emergency
and Again in three states, in light and dark, without language correction
or expected words supplied to the recognizer. The same test also exposed
Emergency's word splitting on iPad. It uses Vision's fast recognizer
because the accurate mode returned `ON` for a visibly clear `No`;
the fast mode read `No` and still rejected all four old clipped captures.
Matching still requires a whole word, ignoring case only. The four
reachability tests now compare every primary-control edge with its launch
frame after Emergency and speech, allowing 1pt for rounding.
`docs/log/2026-10-21-ui-test-diagnosis.md` records the failing reproductions,
the separate appearance-harness defect and subsequent verification. Later
the same day *Home's stand-in layout* replaced that compact arrangement and
the one-column phone grid with labels that fit themselves; it keeps the
eager rows, the strict audits and the text-recognition test.

## Home's stand-in layout

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

*2026-10-24: replaced.* Home's frames come from the layout engine (*The
layout engine*, *Home on the engine*) and `HomeShape` is gone. This
section is the stand-in's record: its labels that step through Apple's
text sizes, its eager rows and Home's button style still hold; its
sizes, widths and thresholds do not.

How the stand-in Home fits the space it is given until the layout engine
replaces its fixed sizes (docs/PORTING.md, step 4). Everything comes from
the width and height Home is given (`HomeShape`), never from a device
model, as the owner asked: "For SwiftUI development, standard layout and
navigation primitives remain the appropriate default, using adaptive
layouts and standard SwiftUI containers, instead of building
device-specific interfaces."

- **Regions, top to bottom: the message and its status line, the quick
  controls, the categories, the phrase grid.** Everything a person needs
  while typing sits in the top part, which the software keyboard never
  reaches, and the harmless categories are what sits nearest the keyboard's
  edge (agreed with the Typing and design threads). Gaps are 12pt between
  regions and 8pt between controls inside one.
- **Four category buttons, never scrolled sideways.** Two by two on narrow
  windows, one row of four from a 560pt content width. The region keeps its
  height for four whatever the library holds; a library with more scrolls
  inside it, vertically. *2026-10-23:* since *Get Attention and Stop on
  Home*, the region is a band, three columns or two columns
  (`HomeShape.CategoryArrangement`), with Stop's well at its leading top
  and Settings in its last cell, and a library with more than four
  everyday categories scrolls only in the fourth cell.
- **Three phrase columns wherever three tiles of 107pt fit** (content of
  337pt or more: every iPhone the app supports and every iPad window but
  the narrowest), two below that. The count depends only on the width,
  never on content or use (invariant 8); 107pt is the narrowest tile that
  holds the starter library's widest word, "understand.", at its default
  size. Rows come from the largest category, so a tile keeps its place in
  every category. Tiles share the height left; the grid scrolls only where
  they would be shorter than the minimum (99pt narrow, 110pt wide, which
  holds the tallest starter phrase). *Before:* PR #13 used one column on
  compact widths and three on regular ones, chosen by size class, because
  two columns split `Maybe.` at AX5 when labels could not fit themselves.
- **Rows are built eagerly.** The grids are plain stacks, not lazy grids:
  lazy rows disappear while Apple's accessibility audit increases the text
  size, so it cannot compare them (PR #13,
  docs/log/2026-10-21-ui-test-diagnosis.md). A short last row keeps its
  tiles at the full rows' width and place.
- **Sizes.** Narrow windows (under 560pt of content): quick controls 64pt,
  categories 48pt, touch sizes that leave the grid room. Wide windows: the
  gaze floors AGENTS.md names, 88pt and 72pt, and tiles of at least 110pt.
  Those are floors: a quick control or category grows to hold one line of
  its words at the person's text size (`LabelFont.lineHeight(at:)`), so a
  short word keeps the person's size. Fixed heights made "No" and "Needs"
  step down at larger sizes, which Apple's accessibility audit reported as
  text that does not follow Dynamic Type (CI, 2026-10-21). These are the
  stand-in's numbers; the engine sets floors per profile.
- **Labels step through Apple's text sizes.** Every Home label is drawn
  with its text style at one of Apple's sizes: the person's own, with its
  icon if it fits; then without the icon; then each smaller size down to
  the default (Large), never below it (`WordFit`, `FittedLabel`). UIKit
  measures each size: word widths, which CI checks against SwiftUI's, and
  the height of the words set in whole-word lines, giving each extra line
  15% more than UIKit's line height because SwiftUI adds the style's line
  spacing (22pt per line at 17pt, not 20.3, measured on CI). CI checks
  that height against SwiftUI's for every starter label at every size
  (`StarterLabelFitTests`). The label is then drawn at the person's own
  size in the lines set for the chosen size, one line each, and SwiftUI
  shrinks the words just enough to fit (`minimumScaleFactor`, never below
  the default size); a line that wrapped would need a line more than the
  label allows, so no word breaks. Two earlier ways failed Apple's
  accessibility audit on CI (2026-10-21), which grows the text and checks
  that each text follows it: drawing a stepped-down label at a smaller
  text size (`dynamicTypeSize`) was reported as not supporting Dynamic
  Type, and letting `ViewThatFits` pick the size swapped the label for
  another view as the text grew, reported as clipped. The phrase grid
  remains one scroll view as the text grows, preserving the same views
  for the audit. Before 2026-10-26 it was turned off where the tiles fit;
  the drag reproduction corrected that configuration (*Phrase-grid drag
  cancellation*).
- **Home's own button style.** Home's controls use `HomeButtonStyle`
  instead of `.borderedProminent`: that style's margins left too little
  width in a phone's three-column grid for the starter words at their
  default size, and its dimmed disabled look fails Apple's contrast audit,
  as Again's did. The style is a standard `ButtonStyle` on standard
  `Button`s (invariant 1): white words on a measured fill, a 4pt margin, a
  white ring when selected, a primary-ink ring when pressed (3:1 on every
  fill, `PaletteTests.pressedRingStandsOutFromEveryFill`) and the system's
  pointer highlight for trackpads, AssistiveTouch and head or eye
  tracking. Disabled is PR #13's look: primary-ink words and border,
  unfilled.

### Where the grid still scrolls

*2026-10-24: history.* Home takes its frames from the layout engine now;
where the starter library scrolls since then is in *The layout engine*,
*Where the starter library fits*. What follows describes the stand-in.

This is part of the stand-in's known gap, "the phrase grid scrolls
(invariant 11)" (docs/HANDOFF.md, *Known gaps*), not an exception to the
invariant: iPhones run Switch Control, AssistiveTouch with Dwell, head
tracking and Eye Tracking, so invariant 11 covers phones too. The layout
engine closes it. *2026-10-23:* it does on every iPad window but the
iPad mini in landscape at AX5, on the 375×667 phone at the default size
and on larger phones through AX1, once Home moves onto it (*The layout
engine*, *Where the starter library fits*); phones at AX3 and AX5 and
320-point windows need an arrangement with fewer tiles to a screen. Worked out from CI's text measurements (not yet seen
running on these windows):

- A 375×667pt phone window (iPhone SE class): scrolls at the default text
  size since *Get Attention and Stop on Home* (2026-10-23), with tiles of
  about 83pt against the 99pt minimum, as the two-row safety row in
  *Home's slot plan* was expected to until the engine. Before that it fit
  at the default text size and through xxxLarge (by under a point there)
  and scrolled from AX1. The starter library needs three grid
  rows there (Basics and Needs hold eight phrases each): in touch that is
  tiles of about 109×68pt, but three floor-sized rows do not fit under
  this arrangement in dwell, switch or gaze profiles, so the engine needs
  another arrangement for this window, never scrolling.
- A 375×667pt phone window with Bold Text on (2026-10-23, *Settings on
  Home*): fits at the default size like the same window without it
  (tiles about 107pt), with Yes and No narrower and Settings showing its
  gear alone. A first draft gave the heavier words a second safety row
  and Settings a row of its own there, and the grid scrolled (tiles
  about 64pt against the 99pt minimum); Codex's review of PR #33 caught
  it. *2026-10-23:* since *Get Attention and Stop on Home* it scrolls at
  the default size like the same window without Bold Text (tiles about
  83pt), with Stop's well narrower and Settings showing its gear alone;
  Yes and No are no longer narrower.
- A 320pt phone window (2026-10-23): an iPhone with Display Zoom set to
  Larger Text, 320×568pt on a 375×667 phone and 320×693pt on a 6.1-inch
  one. It scrolls at the default size, with two columns and four rows of
  at least 99pt to show. *Settings on Home* made it worse: at 288pt of
  content the safety row's words need two rows and Settings a row of its
  own, so the grid's height falls from about 240 to 110pt and from about
  315 to 190pt (a model of the frames, safe areas of the zoomed 6.1-inch
  phone estimated). The engine needs another arrangement for these
  windows. *Get Attention and Stop on Home* keeps the same heights there:
  two safety rows, and three category rows (Stop's well, four categories
  and Settings in two columns).
- A 402×874pt phone window (iPhone 17 class): fits at the default text
  size, which `HomeLayoutTests` checks (tiles about 126pt since *Get
  Attention and Stop on Home*). At AX5 the grid scrolls: the quick
  controls and categories grow to hold one line of their words at the
  person's size (below), so the tiles left were about 94pt, under the
  99pt minimum, and fewer still with the second safety row. `HomeLayoutTests`
  still checks there that every tile keeps its slot and that the quick
  controls and categories are on screen.
- An 11-inch iPad in landscape and an iPad mini in landscape
  (2026-10-23, by the model of the frames, not seen running): fit before
  *Get Attention and Stop on Home*; at the default size the grid now
  scrolls, with tiles of about 95pt and 65pt against the 110pt minimum,
  because the second safety row and the categories' second row take
  about 176pt. Portrait fits on both.
- iPhone Duo's outer display, the phone closed (2026-10-23, seen in the
  iPhone Duo simulator, not on CI): a 466×678pt window whose trailing
  edge holds the status bar, leaving Home 350pt of content. It scrolls
  at the default text size: Basics' and Needs' third row runs from 588.7
  to 687.7pt, past the window, as on the 375×667pt phone, with
  `HomeLayoutTests` failing there
  ([`log/2026-10-23-large-content-and-iphone-duo.md`](log/2026-10-23-large-content-and-iphone-duo.md)).
  The inner display had not run at that point. The 2026-10-25 Mac
  [measurement record](log/2026-10-25-mac-keyboard-checks.md) now covers
  open, partly open and rotated Home, with current scroll amounts,
  recorded test failures and unverified fold/camera clearance.
- Every iPad window CI runs, both orientations, default and AX5: expected to
  fit; `HomeLayoutTests` checks them. On the 13-inch iPad the tiles are
  about 276, 236, 161 and 121pt (portrait and landscape, default and
  AX5) since *Get Attention and Stop on Home*, against 110pt.

## Phrase-grid drag cancellation

*2026-10-26. Bug repair in PR #58, following the owner's drag-investigation
request. No layout or input-profile exception is accepted.*

A fitting phrase grid still needs Apple's native pan handling: a vertical
attempt to scroll must not speak a phrase on release. A verified 80pt
tile-start drag on the shared app spoke its starting phrase while its
coordinates were correct. Earlier long gutter/tile paths passing did not
cover that input. The recovered private AX5 alternative reproduced the
original gutter failure in its matching tall window; changing only the
same two scroll modifiers made its light/dark reproductions pass. The
[record and counterfactual evidence](log/2026-10-25-duo-fold-design.md#pr-58-continuation-and-drag-investigation-2026-10-26)
retain those limits and the rejected experiments.

- Keep the same `ScrollView`, eager grid and standard labelled `Button`s,
  including their identity as Dynamic Type changes. Remove the fitting-
  content `scrollDisabled` modifier and use
  `scrollBounceBehavior(.always)` on the vertical phrase view. Removing
  `scrollDisabled` alone, while retaining `.basedOnSize`, did not repair
  the measured short drag. No custom gesture or touch threshold is added.
- Keep typing's `.disabled(isTyping)` and the fixed fold/camera viewport
  cap. The layout engine, columns, target floors, capacity and static Home
  frames do not change. Only phrase content may bounce transiently during
  a deliberate touch drag; when all eight tiles fit, every tile must
  settle back to its prior frame. First taps and held presses still
  speak through the ordinary Button action.
- This is the current touch profile's drag behavior. Invariant 11's
  no-scroll requirement for future dwell, switch, head and gaze profiles
  remains binding, as do their target floors and physical-input gates.
  Simulator pan cancellation does not verify those input methods.

**Before:** fitting content disabled its scroll view and used
`.scrollBounceBehavior(.basedOnSize)`. Keeping one scroll view protected
view identity for the audit; that rationale remains. The configuration
also let the measured drag activate a phrase, so it is replaced rather
than retained as an exception. Apple's
[always](https://developer.apple.com/documentation/swiftui/scrollbouncebehavior/always.md)
documentation describes bounce independent of content size; the
cancellation result is established by the native reproductions, not a
promise inferred from that documentation. Final shared-app selections
pass the five drag/hold/first-tap/settled-frame regressions and both existing
slow-press cases on each of Duo, iPad and iPhone: seven per family, without
skips or expected failures. The pre-extra-batch unit gate passed 778 total
(769 passed, zero failed, one existing #19 skip and eight strict expected
failures), with a current catalog. Later pre-extra-batch hosted Unit/UI
checks pass; complete local UI still fails only the existing AX5 Speaking
waits. These results do not verify the owner-authorized extra batch:
consume the first region's already allocated top inset in the renderer,
and add a dedicated native case whose eight-tile-fit precondition and
settled comparisons cannot be bypassed. Its
[Intent, Spec and Plan](work/layout-engine.md#owner-authorized-renderer-and-fitting-test-review-batch)
precede implementation. P1 now has a native failing-first reproduction:
light/dark iPad cases both fail, with the first row y40 instead of y62
crossing a synthetic y52–62 reservation, and Back at y62 misaligned with
Phrases. The standard renderer spacer now consumes
`allocation(.message).minY - content.minY`; unit checks pin the nonzero
and zero-inset paths. P2's default cases now require actual eight-tile fit
and compare settled tiles unconditionally. The affected final-source
iPad selection passes 10/10, with seven retained runtime audio-session
diagnostics; ordinary zero-inset captures match across 40 control-frame
comparisons. The same 1pt clipped-viewport App variant passes without
required-fit flags and fails before input with them, proving the guard;
all 153 frozen Swift/project-source hashes are restored. The affected
final iPhone selection also passes 10/10 with retained runtime diagnostics.
Extra-batch full units pass 781 total (772 passed, zero failed, one existing
#19 skip and eight strict expected failures), with a current catalog and
71.2% coverage. The new accessor reads existing allocations; allocator
mathematics are unchanged. The final affected Duo selection passes 7/7,
zero failures/skips/expected failures, with seven retained runtime audio
warnings. It uses actual OS-reported space in the opposite tall open/flat
180-degree window, without the synthetic reservation fixture; coordinate
and default-fit guards pass. New-head hosted CI and review resolution
remain pending after the single authorized push; PR #58 is still a draft
with two conversations open at this recorded checkpoint. Live PR state
provides the later result. The FoldOffset evidence is synthetic fixture
evidence, not a new OS-pose or physical result. No allocator
behavior, floor, capacity or input-profile rule changes, and no new
repair-loop budget is implied. PR #58
remains a draft until that batch is tested and its findings handled;
current-head PR checks govern review readiness. No physical Touch
Accommodations, dwell or AXPress result is inferred.

### Why a drag spoke

*2026-11-11. Found on the owner's Mac; record:
[`log/2026-11-12-duo-drag-speech.md`](log/2026-11-12-duo-drag-speech.md).*
The cause the repair above did not name, which project notes carried
as "cause unknown":

- **A standard Button speaks when the finger lifts within it, however far
  the finger moved while down**, unless something takes the touch over
  first. Yes does this today: a 60-point slide that stays on Yes says
  "Yes.", as `SlowPressTests` already expects of a slide from Yes.
- **The only thing that takes a phrase's touch over is the phrase scroll
  view**, and only once the finger has moved far enough to start a
  scroll in a direction the view can move: about 10 points on the
  simulator. Apple's
  [`canCancelContentTouches`](https://developer.apple.com/documentation/uikit/uiscrollview/cancancelcontenttouches.md)
  describes this for UIKit's scroll view, which a content view's touch
  is cancelled by "if the user drags the finger enough to initiate a
  scroll"; that SwiftUI's `ScrollView` does the same is inferred from the
  measurements, not documented.
- **Before the repair, a grid whose phrases all fit could not start a
  scroll**: `scrollDisabled` turned scrolling off, and `.basedOnSize`
  bounces only content larger than the view
  ([basedOnSize](https://developer.apple.com/documentation/swiftui/scrollbouncebehavior/basedonsize.md)).
  So nothing took the touch over and every slide on a fitting grid
  spoke. Where the phrases overflowed, the view could scroll and the
  same slides were silent: on iPhone Duo's tall window at AX5 the grid
  overflowed and the drag tests passed with the old modifiers, while at
  the default text size it fit and they failed.
- **A touch in the gap between two tiles belongs to a tile**: in the
  middle of the 8-point gap, the one to its right. That is how the old
  prototype's gutter drags spoke: its start, in the bottom row's first
  gap, belongs to "I'm not finished.", the phrase the light case said.

With the repair, the view can always start a vertical scroll, so an up
or down slide of about 10 points or more, from a tile or a gap, says
nothing, fitting grid or not; a 5-point wobble still speaks. Measured
with `PhraseDragProbeTests` on the iPhone Duo simulator's tall window, both
ways round. None of this was measured with a real finger, dwell, a head
pointer or Switch Control, which tap at a point and do not slide.

### Sideways slides

*Owner's decision, 2026-11-11, on the recommendation of the thread that
found the cause.* A finger that slides sideways and lifts on the phrase
it began on says that phrase, and never another, as a slide on Yes says
Yes. Nothing on Home scrolls sideways, so a sideways slide is not an
attempt to scroll; making it silent would swallow more presses from
weak or unsteady hands (invariant 2). Apple's Touch Accommodations
(Hold Duration, Ignore Repeat, Tap Assistance) are where a person's own
touch is tuned, not app code (*Design rules for dwell, switch and
pointer input* in `AGENTS.md`: no time-based input guards or custom
pointer code). Letting the phrase view bounce sideways as well
(`scrollBounceBehavior(.always, axes: [.horizontal, .vertical])`) did
not change it when tried. `PhraseDragTests` pins both sides: a 40-point
sideways slide says its phrase, and a 5-point wobble still speaks; a
high-priority drag gesture on the grid fails each, as measured.

## Home's slot plan

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.* Agreed between the Phone
layout and design threads (the Figma and Claude Design screens). Not built
yet: the stand-in above has regions A to D in this order but not the
wells. This is the contract the next Home work builds on, Get Attention
and Stop Alert on Home first. *2026-10-23:* Get Attention and Stop's well
are built, in places adapted while A's trailing column (Phrases and Type)
is missing: *Get Attention and Stop on Home* says where and why.

**Every control on Home has a slot: a fixed place with a stable
identifier.** The slot's frame comes from the space available, the input
profile and the text size (the layout engine), never from the state of
Home, the library's contents or use. A state changes what a slot shows,
never where it is.

- **Regions, top to bottom: A, C, B, D.**
  - **A, the message.** The message with its status line, and a trailing
    column of two controls that are there in every state: Phrases above
    Type. On regular widths the message spans three of C's five columns
    and the trailing column the other two, so Emergency, Yes and No sit
    under the message and Again and Get Attention under the trailing
    column; over four columns, Again was nearest the message's trailing
    end on both iPad windows the design thread sampled. They work like the segments of a segmented control: each only
    picks its own mode (browsing phrases, or typing) and shows selected
    while that mode is on, so a repeat meets the same control and changes
    nothing.
  - **C, the safety row.** Compact widths, two rows: Yes, No and
    Again; then Emergency across the first two columns and Get Attention
    in the third. Regular widths, one row: Emergency, Yes, No, Again,
    Get Attention. While typing, Again's well shows Speak; both speak the
    message, so neither is the other's opposite.
  - **B, the categories.** Stop Alert's well first, in the leading
    column directly below Emergency (about 95pt wide on a 375pt phone);
    a category in the cell under it; then the other categories, at least
    116pt wide; Settings in the last cell, at the trailing end. Compact
    widths, two rows: Stop Alert, category 1, category 2; then category 3
    (under Stop Alert), category 4, Settings. Regular widths, one band:
    Stop Alert above category 1 in the leading column, categories 2 to 4
    at full height, then Settings. While typing, the draft's Clear and Put
    Back each take a fixed category slot here, away from the draft and
    from Speak.
  - **D, the phrase grid.** Fixed columns; rows from the largest category
    (invariant 8).
- **Wells.** A control that only applies in some states (Stop Alert,
  Speak, and the draft's Clear and Put Back) has a well that keeps its frame in every state. While the
  control does not apply, its well is empty: no control, hidden from
  accessibility, so there is nothing there for VoiceOver, Voice Control or
  a pointer to choose, and nothing else moves into it.
- **Start and stop live apart** (invariant 10). Get Attention is in C, at
  the trailing end; Stop Alert is the top well of B's leading column,
  directly below Emergency, in another region and on another row. A
  repeated activation on Get Attention can never stop the alarm, and one
  on Stop Alert can never restart it. The design drawings
  use these slot names as their layer names.
- **What a held activation meets next** (invariant 10, chains scored on
  the drawn frames for an iPhone 17, a 375×667pt phone and a 13-inch iPad
  in both orientations, by nearest centre and by nearest edge with ties
  counted). After Stop Alert, its well empties and the nearest control is
  the category under it or Emergency; a repeat on either only changes
  which phrases show. After Phrases or Type, the nearest control is the
  same one, now selected, so a repeat does nothing. *Before:* Stop Alert
  sat above Settings, so a repeat after Stop could open the Settings
  cover; and the way out of typing was a well above Type, so a repeat
  after leaving typing could reopen it. The design thread's chain scores
  found both; the table is in the design document, *What a held
  activation meets next*.
- **Open hazard, not accepted: Yes and No border the message**
  (invariant 10; design rule "Wherever a pointer rests can activate"). On
  every window the design thread measured (an iPhone 17, a 375×667pt
  phone, the 13-inch iPad in both orientations), Yes and No are the
  nearest controls to the message, one gap (10 to 16pt) from its edge,
  with Emergency too on the iPads; a look resting on the message can
  therefore speak Yes or No. Something in C has to border the message, and
  every control in C is one the person must reach in one activation, so
  the plan alone cannot remove it. It is not an accepted exception:
  invariant 10's exceptions are the owner's to accept. The layout engine's
  thread measures it per profile and either removes it by placement (a
  wider gap, or a harmless control nearest the message) or brings the
  measured cost to the owner to accept or reject, before the slot plan
  ships in a dwell, switch, head or gaze profile. *2026-10-23:* reduced,
  still open; *Settings on Home* says by how much and what decides the
  rest. *Get Attention and Stop on Home* then took Again off the
  message's edge: by the model, about 56% of the message is nearest Yes
  or No by centre and 50% by edge, on every window. *2026-10-23, the layout
  engine:* with Phrases and Type beside the message, as this plan has
  them, Yes and No are nearest up to 97% of the message by centre and
  89% by edge on compact widths (88 to 90% and 75 to 81% on phones at
  the default size), and up to 68% and 62% on regular widths (iPads, 67%
  and 54 to 60%). No placement inside this plan removes it, and a wider
  gap changes nothing, since nothing else borders the message. It goes
  to the owner to accept or reject before a dwell, switch, head or gaze
  profile ships (*The layout engine*).
- **Open: a library with more than four everyday categories.** Region B
  is an L (Stop Alert's column beside the categories), which cannot scroll
  as one standard container, so the stand-in's answer (the category
  region scrolls) does not carry over. Whatever is chosen must keep every
  category reachable through standard containers, never scroll Stop
  Alert, Settings or their neighbours away, leave the starter library
  unscrolled in every profile, scroll a grown library at the floor at
  most, and score the chain after any new control. Neither thread found
  an arrangement that meets all of these. The layout engine's thread
  decides it, before editing or import can add a fifth everyday category.
  *2026-10-23:* until then, Home keeps the fourth and later categories in
  the fourth category's cell, which scrolls on its own
  (`CategorySelection.inCell`); Stop, Settings and the other cells never
  scroll. No screen can add a fifth category yet, so nobody meets it.
- **Get Attention, Emergency, Yes and No are in C in every state**,
  including typing: C is above the worst-case software keyboard
  (invariants 2 and 10; the Typing thread's measured keyboard tops).
  *2026-10-23:* not yet true of Home's C, which has two rows on every
  window (*Get Attention and Stop on Home*): only one row of 88pt
  controls fits above the worst-case keyboard (*Typing is a state of
  Home*), so typing comes to Home only once C is one row there, or the
  engine otherwise keeps all of C above the keyboard. *2026-10-24:* C is
  one row on regular widths (*Typing on Home*), and the windows where it
  still ends in the keyboard's room are listed there.
- **Settings covers Home with its own safety bar at Home's frames:** Back
  to Talking over A's trailing column (so it closes onto Phrases or Type)
  and Get Attention over the message's footprint, so the controls a look reaches when Settings opens or closes
  are the harmless ones. *2026-10-24 (*Typing on Home*):* Back to Talking
  over Phrases alone, as docs/DESIGN.md proposed: over the whole column,
  Phrases and Type tie, and a repeat on Type would reopen typing. Get
  Attention's place stays empty (*Get Attention in Settings' bar: the
  owner decides*).
- **Identifiers.** Each slot has a stable accessibility identifier, named
  for the slot, not for its label (for example the Again well keeps its
  identifier while it shows Speak). UI tests and captures compare frames by
  identifier across states, as `HomeReachabilityTests` does today by label.

*Before:* none; the stand-in Home had no wells (*Home version 0 is a
stand-in*).

## The layout engine

*2026-10-23. Default, adopted 2026-10-23 by the Layout engine thread
(docs/ROADMAP.md, Wave 3 item 3): routine choices, reversible if the
owner objects. It accepts no exception to an invariant: the hazards it
measures stay open for the owner.* The spec is
docs/work/layout-engine.md; the record is
[`log/2026-10-23-layout-engine.md`](log/2026-10-23-layout-engine.md).

- **One engine, from the space.** `HomeLayout` turns the window's size,
  its safe areas and the regions the system reserves in it, the input
  profile, one line of each of Home's label styles at the person's text
  size (with Bold Text) and the library's largest category into a frame
  for every slot on Home (*Layouts from the space available*). It names
  no device and reads no size class, orientation or idiom; Home's state
  is not an input, so a slot's frame never changes with it (invariant
  8). Home uses it since 2026-10-24 (*Home on the engine*), and
  `HomeShape` is gone.
- **Two arrangements, by width.** Compact below 664 points (714 with
  Bold Text), regular from there: where five equal columns each hold
  Emergency's word. Compact keeps Get Attention directly under Emergency
  (*Get Attention and Stop on Home*) with Again beside it over two
  columns, and puts Phrases above Type beside the message in a trailing
  column at least as wide as Emergency's word. Regular is the slot
  plan's own: the safety row in one row, Emergency first, Stop's well
  under Emergency (*Home's slot plan*). Before: the stand-in switched to
  its regular arrangement at 592 points, so windows 592 to 663 points
  wide now get the compact one. *2026-10-24:* 674 points (724 with Bold
  Text), where five columns each hold a category's word too, once the
  categories took Emergency's side inset (*Home on the engine*).
- **Floors and growth.** Touch's floor is 44 by 44 points; a control is
  also never shorter than one line of its words at the person's size
  with 6 points above and below. Where the starter library's largest
  category (eight phrases) fits at the floors, the rest goes, in order,
  to the gaps between regions (10 to 12 points: never less than 2 more
  than the 8 between controls), the safety row (to 64 points, 88 on
  regular widths), the categories (48, 72) and the phrase grid. The
  safety row never grows into the keyboard's room (*Typing is a state of
  Home*), and a category is never taller than the safety row, which
  keeps a held look after Stop on the category under the well rather
  than Emergency above it on regular widths.
- **Widths that keep words whole** (AGENTS.md, *Words never break*): the
  stand-in's minimum widths, Again's slot widened for "Speak", Phrases
  86 points (94 with Bold Text), Type 58 (63), the message 156 (175),
  compact tiles 107 (118), regular tiles 131 (146). Compact tiles are 99
  points tall at the least and regular ones 100.
  `HomeLayoutEngineFontTests` checks the new numbers with the real fonts
  on CI. *2026-10-24 (*Home on the engine*):* the categories 122 (132);
  Get Attention on one line from 134 (147); a tile's floor follows its
  width (`HomeLayout.TileFloor`), each the height of the starter
  phrases' lines at that width: compact tiles 99 points from 107 (118),
  78 from 114 (120) and 56 from 160 (170); regular tiles 128 from 131
  (146), 100 from 139 (149) and 72 from 198 (213).
- **Where the starter library fits.** Predicted from Apple's fonts
  measured on Linux and pinned by
  `HomeLayoutEngineTests.theStarterLibraryFitsWhereTheTableSays`, whose
  text sizes `HomeLayoutEngineFontTests` checks against `LabelFont`:
  every iPad window in both orientations at every text size, but the
  iPad mini in landscape at AX5 (5 points short); the iPhone 17 Pro Max
  through AX3; the iPhone 17 and 16e through AX1 (the 16e only at the
  default size with Bold Text); the 375×667 phone at the default size
  only, with every control at its floor, and not with Bold Text. Never:
  phones at AX5, the iPhone 17 and 16e at AX3, and 320-point windows at
  any size. Where they do not fit, every control holding one line of
  its words leaves too little for three rows of tiles; they stay the
  known gap (*Home's stand-in layout*, *Where the grid still scrolls*)
  until an arrangement with fewer tiles to a screen, never a smaller
  target. The full table is in the work file's spec. *2026-10-24, Home
  as it is, without Phrases and Type (*Home on the engine*):* every
  iPad window CI runs, in both orientations, and the 11-inch iPad in
  landscape, at every text size; the iPad mini and a zoomed 13-inch iPad
  in landscape through AX3; the iPhone 17 Pro Max at every size; the
  iPhone 16e through AX3; the iPhone 17 through AX3 (AX1 with Bold
  Text); the 375×667 phone at the default size, not with Bold Text.
  Never: other phones at AX5, and 320-point windows. With Get
  Attention's two lines in A's narrow column (*Home on the engine*), the
  slot plan no longer fits the 375×667 phone at all.
  `theStarterLibraryFitsWhereTheTableSays` pins both modes.
  *2026-10-24:* Home has Phrases and Type, so the slot plan's column is
  Home's (*Typing on Home*, *Where the starter library fits, measured*).
  *2026-11-17, more windows:* the iPhone Air (420 by 912 points, 68
  and 34 at the top and bottom), the 13-inch iPad Air (1024 by 1366),
  the 820 by 1180 iPads (iPad Air 11-inch and iPad (A16)) and the iPad
  mini (A20 Pro) (756 by 1158), as the iOS 27.2 simulators gave them in
  portrait, iPads with 32 and 20, join the table, the iPads turned to
  landscape too with the same insets, as every iPad in it has (the
  landscape insets are not measured). Every check the engine tests run
  over the swept windows now also runs on each window of the table with
  its own safe areas. By the engine: the iPhone Air holds the starter
  library through AX3, Bold Text on or off, as the iPhone 16e does, and
  every new iPad window at every text size. Without Phrases and Type
  (`HomeLayout.Modes.phrasesOnly`, the arrangement kept for comparison,
  not Home's), the iPad mini (A20 Pro) in landscape holds it through AX3
  only, 28 points short at AX5, as the other iPad mini in landscape (40
  points short there). The safety row ends above
  the keyboard's room on each at every size but the 820 by 1180 iPad in
  landscape at AX5 and the iPad mini (A20 Pro) in landscape from AX3,
  as on the other iPad mini, where Home does not offer typing
  (*Typing on Home*, *The keyboard's room, measured*).
- **The message on the narrowest windows.** Known limit, not accepted:
  below 345 points with Bold Text on, the message beside Phrases and Type
  is narrower than "understand." in its font at the default size, so the
  word would break. `HomeLayoutEngineTests` pins it as a strict known
  issue. Item 4 gives 320-point windows their own arrangement and closes
  it there. *2026-10-24:* not on Home, whose message spans the width; it
  stays for the slot plan, which item 5 brings. Item 4 built no
  arrangement for 320-point windows (*Home on the engine*).
  *2026-10-24:* item 5 brought it to Home (*Typing on Home*, *The
  message on the narrowest windows*).
- **Bold Text tiles on 375 and 390-point phones.** Found while measuring:
  "understand." in the compact tile font with Bold Text is about 107
  points wide, so a tile needs 118 points with the slack and inset, and
  today's Home gives these windows 109 and 114-point tiles: the word can
  break there today (a prediction; the stand-in's tests check tiles
  without Bold Text only). The engine keeps words whole and gives those
  windows two columns with Bold Text, so the starter library scrolls on
  the 375×667 phone with Bold Text. A tile floor that follows the
  tile's width (wider tiles need fewer lines) is proposed for item 4.
  *2026-10-24:* closed: Home takes the engine's columns and floors.
- **Hazards, measured** (invariant 10, scored on every width from 320 to
  1432 points): Yes and No border more of the message than on today's
  Home (*Home's slot plan*, *Open hazard, not accepted: Yes and No
  border the message*), and the top of Stop's well is still nearest
  Again on compact widths (*Get Attention and Stop on Home*, *Open: the
  top of Stop's well is nearest Again*); each has a dated note there.
  After Phrases or Type, a held look can meet Emergency on short windows
  at large text sizes: harmless, as it only shows the emergency phrases.
  *2026-10-24:* the engine's tests take "nearest" from the chain engine
  (*One chain engine for dwell safety*), and
  `HomeLayoutEngineTests.noChainOnTheEnginesFramesMeetsAHazardButStopsWell`
  follows every chain on the engine's frames, with Phrases and Type
  added to `HomeChains`' map: it finds the well's hazard on compact
  widths and nothing else. *2026-10-24:* on Home's own arrangement, as
  before the engine: at most 57% of the message by nearest centre and
  51% by nearest edge is nearest Yes, No or Again, and the top of
  Stop's well is nearest Again on every width, never Yes (*Home on the
  engine*, *Yes stays off Stop's well*). The chain engine finds that
  and nothing else.
- **A fold is reported, not avoided.** The engine says which slots a
  reserved region crosses and moves nothing yet; how Home keeps clear of
  a fold waits for R0 item 13 (*iPhone Duo*, *The fold*).

### Home on the engine

*2026-10-24. Default, adopted by the Move Home onto the layout engine
thread (docs/ROADMAP.md, Wave 3 item 4): routine choices, reversible if
the owner objects. It accepts no exception to an invariant.* The record
is [`log/2026-10-24-home-on-the-layout-engine.md`](log/2026-10-24-home-on-the-layout-engine.md).

- **Home takes every frame from the engine.** `HomeView` reads the
  window's size and safe areas, the person's text size and Bold Text
  and the library's largest category, asks `HomeLayout` for the frames,
  and places each control with standard stacks at its frame's size, so
  the positions are the engine's and right-to-left languages mirror
  them. `HomeShape` and its tests are gone; what they checked is in
  `HomeLayoutEngineTests`, `HomeLayoutEngineFontTests` and
  `StarterLabelFitTests`.
- **Two modes until typing comes** (`HomeLayout.Modes`). Without typing,
  Home has no Phrases or Type, and the slot plan's places for them would
  leave Get Attention or Again bordering the message, so Home keeps
  today's arrangement (`phrasesOnly`): the message across the width, then
  two rows of two equal columns, Yes and No beside Emergency over Again
  and Get Attention (*Get Attention and Stop on Home*). The slot plan's
  own arrangement (`phrasesAndTyping`) waits for item 5, and the tests
  cover both.
- **Nothing given back for the keyboard without typing.** Only Home's
  typing state opens the keyboard, so only the slot plan's arrangement
  cuts the safety row back to keep it above the keyboard's room (*Typing
  is a state of Home*). Before: the cut took an iPad's safety row in
  landscape from 88 to 44 points for a keyboard Home never opens.
- **A selected category keeps its words clear of its ring.** Every
  category has Emergency's 6-point side inset
  (`HomeLayout.selectableSideInset`, `HomeButtonLookTests`), which the
  ring never reaches, so its words keep their place whether it is
  selected or not. Its narrowest width grows to 122 points (132 with
  Bold Text), which moves where five columns begin (*The layout engine*,
  *Two arrangements, by width*) and leaves Settings its gear alone on
  windows 344 to 371 points wide (368 to 397 with Bold Text).
- **Get Attention takes two lines where one does not fit.** "Get
  Attention" needs 134 points for one line (147 with Bold Text). Where
  Get Attention is narrower, the safety row is at least 64 points
  (`HomeLayout.twoLineQuickControlHeight`), the stand-in's compact
  height, at which CI's rendered-label test read both words 100 points
  wide; the engine had let it fall to 44, which cuts the second line
  off. On Home that is only 320-point windows with Bold Text; in the
  slot plan it is every compact window.
- **Tile floors follow the tile's width** (*The layout engine*, *Widths
  that keep words whole*): a wider tile holds the starter phrases in
  fewer lines, so it may be shorter before the grid scrolls. Each floor
  is checked on CI with every starter phrase, Bold Text off and on.
- **Yes stays off Stop's well.** Found by Codex in review of PR #52:
  the engine's safety row, 44 points at its floor where the stand-in
  kept 64, brought Yes's centre, two rows up, as near the top leading
  corner of Stop's well as Again's or the category's under the well. In
  a 400×568 window at the default size, a look resting there after
  Stop met Yes by nearest centre; the stand-in never let it, and the
  slot plan's arrangement no longer does. Wherever Yes's centre would
  not be a point (`HomeLayout.wellClearance`) farther than Again's or
  the category's from every point of the well's top edge, taken every
  quarter point, the categories sit lower (`HomeLayout.wellDrop`), half
  a point at a time, until it is. The top edge is where Yes comes
  nearest: wherever Yes is within a point of them, a look lower in the
  well moves away from Yes faster than from Again, and nearer the
  category.
  Between two points a quarter point apart the margin is at most a
  quarter point smaller, so Yes stays more than the chain engine's
  half-point tie away (`noPointOfTheTopOfStopsWellIsNearestYes` takes
  the edge every tenth of a point). A grid of 65 by 9 points across the
  well, the first version, missed points between its columns: in a
  1336×568 window at AX5, Yes tied at one (found by this pull request's
  own review). The room is counted with the floors, before anything grows.
  Measured on 44,640 layouts (widths every 4 points from 320 to 1432,
  eight heights from 568 to 1376, five text sizes, Bold Text off and
  on, both arrangements): Yes met the well in 903 before on the chain
  engine's 45 points and in 1,197 on its top edge every tenth of a
  point, and in none now, on those or on 1,105 points; the categories
  sit lower in 1,397, all without typing, by at most 18.5 points; no
  window of the fit table (phones in portrait and full-screen iPads)
  changes. The cost: 48 layouts, 604 to 720 points
  wide and 667 tall at AX3, now scroll by up to 7.5 points where they
  fitted, each one a window where Yes met the well. Again above the
  well stays the open hazard it was (*Get Attention and Stop on Home*).
- **Not built here.** An arrangement with fewer tiles to a screen for
  phones at the largest text sizes and 320-point windows: a design
  question (Figma, then the owner) before R1's dwell, switch, head and
  gaze profiles, where invariant 11 binds; touch may scroll there.
  Phrases, Type, Back to Talking over Phrases' frame and the Figma
  check come with typing (item 5).
- **Open for the owner, before R1: Yes and No border the message.** On
  Home as it is, about the same as before (57% and 51%); with the slot
  plan's Phrases and Type beside the message, up to 97% by nearest
  centre and 89% by nearest edge on compact widths (*Home's slot plan*,
  *Open hazard, not accepted: Yes and No border the message*). Whether
  that stays, as an exception to invariant 10, is the owner's decision.

## Home's scan order and names

*2026-10-22. Default, adopted 2026-10-22: the owner left these choices to
the project. Reversible if the owner objects.* The first part of ROADMAP
R0 item 3's accessibility work (docs/ACCESSIBILITY.md, sections 1 and 3;
[`log/2026-10-22-home-scan-order-and-names.md`](log/2026-10-22-home-scan-order-and-names.md)).

- **Yes, No and Emergency first.** VoiceOver, Switch Control and Full
  Keyboard Access reach Home's regions in a fixed order: C (Yes, No,
  Emergency), then A (the message, its status line and Again), then B
  (the categories), then D (the phrases), then the library warnings. With
  auto scanning, every step before Emergency, Yes and No is time spent
  waiting. On screen A stands above C, and SwiftUI orders elements of
  equal priority by where they are, so each region carries a fixed
  accessibility sort priority (`HomeRegion`). The order never depends on
  Home's state, the library or use (invariant 8). A VoiceOver user's
  first swipe now lands on Yes, not on the message. When the slot plan's
  wells are built, the controls that join C (Get Attention, and Again
  moving there) and A (Phrases and Type) keep this order of regions.
  *2026-10-23:* Again is in C, reached after Emergency, and Settings in
  B, after the categories (*Settings on Home*). Get Attention is in C,
  after Emergency and before Again; Stop, while it shows, is reached
  first in B (*Get Attention and Stop on Home*). *2026-11-17:* the
  priorities alone were not enough. Until SwiftUI had applied them, the
  accessibility tree XCTest read on CI's simulators listed elements in the
  order they are declared, which matched Home's screen order, Phrases
  and Type before Yes, No and Emergency, for seconds at a time on a still
  Home (at least 3.9 in one launch). So Home also declares its
  regions, and the safety row its controls, in the order they are
  reached (`HomeRegion.allCases`, `HomeRegion.safetyRowOrder`), each
  placed at the engine's frame; nothing moves
  ([`log/2026-11-17-home-order-before-sorting.md`](log/2026-11-17-home-order-before-sorting.md)).
- **Each region is an accessibility container** (`.contain`), so its
  controls are reached together and Switch Control can offer it as a
  group when Group Items is on. The regions carry identifiers for tests
  and no spoken labels: what VoiceOver and Switch Control say on entering
  a group is a device check first.
- **Names, the visible words first.** Each fixed control's names for Voice
  Control and Full Keyboard Access (`accessibilityInputLabels`) start
  with the words it shows, from one place the view and the tests both
  read (`HomeControlNames`). Another name is added only where people
  commonly use a different word for the same action, never one for a
  different action: Again also answers to "Repeat". "Help" is not given to
  Emergency, which opens the emergency phrases and says nothing, while a
  person saying "Help" may mean Get Attention; the thread that puts Get
  Attention on Home (R0 item 4) decides. *2026-10-23:* Get Attention also
  answers to "Help", and Stop to "Stop Alert" (*Get Attention and Stop
  on Home*). Categories and phrases answer to
  their own words only, and Brickson never renames them (invariant 7).
- **No two controls on Home share a name.** Voice Control stops to ask
  which one is meant when two do. Names are compared as Voice Control
  hears them, without case, accents or punctuation, and a unit test checks
  every state of the starter library (`HomeNameCollisionTests`). When
  editing lets a family add a phrase or category that collides, the
  editing thread (R0 item 6) decides what the editor says; it never
  renames the person's words. *2026-11-05:* it says so as the words are
  saved. *2026-11-06:* it refuses the names of the controls one
  activation away (*Phrases named like Home's controls*).

*Before:* none. Home was reached in its order on screen (the message and
Again first), as one flat list, and its controls answered only to their
labels.

## Settings on Home

*2026-10-23. Default: the owner left these choices to the project.
Reversible if the owner objects.* The Settings button that ROADMAP R0
item 7 left for later ([`work/settings-on-home.md`](work/settings-on-home.md),
[`log/2026-10-23-settings-on-home.md`](log/2026-10-23-settings-on-home.md)).
*Later the same day, Get Attention and Stop on Home* replaced the safety
row's and Settings' arrangements below: the safety row is two rows on
every window (Yes, No and Emergency; Again and Get Attention), and
Settings takes the categories' last cell in each of their three
arrangements, showing its gear alone where its word does not fit.
Emergency still ends the first row, under Back to Talking. *2026-10-24,
Typing on Home:* Back to Talking now sits over Home's Phrases, from Home's
own engine, so where this section puts Emergency or the root's Family
Setup row under Back to Talking, read Phrases and the root's trailing
half; regular widths have the slot plan's one-row C (*Typing on Home*).

- **Settings is the last cell of region B,** at the trailing end of the
  categories, where *Home's slot plan* puts it: a column as tall as the
  category rows where it and the categories fit side by side, otherwise a
  row of its own under them (320pt windows: Slide Over, and an iPhone
  with Display Zoom). Where its word does not fit beside the categories
  but its gear does (a 375pt phone with Bold Text, whose heavier
  "Conversation" needs the room, and windows 328 to 363pt wide without
  it), Settings shows the gear alone and keeps the name "Settings" for
  VoiceOver, Voice Control and Switch Control, with a large copy for the
  large content viewer: a row of its own there would make the starter
  phrases scroll (invariant 11), which is worse than a gear a family
  member recognises. The gear alone departs from AGENTS.md's *Words
  never break* (the icon is decorative and drops first) and from *Names,
  the visible words first* above, so it is named in PR #33 for the
  owner, who decides by merging or objecting. It is a standard `Button`
  styled like Home's other controls, named "Settings" and nothing else,
  and assistive technologies reach it after the categories. A library with more than
  four everyday categories scrolls only the categories; Settings stays.
- **Again joins the safety row, which reads Yes, No, Again, Emergency.**
  The slot plan moves Again into C. Emergency goes at the trailing end
  because Settings' Back to Talking sits over A's trailing end, and until
  A's trailing column (Phrases and Type) is built, what lies nearest under
  Back to Talking is C's trailing control. Beside the message, that was
  Again: a look still resting where Back to Talking was would say the last
  message again. Now it is Emergency, which only shows the emergency
  phrases, by nearest centre and nearest edge on every window scored (the
  work file's table), and `SettingsOnHomeTests` checks the running app on
  CI's iPad and iPhone at the default and largest text sizes. Where the
  row is short of room, Yes and No, the shortest words, narrow first,
  down to their own minimum, with Again and Emergency at theirs; only
  where even that does not fit (the 320pt window) do Yes, No and
  Emergency keep the first row and Again take a row of its own under
  it, because a second row costs the phrases a row's height. The slot plan's regular-width order (Emergency first, Get Attention
  last) comes back with Phrases and Type; until then, whoever puts Get
  Attention and Stop on Home keeps a control that says nothing nearest
  under Back to Talking, or the test fails (it did: Emergency). Again is reached after
  Emergency by assistive technologies, though it sits before it.
- **Widths come from the words.** Each control's minimum is its starter
  word at the default text size, with the label's slack and inset,
  measured with the real fonts, and wider with Bold Text on, which is
  measured at the heaviest weight (`HomeShape.MinimumWidths`, checked by
  `StarterLabelFitTests`; `HomeShapeTests` checks every width from 288 to
  1400pt). *2026-10-24:* `HomeLayout.MinimumWidths`;
  `HomeLayoutEngineTests` checks every window from 320 to 1432pt. Settings' gear alone gets Apple's 44pt minimum target. So Bold Text can change the arrangement, as text size changes
  heights. The Bold Text minimums were first worked out from Apple's SF
  Pro font, whose measured widths matched CI's within half a point.
- **The first-run hint** shows in the message area, in place of the
  placeholder, until Family Setup has been opened once (*First launch
  opens Home; setup lives in Settings*).
- **"Yes and No border the message" stays open, reduced** (*Home's slot
  plan*). The message now spans the width with no control beside it; the
  share of it whose nearest control speaks fell from about 89 to 95% to
  about 61 to 67% on phones, and from about 72 to 75% to about 60 to 65%
  on iPads, by either rule. Yes, No and Again still border it. A device
  check decides the rest: whether Snap to Item and Dwell pick the nearest
  centre or the nearest edge. If the nearest edge, a harmless control
  across the message's full width (Emergency in a row of its own under
  the message) removes it, at about 72pt of height on a phone that the
  engine must find. If the nearest centre, no placement with C under A
  removes it, and the measured cost goes to the owner before a dwell,
  switch, head or gaze profile ships. The layout engine's thread owns it.
- **Bold Text never costs a phone's phrases any height**
  (`HomeLayoutEngineTests.boldTextTakesNoHeightFromAPhonesControls`,
  formerly `HomeShapeTests`'): on every
  phone width the app supports, the heavier words narrow Yes and No or
  leave Settings its gear alone, but add no row above the phrases.
- **Settings' first screen starts right under its bar.** The safety bar
  is only as tall as its tallest control, and the sound line sits at the
  foot of the cover (*Settings is a cover with a fixed safety bar*), so
  the root's Family Setup row starts under the bar, over the spot where
  Home's Settings was. Where half the width holds the row's words on one
  line (`SettingsRootColumns`, now `SettingsLeadIn`, which measures the row; a `ViewThatFits`
  failed Apple's audit here, as it had for labels), the row takes the bar's
  trailing column, under Back to Talking and as wide, with the note
  beside it; on phones it spans the width. At the foot, the sound line's
  nearest controls are whatever rows a screen has scrolled to its lower
  edge, some of which speak a sample or change a setting; under the bar
  its nearest were Back to Talking and the navigation bar. That costs a
  look that reads a warning, which is rare, to keep a look that opens
  Settings off Back to Talking. *Before:* Get Attention's empty place stretched the bar to
  about a third of the screen (since PR #23), so Back to Talking sat over
  Home's Settings, and a look resting after Settings closed met Home's
  Settings again (`SettingsOnHomeTests` on PR #33's first CI run).
  Modelled from that run's frames, fixing the bar alone still left Back
  to Talking nearest by centre on the iPad, where a full-width row's
  centre is mid-window, and by edge on the iPhone at the largest text
  size, where the sound line, kept tall enough for its longest warning,
  sat between them. *2026-10-25:* the row no longer starts under the
  bar: it is placed from Home's frames, and Family Setup's Set Up Step
  by Step takes its place (*Settings' first row, placed from Home's
  frames*).
- **The next held activation is scored, not fixed.** After Family
  Setup's row, the chain goes on as the work file's table says: Set Up
  Step by Step on a phone at the default size; Back to Talking by centre
  (Set Up Step by Step by edge) on a wide window; Back to Talking by both
  on an iPad at the largest size, so Settings closes onto Emergency; on a
  phone at the largest size, Back to Talking or the navigation bar's
  back button. None speaks, alarms or deletes. Breaking it needs Family
  Setup's own rows placed for it, which is the Settings chain scoring
  in docs/HANDOFF.md, *Known gaps*. *2026-10-25:* they are; modelled,
  the next held activation after the root's row is Set Up Step by Step,
  which takes the row's frame, by edge on every window, and by centre
  except at the row's top trailing corner on narrow windows at the
  largest sizes, CI's iPhone at AX5 among them, where Back to Talking
  is next and Settings closes onto Home's Emergency (*Settings' first
  row, placed from Home's frames*).
- **From Settings, Yes, No and Emergency are two activations away:**
  Back to Talking, whose spot lands nearest Emergency on Home, then the
  control. *2026-10-24:* its spot lands on Phrases (*Typing on Home*). The cover is the family's screen, not a Home state, and opens
  on the way back and Get Attention's place (AGENTS.md, *Family controls
  stay out of the person's path*; *Settings is a cover with a fixed
  safety bar*). Home's Settings button makes that reachable by a stray
  activation; Get Attention joins the bar in its own pull request, now
  that Home has Stop (*Get Attention and Stop on Home*).

*Before:* Home had no Settings button, so only UI tests opened Settings
(`--screen=settings`, which `SettingsTests` still use to start there),
and Again sat beside the message (*Home version 0 is a stand-in*).

## Get Attention and Stop on Home

*2026-10-23. Default: the owner left these choices to the project.
Reversible if the owner objects.* The controls PR #16 left for later,
ROADMAP R0 item 4 ([`work/get-attention-on-home.md`](work/get-attention-on-home.md),
[`log/2026-10-23-get-attention-on-home.md`](log/2026-10-23-get-attention-on-home.md)).

- **Get Attention is in C, directly under Emergency.** The safety row is
  two rows of two equal columns on every window: Yes and No share the
  leading column with Emergency beside them, and Again and Get Attention
  are under them. Get Attention is not in the first row because the
  message spans the full width above it, and a look resting on the
  message must never meet an alarm. Again leaves the message's edge too.
  The slot plan's own C (one row on wide windows, Get Attention at its
  trailing end under Phrases and Type) comes back with A's trailing
  column. Emergency still ends the first row, under Settings' Back to
  Talking (*Settings on Home*).
- **Emergency's words keep 6pt from its sides**, as from its top and
  bottom, where every other Home label keeps 4pt. A column wide on a
  phone, its word is shrunk by SwiftUI to fill the label at the largest
  text sizes, which reaches the label's inset, and the selection ring
  runs 2 to 5pt in (*Show Borders and the Large Content Viewer on
  Home*): at 4pt the ring met its last letter while the emergency
  phrases showed, and CI's rendered-label test read "Emergenc". Its
  minimum width grows by the same 4pt (120pt, 130pt with Bold Text);
  every width Home gives it is a column, at least 140pt
  (`HomeLayout.selectableSideInset`, `HomeButtonLookTests`). A selected
  category can still meet the ring the same way at the largest sizes:
  its minimum is what sets where the band and three columns begin, so
  the layout engine moves it (docs/HANDOFF.md, *Known gaps*).
  *2026-10-24:* done: every category keeps 6pt too (*The layout
  engine*, *Home on the engine*).
- **Stop has a well of its own at the categories' leading top, with a
  category directly under it.** Region B takes one of three arrangements
  from the width (`HomeShape.CategoryArrangement`): a band from 584pt of
  content (630pt with Bold Text), where four categories and Settings with
  its word fit in a row, with Stop above the first category and the
  other three and Settings at the band's full height; three columns from
  304pt (328pt), Stop and two categories over two categories and
  Settings; two columns below that. The band is used only where Settings
  keeps its word, so as a window widens Settings' word never shows,
  hides and shows again. The well keeps its frame whether Stop shows or
  not; empty, it is hidden from accessibility and nothing moves into it
  (invariant 8). *2026-10-24:* on the engine
  (`HomeLayout.CategoryArrangement`) the band comes with five columns,
  from 674-point windows (724 with Bold Text), and three columns from
  344 (368).
- **What a held activation meets** (invariant 10). Stop is never the
  control nearest Get Attention's spot, so a held look on Get Attention
  never stops the alarm; after Stop, its well empties and the nearest
  control is the category under it, which only changes which phrases
  show, never Get Attention. Both rules (nearest centre, nearest edge,
  ties counted) at every content width from 288 to 1400pt, with and
  without Bold Text, at grown text sizes
  (`HomeLayoutEngineTests.aHeldLookAfterGetAttentionMeetsNothingHarmful`
  and `aHeldLookAfterStopMeetsACategory` since 2026-10-24),
  and in the running app on CI's iPad and iPhone
  (`GetAttentionOnHomeTests`). Measured from the well's centre, the
  narrowest margin is 4pt, after Stop by nearest edge (the gap to the
  category under the well is 8pt, to Again above it 12pt); by nearest
  centre it is 12pt or more. Away from the centre the well's top is
  nearer Again (*Open: the top of Stop's well is nearest Again*).
- **Get Attention is never disabled.** A second activation while the
  tone plays never silences it (*Get Attention*), and a control that
  greyed out while the alarm sounds would look broken to the person
  calling.
- **Names.** Get Attention also answers to "Help" with Voice Control:
  people say it to call for help, and Emergency, which says nothing,
  never takes it (*Home's scan order and names*). Stop shows "Stop", the
  word that fits beside two categories on a 375pt phone with Bold Text,
  and also answers to "Stop Alert". All four are names a category cannot
  take (`LibraryRules`).
- **Colours of their own.** Get Attention `#B45309` and Stop `#0F766E`
  (*Solid fills on Home, system glass elsewhere*; `Palette`, pinned in
  `PaletteTests`), so neither is taken for the other or for Emergency at
  a glance; the words and icons (a bell, a crossed-out bell) say what
  each does, so nothing depends on colour alone.
- **The status line's order:** an audio problem (which one, when there
  are several: *A newer sound problem takes the line*, below), then
  "Sounding" while the alarm sounds, then "Speaking", then the message's
  own problem and, last, "Change not saved" (*Typing on Home*;
  `HomeStatusLine`). "Sounding" has a
  reserved invisible copy like the others, so nothing moves, and
  VoiceOver reads it as "Get Attention is sounding." Every failed or
  cut-off alarm is announced, a retry that fails again included
  (`AttentionAlertPlayer.failureSequence`).
- **Scan order.** C: Yes, No, Emergency, Get Attention, then Again. B:
  Stop while it shows, the first category, the others, then Settings.
  In the band the first category sits under Stop, below the others'
  tops, and SwiftUI orders elements of equal priority by where they are,
  so Stop and the first category carry their own priorities
  (`HomeRegion.firstInRegion`, `secondInRegion`).
- **More than four everyday categories, for now:** the fourth cell holds
  the fourth and later ones and scrolls on its own
  (`CategorySelection.inCell`); nothing else in B scrolls. Editing and
  import refuse a fifth ("Three or four everyday categories"); the layout
  engine's thread decides for good (*Home's slot plan*, *Open*).
- **Open: fewer than three everyday categories.** A cell with no
  category holds nothing, and the cell directly under Stop's well holds
  the first category in the band, the third in three columns and the
  second in two. So in a library with fewer than three (none at all in
  the band, from 584pt of content or 630pt with Bold Text), after Stop
  the control nearest the well can be Again,
  which speaks: a hazard under invariant 10, not an accepted exception.
  Nobody meets it: the starter library has four, the owner's rule keeps
  three in every edit and import ("Three or four everyday categories",
  2026-11-05), and a store with none is filled with the starter set, so
  only a damaged store could. A layout that keeps a category nearest the
  well for every library (never a decoy) would let the rule go. `HomeLayoutEngineTests.aLibraryOfFewerThanThreeEverydayCategoriesLeavesTheWellUnsafe`
  records it as a strict known issue, so it fails when the gap closes.
  Found in review of PR #38. Out of reach is neither gone nor accepted,
  so it stays on docs/ROADMAP.md, *The quality bar*, Q2, for the
  owner's decision after the Snap to Item check.
- **Open: the top of Stop's well is nearest Again.** Stop's well is 12pt
  under Again and 8pt over its category, so its centre and lower part are
  nearest the category, but by the model its upper part (about 10 to 40%
  of its area by nearest centre and about 40% by nearest edge, depending
  on the arrangement) is nearest Again, which speaks. A look resting
  there after Stop, or on the empty well while nothing sounds, could
  repeat the last message. A hazard under invariant 10 and the design
  rule for empty space, not an accepted exception. The device check that
  decides *Yes and No border the message* (whether Snap to Item and
  Dwell pick by nearest centre or nearest edge, and where a look rests
  after an activation) decides this too; then the layout engine removes
  it by placement (a well with harmless controls on every side needs
  three rows in B) or brings the measured cost to the owner before a
  dwell, switch, head or gaze profile ships.
  `HomeLayoutEngineTests.theTopOfStopsWellIsNearestAgainUnlessEmergencyIsAboveIt` scores points across
  the well and pins it as a strict known issue. Found in review of PR
  #38. The chain engine finds it, and nothing else, in every Home state
  (*One chain engine for dwell safety*). *2026-10-23, the layout engine:*
  on regular widths Emergency is above the well and nothing that speaks
  is nearest it; on compact widths Again still is, and on windows
  narrower than 375 points with Bold Text the well's top leading corner
  ties Yes by centre too.
  The same test pins both. *2026-10-24, Home on the engine:* without
  Phrases and Type, Again is above the well on every width. Where the
  safety row is at or near its floor, the leading part of the well's top
  edge was nearest Yes by centre too, until the categories sat lower
  there (*Home on the engine*, *Yes stays off Stop's well*); the test now
  fails if Yes is nearest any point of the well.
- **A newer sound problem takes the line** (2026-12-24; open since the
  review of PR #38). "Alert stopped" or "Alert failed" stays true until
  Get Attention sounds again, which can be hours. It used to lead Home's
  and Settings' line all that time, so a phrase cut off later, or one
  that could not play at all, showed nothing to a person who can see but
  does not use VoiceOver: they could believe they had been heard. Now:
  - **The alarm's warning leads until the person speaks again** (a
    phrase, Again or a voice sample). When a call stops the alarm and a
    phrase together, the call for help comes first.
  - **After that, a problem with sound takes the line,** in the order
    used without an alarm: the phrase cut off, "Audio failed", "Volume
    low". When nothing newer is wrong, the alarm's warning is back.
    Speaking never clears it, and an alarm that fails or stops again
    leads again.
  - **"Volume low" takes it only if the volume was not already low when
    Get Attention last started, or tried to.** Someone whose volume is
    always low, such as with an outside speaker, must not lose the
    alarm's warning at every phrase. Compared with the start, because the
    lost headphones that stop an alarm can be what lowers the volume. Not
    "has it fallen since": each output has its own volume, so an outside
    speaker that drops out and comes back would read as a fall though
    nobody turned anything down. The volume compared with is the one read
    once Get Attention has the audio session, because iOS may not have
    reported an earlier fall until then. Two costs: a volume that was
    low, was turned up and is low again waits behind the alarm's warning.
    And if Get Attention was last chosen while that outside speaker was
    away, the speaker's low volume is new when it comes back: from the
    next phrase on it leads the alarm's warning without a break, until
    the volume is raised or Get Attention is chosen again. The volume
    alone cannot tell that from a real fall.
  - Why not speech first always: one call would then hide that the alarm
    stopped. Why no way to set the warning aside: invariant 4 allows no
    dismiss control. Why no time limit: a warning that goes while the
    alarm is still silent would be untrue.
  - `SinceGetAttention` holds what happened, `AudioSafetyMonitor` keeps
    it, and one initialiser of `AudioSafetyPolicy` reads it for Home and
    Settings alike (`AlarmWarningOrderTests`); a new screen that shows
    the line has to use it too. VoiceOver is told of each problem as it
    happens, as before, whatever the line shows.
  - **Still open, for the owner:** a phrase already being spoken when the
    alarm goes wrong, cut off by a later event before it ends. As before
    this change, the alarm's warning keeps the line, so a person who does
    not use VoiceOver is not told to repeat the phrase; also when a held
    look or a tap chooses that phrase again while it speaks, which starts
    nothing new. VoiceOver says both. Left as it was because simply
    counting it would take the line from the call for help whenever one
    fault stops both in two steps, as a media-services failure does: the
    alarm when the services are lost, the phrase when they come back.
  - Not covered: a message that cannot be saved ("Message not saved")
    still waits behind the alarm's warning, as behind every sound
    problem and "Sounding" (docs/HANDOFF.md, *Known gaps*). Looked at
    again on 2026-12-31 and left: VoiceOver says it at once, but a person
    who reads the line may not learn of it. Letting a newer message
    problem take the line, as a newer sound problem does, was turned down
    because it does not pass: "Message not saved" stands for as long as
    saving fails, which on a full device is days, and all that time the
    line would not say that the call for help went silent. The words
    themselves are still in the message and can be spoken. It needs a
    place of its own beside the message, which moves things on Home, so
    it belongs to the new design ("Design comes first").
- **Open: typing needs C in one row.** *2026-10-24: built* (*Typing on
  Home*): C is one row on regular widths, and what still meets the
  keyboard's room is listed there. Only one row of 88pt controls fits
  above the worst-case software keyboard (*Typing is a state of Home*),
  so before typing comes to Home, C becomes one row on wide windows (the
  slot plan's own C), or the engine keeps all of it above the keyboard
  another way (*Home's slot plan*). *2026-10-23, measured against
  `KeyboardAllowance`:* on CI's windows both rows already end above the
  keyboard's room. On main's CI run of 2026-10-23, C ends at 326.5pt
  (default size) and 437.5pt (AX5) on the 13-inch iPad in either
  orientation, against limits of 973 (portrait) and 534 (landscape), and
  at 308.7 and 449.3pt on the iPhone 17, against 546;
  `KeyboardProbeTests` now checks it on every run. Where two rows do not
  fit is shorter wide windows: on the 13-inch iPad in landscape with
  Display Zoom set to Larger Text (1032 × 774, limit 276), by the model of
  the same frames, two rows end at 326.5 and one would end at 230.5 at the
  default size, and even one ends at 341.5 at AX5, the named exception
  *Typing is a state of Home* foresaw. An iPad mini in landscape (limit
  246 by the allowance) is the same at the default size.
- **A silent stand-in tone for UI tests.** Debug launches with
  `--attention-tone=silent` play `SilentAttentionTonePlayback`, which
  says it is playing until stopped and makes no sound, so UI tests sound
  and stop the real alarm without depending on the simulator's audio. A
  release build reads no launch arguments.
- **The cost is height.** Phones give up a quick-control row (72pt at
  the default size); wide windows also give the categories a second row
  (176pt in all). CI's windows still fit the starter library; three more
  windows scroll at the default size (*Where the grid still scrolls*).
  The trade is a call for help one activation from every Home state,
  which invariant 10 requires and nothing else gives.
- **Settings' Get Attention place stays empty** in this change. Starting
  the alarm there no longer leaves it with no way to stop, but on wide
  windows Settings' root puts its note under that place, so adding it
  needs its own scoring (docs/HANDOFF.md, *Known gaps*).
- **An alarm problem while Settings covers Home names Back first.**
  Settings can open while the alarm sounds, and has no Get Attention of
  its own, so a failed or cut-off alarm there shows and announces "No
  alert — Back": "Get Attention is not sounding. Choose Back until Home
  appears, then choose Get Attention." (`AudioSafetyPolicy`, the same
  rule as a phrase cut off under Settings). Found in review of PR #38.

*Before:* the alarm was tested code with no control on screen, Home's
status line ran with it always idle, the safety row was one row (Yes,
No, Again, Emergency) wherever it fit, and the categories were two by
two or one row of four with Settings beside or under them (*Settings on
Home*).

## One chain engine for dwell safety

*2026-10-23. Default: the owner left these choices to the project.
Reversible if the owner objects.* ROADMAP Wave 3 item 2
([`log/2026-10-23-chain-engine.md`](log/2026-10-23-chain-engine.md)),
from docs/LESSONS.md, "Score chains, not single hops" and "One chain
engine, not five scripts".

- **One engine, in the tests.** `ChainEngine`
  (`BricksonUITests/ChainEngine.swift`) is compiled into both test
  targets and never into the app. A screen is a surface for it: its
  states, each control's frame, what the control does in each state
  (speaks, alarms, changes data, moves things, only navigates, nothing)
  and the state it leads to (`HomeChains`, `SettingsChains`). The unit
  tests give it the layout's frames (`HomeLayout` since 2026-10-24), the UI tests the
  running app's. *2026-10-24:* the layout engine's frames too
  (`HomeLayoutEngineTests`, *The layout engine*), before Home moves onto
  them. `HomeLayoutEngineTests`' nearest-control checks and the UI
  tests' `nearestControls` use its rules, so "nearest" has one
  definition.
- **What it follows.** From each start, every chain of held activations,
  up to six of them: by nearest centre and by nearest edge, with every
  control within half a point of the nearest followed as a tie; with the
  pointer staying on the control just activated, at its centre, and with
  it going back to where the person looks, the start's look, for the
  whole chain. An activation the person did not ask for that speaks,
  alarms, changes data or moves things ends a chain as a hazard. A chain
  also ends when it meets the control just activated, unchanged (the
  person's own choice again; a phrase still speaking is absorbed by
  `SpokenUtteranceTracker`), comes back to a state and spot it has
  already met, leaves the screens it has, or meets nothing.
- **Where chains start.** A control chosen, with the look at its centre
  and at eight more points across it, half a point in from its edges,
  where the rule picks that control alone: a look that ties two controls
  is aiming, not choosing. And a place a look rests on that is not a
  control, from which every activation is unasked, because reading is
  pointing: so far Stop's empty well. Home's message and Settings' words
  are not resting places in it yet.
- **Conservative where a device check is open.** The pointer reaches any
  distance (how far Snap to Item jumps is a device check), so a control
  700pt away is still the nearest when nothing is nearer. Every Home
  state gets the phrase tiles read in one state, which can only add
  controls that speak. The UI tests score each screen as it first shows,
  with the controls in the window: a look cannot choose what is not
  shown, and whether Snap to Item ignores controls scrolled off screen
  is a device check.
- **Home: the known hazard and nothing else.**
  `HomeLayoutEngineTests.noChainOnTheEnginesFramesMeetsAHazardButStopsWell`
  scores the engine's frames, as Home has them and as the slot plan has
  them, in every Home state (spoken or not, each category or Emergency
  showing, the alarm sounding or quiet) at windows every 16pt and on both
  sides of each change of arrangement from 320 to 1432pt, with Bold Text
  off and on and the controls grown for larger text. It finds only
  *Open: the top of Stop's well is nearest Again* (*Get Attention and
  Stop on Home*), from the empty well or after choosing Stop, sometimes
  by way of a category. Anything else fails it, and, strict, so does
  that hazard's end.
- **Settings: two open hazards.** `SettingsOnHomeTests` reads Settings'
  first screen, Family Setup and, where its row shows without scrolling,
  Set Up Step by Step's first step, on CI's iPad and iPhone at the
  default and largest text sizes and the iPad in landscape. It follows
  every chain from Home's Settings and from each control of those
  screens, out to Home and back, and attaches what it finds
  (`settings-chains-…` in the UI results). It fails on a control it does
  not know, on a hazard of any other kind, and, strictly, once either of
  these is gone. The examples are from the model of main's CI frames of
  2026-10-23, before this change's own run:
  - **Open: a held look saves an answer in Set Up Step by Step.** The
    known gap (docs/HANDOFF.md, *Known gaps*): on a phone at the default
    size, a look held on Home's Settings goes through Family Setup and
    Set Up Step by Step to Touch, the first answer, which saves it, by
    either rule and with either pointer. On every window where the row
    shows, a look held after choosing Set Up Step by Step meets one of
    the first answers (CI on PR #49: 7 chains on the iPhone, 6 on the
    iPad in portrait and in landscape, 4 at its largest size). It is
    milder than the hazard below: it adds Touch and restarts the
    check-in clock, and nothing reads the answers yet. *2026-10-25,
    item 7:* wider. With Set Up Step by Step in the root row's frame, the
    look held from Home's Settings saves an answer on every CI window,
    not only the phone at the default size: it meets one of the first
    answers (Touch, Voice Control or Switch Control), or, on the phone
    at its largest size, Next, which saves the step's answers. Modelled,
    and found on each window by PR #56's first CI run; the owner
    accepted it on 2026-10-25 until the first step's own rows are
    placed. `SettingsOnHomeTests` expects it strictly wherever the first
    step is read (*Settings' first row, placed from Home's frames*,
    *What it costs, for the owner to weigh*). *2026-10-30:* removed by
    placement, modelled on CI's windows and across the 630 swept ones:
    the first step opens on Learn About Each Way in Set Up Step by Step's
    frame, its guide is a cover with Done in Back to Talking's frame,
    the answers start below every place a look can be resting on the
    way in, and Next only moves on (*The first step's own rows*).
    `SettingsOnHomeTests` fails on any save, and CI's run of that
    change (pull request #66; run 41005078813, on `380ef7d`) found none
    on the 13-inch iPad in portrait at the default size and AX5 and in
    landscape, or on the iPhone 17 at both sizes; the 630 swept windows
    stay modelled.
    *Tried 2026-10-24 and held* (ROADMAP Wave 3 item 7,
    [`log/2026-10-24-settings-chains.md`](log/2026-10-24-settings-chains.md)):
    the first step opening on its words, filled down to where Family
    Setup's Set Up Step by Step row was, and then **Learn About Each
    Way**, at least as tall as that row, which only opens Reaching the
    Screen, with the answers one row lower. Modelled on PR #49's CI
    frames it clears every chain that saves an answer, but the guide
    opens with only Back and Back to Talking near the look, so a held
    look goes on to Back to Talking and Settings closes over a phrase, No
    or Get Attention: the hazard below goes from 3, 3, 4, 5 and 4 chains
    to 6, 3, 10, 7 and 9 (iPhone 17 at the default and largest sizes,
    13-inch iPad in portrait at both sizes, iPad in landscape). Codex's
    review of PR #50 found it; a milder hazard is not traded for a worse
    one, and the owner chose to hold the link until Wave 3 item 4. Its
    code is commit `1de50f5` on PR #50, reverted there, and comes back
    after item 4, rescored. *2026-10-24:* item 4 (PR #52) left Back to
    Talking where it was, so the link waits for item 5, which brings
    Phrases and the proposed Back to Talking over its frame
    (docs/DESIGN.md). Words alone would not do it: wherever a look rests, Snap to
    Item picks the nearest control, and below the words that is an
    answer. *2026-10-24, item 5:* rescored on the moved frames and still
    held: the guide's Back to Talking, nearest the look, closes Settings
    over Home's Get Attention in three chains on the phone model
    (*Typing on Home*, *The held guide link stays held*).
  - **Open: Settings closes under the look.** New. Back to Talking
    closes Settings onto Home, under the look. Its centre is over
    Emergency (*Settings on Home*), but where the pointer goes back to
    the look and that was near Back to Talking's leading edge, Home has
    No there, on every window; on the phone at the largest size, where
    Back to Talking is about 300pt tall, its lower edge is over Get
    Attention. Chains that reach Back to Talking unasked end the same
    way: on the iPad, a look on Family Setup's Back button meets Back to
    Talking on Settings' first screen, and Settings closes under it over
    Yes. Only the pointer that goes back to the look meets these, so the
    device check of where a pointer rests after an activation decides
    whether they bind. Placement removes them (Back to Talking over
    harmless controls only, and Settings' screens placed so nothing
    chains into it), in ROADMAP Wave 3 item 4 (*2026-10-24:* item 5;
    item 4 left Settings as it was), or the measured cost goes
    to the owner before a dwell, switch, head or gaze profile ships.
    *2026-10-24, item 5 (*Typing on Home*, *Settings closing,
    rescored*):* Back to Talking now sits over Phrases, and choosing it
    meets only Phrases. One closing nobody chose remains: a look on the
    root's Family Setup row opens Family Setup, whose Back to Talking is
    then nearest it, and Settings closes under it, over No on the phone
    and over Get Attention, which sounds the alarm, or No on the 13-inch
    iPad (CI's frames, *Settings closing, rescored*). `SettingsOnHomeTests`
    pins such closings strict on every window. *2026-10-25, item 7:*
    removed by placement, modelled on CI's windows and across 630 swept
    ones: the root's row is placed from Home's frames and Set Up Step by
    Step takes its frame in Family Setup, so the look meets a row that
    only navigates. One closing is still expected strictly, on the phone
    at its largest size, where Set Up Step by Step's first step shows no
    answer above Next and its Back to Talking is nearest (*Settings'
    first row, placed from Home's frames*). Measured so by CI's runs of
    PR #56 (40183035156, and 40188414972 on its final head).
    *2026-10-30:* that one too, modelled, and measured by CI's run of
    PR #66 (41005078813): Learn About Each Way takes Set Up Step by
    Step's frame on the first step, so the look meets a
    control that only opens the guide (*The first step's own rows*).
    `SettingsOnHomeTests` fails on any closing.
  - **Removed: a held look acts on the voice.** *2026-11-12:* Voice
    Settings is a screen of the surface, read where Family Setup's
    Voice Settings row shows and from a scrolled Family Setup, with a
    third kind of hazard (`actsOnTheVoice`) and an effect for leaving
    Brickson (`leavesBrickson`). On main's CI frames a look held on the
    row met a speed; its way back now takes the row's place (*Voice
    Settings, reached with a held look*). `SettingsOnHomeTests` fails on
    any, and found none on CI's iPad and iPhone in pull request #105's
    run 43307160244, on `4729b20`; the arrival from a row that showed
    only in part was added after that run (`192f8db`).
  - **Open: a held look acts on a later setup step.** *2026-12-07:* Set
    Up Step by Step's later steps are screens of the surface, with a
    fourth kind of hazard (`actsOnALaterStep`). CI's run 47797760510,
    on `5be1c1d`, found three hazards through the bar's Next and Done,
    open, not accepted, until a placement removes them or the owner
    accepts them, and named so that nothing else is let through (*The
    later setup steps, reached with a held look*). `SettingsOnHomeTests` reports them and
    fails on any other.

- **What it costs.** *2026-10-30:* the unit tests run the engine
  millions of times in a build that is not optimised, and its sweeps
  were most of the unit job's time. It now makes each state ready the
  first time a chain reaches it, builds the starts through Settings for
  Settings' screens alone (`ChainMap.starts(in:)`), finds the nearest
  control with plain loops and keeps the chain it follows in place,
  which about halves what the sweeps cost. Every result is the same: a
  fingerprint of the starts, chains, hazards and findings of 1,542 of
  the sweeps' inputs matched before and after, and `ChainEngineTests`
  pins each shortcut against the plain way. Record:
  [`log/2026-10-30-unit-test-time.md`](log/2026-10-30-unit-test-time.md).

*Before:* the nearest-control rules were written twice, in
`HomeShapeTests` and in the UI tests' `ScreenControls`, and only single
hops were scored: the spots where Home's Settings, Back to Talking and
Stop had been, and points across Stop's well.

## Get Attention in Settings' bar: the owner decides

*2026-10-24. Open: for the owner, not adopted.* AGENTS.md's *Design
rules for dwell, switch and pointer input* say "Settings opens on a large
way back and a start-only Get Attention", and an exception to a design
rule is the owner's to make (AGENTS.md, *Code Review Rules*). ROADMAP
Wave 3 item 7
([`log/2026-10-24-settings-chains.md`](log/2026-10-24-settings-chains.md)).

Settings' safety bar keeps an empty place at its top leading edge for a
start-only Get Attention (*Settings is a cover with a fixed safety bar*),
and the chain engine has now scored that place (*One chain engine for
dwell safety*). On PR #49's CI frames, a Get Attention filling it adds
chains that sound the alarm unasked on every window: 3 on the iPhone 17
at the default size, 5 on the iPhone 17 at its largest size, and 2 each
on the 13-inch iPad in portrait at the default size, in portrait at its
largest size and in landscape. So the pull request that scored it does
not add it, and the sound line, whose move was to come with Get
Attention, stays at the foot of the cover. The app is as it has always
been: Brickson has never shown Get Attention in Settings, a gap recorded
in docs/HANDOFF.md, *Known gaps*. Nothing here makes that gap the rule.

- **Why it was not added.** The standard Back button sits just under
  that place. On a screen with no Back, Settings' first screen, the spot
  where Back was is nearest Get Attention, by the nearest centre and by
  the nearest edge, so a held look that chose Back on Family Setup goes
  back and then sounds the alarm ("choosing BackButton →
  settingsGetAttention" in the model). On the phone, a look held after
  choosing the first screen's Family Setup row can meet it too, once
  Family Setup shows.
- **What its absence costs.** Someone in Settings needs Back to Talking,
  then Get Attention on Home: two activations, not one. Settings is a
  family's screen, reached from Home's Settings button, and Home's Get
  Attention is one activation away in every Home state (invariant 10).
- **The owner's choices.**
  - *Keep it out for now* (recommended): Get Attention stays out of
    Settings' bar until a place clears its chains, and AGENTS.md's design
    rule says so; the record of this change proposes the wording.
  - *Add it in the bar's place anyway*, accepting 2 to 5 chains on every
    window that sound the alarm unasked, each stopped from Home.
  - *Find a place first*, from the list below, and decide when it is
    scored.
- **Places that could clear its chains**, each scored by the chain
  engine before it ships: the standard Back somewhere no screen leaves
  Get Attention nearest its spot (it is the system's, and AGENTS.md
  keeps it); a Settings first screen with a control that only navigates
  nearer Back's spot than Get Attention by both rules; or a place for Get
  Attention away from the bar's leading column, which moves the bar's
  other places and so needs *Settings on Home* rescored.
- *Before:* this section was first written as a default ("Get Attention
  stays out of Settings' bar for now", reversible if the owner objected).
  Codex's review of PR #50 found that it turned a gap into an exception
  to an AGENTS.md design rule without the owner, so it was rewritten
  as open before the pull request merged.

## Typing is a state of Home

*Default, adopted 2026-10-21: the owner left these choices to the project. Reversible if the owner objects.*

When someone chooses Type, Home stays on screen and only its lower part
changes: the keyboard appears where the categories and phrase tiles were.
Typing is not a separate screen or a sheet, because either would hide or
duplicate Emergency, Get Attention, Yes and No, which must stay one
activation away in every Home state (invariants 2 and 10).

**The band rule.** A band across the top of Home holds everything the
person must always reach: the message (which shows the words being
typed), Emergency, Get Attention, Yes, No, Speak, the way back to the
phrases and the space for warnings. The band is sized so that **Apple's
keyboard never reaches it**, on the worst screen, in every orientation
and text size. Because controls keep their relative places across
profiles (invariant 8), the room Apple's keyboard leaves is the room
every profile gets, even one that never uses Apple's keyboard.

- Nothing moves when the keyboard appears or hides (invariant 11): the
  keyboard covers the lower part of Home instead of pushing it up.
- An app cannot ask how tall the keyboard will be before it appears. So
  the layout reserves room for it as a function of the window alone (its
  size; text size was planned as a second input until the 2026-10-23
  measurements below showed it changes nothing), never of the device
  model. Measured keyboards
  are rows in the tests, and a UI test fails if the live keyboard's top
  crosses the band. `KeyboardProbeTests` measures it; the
  table itself arrives with the layout engine (docs/PORTING.md, step 4).
  *2026-10-23:* built as `KeyboardAllowance`
  ([`log/2026-10-23-keyboard-allowance.md`](log/2026-10-23-keyboard-allowance.md)).
  A window is wide (wider than tall), tall, or narrow (tall and under
  600pt wide), and each shape has a reference: the tallest keyboard
  measured on that shape and the height of its window (498pt on 1032,
  403pt on 1376, 328pt on 874). A window no taller than its reference
  window keeps room for the whole reference keyboard, since Display Zoom
  shrank the 13-inch iPad's landscape window to 774pt and its keyboard
  stayed 498pt; a taller one keeps room for a keyboard grown in
  proportion. Text size is not an input after all: the keyboard measured
  the same at the default and the largest size. The measured keyboards
  are rows in `KeyboardAllowanceTests`, and `KeyboardProbeTests` now runs
  on every UI run, failing if the live keyboard reaches higher than the
  allowance or Home's safety row lower. The 2026-10-25 Duo simulator
  captures measured the full US English keyboard at default text:
  its top was y405 in 951×669 inner windows, y601 in 669×951 inner
  windows, and y374 in the 466×678 closed window. The existing allowance
  covered these; no reference changed. AX5 Type was unavailable.
  [Native receipts](evidence/2026-10-25-duo-design/native-frame-comparison.md).
  Not covered yet: iPad and Duo windows smaller than their screen,
  where the keyboard may follow the screen; floating and split iPad
  keyboards; other languages; physical input (device check 6 in
  docs/log/2026-10-21-typing-foundation.md). *2026-10-23, the layout
  engine:* where the safety row's floors fit above the keyboard's room,
  the engine keeps it there, giving back growth and then gap; where they
  do not (the 375×667 phone from AX3, 320-point windows from xxxLarge,
  the 13-inch iPad in landscape with Display Zoom and the iPad mini in
  landscape from AX3), it says so (`bandClearsKeyboard`). Each is a
  measured exception for the owner, pinned as a strict known issue in
  `HomeLayoutEngineTests` (*The layout engine*). *2026-10-24, typing on
  Home:* there Home does not offer typing, and Type is dimmed
  (`HomeLayout.offersTyping`; *Typing on Home*, *The keyboard's room,
  measured*).
- The reference app's measurements on iOS 27.0 simulators with the full
  software keyboard: a 13-inch iPad in landscape, keyboard top at 534 of
  1032 points; the same iPad with Display Zoom set to Larger Text, 276 of
  774 (the worst case: one row of 88pt controls fits under the message,
  at the default text size only); an iPhone 17 Pro in portrait, 546 of
  874. Brickson's own numbers are in docs/log/2026-10-21-typing-foundation.md.
- Only controls that are harmless if a look slips up from the keyboard
  sit nearest its edge; Speak, Yes, No, Get Attention, Emergency and
  Clear sit away from the keys. Where the band has room for only one row,
  that cannot be met, and each such screen becomes a named, measured
  exception for the owner.
- While typing, nothing that speaks sits under the keyboard, so hiding
  the keyboard reveals nothing that speaks.

Why: the reference app put its quick controls in a right-hand column, and
the real keyboard covered Speak and Get Attention there (D27,
docs/LESSONS.md, "Test with the real software keyboard"). The rule is set
before Home is laid out, so that mistake cannot be built again.

## Typing uses Apple's keyboard

*Default, adopted 2026-10-21: the owner left these choices to the project. Reversible if the owner objects.*

Version 1.0 types with Apple's own keyboard, everywhere. It brings
QuickType predictions, autocorrection, Text Replacement, dictation, and
the keyboard features Apple builds into Switch Control and Eye Tracking,
and Apple keeps improving them. Two additions may follow, in this order:

1. **A row of Brickson word buttons** just above the keyboard, at the
   profile's target size, wherever the band leaves room (the larger
   iPads). After a word is put in, the word buttons stay empty until the
   next key, so a lingering look cannot keep adding words. Built only
   after the device check on what happens at the keyboard's edge
   (docs/log/2026-10-21-typing-foundation.md, check 5).
2. **A large-key Brickson keyboard** for pointer and gaze users on large
   iPads, only if device checks show Apple's keyboard is too slow or
   unsafe for them. Never on iPhone: ten keys of at least 44 points do not
   fit across any iPhone.

The typing rules live in `MessageComposer`, which does not care which
keyboard feeds it, so either addition reuses them.

Not available in SwiftUI: turning off *inline predictions* (the grey word
that Space accepts). That needs a wrapped UIKit text view; until then it
is a setup tip (Settings › General › Keyboard › Show Predictions Inline).

## Writing Tools off while typing

*Default, adopted 2026-10-21: the owner left these choices to the project. Reversible if the owner objects.*

Every field that types a message to speak turns off Apple Intelligence's
Writing Tools (`typingFieldTraits()`, which applies
`writingToolsBehavior(.disabled)`). A stray look could otherwise let it
rewrite the person's words before they are spoken in the person's own
voice (invariant 7), and AI-written replies are a hard stop (invariant
9). For the same reason no on-device language model predicts words or
finishes sentences.

## Third-party keyboards refused in 1.0

*Default, adopted 2026-10-21: the owner left these choices to the project. Reversible if the owner objects.* *Built 2026-10-23* (`BricksonAppDelegate`, `BricksonAppDelegateTests`; [`log/2026-10-23-keyboard-allowance.md`](log/2026-10-23-keyboard-allowance.md)), before typing reaches Home, because the keyboard allowance is built on Apple's keyboards alone.

Brickson refuses keyboards from other apps, so only Apple's keyboard
appears in it. Reasons: the keyboard table stays true (other keyboards
have other heights, and could cover the band), and the privacy promise
stays simple (a keyboard with Full Access can send what is typed to its
maker). The cost: someone who relies on an accessible keyboard from
another app, such as one with larger keys, could not use it in Brickson.
Revisit if people ask. It is built as
`application(_:shouldAllowExtensionPointIdentifier:)` returning false for
`.keyboard` in an app delegate, which SwiftUI is given through
`UIApplicationDelegateAdaptor` (*Apple's current frameworks first*). It
refuses only custom keyboards: Apple's keyboards, dictation and the
keyboard features of Switch Control and Eye Tracking are the system's.

## Return speaks

*Default, adopted 2026-10-21: the owner left these choices to the project. Reversible if the owner objects.*

The keyboard's Return key speaks the whole message, as an extra path;
Speak stays the main one. A typed line break is never kept in the
message. A line break inside pasted text becomes a space. Return with
nothing to say does nothing. `MessageComposer` holds the rule, so it
works the same with any keyboard (docs/LESSONS.md, "The return key must
speak": in the reference app Return added a line break, nothing was
spoken, and the line break was later read as a pause).

Still open for dwell users: Apple's Return key sits among the letter
keys, so a look that slips onto it speaks a half-written message. That
goes against invariant 10 (no speaking control beside where the person
points). Either it becomes a named, measured exception for dwell
profiles, or Return stops speaking in those profiles. That is decided
after the keyboard-edge device check (check 5 in
docs/log/2026-10-21-typing-foundation.md), not before.

## The typed message

*Default, adopted 2026-10-21: the owner left these choices to the project. Reversible if the owner objects.*

How the message being typed behaves (`MessageComposer`, `DraftStore`):

- **Speaking keeps the message**, so it can be said again or added to
  (invariant 3: speaking never changes data). A setting to clear it after
  speaking is built into `MessageComposer` but not offered.
- **Clear can be undone once.** The cleared words stay in memory, never
  on disk, until a later Clear replaces them or the app closes. Nothing
  else may take Clear's place, so there is never an Undo button where
  Clear was (invariant 10). Where the restore control sits is Home's
  layout's decision.
- **At most 2,000 characters** (about two to three minutes of speech), so
  an accidental paste cannot speak for many minutes. The same 64 KiB
  UTF-8 ceiling as the phrase editor covers combining marks, and a
  character of more than 32 Unicode scalars is refused the same way, as
  "Character not added" ("Large libraries stay responsive"). An edit that would
  pass the limit is refused whole and nothing is cut short. A longer
  message restored from an older version is kept whole (invariant 7).
  *2026-10-24, typing on Home:* a refused edit says so, as "Message full"
  on Home's status line, announced to VoiceOver, until the next change is
  saved (`DraftIssue.reachedLimit`; Greptile's review of PR #53 found the
  first push let the words vanish without a reason). Every refusal is
  announced, a second in a row included (`DraftStore.refusals`;
  CodeRabbit's review), since each is a keystroke that did nothing. A
  failed save's or restore's notice ("Message not saved", "Message not
  restored"), which matters more, is never replaced by it; it stays
  until a change is saved.
- **Kept across launches.** The message is saved after every change to a
  small file, Application Support/Typing/draft.txt, written in one step
  so a crash leaves the old or the new message and never part of either.
  It is restored at launch without speaking and without opening typing,
  and Clear deletes the file. This is what the privacy policy promises
  ("The message you are typing, so it is still there if the app closes.
  It stays until you clear it.").
- **A failed save never loses the words.** They stay on screen and in
  memory, Home shows "Message not saved" as passive text in the warning
  space (invariant 5), and the next change or `retrySave()` tries again.
  A file that cannot be read at launch gives an empty message and
  "Message not restored". The message is never logged and never put in a
  crash message.
- **The saved message keeps iOS's default file protection** (owner,
  2026-11-12). `draft.txt` is written with
  `.completeFileProtectionUntilFirstUserAuthentication`, the class iOS
  gives an app's files when the app sets none, as the phrase library and
  settings do: readable once the device has been unlocked after it
  started, locked or not. Complete protection, readable only while the
  device is unlocked, was proposed in pull request #94 and not taken.
  The privacy policy promises only that iOS encrypts Brickson's storage
  when the device has a passcode, which the default already does. And
  the message is read once, at launch, so a launch while the device is
  locked (R2's Get Attention and Emergency from Siri or the Action
  button may start Brickson then) could not read it: Home would show
  "Message not restored", and the next change would replace the saved
  message. The default has the same gap before the first unlock after a
  restart, which nothing reaches today; docs/ROADMAP.md's Siri and
  Shortcuts work file (item 10) settles it, so that a message the
  device kept locked is read once it unlocks and never replaced before.
  Revisit complete protection only after that, and for the phrase
  library too.

## Typing on Home

*2026-10-24. Default, adopted by the Add typing to Home thread
(docs/ROADMAP.md, Wave 3 item 5; R0 items 5 and 9): routine choices,
reversible if the owner objects. It accepts no exception to an
invariant: what it measures stays open for the owner.* The intent, spec
and plan are [`work/typing-on-home.md`](work/typing-on-home.md), with the
Figma screens it links; the record is
[`log/2026-10-24-typing-on-home.md`](log/2026-10-24-typing-on-home.md).
It builds what *Typing is a state of Home*, *Typing uses Apple's
keyboard*, *Return speaks* and *The typed message* decided, in the slot
plan's places (*Home's slot plan*).

- **Home lays out with both modes** (`HomeLayout`,
  `Modes.phrasesAndTyping`). A gains its trailing column, Phrases above
  Type beside the message. On regular widths C becomes the slot plan's
  one row, Emergency, Yes, No, Again and Get Attention, with Stop's well
  under Emergency; compact widths keep two rows (Yes, No and Emergency;
  Again and Get Attention). `Modes.phrasesOnly` stays in the engine as
  the comparison for the owner's question on Yes and No (below).
- **Phrases and Type are a mode switch's two segments**, each a standard
  `Button`. The one whose mode is on shows selected (its ring, a check
  mark where there is room, and the Selected trait, as a category does),
  and choosing it again does nothing, so a repeat after either meets the
  same control and stops there. Phrases is selected while browsing.
  Their names are their words alone: "Type", not "Keyboard" or "Write",
  which someone might want to say.
- **Typing.** Type turns typing on and puts the cursor in the field, which
  opens Apple's keyboard. Nothing moves. Type is offered only where the
  whole safety row ends above the keyboard's room, and is dimmed
  elsewhere (*The keyboard's room, measured*, below). The field takes the message's
  frame: a standard `TextField` (vertical, `typingFieldTraits()`), named
  "Message" for assistive technologies, its edge in the control fill
  (3:1 or better against the screen, `PaletteTests`) and its words in
  primary ink. It shows no placeholder: the system's placeholder grey is
  not pinned and measures under 4.5:1 (invariant 6), and a cursor in an
  empty field beside Type already says what it is for. **Speak** takes
  Again's slot and is disabled while there is nothing to say; Return
  speaks too; both say the whole message and keep it.
- **Clear and Put Back take two category cells** while typing
  (`HomeLayout.TypingCells`), away from the message and from Speak, each
  disabled while it cannot act. Placed by scoring every pair of cells in
  every typing state (`HomeLayoutEngineTests`): never the cell under
  Stop's well, which a look held after Stop meets, nor the one beside it,
  which a look resting in the empty well meets. Three columns (phones):
  Clear in the second category's cell (top row, trailing) and Put Back in
  the fourth's (second row, middle, beside Settings). Two columns and the
  band: the third's and the fourth's. "Put Back", not "Undo", which Voice
  Control uses for its own command.
- **The other categories are dimmed** while typing: disabled in their own
  cells, none shown selected. Choosing one would leave typing and turn
  the dimmed phrases under a look resting there into phrases that speak,
  so the next activation would speak unasked. A category is two
  activations away while typing (Phrases, then the category); Emergency
  stays one.
- **The phrase tiles are dimmed while typing**, in their places:
  disabled, as the other categories are, so nothing that speaks sits
  under the keyboard, lowering the keyboard reveals nothing that speaks,
  and a look resting on the grid rests on a tile that does nothing. The
  first push left the grid empty instead; Codex's review of PR #53
  found that a look resting on the empty grid's top edge, with Snap to
  Item, met Clear or Put Back, which border the grid on every
  arrangement, and the dimmed tiles leave no empty space there: by
  edge, nothing is left; by centre, the top of a tile is still nearer
  the cell above (*Open: by centre, dimmed phrases border Clear and Put Back*). A phrase is two activations away while typing (Phrases,
  then the phrase), as a category is; Emergency and its phrases stay
  one. Reversible. The cost: VoiceOver, and
  Switch Control if it scans dimmed controls, now pass the tiles while
  typing, as they pass the dimmed categories.
- **Leaving typing.** Phrases leaves it and keeps the message for the next
  Type; Emergency leaves it for the emergency phrases (invariant 2);
  Settings leaves it before it opens, so Settings always closes onto the
  phrases. Yes, No, Get Attention and Stop work as always and typing
  stays. Lowering the keyboard (the iPad's hide-keyboard key, or a
  hardware keyboard) keeps typing on, and Type brings the keyboard back.
- **Scan order** (`HomeRegion`): Yes, No, Emergency, Get Attention and
  Again in the safety row wherever each stands (Emergency leads the row
  on regular widths), then the message, Phrases and Type in A, then Stop,
  the categories and Settings, then the tiles. While typing, Speak is
  reached in Again's place and Clear and Put Back in their cells'. No two
  of Home's names match in any state (`ControlNamesTests`).
- **The status line** (`HomeStatusLine`): an audio problem, then the alarm
  sounding, then speaking, then the message's own problem ("Message not
  saved", "Message not restored", or "Message full" after a change
  refused at the length limit), which lasts until the next save and so
  waits behind what is about sound now, then "Change not saved", a change
  to the phrases refused after the family left the screen that asked ("The
  Library in Settings", 2026-12-31). Each of those is announced to
  VoiceOver when it appears (invariants 4 and 5), and "Message full" on
  every refusal, even while "Message not saved" holds the line. While
  typing, a phrase
  cut off names Phrases first ("Stopped: Phrases"), since Again's slot
  shows Speak.
- **The app keeps the message** (`BricksonApp` owns one `DraftStore`, in
  Application Support/Typing, or the UI tests' own storage under test): it
  is restored at launch without speaking or opening typing, and saved
  again when the app goes to the background after a failed save
  (`retrySave()`), as *The typed message* says.
- **Get Attention on one line beside the message.** On compact widths the
  trailing column is at least as wide as "Get Attention" on one line
  wherever the message keeps its own minimum width
  (`MinimumWidths.getAttentionOneLine`), so Get Attention and Emergency
  take one line on phones at the default size.
- **Phrases' and Type's floor and growth.** Each is at least the profile's
  floor and one line of the quick controls' words, and 56 points where
  Settings' Back to Talking, which takes Phrases' place, needs two lines
  of the categories' font (narrower than 131 points, 142 with Bold Text:
  `twoLineCategoryHeight`); A is at least two of them and a gap. They grow
  toward the safety row's height after the safety row grows, and give that
  growth back first where the keyboard's room is short.
- **Settings' Back to Talking over Phrases** (`HomeLayout.backToTalking`,
  `SettingsSafetyBar`). Settings lays out Home's engine for the same
  window and text size and puts Back to Talking inside Phrases' frame, so
  a look still resting on it once Settings closes meets Phrases, which
  does nothing while the phrases show. On compact widths it is Phrases'
  frame. On regular widths Phrases spans the two columns above Again and
  Get Attention, and a look at its lower corners is nearer their centres
  than Phrases', so Back to Talking is centred over Phrases, as tall, and
  at most one column wide: a point at its foot `dx` from Phrases' centre
  stays nearer that centre while `dx < (a² + d² − d·h) / 2a` (with Get
  Attention's centre `a` across and `d` down from Phrases', and Phrases
  `h` tall), less two points for a tie. On CI's 13-inch iPad, and on every
  window 874 points tall or taller, that is one column (193.6 points in
  portrait, 262.4 in landscape); on some shorter regular windows it is
  narrower. `HomeLayoutEngineTests.backToTalkingClosesOntoPhrasesAlone`
  checks points across it on every window the engine's tests lay out.
  Its words are in the categories' font, on
  one line or two, and drop the icon before they shrink. Get Attention's
  empty place keeps the bar's leading side (*Get Attention in Settings'
  bar: the owner decides*), the bar ends 8 points under Back to Talking,
  and every Settings screen starts there. Settings' first screen keeps
  its columns: the Family Setup row on the trailing half, the note on the
  leading. *2026-10-25:* the row's top and width now come from Home's
  frames, over Home's Settings button on the 13-inch iPad, with the note
  beside it where the room holds the row's words on one line (*Settings'
  first row, placed from Home's frames*). *Before:* Back to Talking filled the bar's trailing half, with
  its centre over Emergency (*Settings on Home*), and the slot plan put it
  over the whole trailing column, where Phrases and Type tie and a repeat
  on Type would reopen typing (docs/DESIGN.md, *What a held activation
  meets next*).
- **Settings closing, rescored** (*One chain engine for dwell safety*,
  *Open: Settings closes under the look*). Choosing Back to Talking now
  meets only Phrases, by both rules and both pointers, in the unit tests'
  model and on CI's iPad and iPhone (`SettingsOnHomeTests`). What remains
  is a closing nobody chose. On the phone, a look resting on the top band
  of Settings' Family Setup row opens Family Setup, whose Back to Talking
  is then nearest it by edge, and Settings closes with the look over No
  ("choosing familySetup → backToTalking (navigates) → No (speaks)", one
  chain in the iPhone 17 model; `ChainEngineTests`). On the iPads the
  model found them landing on Type, but CI's first run on PR #53 found
  them on the 13-inch iPad too, and worse. There Settings' Family Setup
  row (524, 216, 492 by 110 points in portrait) sits over Home's one-row
  safety row (y 236 to 324), and Family Setup's first row starts lower
  (y 342), so from the row's trailing end Back to Talking is the nearest
  centre in Family Setup, and Settings closes with the look on Get
  Attention, which sounds the alarm: by centre at the default size, in
  portrait and in landscape, and by centre and by edge at AX5, where a
  look on the row's top leading corner also closes it over No by edge.
  `SettingsOnHomeTests` pins such closings as a strict known issue on
  every window. It is a chain of three held activations from a family's
  screen (Family Setup, Back to Talking, Get Attention); it is measured
  here for the owner and not accepted. Placement of Family Setup's first
  rows (ROADMAP Wave 3 item 7), so a look held on the root's row meets a
  row that only navigates, is what removes it, scored with the same
  tests, or its measured cost goes to the owner before a dwell, switch,
  head or gaze profile ships. *2026-10-25:* item 7 did, modelled on
  CI's windows and across 630 swept ones, except the phone at its
  largest size, still strictly expected, as CI's runs of PR #56 then
  measured (*Settings' first row, placed from Home's frames*).
  *2026-10-30:* the phone at its largest size too, modelled, and
  measured by CI's run of PR #66 (*The first step's own rows*).
- **The held guide link stays held** (*One chain engine for dwell
  safety*, *Open: a held look saves an answer in Set Up Step by Step*).
  Modelled on the moved frames, Learn About Each Way still clears every
  chain that saves an answer, but the guide it opens has Back to Talking
  nearest the look, and Settings then closes with the look over Home's
  Get Attention: three chains sound the alarm on the phone model
  ("choosing learnAboutEachWay → backToTalking (navigates) → getAttention
  (alarms)"). A milder hazard is not traded for a worse one, so commit
  `1de50f5` stays out. `ChainEngineTests.theHeldGuideLinkWouldSoundTheAlarm`
  pins why, and fails once it no longer would. *2026-10-25:* rescored
  with Set Up Step by Step in the root row's frame (*Settings' first
  row, placed from Home's frames*): the link still sounds the alarm, and
  it no longer clears every chain that saves an answer, since Home's
  Settings still leads a held look to the first step's answers. It
  stays held. *2026-10-30:* brought back, with its guide as a cover of
  its own whose one control, Done, lies in Back to Talking's frame, and
  with the answers placed below every place a look can be resting
  (*The first step's own rows*). Pushed, the guide would still sound
  the alarm (`SettingsChainsTests.aPushedGuideWouldSoundTheAlarm`, which
  replaces `theHeldGuideLinkWouldSoundTheAlarm`).
- **Where the starter library fits, measured** (*The layout engine*,
  *Where the starter library fits*: its slot-plan column is now Home's):
  every iPad window CI runs, in both orientations, at every text size, as
  before; the iPad mini and a zoomed 13-inch iPad in landscape now at
  every size (through AX3 before); the iPhones as before. The 375×667
  phone at the default size is now half a point short, so its phrase grid
  scrolls by under a point: A is three points taller with Phrases and
  Type, and the categories sit half a point lower to keep Yes off Stop's
  well (`wellDrop`). The gap and well rules are not weakened to win it
  back; touch may scroll (invariant 11 binds the dwell, switch, head and
  gaze profiles, which R1 brings with fewer tiles, below). 320-point
  windows never fit, as before.
- **The message on the narrowest windows** (*The layout engine*, *The
  message on the narrowest windows*) is now Home's: below 345 points
  with Bold Text on, "understand." is wider than the message beside
  Phrases and Type at the default size, and can break there. Still a
  strict known issue, now reachable; 320-point windows (an iPhone with
  Display Zoom, a narrow iPad window) need their own arrangement.
- **The keyboard's room, measured** (*Typing is a state of Home*, the band
  rule). On CI's iPhone 17 and 13-inch iPad in both orientations, at every
  text size, the message, Phrases, Type and the whole safety row end
  above the room kept for the keyboard
  (`HomeLayoutEngineTests.theSafetyRowEndsAboveTheKeyboard`, and
  `TypingOnHomeTests` against the live keyboard at the default size).
  Where they do not, by the engine: on 320-point windows, Speak and Get
  Attention from the default size, and Yes, No and Emergency too from
  AX3; on the 375×667 phone, Speak and Get Attention from AX3; on the
  iPad mini and the zoomed 13-inch iPad in landscape, the whole safety
  row from AX3 (through AX1 it fits, where Home without typing kept
  today's sizes and ended in the room). Each is pinned strict in
  `HomeLayoutEngineTests.theStarterLibraryFitsWhereTheTableSays`.
  **There, Home does not offer typing** (`HomeLayout.offersTyping`,
  `HomeLayoutEngineTests.typeIsOfferedOnlyWhereTheSafetyRowClearsTheKeyboard`):
  Type stays in its place, dimmed, and its VoiceOver hint says why, so
  the keyboard never covers a call for help (AGENTS.md, *Design rules for
  dwell, switch and pointer input*, "Typing never hides the call for
  help"; invariants 2 and 10). Where the room goes while typing (the
  window turns or shrinks, or the text grows), the keyboard is put away
  and the field is dimmed too; typing stays on, so the phrases stay
  dimmed, nothing that speaks, under a look that rested on the keys, and
  Phrases leaves typing
  as before. The cost: no typing on Home on those windows at those
  sizes. A first draft of this pull request offered Type there anyway,
  with each covered control two activations away through Phrases;
  Codex's review (PR #53) held that against the rule, and this is the
  reversible default that keeps it. The room kept is the tallest
  keyboard measured on each window's shape; the real keyboards on these
  windows are not measured, so measuring them (a Codex check on the
  owner's Mac) may give room back. Offering typing there with the
  covered controls two activations away would be an exception for the
  owner to accept; none is accepted here.
- **Open: by centre, dimmed phrases border Clear and Put Back.** Every
  cell of the band, and the second row of three columns, borders the
  phrase grid. With the grid empty while typing, as the
  first push had it, a look resting on its top edge met Clear or Put Back
  by either rule, and no pair of cells removed it (Codex, PR #53). With
  the tiles dimmed in place, scored on the engine's frames in every
  typing state with a look also resting across each tile of the grid's
  top row and every 4 points half a point under its top edge
  (`HomeLayoutEngineTests.typingChainsMeetOnlyClearAndPutBackByCentreFromTheDimmedPhrases`):
  by edge, the tile under the look is nearest, and nothing harmful is
  met. By centre, a look in the top band of a top-row tile, or in the
  gap between two, is nearer the centre of the shorter cell above than
  its own tile's, so it can meet Put Back on phones and Clear or Put Back
  on the band, on every window scored except most compact ones at AX5
  on a phone's height (found there only at 352 and 384 points). The band is
  deep: up to about 40% of a tile's height on regular widths, and about
  a fifth on phones. Neither loses words (Put Back only brings back
  what Clear took, and Clear can be undone once by Put Back), but each
  changes the message unasked: open, for the owner before a dwell,
  switch, head or gaze profile ships, pinned as a strict known issue so
  it fails when it goes. Which rule Snap to Item follows over a dimmed
  control is a device check. The model fills the grid with the largest
  category's tiles; a category with fewer phrases than the grid has
  columns is the next item, closed by "Four phrases in every category".
  While
  typing, the top of Stop's well is
  nearest Speak where it was nearest Again (*Get Attention and Stop on
  Home*, *Open: the top of Stop's well is nearest Again*); the same test
  allows only that and the centre's finding.
- **Closed: a category with fewer phrases than the grid has columns**
  (2026-11-05, "Four phrases in every category"). Since 2026-11-05 the
  Library lets a family make such a category, and a new one starts with
  none ("The Library in Settings"). Scored then on the engine's frames,
  its top row's empty cells met Clear or Put Back while typing, and,
  while browsing, the category above, after which the phrase under the
  look spoke; no placement removes that. Home now dims such a category
  and never shows it (except a rest board chosen before it was short),
  and the Library keeps four in a category once it has them. That holds
  where Snap to Item stops on a dimmed control (docs/DEVICE-CHECKS.md,
  B2). A starter category's last row can still end short in a lower
  row; a look resting there meets a phrase beside it, the board itself,
  which no test scores.
- **Fewer tiles to a screen, for R1** (drawn, not built; the work file's
  *Fewer tiles to a screen*). Where the starter library's largest
  category does not fit at the floors, a dwell, switch, head or gaze
  profile shows pages of whole rows, and the grid's last slot becomes
  **More, 1 of 2**, a standard `Button` that only shows the next page
  (from the last, the first) and stays in that slot on every page. Not
  built: asked what Home does where a window cannot hold the sizes
  asked for, the owner chose the largest sizes that fit instead
  (2026-10-30; *Sizes that follow how the screen is reached*), so such
  a window takes the largest smaller sizes it holds, touch's last;
  where only touch's are left, the grid may still scroll at touch's
  floor (docs/HANDOFF.md, *Known gaps*), which fewer tiles would remove
  for a dwell, switch, head or gaze answer. It may still come with the
  late-stage profile (Wave 3 item 9).
- **Not decided here: whether Yes and No may border the message**
  (*Home's slot plan*, *Open hazard, not accepted: Yes and No border the
  message*), which the owner decides before a build with the larger
  sizes goes to App Review or to an external TestFlight group. Typing keeps the frames
  that question measured.

*Before:* typing was built and tested below Home (`MessageComposer`,
`DraftStore`, `KeyboardAllowance`) with nothing on Home to open it, and
Home laid out without A's trailing column (*Home on the engine*).

## Personal Voice permission is asked at launch, for now

*2026-10-10. Default, from the reference app. 2026-10-21: the moment is
now one policy, and the answer is read again on every return to the
front (Personal Voice foundation).*

`SpeechService` asks for Personal Voice permission when the app starts.
The reference app did the same, with a comment saying that asking after
the first sentence can hide personal voices for the rest of the session;
Apple's documentation does not say so, so treat that as unverified. As a
result the system question appears on first launch with no explanation.
Onboarding should explain Personal Voice first and then ask; that comes
with Settings and setup (docs/PORTING.md, step 7).

When to ask is `PersonalVoiceAskPolicy`, chosen in one line, the first
of `AppAudio.personalVoiceAskPolicy(for:)` (until 2026-10-22, a line in
`AppAudio.makeForApp`). `.atLaunch` is today's behaviour and stays the
app's policy. `.fromSettings` asks only from the Voice screen's explained
button (`SpeechService.requestPersonalVoiceAuthorization()`), and at
launch asks again only once the person has allowed it, which shows no
question (Apple: the person is prompted initially and changes the answer
in the Settings app). Switch to `.fromSettings` when two things are true:
Settings has that button (it has since 2026-10-22: "Asking for Personal
Voice from Voice Settings"), and a device shows that a voice allowed
after the first phrase of a session speaks without a relaunch (check D1
in docs/recon/2026-10-15/directions/onboarding-and-settings.md, 2.5; on
docs/HANDOFF.md's device list). A debug build launched with
`--personal-voice=ask-from-settings` is the build D1 needs, with no
change to the code. If D1 needs a relaunch, keep `.atLaunch` and explain
afterwards on the Voice screen.

Whatever the policy, the service reads the system's status at launch,
before any answer (so someone who allowed it before speaks in their own
voice from the first phrase after the voice list arrives: "The voice list
never holds up launch"), after every answer, and each time the app
comes back to the front (`refreshPersonalVoiceAvailability()`), with the
voice list each time: access can be turned on or off, and a voice made,
in the Settings app while Brickson waits.

No Info.plist key is needed for the request. If **Allow Apps to Request to
Use** is off (Settings → Accessibility → Personal Voice), the system denies
the request without asking. `AccessibilitySettings.openSettings(for:
.personalVoiceAllowAppsToRequestToUse)` opens that switch directly; the
Voice Settings screen offers it when permission is denied, except on the
visit whose Ask button was just answered, with the written path always
shown (2026-10-21, `PersonalVoiceGuidance`).

## First launch opens Home; setup lives in Settings

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

Brickson opens straight onto Home on first launch, never onto a setup
screen: someone who needs to speak can do so the moment it opens, and a
setup flow in front of Home would have to be got past by whoever is
holding the device. Setup is a place inside Settings (Family Setup), not
a gate. Until Family Setup has been opened once, Home's empty message
area shows one passive line, `FirstRunHint.text` ("Family: help with
setting up is in Settings."), through the `showsSetupHint` environment
value. The line does not name the app, so it survives a rename.

## Settings is a cover with a fixed safety bar

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

Settings is a full-screen cover. Because it hides Home's quick controls,
every Settings screen sits under one fixed row (`SettingsSafetyBar`): a
place reserved for a start-only Get Attention at the top leading edge and Back to Talking at
the top trailing edge, at the same frames on every screen. *2026-10-24:*
Back to Talking takes the frame of Home's Phrases, worked out by Home's
engine for the same window and text size (*Typing on Home*); the
leading side keeps Get Attention's place. Get
Attention's place is kept empty until Home shows Get Attention and Stop:
the alarm exists (`AttentionAlertPlayer`), but starting it here while Home
has no Stop would leave it sounding with no way to stop it. Because the
place is kept, adding it moves nothing. *2026-10-23:* Home has shown
Get Attention and Stop since *Get Attention and Stop on Home*; the place
stays empty: scored on 2026-10-24, Get Attention there would sound the
alarm unasked, and what happens to the place is the owner's decision
(*Get Attention in Settings' bar: the owner decides*). Under the bar is a `NavigationStack(path:)`
whose root holds only a Family Setup row and a sentence; every
setting is a screen below, so a stray dwell that opens Settings meets
only the way back, Get Attention and one row that navigates. Family
Setup opens with Set Up Step by Step in that row's frame, at least as
tall, so a look still resting where the row was meets a row that only
opens the next screen (*Settings' first row, placed from Home's
frames*, which places the row from Home's frames and records its cost:
on the iPad it is smaller than the large row it was, 194 by 78 points
instead of 492 by 110). *Before (reversed 2026-10-25):* Family Setup opened on passive
text at least as tall as that row (`FamilySetupView.openingHeight`), so
nothing that can be activated sat under the spot just activated; but
with Snap to Item the nearest control was then Back to Talking on most
windows, and Settings closed onto Home under the look, over Get
Attention on the 13-inch iPad (*Typing on Home*, *Settings closing,
rescored*). Words over the spot cannot stop that, so a row that only
navigates now takes it.

*2026-10-30:* one screen opens over the cover instead of in its stack:
the first step's guide (*The first step's own rows*), a cover of its own
whose bar holds Done in Back to Talking's frame and keeps Get
Attention's place empty, with the sound line at its foot. Back to
Talking is one activation away, on the step beneath.

Family Setup's rows: Set Up Step by Step, Voice Settings, Reaching the
Screen, Keep Brickson Open (Guided Access and Assistive Access), Calls,
Siri and Shortcuts, More Accessibility Settings, Privacy Policy and
About. The Library's row joins it as `SettingsRoute.library`
when the Library lands; it never closes Settings or hands over to an edit
mode on Home. Home owns where `SettingsButton` sits; Settings provides the
button and `settingsCover(isPresented:)`.

Every control is a standard `Button` or `NavigationLink` at least 64pt
tall, white on `Palette.controlFill` or `Palette.phraseFill`; text is
primary ink, never the system's secondary gray or grouped-list headers,
which measure under 4.5:1. No toggles and no system alerts. Multiple
choice answers only select; Clear My Choices is a separate button.

At the foot of the cover, below every screen, a line kept for it shows
any sound problem, because the cover hides Home's warnings (invariant 4;
it moved there from under the bar in *Settings on Home*). It uses `AudioSafetyPolicy`
with `.dismissThenRepeat`, the words for a screen over Home ("Stopped —
Back"), and is passive and the same height whether or not it shows
anything. Home's warnings, still alive under the cover, announce each
problem to VoiceOver, so the line does not announce it again. Where no
sound problem shows, it says "Change not saved" of a change to the
phrases refused after the family left the screen that asked ("The Library
in Settings", 2026-12-31). A voice
sample the system cuts off shows nothing, as on Home: the family hears
it stop and chooses Hear again.

Before: the reference app put Back to Talking top-leading and Get
Attention trailing. Brickson swaps them so Back to Talking lands over
Home's trailing column (Clear and Type in the planned Home) and Get
Attention over the message, whose nearest Home control is Yes.

## Settings' first row, placed from Home's frames

*2026-10-25. Default, adopted by the Settings' first row thread
(docs/ROADMAP.md, Wave 3 item 7): routine choices, reversible if the
owner objects. It accepts no exception to an invariant: what it measures
stays open for the owner.* The intent, spec and plan are
[`work/settings-row-place.md`](work/settings-row-place.md), with the
Figma screens it links; the record is
[`log/2026-10-25-settings-row-place.md`](log/2026-10-25-settings-row-place.md).
Everything below was modelled on PR #53's CI frames in the unit tests,
not drawn by the app, until CI's UI tests passed on this change: the
run on its final head (40188414972, on `f44f17f`) passed the unit and
UI tests, which read the real frames on CI's windows (the record,
*Verified*). The swept windows stay modelled.

- **What it fixes.** CI's first run on PR #53 found a closing nobody
  chose (*Typing on Home*, *Settings closing, rescored*): on the 13-inch
  iPad a look held on Settings' Family Setup row opened Family Setup,
  whose Back to Talking was then the nearest control, and Settings
  closed with the look over Get Attention, which sounds the alarm; on
  the phone it closed over No.
- **The root's row is placed from Home's frames** (`SettingsRowPlace`),
  as Home lies under the cover in the same window, with every Settings
  screen measuring where it sits (`SettingsScreenFrames`: the stack from
  the cover, the navigation bar from the screen's own safe area):
  - its top is the highest in the content where every point of its top
    edge lies nearer, by centre and by edge, a Home control that only
    switches what Home shows (Phrases, Type, Emergency, the categories,
    Settings) than one that speaks or sounds (Yes, No, Again, Get
    Attention, Stop, the phrase tiles), by 8 points;
  - where Home under the spot of Settings' Back button speaks or sounds,
    which on CI's windows is the phone, the row is held at the lowest top
    that keeps that spot nearer the row than Back to Talking by 8
    points, so going back from Family Setup never meets Back to Talking;
  - its width is the narrowest that serves: over Home's Settings
    button, else the trailing half, else the whole width, and it never
    leaves the first screenful. Its note goes beside it where the room
    there holds the row's words on one line, above it where the note
    fits, else under it (`SettingsLeadIn`, formerly
    `SettingsRootColumns`).

  On CI's windows: the iPhone 17 at 16, 312, 370 by 78 (held by Back's
  spot); the 13-inch iPad in portrait at 822, 354, 194 by 78, over
  Home's Settings button; at its largest size, top 378, 442 wide; in
  landscape, top 355, over Home's Settings. `SettingsRowPlaceTests` pins
  those four tops (and the phone's Back limit, 312); the phone at its
  largest size computes to top 317 and is not pinned. Until the screen
  has measured itself, the row sits at the top of the content, as
  before.
- **Family Setup's Set Up Step by Step takes the row's frame**: the
  root's row as it was drawn when chosen (`SettingsLanding`), with the
  same leading edge, top and width, and at least as tall, growing
  downward where its own words need more lines
  (`SettingsLeadIn.control(inPlaceOf:width:height:)`). Family Setup's
  opening words go beside it where the room at its leading side holds
  its words on one line, as the root's note does, else above it where
  they fit, else under it; the check-in card and the setup warnings
  come after, so a card never moves it. A look still resting where the
  row was meets a row that only opens the next screen, except by centre
  at one corner on narrow windows (*By centre*, below). On CI's windows:
  on the phone, across the width at 312 with the words under it; on the
  13-inch iPad in portrait and in landscape, over Home's Settings with
  the words beside it; at the iPad's largest size, 442 wide and two
  lines tall, with the words under it.
  - *Modelled on CI's frames* (`SettingsChainsTests.theRowPlacedFromHomesFramesClosesNothingUnderTheLook`,
    since 2026-10-30 `theFirstStepsOwnRowsCloseNothingAndSaveNothingUnderTheLook`),
    no chain closes Settings under the look on the iPhone 17 or on the
    13-inch iPad in portrait at the default and the largest size or in
    landscape.
  - *Across 630 windows* (`noSweptWindowClosesSettingsUnderTheLook`,
    since 2026-10-30 `noSweptWindowClosesSettingsOrSavesAnAnswerUnderTheLook`,
    which draws the first step too:
    widths from 320 to 1408 every 32 points, six heights from 568 to
    1376, the default size, AX3 and AX5), with Family Setup's words
    modelled from CI's measurements, no chain closes Settings under the
    look and nothing new is met. Until 2026-10-30 the first step was not
    drawn there.
    With the opening words over Set Up Step by Step, as before, 213 of
    those windows close Settings onto Home's Get Attention or No; with
    Set Up Step by Step across the width at the row's top, the first
    version of this change, 90 do (an independent review of the branch,
    before it was pushed, found that version's closings).
  - *By centre*, on narrow windows at the largest sizes, Back to Talking
    is the nearest next control at the root row's top trailing corner,
    and a held look there closes Settings onto Home's Emergency, which
    switches Home to the emergency phrases. Nothing is said or sounded,
    and the chain engine scores Emergency as switching what Home shows,
    not as a hazard. Modelled, it happens on CI's iPhone 17 at AX5, on
    the six 384-point-wide AX5 windows of the 630, and across all 4,200
    windows of `SettingsRowPlaceTests` with both Bold Text settings on
    36: from 384 to 416 points wide at AX5, and 336 wide at AX3 with Bold
    Text on (a probe on the unit tests' model, not a committed test).
- **Why not keep Family Setup's opening words over the spot.** The brief
  proposed moving Family Setup's first row up under the root's row and
  keeping the opening words over the spot (*Settings is a cover with a
  fixed safety bar*). Modelled on CI's frames, every place the root's
  row could take on the phone, at the default size and at the largest,
  then left Back to Talking nearer the spot than the first row below the
  words at some point of the row, so Settings closed onto No or Get
  Attention. A row that only navigates has to be at the spot itself.
- **What remains, each a strict known issue that fails when it clears:**
  - *The phone at its largest size* (predicted from CI's frames of PR
    #53, and found by this change's first CI run, on the iPhone 17 at
    AX5: a look held from Family Setup's row or from Set Up Step by Step
    closed Settings onto No or Get Attention). The root's row
    can't sit where both Back's spot and the first step are safe, and
    Set Up Step by Step's first step then shows only Back, Back to
    Talking and Next above Next's top, so a look held through Set Up
    Step by Step meets Back to Talking and Settings closes over No or
    Get Attention (Again while something is spoken); a look that meets
    Next saves the step's answers. `SettingsOnHomeTests` expects the
    closing strictly only through a first step that shows no answer
    above Next (`SettingsChains.showsAnAnswer`), and fails on any other
    closing. Placing the first step's own rows is what removes it.
    *2026-10-30:* removed, modelled (*The first step's own rows*).
  - *A short, very wide window* (wider than about 1300 points: the
    sweep crosses it between 1296 and 1312; at most 667 tall, with 744
    clear; at the default size): Home's Settings' top leading corner
    lies as near Back to Talking's centre as the row's, within half a
    point, as it did before (`SettingsRowPlaceTests.homesSettingsMeetsTheRow`).
  - *The held guide link* still sounds the alarm, and it would no
    longer clear every chain that saves an answer: Home's Settings
    still leads a held look to the first step's answers (*Typing on
    Home*, *The held guide link stays held*). It stays held.
    *2026-10-30:* brought back with its guide as a cover, and the
    answers placed (*The first step's own rows*).
- **What it costs, for the owner to weigh:**
  - *More held looks save an answer.* The chain from Home's Settings
    through Family Setup and Set Up Step by Step to one of the first
    step's answers was found only on the phone at the default size. It
    is now found on every CI window, modelled and on this change's first
    CI run: on the iPad it meets Touch, Voice Control or Switch Control,
    on the phone Touch or Voice Control, and on the phone at its largest
    size Next, which saves the step's answers (*One chain engine for
    dwell safety*, *Open: a held look saves an answer in Set Up Step by
    Step*). It saves the answer it meets and restarts the check-in
    clock; nothing reads the answers yet. Milder than a closing, but
    wider. *The owner accepted it on 2026-10-25* (a decision card,
    after Codex's review of PR #56 asked for the owner's call), until
    the next Settings change places the first step's own rows; that
    change removes it, not a later decision. *2026-10-30:* removed,
    modelled, Next's save included (*The first step's own rows*).
  - *A smaller row.* The root's row is 78 points tall at the default
    size instead of 110 (Family Setup no longer needs a tall row for its
    opening words to cover), and on the 13-inch iPad 194 points wide
    instead of 492, over Home's Settings. It stays above every floor.
  - *Emptier space on the iPad.* The root's row sits lower than before
    (354 instead of 216 in portrait), so more of Settings' first screen
    is empty, and a look resting on that space with Snap to Item meets
    Back to Talking near the top, which closes Settings onto Phrases;
    nothing is said or sounded. The chain engine follows activations,
    not rests, so it does not score this.
  - *A scrolled first screen.* Set Up Step by Step takes the row's place
    in the content, as if Settings' first screen were at its top. If it
    has been scrolled when the row is chosen (only where its content is
    taller than the screen, as at large text sizes), Family Setup opens
    at its top and
    the row's spot meets something else. Placing it from the scroll
    position would make a place depend on what the person did
    (invariant 8), so it is a known gap (docs/HANDOFF.md, *Known gaps*).

  Where a pointer rests after an activation, and how Snap to Item
  picks, need a real device (docs/HANDOFF.md, "Checks that need a real
  device").

*Before:* the root's row started right under the bar, on the trailing
half where two columns fit (*Settings on Home*), and Family Setup opened
on passive words at least as tall as the row
(`FamilySetupView.openingHeight`), with Set Up Step by Step under them.

## The first step's own rows

*2026-10-30. Default, adopted by the Settings thread after PR #56
(docs/ROADMAP.md, Wave 3 item 7): routine choices, reversible if the
owner objects. It accepts no exception to an invariant.* The record is
[`log/2026-10-30-first-step-rows.md`](log/2026-10-30-first-step-rows.md).
Everything below was modelled in the unit tests on CI's frames of PR #56
and on 630 swept windows, not drawn by the app, until CI's UI tests
passed on this change: run 41005078813, on `380ef7d` (Xcode 27.1; the
13-inch iPad and the iPhone 17 on iOS 27.0), passed the unit and UI
tests with no UI test an expected failure, so on CI's windows no chain
the UI tests score (from Home's Settings through Settings' first screen,
Family Setup, and the first step with its guide, each as it first
shows) saves an answer or closes Settings
([`log/2026-11-12-ci-has-run-it.md`](log/2026-11-12-ci-has-run-it.md)).
The 630 swept windows stay modelled, and what *Not scored* lists below
stays unscored.

- **What it fixes.** The two hazards PR #56 left (*Settings' first row,
  placed from Home's frames*, *What remains, each a strict known issue
  that fails when it clears* and *What it costs, for the owner to
  weigh*): a look held on Home's Settings went through Family Setup and Set Up
  Step by Step to one of the first step's answers, which saved it, on
  every CI window (the owner accepted that on 2026-10-25 until this
  change); and on the phone at its largest text size the first step
  showed no answer above Next, so a look held on through it met Back to
  Talking, and Settings closed over No or Get Attention.
- **Learn About Each Way takes Set Up Step by Step's place.** The first
  step opens on Learn About Each Way, in Set Up Step by Step's frame as
  Family Setup drew it (`SettingsLanding.guidedRow`), at least as tall,
  with the question and its sentence beside it, above it or under it
  (`SettingsLeadIn`), as Family Setup's opening words go. A look still
  resting where Set Up Step by Step was meets a control that only opens
  a guide.
- **The answers start below every place a look can be resting on the
  way in** (`SetupAnswersPlace`): at the highest top under the link and
  its words where every point, every 4 points, across Home's Settings,
  the root's Family Setup row and Set Up Step by Step lies nearer Learn
  About Each Way than the first answer, by centre and by edge, by 8
  points (`SettingsRowPlace.margin`), with the answer at its least
  height, 64 points, so a taller one is farther. Lower answers are
  farther still. Modelled on CI's windows, in the window: 572 on the
  iPhone 17 (322.67 before), 553 on the 13-inch iPad in portrait and
  552 in landscape, 763 on the iPad at AX5, and below the window on the
  phone at AX5, whose first screenful then shows no answer, as before.
  Since 2026-11-05 the top is found by halving, and a frame that lies
  across the answers' width is decided by its corners (the points
  nearer the link by both rules form a convex region there), with the
  same top as stepping down every point of every frame on the windows
  and shapes the tests try, and on thirds of a point to within a hair
  of rounding (`SetupAnswersPlaceTests`): the Library's question
  screens use it for a phrase's words, and a long phrase at the largest
  text size took seconds the old way.
- **The guide is a cover of its own** (`EachWayCover`), not a pushed
  screen. Pushed like Family Setup's other guides, it would have only
  Back and Back to Talking near the look, so a held look on Learn About
  Each Way would close Settings with the look over Home's Get Attention
  on the phone, which sounds the alarm
  (`SettingsChainsTests.aPushedGuideWouldSoundTheAlarm`; why the link
  was held on 2026-10-24, *Typing on Home*, *The held guide link stays
  held*). The cover has one control, Done, in Back to Talking's frame
  from Home's engine for the same window and text size
  (`SettingsSafetyBar`, `way: .done`); Get Attention's place is kept
  empty, as in Settings' bar, and the sound line is at its foot. Done
  returns to the step, where a pointer still on it meets Back to
  Talking, which closes Settings onto Home's Phrases, and a look gone
  back to where it was meets Learn About Each Way again, and settles.
  Settings' idle reset closes it with the step. It departs from
  *Settings is a cover with a fixed safety bar*, one bar on every
  screen, only in its trailing control: Done where Back to Talking is,
  with Back to Talking one activation away on the step beneath.
- **Next only moves on.** Next used to save the step's answers once
  more, even unchanged (*Setup answers are kept as offered, never as
  completed*). With the answers placed, a look at the lower part of
  Home's Settings lies nearer Next than Learn About Each Way on short
  windows and at large text sizes, so a held look met Next and saved:
  on CI's phone at AX5, modelled, and on 212 of the 630 swept windows
  (135 at AX5, 75 at AX3, and two 568 points tall at the default size).
  Now Next only navigates on every step, and the check-in card's Go
  Through Setup Again answers the check-in as it opens the first step,
  with the answers as they are (`CheckInPolicy.wentThroughAgain`):
  going through setup again is what the card asks for. A failed save
  keeps the card, says so and opens nothing
  (`SetupStoreTests.goingThroughSetupAgainOpensNothingWhenTheCheckInCannotBeSaved`).
  Walking the steps without the card and changing nothing no longer
  restarts the check-in clock, and a held look that walks them no
  longer clears Stop Asking.
- **Measured, in the models.** On CI's windows
  (`SettingsChainsTests.theFirstStepsOwnRowsCloseNothingAndSaveNothingUnderTheLook`:
  the iPhone 17 and the 13-inch iPad in portrait at the default and
  the largest sizes, and the iPad in landscape), no chain closes
  Settings under the look, saves an answer or meets anything new. Nor
  on any of the 630 swept windows
  (`noSweptWindowClosesSettingsOrSavesAnAnswerUnderTheLook`), which now
  draws the first step and the guide, with the step's words modelled
  (`SweptFamilySetup`). `SettingsOnHomeTests` opens the guide from the
  first step, checks that Done lies in Back to Talking's frame, scores
  the chains through it with the rest, and fails on any hazard.
- **What it costs.** The answers start lower on every window, so on
  narrow or short windows at large text sizes the first screenful shows
  the question and the link but no answer, and a family scrolls to
  answer. The first step has one more control. Going through the steps
  answers a check-in only from the card, or by choosing an answer.
- **From the check-in card** (2026-11-12;
  [`log/2026-11-12-check-in-card.md`](log/2026-11-12-check-in-card.md)).
  Go Through Setup Again opens the first step with Learn About Each Way
  in its frame (`SettingsLanding.goThroughRow`), as Set Up Step by Step
  does, and the answers below it (`GuidedSetupEntry.checkIn`). A look
  comes to the card's button from no other control, since every control
  before it only opens the next screen and one that did would have
  answered the check-in unasked. Once the card is answered in its
  place, a look held over the words that keep that place can meet Set
  Up Step by Step, the nearest row, so the first step it opens on that
  visit also starts its answers below where the card's rows were
  (`GuidedSetupEntry.setUpStepByStepAfterTheCheckIn`). Laid out as
  before, a held look saved an answer both ways on the phone at the
  default size, and the second way on the iPad at AX5 too
  (`SettingsChainsTests.theStepsLaidOutAsBeforeWouldSaveAnAnswer`).
  Each of the card's rows changes data in the chain map, so a chain
  that answers the check-in unasked is a hazard. Modelled on CI's
  windows, Learn About Each Way's top is Go Through's (678.7 on the
  iPhone 17, 615.1 on the 13-inch iPad in portrait, 615.6 in landscape
  and 1119.2 at AX5) and Touch starts at 792.7, 760.1, 773.6 and 1266.2;
  on the phone at AX5 the card lies below the first screenful. After
  the card is answered, the first step's first screenful shows no
  answer on any CI window, and a family scrolls to answer, the cost
  already accepted on narrow windows at large text sizes. The second
  step that first step leads to keeps its choices clear of the same
  place, since a look over it meets that step's Next (*The late-stage
  profile*, *After the check-in, clear of the card's place too*).
- **Where Go Through Setup Again showed, scrolled or not.** Its frame is
  taken as it is chosen, less what Family Setup has scrolled, and never
  above the content's top (`SetupAnswersPlace.shown`), the rule the
  Library's question screens follow (*The Library's question screens*),
  so Learn About Each Way lies where a look on the button still rests.
  The first version took the button's place in Family Setup's content,
  as Set Up Step by Step takes its row's (*Settings' first row, placed
  from Home's frames*, *A scrolled first screen*); CodeRabbit's review
  of PR #103 pointed at the difference, and the chain model found what it
  costs: with Family Setup scrolled far enough (320 points or more at
  the default size), Learn About Each Way lay that much lower than the
  look, which met Back to Talking and closed Settings onto Home's Get
  Attention, which sounds, or No, which speaks, on the iPhone 17 at the
  default size and AX5 and the iPad at the default size, and onto a
  phrase on the iPad at AX5
  (`SettingsChainsTests.goThroughSetupAgainPlacedFromTheContentWouldSoundTheAlarm`).
  Placed where it showed, no chain from Go Through Setup Again meets a
  hazard on CI's windows with Family Setup scrolled 0 to 2,400 points,
  40 at a time, wherever some of the button shows: 14 scrolls on the
  iPhone 17, 17 at AX5 (where the card shows only once Family Setup has
  scrolled), 13 on the iPad in portrait and in landscape, and 25 at AX5
  (`goThroughSetupAgainOpensItsStepUnderTheLookHoweverFamilySetupScrolled`).
  A place that follows where the person scrolled is not one that
  follows usage or time (invariant 8): it is where the control they
  just chose was, as the Library's Keep takes its asking row's place.
  Whether Set Up Step by Step should follow the same rule is the next
  Settings thread's to decide (docs/HANDOFF.md, *Known gaps*).
- **Not scored:** Family Setup scrolled before Not Now, Stop Asking or
  Set Up Step by Step is chosen, the card on the phone at the largest
  text size included, where it lies below the first screenful; resting
  over the card's own heading and sentence; and the guide scrolled. The
  steps after the second are followed from 2026-12-07 (*The later setup
  steps, reached with a held look*). Where a pointer rests after an activation, and how
  Snap to Item picks, need a real device (docs/HANDOFF.md, "Checks that
  need a real device").

*Before:* the first step opened on its question with the answers under
it (Touch at 322.67 on the iPhone 17), Next saved the answers, and the
guide link, built on 2026-10-24 as commit `1de50f5` with a pushed guide,
was held.

## Speed is a set of fixed choices

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

Voice Settings offers seven speeds, from 60% to 120% of normal in tenths
(`SpeedChoice`). Each is a button that sets that speed and plays the
sample at it; the chosen one is marked and selected. Choosing a speed
again changes nothing, so a held look, a lingering dwell or a switch's
auto-select that fires it again after the sample finished cannot walk the
speed (invariant 10, "chains of several activations are scored"). Each
speed keys its own sample (`VoicePreviewControl.speed`), so another speed
chosen while a sample plays takes effect at once. The speeds sit on
`SpeechRateSteps`' grid; a speed that is not one of them is named
("Speaking at 130% of normal speed") and no choice shows as chosen.

Before: Slower, Faster and Normal Speed buttons, as in the reference app,
were built first and replaced the same day after Codex's review of PR
#23. Their repeat was absorbed only while the sample played, so a look
that stayed on Faster stepped again as each sample ended.

## Settings resets when idle and never closes

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

After 90 seconds with no control used, no screen pushed or popped and no
scrolling while Brickson is active, Settings goes back to its root,
rebuilt scrolled to the top, and **stays open** (`SettingsIdleClock`,
`SettingsActivity`). Closing would put Home's controls under a spot
nobody chose. The clock is held while the privacy policy's web sheet is
open, while iOS asks about Personal Voice, while the alarm sounds, while
a screen is being scrolled, and
while a screen calls `holdsSettingsIdleReset(true)` (the Library's editors
with unsaved words, its file picker and the reading of a chosen file:
"The Library in Settings"); when the last hold ends, the full 90 seconds
start again. Time in another app or with the screen off never counts.
Time is `ContinuousClock`; the pure clock takes `now:`.

*2026-11-22, default, reversible:* it resets **only after use**. Until a
control is used, a screen is pushed or popped or a screen is scrolled,
Settings is already as a reset would leave it, so no reset is due; a
reset leaves it untouched again, so it returns to its root once, 90
seconds after it was last used. Before, an untouched Settings rebuilt
every screen at each limit for as long as it stayed open, and an
activation that landed while the screens were replaced did nothing: a
UI test's tap on Family Setup was lost that way on CI, and 10 of 40
taps aimed at a reset on the owner's Mac. Coming back to Brickson, a
hold ending, a scroll view appearing (its phase changing from idle to
idle) and a touch that rests on a screen without moving it (tracking,
which holds the reset while it lasts) are not use, and nor is the
reset's own return to the root
([`log/2026-11-22-settings-reset-only-after-use.md`](log/2026-11-22-settings-reset-only-after-use.md)).

## Setup answers are kept as offered, never as completed

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

`SetupRecord` keeps what Family Setup learned: whether it was opened, how
the screen is reached (`AccessMethod`: touch, Voice Control, Switch
Control, Eye Tracking, Head Tracking, someone else helps), when that was
answered, the check-in state, and since 2026-11-01 the rest board's
chosen category, if any: Home shows every category where that category
is no longer in the library (*The late-stage profile*).
Nothing is recorded as "setup completed": a family can stop at any
step. `plannedAccessMethods` is nil
when nobody answered or every choice was cleared, and the layout then
uses its largest sizes. `SetupStore` keeps the record as JSON in
UserDefaults; a change is saved before it is shown, a failed save changes
nothing and shows a passive line, and an unreadable record is moved to
`setupRecord.unreadable`, never deleted. Each answer is saved the moment
it is chosen, so leaving a step by Back or Back to Talking keeps it.
*2026-10-30:* Next only moves on, and the check-in card's Go Through
Setup Again answers the check-in, with the answers as they are (*The
first step's own rows*). *Before:* Next saved the answer once more, even
unchanged, because going through the step again is what a check-in asks
for; a held look that met it saved too.

*2026-11-01:* the rest board's choice is the second step, "Which
phrases does Home show?" (*The late-stage profile*), so turning on what
was chosen is now step 4 and keeping Brickson open step 5. *Before:*
five steps, with those two at 3 and 4.

Set Up Step by Step has six steps, each a pushed screen with Next in a
fixed bar at the bottom: how the screen is reached, which phrases Home
shows, the voice, turning on what was chosen, keeping Brickson open,
and a summary. A held look on Next can walk the steps; that only
navigates, and Back undoes it. Guides
name Apple's own menus, checked against Apple's support pages on
2026-10-21, and again, with the guides Wave 3 item 1 added, against
Apple's iPhone, iPad and Apple Watch User Guides for iOS 26 and iOS 27
on 2026-10-23, and all of them again, with Apple's support articles, on
2026-12-22, when iOS 27.3.1 was the newest
([`log/2026-12-22-settings-paths-recheck.md`](log/2026-12-22-settings-paths-recheck.md)).
They are checked again when iOS changes. Guided Access's guide says that
emergency calls and Crash Detection do not work during a session.

*2026-10-23. Default, adopted 2026-10-23: the owner left these choices
to the project. Reversible if the owner objects.* Where the guides to
Apple's features live: Touch Accommodations, Switch Control's switches
and timing, and eye trackers made for iPad extend Reaching the Screen,
so step 3 of Set Up Step by Step shows them for the ways chosen in step
1; Auto-Lock and Guided Access's Display Auto-Lock extend Keep Brickson
Open, and so step 4. Since 2026-11-01 those are steps 4 and 5
respectively, after the rest board's step. Two new screens hold the rest: Calls, Siri and
Shortcuts (Live Speech on iPhone, iPad and Apple Watch, Vocal Shortcuts,
Listen for Atypical Speech, the Action button) and More Accessibility
Settings (the Accessibility Shortcut, Zoom, Share Accessibility
Settings). A guide that applies to one kind of device says so in words
(the Action button on an iPhone that has one, eye trackers on iPad),
never by checking the device (AGENTS.md, *Layout on every device and
window*). Steps give no count or timing Apple's pages do not give, and
where iOS 26 and iOS 27 name a step differently, the words fit both.

*2026-12-22. Default, adopted 2026-12-22 by the thread that re-checked
the guides: reversible if the owner objects.* A guide also names a step
Apple describes when a family that skipped it could be stuck, or could
leave the person unable to reach the app or be heard:

- **Touch Accommodations** opens with the way to turn it off, since with
  it on ordinary touches can seem to do nothing: select it in
  Accessibility Shortcut if it is listed there, know the triple-click,
  choose its settings before turning it on, as Apple recommends, and look
  in Accessibility Shortcut again at the end. *Before (2026-10-23):*
  select it there first, and nothing at the end. Apple's article 102222
  (April 2026, before iOS 27) says turning it on adds it there, and no
  Apple page says whether the list offers it sooner, so the guide works
  either way. Device check G1 settles it. On iOS and iPadOS 27,
  Set Up Touch Accommodations comes first, and Settings, on the same
  screen, changes its choices later; the guide gives both ways. It says
  to hold a touch longer if a quick tap does nothing, since the list a
  triple-click shows can ignore quick taps too.
- **Eye Tracking and Head Tracking** say that on iPhone Duo they work only
  while it is closed or fully open: a phone left partially folded takes
  away the one way in a person may have. Apple's Switch Control page says
  only fully open, of Switch Control's own Head Tracking and Eye Tracking;
  the guide does not go into those modes. Device check W3 looks at both.
- **The Action button** needs the button below Accessibility or Shortcut
  chosen, or, Apple says, it does nothing.
- **Voice Control** starts with Wi-Fi and Set Up Voice Control, because
  iOS downloads a file the first time, and waits for it, since Voice
  Control is not on until then. *Before:* "Turn on Voice Control", which
  is not what the screen offers first.
- **Guided Access** names the list a triple-click can show, says that a
  session starts at once after the first time, and says to end the
  session to make an emergency call. It asks for Touch, Software
  Keyboards and Volume Buttons to be on in Session Settings: with the
  first two off the app cannot be used by touch or typed in, and with
  the third off its sound cannot be turned up from the buttons. It also
  says how to reach Session Settings once a session starts at once, and
  gives Accessibility Shortcut's own path. *Before:* "triple-click … and
  choose Start", and "on the same screen", which read in order was
  Passcode Settings.
- **Personal Voice, turned off for Brickson.** The card names the switch
  Apple's guides name, Allow Apps to Request to Use, on Personal Voice's
  own page, and Brickson "if it is listed", because no Apple page says
  whether a list of apps is there. *Before:* "turn Brickson on in this
  list", under a page named after the switch. Device check P2 settles it.
- **No Personal Voice yet.** The card says that the iPhone or iPad needs
  a passcode first, because Apple shows Create a Personal Voice only once
  one is set, and a voice can be made only while the person can still
  read aloud.
- **Assistive Access**'s guide asks for the recovery Apple Account its
  set-up offers: without one, Apple says, a forgotten passcode means
  resetting the device. It says to use an Apple Account the family
  already has, since Apple's set-up page says "create" where its passcode
  page asks for an existing account's sign-in, and where to add one
  later. It says how to start Assistive Access, and start it again, and,
  for iPhone only, as Apple does, that the triple-click that leaves it is
  also the way to an emergency call without the passcode.
- **Zoom**'s guide gives the way to move a Window Zoom lens, which three
  fingers do not move, and **Share Accessibility Settings**' guide says
  that its name is chosen a second time on its own screen.
- **Live Speech**'s guide names the Speak button, the same word on
  iOS 26 and iOS 27, and says how to speak a phrase it had the family
  save.

*2026-12-31. Default, adopted 2026-12-31 by the thread that corrected the
touch guide: reversible if the owner objects.* Two guides said less than
Apple does about settings that work against each other:

- **Tap Assistance has a time limit, and the guide now says so.** Apple's
  article 102222 says that with it on a tap counts when the finger lifts
  within the Tap Assistance Gesture Delay, and that with Hold Duration on
  too that time starts when Hold Duration's ends. The guide's one piece
  of advice for a tap that does nothing was to hold longer, which with Tap
  Assistance on can be what loses the tap. It now says to lift in time,
  what to do when both are on, and how to allow more time. *Before
  (2026-12-22):* only "hold the finger there a little longer, then lift
  it". That stays, for Hold Duration, with the opposite beside it, because
  someone whose touches have stopped working cannot open the guide to look
  up which setting is on. What happens to a touch held past the delay is
  not said, since no Apple page says it: "may not count as a tap", until
  device check I1, step 5, settles it.
- **The Accessibility Shortcut inside Assistive Access is to be turned on
  there first, and tried before it is relied on.** Apple's Assistive Access guide says a
  triple-click there turns features on; its iPhone and iPad guides say it
  can only enter and leave Assistive Access. Someone who needs it for
  Switch Control could be left without a way in. Device check G4 settles
  it.

Voice Settings no longer says that a Personal Voice is in iCloud "only
if" Share Across Devices is on. Apple says that sharing keeps a copy
there, not that nothing else does, so the card says what Apple says, as
the privacy policy already did.

The privacy policy's steps for taking Brickson out of iCloud Backup are
Apple's whole steps now, and say what they leave alone: Apple deletes the
Brickson data already in that backup, not the backup files the family
exported.

## Sizes that follow how the screen is reached

*2026-10-30. Default, adopted 2026-10-30 (Wave 3 item 8): the owner left
these choices to the project, except the fallback and Back to Talking's
frame below, which are the owner's (2026-10-30). Reversible if the owner
objects.* Home's sizes and
spacing follow Family Setup's answer to how the screen is reached
(*Setup answers are kept as offered, never as completed*), and no
control changes place relative to the others when they change
(invariant 8). Built held, they were switched on when the owner chose
the fallback (*Switched on by the owner*), and Settings' way back keeps
touch's frame under them, the owner's answer the same day (*Back to
Talking keeps touch's frame*). The work file is
[`work/sizes-that-follow-reach.md`](work/sizes-that-follow-reach.md).

- **Four profiles** (`HomeLayout.Profile`), each a set of floors held
  at 163 points per inch (*Layouts from the space available*) and a gap
  between controls:

  | Profile | Phrase tiles | Quick controls | Categories | Gap |
  |---|---|---|---|---|
  | Touch | 44 | 44 | 44 | 8 |
  | Switch Control | 110 | 88 | 72 | 12 |
  | Head tracking | 110 | 88 | 72 | 12 |
  | Eye Tracking | 136 | 109 | 89 | 15 |

  Eye Tracking's are the reference app's (110, 88 and 72 points on a
  13-inch iPad, held at the densest screen). Head tracking's are new, as
  the roadmap asked: proposed, measured against the head-pointing studies
  the work file names (at 46 cm, 110 points is about 2.1 degrees, and
  88 and 106-point targets did well where 44-point ones did not), and the
  owner can overrule them. Switch Control's are head tracking's, because
  point scanning and Switch Control's head mode pick a point as a head
  pointer does; item scanning does not slow down for size. Each is its
  own profile so either can change on its own.
- **The answer chooses** (`ProfileChoice.requested(by:)`): touch's for
  Touch, Voice Control and Someone Else Helps; each pointing method its
  own; several answers the largest any of them asks for, so a person
  who touches on good days and uses Eye Tracking on others has targets
  their eyes can hold every day; and no answer, never given or cleared,
  Eye Tracking's, the largest an answer asks for. A fifth profile, the
  late stage's, is larger still and asked for only with a rest board
  (*The late-stage profile*).
- **Where each profile holds.** A window takes the sizes asked for
  where it holds them, else the largest smaller ones it holds (Eye
  Tracking's, head tracking's, touch's). A profile holds where every
  control and tile meets its floor in both directions, every width test
  that chose the arrangement at touch's gap still passes at the
  profile's own, wider gap, so no column is narrower than its words
  (`HomeLayout.arrangementHoldsItsWords`, found by CodeRabbit's review
  of PR #69), the starter library fits without scrolling and nothing
  overlaps (`HomeLayout.holdsProfile`), and is taken only where it keeps
  everything touch's sizes have there: the arrangement and columns,
  typing, and every word of the message and of Settings' name
  (`ProfileChoice.keepsEverything`). With Eye Tracking's asked for,
  measured: every phone tested takes touch's at every text size (head
  tracking's leave the starter library 84 to 635 points short, Eye
  Tracking's 304 to 871); every
  iPad in portrait and the 13-inch iPad in landscape take Eye Tracking's
  at every text size, except the iPad mini in portrait with Bold Text,
  which takes head tracking's; the 11-inch iPad in landscape takes head
  tracking's to AX3 and touch's at AX5; the iPad mini in landscape takes
  touch's (head tracking's are 30 to 58 points short). The full table is in
  the work file and pinned in `ProfileChoiceTests`.
  *2026-11-17:* of the windows added to the table (*The layout engine*,
  *Where the starter library fits*), the iPhone Air takes touch's (head
  tracking's leave the starter library 134 to 162 points short, Eye
  Tracking's 354); the 13-inch iPad Air in both orientations, and the
  820 by 1180 iPad and the iPad mini (A20 Pro) in portrait, take Eye
  Tracking's at every text size, the iPad mini (A20 Pro) with Bold Text
  too (its window, 12 points wider, leaves five columns of 132.8
  points); the 820 by 1180 iPad in landscape takes touch's through AX3
  and head tracking's at AX5 (head tracking's hold at every size but
  leave no room for typing until touch's leave none either, as on the
  zoomed 13-inch iPad in landscape); and the iPad mini (A20 Pro) in
  landscape takes touch's (head tracking's are 18 to 46 points short).
- **The arrangement is touch's.** Whether Home is regular or compact,
  how the categories sit and the grid's columns are chosen at touch's
  gap, so every profile in a window has the same arrangement and only
  sizes and gaps differ (`ProfileChoiceTests.noControlChangesPlaceBetweenProfiles`).
- **When the sizes change.** As Settings closes. Home and Settings read
  the sizes asked for when Settings last closed, so an answer chosen in
  Family Setup moves nothing under the person while Settings is open,
  whose places come from Home's frames (*Settings' first row, placed
  from Home's frames*).
- **Back to Talking keeps touch's frame** in every profile. With each
  profile's own, a look resting on it as Settings closed onto other
  sizes met Type, and on windows 1352 to 1416 points wide, by nearest
  centre, Get Attention or Again (measured; *Changed during the build*
  in the work file). With touch's, every point of it is nearest Phrases,
  by centre and by edge, on every Home it can close onto; it need not
  lie inside a larger profile's Phrases, which on compact widths starts
  a few points further in. So under a larger profile the way back is
  smaller than that profile's floors, an exception to invariant 1's
  larger floors: measured across the swept iPad windows, it is never
  under 44 points and as small as 126.4 points wide and 64 tall, where
  Eye Tracking's floors are 109 and 89 and head tracking's 88 and 72
  (`ProfileChoiceTests.backToTalkingUnderALargerProfileIsTouchsAsRecorded`;
  found by the independent review of PR #69). #69 recorded that
  switching on would also accept this; the owner's card did not ask it,
  so it was asked of the owner when the sizes were switched on, with
  keeping touch's frame recommended and built. *Accepted by the owner,
  2026-10-30:* asked "Keep Settings' Back to Talking at today's size
  when Home's buttons grow?", the owner chose "Keep it at today's
  size". The switch had gone first, as one line to undo, and the
  answer came before any build with the larger sizes went to App
  Review or an external TestFlight group.
- **A fold or a camera across Home keeps touch's sizes** (*iPhone
  Duo*), because no fold check has measured larger ones.
- **What iOS reports only suggests.** Set Up Step by Step's first step
  says "Switch Control is on, so Switch Control may be one of the
  answers" where SwiftUI's `accessibilitySwitchControlEnabled` is on,
  else "VoiceOver is on, so Touch may be one of the answers" where
  `accessibilityVoiceOverEnabled` is (`ProfileChoice.suggestion`). It
  never chooses or changes an answer, and the words depend on the flags
  alone, so nothing moves as an answer is chosen (*Accessibility API
  coverage*, *Assistive-technology flags only suggest*).
- **Dwell safety, measured.** Chains of held activations on each larger
  profile's frames, browsing and typing, by nearest centre and nearest
  edge, meet nothing touch's frames do not; Settings over a larger Home
  closes nothing and saves nothing under a held look; and in every
  window swept where a larger profile holds, Yes and No border no more
  of the message than touch's worst case pinned in the engine's tests
  (68% by centre and 62% by edge on regular widths, 97% and 89% on
  compact ones), a bound, not a window-by-window comparison: at head
  tracking's sizes the share is up to about a point more than touch's
  in the same window (0.8 by centre, 1.2 by edge, in 154 of 396
  windows), and at Eye Tracking's never more. That hazard is
  not removed (*Home's slot plan*, *Open hazard, not accepted: Yes and
  No border the message*), and neither are two others the chain tests
  allow at every profile as at touch's: the top of Stop's well nearest
  Again (*Get Attention and Stop on Home*, *Open: the top of Stop's
  well is nearest Again*) and, by centre, dimmed phrases bordering
  Clear and Put Back (*Typing on Home*, *Open: by centre, dimmed
  phrases border Clear and Put Back*). So no build with the larger
  sizes goes to App Review or to an external TestFlight group until each
  of the three is gone or the owner has accepted it (docs/ROADMAP.md,
  R0's *Release gate*); an answer that does not accept one leaves it
  to be removed by placement first.
- **The fallback, the owner's choice.** Taking smaller sizes where a
  window cannot hold the larger ones keeps every place and every floor
  of the sizes taken, but it changes *Layouts from the space
  available*, which said the arrangement changes there, never the
  floor, and it reads invariant 11's floor as the floor of the sizes a
  window takes: on every phone, and on the iPad mini in landscape, a
  gaze, head or switch answer gets touch's 44-point targets. Asked what
  Home does there, the owner chose the largest sizes that fit
  (2026-10-30), over scrolling at the sizes asked for (invariant 11
  rules it out for the starter library) and fewer tiles to a screen
  (an arrangement of its own, which Wave 3 item 9 may still bring).
  The card said the phrases never scroll; at touch's sizes they still
  do on phones smaller than the Pro Max at AX5, on a 375×667 phone and
  320-point windows at every size, and on other windows
  (docs/HANDOFF.md, *Known gaps*). That stays an invariant 11 gap for
  R0's item 3, not part of what the owner accepted, and the owner was
  told.
- **Held until the owner answers.** *Until 2026-10-30.* Codex's review
  of PR #69 found that the fallback was an exception to invariant 11's
  floors that only the owner could accept, so #69 built the sizes held:
  Home asked for touch's sizes for every answer, the first step said
  nothing about sizes, and only a UI test on test storage followed the
  answer.
- **Switched on by the owner.** The owner chose the largest sizes that
  fit on 2026-10-30, and the next pull request switched them on
  ([`log/2026-10-30-sizes-switched-on.md`](log/2026-10-30-sizes-switched-on.md)):
  `ProfileChoice.followsTheAnswer`
  is on, so Home asks for the sizes the answer asks for
  (`ProfileChoice.requestedForHome`), the first step says what the
  answers do, AGENTS.md (invariant 11) says that the floor a window
  must not go below is the floor of the sizes it takes, and
  `HomeSizesTests` runs Apple's accessibility audit and reads the drawn
  words of Home's controls at the larger sizes, light and dark, at the
  default and the largest text size. The switch stays, as the line a
  build changes to go out without the larger sizes, with only a UI
  test on test storage following the answer
  (`--home-profile=from-answer`); holding them again also reverses the
  pin in `ProfileChoiceTests` and points `HomeSizesTests` back to
  `--home-profile=from-answer`. The three open dwell hazards (above)
  hold a build with the larger sizes back from App Review and external
  testers, not the switch. Back to Talking's frame no longer does: the
  owner kept touch's (*Back to Talking keeps touch's frame*).

*Before:* Home had touch's sizes in every window and nothing read the
answer; `HomeLayout.Profile` had only touch's floors, and a larger
profile's own Back to Talking was never measured. From #69 until the
owner chose the fallback the sizes were built and held, touch's for
everyone.

## The late-stage profile

*2026-11-01. Default, Wave 3 item 9: the owner left these choices to the
project. The late stage's floors and the 4-degree growth are proposals,
measured, that the owner can overrule, as docs/ROADMAP.md asked.
Reversible if the owner objects.* The map's Yes/No mode and rest board
(*Accessibility API coverage*, *Late-stage boards are a profile, not new
screens*) are one profile of the layout engine and one choice in Set Up
Step by Step. The work file is
[`work/late-stage-profile.md`](work/late-stage-profile.md).

- **The rest board.** A family can choose one everyday category in Set
  Up Step by Step's second step, "Which phrases does Home show?"
  (`SetupRecord.restBoardCategory`). Home then shows only that
  category's phrases, and Emergency's while Emergency is chosen, and
  dims the other categories in their places: disabled
  standard buttons, drawn as categories are while typing. Nothing on
  Home chooses or leaves the board, and Every Category gives back Home
  as it was. A choice the library no longer has as an everyday category
  (a library made again has new categories) shows as every category
  (`RestBoard`). The choice shows when Settings closes, as sizes do:
  Home and Settings share one request, read from the setup record and
  the library as Settings closes (`ProfileChoice.Request`), so nothing
  moves under Settings while it is open.
- **A step, not a Family Setup row.** Family Setup's rows are where a
  held look arrives from Settings' first screen, and every new row there
  is a new place for it to land. A held look arrives at the step on the
  first step's Next, in the bar every step shares, or on the standard
  Back button, above the step's words. The choices only select
  (invariant 10), each is saved the moment it is chosen, and the
  summary says which phrases Home shows. The family's category names
  are shown as written, never translated.
- **Where the second step's choices start.** A look resting anywhere on
  Next as the step appears meets Next again: every choice keeps every
  point of Next nearer Next than itself, by nearest centre and by
  nearest edge, with 8 points to spare (`SetupChoicesPlace`, from Next's
  frame at the screen's foot, `SettingsScreenFrames.foot`). Each choice
  follows the heading and words, or the choice before it, where it
  holds there. From the first that does not, the rest start together
  just below the bar, at the first top where every one of them holds,
  and the family scrolls to them past a gap where a choice would meet
  the look. On an iPad at the default size every choice follows the
  words. On a phone none can sit just above the bar, because a
  full-width Next's top corners are nearer a choice's centre there than
  Next's own: on the iPhone 17 at the default size, Every Category and
  the first category stay under the words and the other three start
  below the bar. Across the 630 swept windows the first screenful shows
  at least one choice on 100 of the 140 phone-height windows at the
  default size, and on every window from 1,000 points tall; at AX3 and
  AX5 on a phone the words alone fill it. Putting every choice below
  the bar wherever the whole column cannot stay under the words, as
  this pull request first did after the review, showed none on any
  phone-height window, so Every Category, the choice that keeps Home as
  it is, needed a scroll everywhere a phone is used; an independent
  review found it. The step is a surface of the chain engine
  (`SettingsChains`), read in the app on CI's iPad and iPhone by
  `SettingsOnHomeTests` and modelled across 630 windows
  (`SettingsChainsTests.SweptFamilySetup`), and no chain through it
  saves a choice. With the choices right under the words, as the step
  was first built, a held look that chose Next and stayed on Next's top
  edge met a choice above the bar or under it, and saved it, on 203 of
  the 630 windows (53 at the default text size, 99 at AX3, 51 at AX5);
  Codex's review of pull request #74 found the step unscored. The steps
  after it are followed from 2026-12-07 (*The later setup steps,
  reached with a held look*).
- **After the check-in, clear of the card's place too** (pull request
  #103, 2026-11-12). Once the check-in card is answered with Not Now or
  Stop Asking and Set Up Step by Step is chosen in the same visit, a
  held look can arrive at this step still over where the card's rows
  were: it rested there over the words that keep the card's place, met
  Set Up Step by Step, then the first step's Next, since that step's
  answers start below the place (*The first step's own rows*). That
  place can lie past Next's foot, over the sound line, where the choices
  the family scrolls to wait under the bar. So on that way in, each
  choice also keeps every point of the card's three rows, from Go
  Through Setup Again's top to Stop Asking's foot, nearer Next than
  itself, by the same two measures and margin
  (`SetupChoicesPlace.arrivals(from:checkInRows:)`); every other way in
  is placed as before. The first step's Next opens this step from the
  same control the steps were opened with
  (`SettingsRoute.advance(_:from:entry:)`), and the route has no default
  entry, so no step can be opened as if from Set Up Step by Step by
  leaving it out: until Codex's and CodeRabbit's reviews of the same
  pull request found it, Next did that, and this placement never ran in the app. CI's UI run found the hazard on the iPhone 17 at
  the default size and the 13-inch iPad at AX5: a look at Not Now's
  lower corner or Stop Asking's centre, partly or wholly under the sound
  line, chose a category the step had placed under the bar (848 and
  1,346 points down). The unit model did not, since it drew no second
  step on CI's windows; it now does, and finds the same chains with the
  choices placed from Next alone
  (`SettingsChainsTests.theSecondStepLaidOutAsBeforeWouldSaveAChoice`).
  The cost, on that one way in: on the phone the three choices below the
  bar start 1,073 points down rather than 846, and on the iPad at AX5
  the third choice leaves the first screenful, so two show above the bar
  rather than three, with the rest from 1,546 rather than 953 and 1,344.
  Whether a pointer can rest on a control drawn under the sound line,
  as the chains assume, is a device check.
- **The late stage's floors** (`HomeLayout.Profile.lateStage`), held at
  163 points per inch (*Layouts from the space available*), angles at
  46 cm:

  | Profile | Phrase tiles | Yes, No, Emergency, Again, Get Attention | Phrases and Type | Categories, Stop, Settings | Gap | The safety row grows toward |
  |---|---|---|---|---|---|---|
  | Eye Tracking | 136 (2.6°) | 109 (2.1°) | 109 (2.1°) | 89 (1.7°) | 15 | 109, as touch's sizes grow |
  | The late stage | 136 (2.6°) | **136 (2.6°)** | 109 (2.1°) | 89 (1.7°) | 15 | **206 (4.0°)**, on the rest board |

  The tiles, categories and gap are Eye Tracking's, so the late stage
  asks for no smaller target anywhere. The safety row is never smaller
  than a phrase tile, the reference app's 136-point gaze tile. Phrases
  and Type only change what Home shows, so they keep Eye Tracking's 109
  and the room goes to the controls the roadmap names. The 4 degrees
  come from a study of gaze pointing on a phone ("Stretch Gaze Targets
  Out", CHI 2025, https://doi.org/10.1145/3706598.3713092; 24 people, an
  iPhone X's front camera, 25 to 49 cm away): "targets with a visual
  angle of 4° serve as an optimal 'sweet spot' across all screen regions
  and face-to-screen distances", with gaze less accurate up and down
  than across, so the safety row grows in height. No one with ALS, and
  no one using Apple's Eye Tracking, took part, so the floors stay
  proposals until the device checks (docs/ROADMAP.md, *The quality
  bar*, Q11 and Q13).
- **Asked for only with a board.** A rest board asks for the late
  stage's sizes whatever the first step's answers; without one the
  answers decide as before (*Sizes that follow how the screen is
  reached*), and no answer still asks for Eye Tracking's, the largest
  an answer asks for. A window takes the largest sizes it holds: the
  late stage's, Eye Tracking's, head tracking's, touch's last, each
  with the board's phrase area.
- **What grows.** On the board every place stays: the same arrangement,
  categories and grid columns, every control in its region, row and
  column (invariant 8). The grid leaves room for the board's phrases or
  Emergency's, whichever has more, instead of the starter library's
  largest category. Every size but the safety row's, and every frame
  above it, are those of the same window and profile with every
  category; then each row of the safety row grows on toward 206 points,
  out of what is left once the board fits at the tile floor, only while
  the board's tiles stay at least as tall as it, then together with
  them. It never grows into the keyboard's room, so typing is offered
  wherever it is without the board, and Phrases and Type keep their
  frames, so Settings' Back to Talking, touch's frame with every
  category, still lies over Phrases. It is smaller than the late
  stage's floors, as it is than Eye Tracking's: the owner's answer of
  2026-10-30 keeps it at today's size whenever Home's buttons grow
  (*Sizes that follow how the screen is reached*, *Back to Talking
  keeps touch's frame*).
- **Where the board's sizes hold**, measured with the boards the
  starter library makes, of six phrases (Conversation, Feelings) and of
  eight (Basics, Needs), each with its Emergency's six
  (`LateStageProfileTests.boardTable` and `boardTableForEight`; the
  sizes are in the work file): every iPad in portrait but the
  iPad mini, and the 13-inch iPad in landscape, take the late stage's at
  every text size; the iPad mini in portrait Eye Tracking's (its
  130-point columns hold 109-point controls, not 136), head tracking's
  with Bold Text; the 11-inch iPad in landscape head tracking's to AX3
  and touch's at AX5; the zoomed 13-inch iPad in landscape touch's but
  at AX3, head tracking's; the iPad mini in landscape touch's; phones
  touch's, except the iPhone 17 Pro Max with a board of six, whose two
  rows hold head tracking's. Both boards take the same sizes on every
  iPad window in the table, whose four columns hold six or eight
  phrases in two rows; on a
  phone's three columns a board of eight keeps every category's three
  rows, so the Pro Max takes touch's with it. A resized iPad window
  narrow enough for three columns (600 to 672 points wide, to 720 with
  Bold Text) can take different sizes with the two boards: the sweeps
  over every window run both. Three consequences: where
  the board has as many rows as every category (four columns, and a
  board of eight on a phone), the safety row's growth comes out of the
  tiles (the 13-inch iPad in portrait: Yes and No 206 points, tiles 302
  tall where they were 350; the iPhone 17 with Basics: both 92, where
  the tiles were 111); on the Pro Max with a board of six the tiles are
  head tracking's 110 points where touch's with every category were
  138, while every other target grows; and where every category's
  phrases scroll on a phone, a board of eight scrolls as they do and
  nothing grows, while a board of six, a row shorter, stops the
  scrolling in some of those windows (the 375 by 667 window to AX1, the
  iPhone 17 and 16e at AX5 with Bold Text off, the iPhone 17 at AX3 with
  Bold Text) and not in others (the 375 by 667 window at AX3 and AX5,
  the zoomed 320-point window, AX5 with Bold Text). The owner can cap the growth, or keep touch's on the Pro Max,
  instead.
  *2026-11-17:* of the windows added to the table (*The layout engine*,
  *Where the starter library fits*), the 13-inch iPad Air in both
  orientations and the 820 by 1180 iPad in portrait take the late
  stage's at every text size; the iPad mini (A20 Pro) in portrait Eye
  Tracking's, with Bold Text too; the 820 by 1180 iPad in landscape
  touch's through AX3 and head tracking's at AX5; and the iPad mini (A20
  Pro) in landscape and the iPhone Air touch's (on the iPhone Air, head
  tracking's leave a board of six 12 points short at the default size
  and 40 at AX5). Both boards take the same sizes on each.
- **A fold or a camera across Home** shows the board in every
  category's frames at touch's sizes, because no fold check has
  measured the board's (*iPhone Duo*).
- **Dwell safety, measured.** Chains of held activations on the board's
  frames, browsing and typing, by nearest centre and nearest edge, at
  every profile each board takes, of six phrases and of eight, meet
  nothing touch's frames with every category do not; Back to Talking
  meets only Phrases on every Home it can close onto, with or without
  either board; Settings over either board's Home, the second step
  included, closes nothing and saves nothing under a held look; and Yes
  and No border no more of the message than in the same window and profile
  with every category, and no more than the shares pinned in the
  engine's tests (*Sizes that follow how the screen is reached*,
  *Dwell safety, measured*) wherever the window is at least 744 points
  tall. The three open hazards that hold back a build with the larger
  sizes hold back the board's too (docs/ROADMAP.md, R0's *Release
  gate*).
- **The controls' frames follow the library, on the board only.** The
  grid's room is the board's or Emergency's count, read when Settings
  closes and kept until it closes again. Without the board nothing
  follows the library.

*Before:* Home had no late-stage profile, Yes and No were at most Eye
Tracking's 109-point floor, the map's Yes/No mode and rest board rows
said *add*, and Set Up Step by Step had five steps.

## Items 8 and 9 come before the first App Review build

*Owner, 2026-10-30.* Wave 3 items 8 and 9, R1's sizes that follow how
the screen is reached and the late-stage profile, are built now, and
the first build sent to App Review carries them. The owner wants the
app complete, and ready in every way, before it is submitted for review
(the owner's message of 2026-10-30, answering whether to start them
early). docs/ROADMAP.md no longer holds them until R0's first build has
gone to App Review, and stage profiles are no longer left out of R0.

*Before:* both waited until R0's first build had passed its *Release
gate* and gone to App Review, so that build carried no stage profile,
because R0 left stage profiles out on purpose and starting them sooner
would move an R1 item ahead of its release, which was the owner's call.

## Every release passes the quality bar

*Owner, 2026-10-30: the bar, and that no build goes to App Review until
it passes. Default, adopted 2026-10-30: its gates, their numbers and who
checks each; the owner can change any of them. Owner, 2026-11-01: how
long the owner lives with each TestFlight build (Q9).* Every gate of
docs/ROADMAP.md, *The quality bar*, passes before a build goes to App
Review, each with a `docs/log/` record of what passed, on what and
when, and the last gate is the owner's own yes
to "would I recommend this to someone?". The bar adds to R0's *Release
gate* and holds for every release after it.

The owner set the standard in two messages on 2026-10-30: the app must
be complete, and feel ready, before it is ever submitted for review;
and the owner will not put their name on something they would not
recommend to someone, which today they would not. "Designed rather than
assembled" is the phrase the owner took up for what is missing.

- **Gates, not impressions.** "Feels ready" cannot be checked, so each
  gate says what passes and who checks it: CI, a thread, the owner on
  their own devices, or the TestFlight testers. Simulator evidence never
  passes a gate the owner or the testers check, a wider rule than
  AGENTS.md, *Workflow rules*, which names gaze comfort, sound and Snap
  to Item. An exception the owner accepts is recorded here, covers only
  what it names, and never sets aside an invariant beyond what that
  invariant itself allows. The owner's eye (Q21) and answer (Q29) stay
  gates of their own: the rest exist to earn them.
- **The numbers and where they come from.** Apple's: no main-thread
  work over 100 ms for an activation and no hang from 250 ms (Q5,
  "Improving app responsiveness" and "Understanding hangs in your
  app"), half a second for a response with no other feedback (Q6,
  Apple's WWDC23 session on hangs, taken as the median of ten
  activations), and a first frame within 400 ms (Q7, the goal Apple's
  WWDC19 session "Optimizing App Launch" sets; Apple's documentation
  gives no limit, and the HIG says people sometimes "don't want to wait
  more than a couple of seconds"). The project's defaults, each the
  smallest amount that tests what its gate names: no release's median,
  for either voice, more than 50 ms slower than the last (Q6, about
  what a frame-by-frame reading can tell apart), eight hours with the
  screen on (Q8, a day kept open), two hours per input method on the
  iPad and half an hour on the iPhone (Q11, long enough for tiredness
  and drift), fewer than 1 in 20 meant activations missing at the
  floors (Q13), three first-time people (Q25). The TestFlight weeks
  (Q9) are the owner's answer of 2026-11-01. A gate that records a
  number keeps it as the next release's baseline, so no release gets
  slower or costlier unnoticed.
- **Before the pilot.** Every gate passes before the external pilot
  except those that need the pilot or the final build (Q5's crash and
  hang reports through the whole TestFlight period, Q9's last seven
  days, the testers' sessions in Q11 and Q13, Q27, the pilot itself,
  Q28 and Q29), so the people who test it, a person living with ALS
  among them, are given a build that already passed everything they
  are not needed for.
- **The build that is submitted** is the one the owner (Q9) and the
  pilot (Q27) have used for its last seven days. A build changed after
  the pilot's reports goes back to both, and the gates its changes
  touch run again.
- **Later releases** run again every gate their changes touch, and
  always Q9, Q21 and Q29; a gate carried over names the release it last
  passed in. The bar then costs what a change touches, not a full rerun.
- **An urgent fix is the owner's call.** A fix for a fault that stops
  someone communicating (a phrase that does not speak, Emergency out of
  reach, a crash) passes the whole bar like any release, unless the
  owner, when one is needed, decides that this fix goes to App Review
  sooner. There is no standing exception: docs/ROADMAP.md,
  docs/HANDOFF.md, docs/APP-STORE.md and docs/SDLC.md say the whole bar
  holds, and point here for the owner's call on one fix. No call skips
  CI, since a pull request merges only on green CI (AGENTS.md, *Build
  and test*), or AGENTS.md's invariants. Recommended for that moment,
  beyond those: the gates the fix touches and the owner's check of the
  fix on a device, and the whole bar at the next release, because
  holding such a fix for weeks of TestFlight would leave people without
  a voice, the harm the bar exists to prevent.
- **What it collects and what it adds.** Already open, now gating every
  release: the open dwell hazards (Q2), Settings' floors under a larger
  profile (Q3), the device-check table (Q4 and Q12 to Q14), R0 item 9's
  screens (Q15) and R0 item 11's pilot (Q27). New: speed and launch, a
  whole day with the screen on, long sessions per input method, Apple's
  design guidelines screen by screen, system components measured,
  nothing tuned by eye, first-time people, a comparison with the AAC
  apps families use today, and the owner's answer.

**TestFlight time (Q9), the owner's answer.** R0 item 11 already
sends TestFlight builds to the owner and then to the pilot. On
2026-11-01 the owner chose the recommendation: two weeks of daily use of
the internal build before the pilot, and seven days on the exact build
before App Review. TestFlight is where problems should be found
(docs/SDLC.md, *Deploy*); Apple asks developers to "continue
distributing builds until all issues are resolved before you submit
your app for review"; and the owner is the first person who will notice
what feels wrong.

*Before (2026-10-30 to 2026-11-01):* the TestFlight time was a row of
*Waiting on the owner*, and Q9 stood as recommended until the owner
answered.

*Before:* R0's *Release gate* listed what R0 must build and check;
nothing said how fast the app must be, how long it must hold up in use,
how a screen is judged designed, or that the owner's own answer comes
last.

## The queued dwell checks run before sound

*Default, adopted 2026-11-04, from the owner's standing rules as given
for pull request #79.* The real-device checks already queued (the three
dwell hazards, the floors on a device, and Dwell and Eye Tracking on
hardware) are the first procedures the owner runs (docs/DEVICE-CHECKS.md,
*The order*), although Q4 of docs/ROADMAP.md, *The quality bar*, a
default of 2026-10-30, puts sound first. Those checks decide open design
questions (Q2, Q12 and Q13) that later work builds on. No pass or fail
changes: Q4 still passes only once every sound check (S1 to S6) has
passed. To run sound first instead, swap the sessions in *The order*;
nothing else moves.

## Check-ins come every three months

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

Three calendar months after setup was last answered (or after the first
launch), Family Setup shows a passive card asking whether anything has
changed, with Go Through Setup Again, Not Now (30 days) and Stop Asking
(until the access question is answered again). It never appears on Home
and is never a pop-up (`CheckInPolicy`). *2026-10-30:* Go Through Setup
Again answers it as it opens the first step, with the answers as they
are (`CheckInPolicy.wentThroughAgain`; *The first step's own rows*). Once it is answered on screen,
passive words take its place at the card's own size until Family Setup
closes (`CheckInPolicy.afterword`), so the rows below never move up under
the button just chosen (invariant 10). *2026-11-12:* its three
buttons are full-width rows, one under another, like every other
Settings row. Side by side, Not Now and Stop Asking each had about 111
points for their words at the largest text size on CI's iPhone 17, and
broke mid-word ("Asking" is about 170 points wide there; AGENTS.md,
"Words never break"). Tests make a check-in due with `--check-in-due`
(debug builds on test storage only; `CheckInPolicy.makeDue`). These
times use `Date` and
`Calendar`, an exception to "Time is `ContinuousClock`": they must survive
relaunches and restarts, which `ContinuousClock` does not, and a clock
set backwards only delays a card.

## The privacy policy ships inside the app

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

Guideline 5.1.1(i) requires a link to the policy inside the app "in an
easily accessible manner"; it does not say how the link opens (checked
2026-10-21). Brickson goes further: project.yml copies `site/privacy`
into the app, and Family Setup's Privacy Policy screen shows that page's
own words natively (`PrivacyPolicyDocument` reads its `<main>`), so the
copy in the app can never differ from the web page, reads at the
person's text size, and needs no network. Open the Web Version shows the
live page in an in-app `SFSafariViewController` sheet, which 5.1.1(vii)
says must be visibly presented. A test fails if any text of the page
does not reach the screen, for example if the page gains an element the
parser does not read.

## The website's accessibility page and the policy's trim

*2026-10-23. Default, adopted 2026-10-23: the owner left these choices to
the project. Reversible if the owner objects.*

**The accessibility page.** `site/accessibility/index.html` is the
Accessibility URL for the App Store product page (APP-STORE.md, section
4), linked from every page of the website. It describes only what
docs/ACCESSIBILITY.md marks *In place*, each with how it was checked, in
plain words for families. It never says "works with" for something not
checked on a real device, says plainly at the top that no controlled check has
been done on a real device (recording the informal handheld Eye Tracking
observation of 2026-10-25 with its limits),
names no planned feature, and lists the known limits a family would meet
(from docs/HANDOFF.md, *Known gaps*). When a device check is done, the
page names the device and the date. Why: Apple's labels cover only some
input methods, and a family choosing an AAC app for Eye Tracking or
Switch Control has nothing else to go on; a page that claims more than
was checked could leave someone with an app that fails them.

**The policy's trim.** The sections for recorded phrases, caregiver
alerts and Siri and Shortcuts were deleted, because R0, the first
release, ships none of them (docs/ROADMAP.md, *Left out of R0 on
purpose*), and a policy describing features the app does not have is not
true of the build. Their words are kept in
`docs/log/2026-10-23-accessibility-page-and-privacy-trim.md` for the pull
request that ships one. "Brickson works with Apple's accessibility
features" became "If you use Apple's accessibility features … iOS runs
them": a privacy policy has no need to claim what nobody has checked on a
device, and the accessibility page says what is checked. The policy's
sentences about R0 features not built yet (editing, exported backups;
typing's kept message landed 2026-10-24) stay: each is built or deleted
before release (APP-STORE.md, section 3). The in-app copy is the same
file (*The privacy policy ships inside the app*), so it changed with the
page.

## Automatic keeps the person's Personal Voice

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects. Personal Voice foundation,
from the research of 2026-10-15 (onboarding-and-settings.md, 3.2a).*

A device can hold several Personal Voices, and Apple does not document
the order the system lists them in. Automatic used to take the first one
listed, so a second voice (made by someone else, or restored from
another device) could change a person's voice between two launches,
without anyone choosing it. A voice is part of who someone is.

So once Automatic speaks in a Personal Voice, `SpeechService` keeps that
voice's identifier under the settings key `automaticPersonalVoiceID`, and
Automatic uses it for as long as the system lists it
(`VoiceSelection.select`, `automaticPersonalVoiceID`). Only a Personal
Voice is kept: a system voice never outranks the person's own. The kept
voice is written only when the voice list is read, never cleared while
access is off (so the same voice comes back with access), and replaced
only when it is gone and another Personal Voice is listed. A voice the
person chose still comes first. The Voice screen shows what Automatic
uses (`SpeechService.automaticVoice`); a passive line when it changes is
the Voice screen's to add. Whether identifiers stay the same across a
relaunch, a restore and Share Across Devices is device check D5.

## A Personal Voice is used only while it is allowed

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects. Personal Voice foundation,
from the research of 2026-10-15 (onboarding-and-settings.md, 3.2b).*

Apple makes personal voices available only while the app is allowed to
use them (`AVSpeechSynthesisVoice.Traits.isPersonalVoice`), and one
report on Apple's developer forums, from a Mac, says asking for one
without permission gives no speech at all. A list read before access was
turned off can still show the voice. So no Personal Voice is a candidate
for a phrase, a voice sample or Automatic unless the status read last is
"allowed" (`VoiceSelection.usableVoices`), and the voice list Settings
shows (`SpeechService.availableVoices`) leaves it out; the phrase speaks
in the next voice instead, and the person's choice is kept, so it comes
back with access. What the system really does with a turned-off voice
(silence, a finish, or another voice) is device check D4.

Voice Settings says so in those words: while access is off, a chosen
Personal Voice is never called gone from the device. The note above the
list then says the chosen voice can't be used now and comes back when
Personal Voice is turned on, and a Personal Voice that leaves the list
while the screen is open says it can't be used while Personal Voice is
turned off (`VoiceList.missingVoiceNote`, `VoiceList.goneVoiceNote`;
2026-10-22).

## The voice list never holds up launch

*2026-11-01. The project's choice, made by the thread "Fix the iPad
first-launch CI flake" at the coordinator's direction. Reversible if the
owner objects.*

Brickson reads the system's list of voices to know which voice to speak
in. Until 2026-11-01 it read the list on the main thread while it
started, before Home's first frame. On CI simulators that had just
started, the system's voice service took 12 to 54 seconds to answer that
first request, and in every failed first UI test more than 60: the app
showed only its launch screen until it answered, XCTest gave up waiting
for it, and the test failed (docs/log/2026-11-01-voice-list-off-launch.md).
For a person, that is an app that does not open when they need to speak.
So:

- **The list is read away from the main thread** and handed back on it
  (`SystemVoiceCatalog`, on a queue of its own since 2026-12-20, below),
  and nothing waits for it: Home draws at once.
- **While the list is being read, a phrase goes to the synthesizer at
  once, in the system's default voice:** before the first list arrives,
  and while a later read is out (after the app comes back to the front,
  the system's voices change, Personal Voice is answered or media
  services reset).
  Before the first list there is no voice to ask for; and asking the
  system for a voice by its identifier, as each phrase does to check its
  voice still loads and the synthesizer does again, would wait for the
  same service, on the main thread, at the moment the person chose a
  phrase. A later read normally answers in under a tenth of a second,
  so this matters only when the service is slow, which is when waiting
  would hurt most. The chosen voice, or the person's Personal Voice,
  speaks from the first phrase after the list arrives. Brickson waits
  for nothing before handing a phrase to the synthesizer (invariant 2);
  whether the synthesizer itself then waits for a slow voice service is
  not measured (docs/log/2026-11-01-voice-list-off-launch.md, *Not
  verified*).
- **One read at a time.** The system's read holds the thread it runs on
  until the service answers, so a request while one is out is remembered
  and read as soon as that one answers, however many came meanwhile
  (`SpeechService.refreshVoices()`). Each list is used as it arrives,
  filtered by the Personal Voice permission as it is then, and a change
  to the permission applies to the list already held at once, so a
  Personal Voice whose access was just turned off is never asked for
  while the new list is coming (*A Personal Voice is used only while it
  is allowed*).

The cost: someone who chose a voice, or has a Personal Voice, can hear
the system's voice for a phrase spoken while a list is being read.
Meanwhile Voice Settings' "Speaking with" line still names the voice
from the list held, and a voice row's Hear plays its sample in the
system's voice too, though the row names another (found by
CodeRabbit's review of PR #73). Looking that voice up for the sample
instead could freeze the app on a slow service, Get Attention in
Settings included; dimming every Hear while a read is out would flash
them each time the app comes back to the front, when a read starts. A
sample that waits for its own voice, or a line saying the voice list is
being read, is a Voice Settings follow-up. On CI's simulators the list
arrived in under a tenth of a second once the service had answered
once; on a device, and on one that has just restarted, it is not
measured (docs/HANDOFF.md, *Checks that need a real device*).

Not chosen: keeping the read where it was and making CI wait longer for
the voice service before the first test. That would hide the wait from
the tests and leave it in front of people.

**Outside Swift concurrency's threads (2026-12-20; the project's
choice, reversible if the owner objects).** From 2026-11-01 the read
ran in a `@concurrent` function, on the pool of threads Swift
concurrency runs every task on, about one per core. Inside
`AVSpeechSynthesisVoice.speechVoices()`, iOS's speech framework fetches
the list on an executor of its own and blocks the thread that asked on
a semaphore until it answers, so the read held one of those threads,
and the framework logged "Potential Structural Swift Concurrency Issue:
unsafeForcedSync called from Swift Concurrent context" on every launch
in CI's app logs. Apple's Developer Technical Support says the message
"is not just noise": it warns that Swift's thread pool may run out, and
so deadlock. What to do about it, the same answer says, is "one of
those classic engineering trade-offs": leave it for Apple to resolve,
or take "heroic measures" to move the work out of the Swift async
function, and its author's "inclination is to just leave it to Apple".
A later answer in the thread says it is worth worrying about when the
backtrace leads to the app's own code, and noise when it shows only
system code
([Apple Developer Forums, thread 802423](https://developer.apple.com/forums/thread/802423)).
Brickson's backtrace leads to its own read, and moving the read here
takes one queue and a continuation, not heroic measures. Apple's
guidance for a blocking call is to run it on a Dispatch queue and bridge
it to the task with a continuation (WWDC22, "Visualize and optimize
Swift concurrency"). The list has no asynchronous API. So the
read runs on a serial Dispatch queue of the catalog's own, at
user-initiated priority, and resumes the waiting task through
`withCheckedContinuation` (*Apple's current frameworks first*). The
rest of this entry is unchanged: nothing waits for the list, one read
at a time, and the system voice while it is read.

Not chosen: a task executor of the app's own, which would still run the
read inside a task, the condition the framework's check reports, and
needs a thread of its own beneath it anyway; a `Thread` for each read,
which Apple's guidance does not name. This move is not shown to prevent
the four crashes at launch inside Apple's accessibility code that
docs/log/2026-12-20-idle-reset-and-launch-crashes.md describes: it ends
the app's own blocking call on Swift's threads, which the framework
warns about whether or not that call shares in the crashes
(docs/log/2026-12-20-voice-read-outside-swift-concurrency.md).

## Voice Settings keeps its places while it is open

*2026-10-22. Default: the owner left these choices to the project.
Reversible if the owner objects. From Codex's fourth review of PR #23.*

The voices can change while Voice Settings is open: a voice downloaded
or deleted, or Personal Voice turned on or off in the Settings app while
Brickson waits, which the speech engine reads again on return to the
front. Rebuilding the list live would move every Hear and Use pair below
the change under a resting pointer (AGENTS.md, invariant 10). So, for
one visit to the screen:

- Each voice row keeps the place it had when the screen opened
  (`VoiceList.keepingPlaces`). A voice that arrives goes after every row
  already shown and keeps that place for the rest of the visit, so
  voices arriving one at a time stay in the order they first appeared
  (`VoiceList.addingArrivals`). A voice that goes keeps its row: its
  name stays, the line under it says it is no longer on the device (or,
  for a Personal Voice whose access was turned off, that it can't be
  used while Personal Voice is off), and its buttons are hidden, so
  nothing is left to activate there. Every row lays out each version of
  that line (`VoiceList.secondLines`), so a voice leaving changes no
  row's height. Each row still shows whether it is chosen now. The next
  time the screen opens, the normal order (`VoiceList.rows`) decides
  again.
- The Personal Voice card keeps its tallest height at the text size
  and width it has now (`settingsKeepsItsTallestHeight()`), so words
  that get shorter pull nothing up, and a text size or width that comes
  back leaves no blank gap (2026-12-13, "The Library in Settings").
- "Speaking with …" keeps room for every voice on the device when the
  screen opened, and names only those. A voice that appears while it is
  open, such as a Personal Voice just allowed (iOS hides its name until
  then), is "a newly available voice" until the next visit
  (`VoiceList.speakingName`), so the line never grows.
- The missing-voice note above the list appears only when the chosen
  voice was already missing as the screen opened; a voice that goes later
  says so in its own row.

What this does not cover: words that get longer while the screen is open
still push what is below them down (the card going from ready to turned
off, at sizes where that wraps). Where every version is known, reserve
them all (`SettingsReservedParagraph`), as the Ask button does.

## Asking for Personal Voice from Voice Settings

*2026-10-22. Default: the owner left these choices to the project.
Reversible if the owner objects. From the research of 2026-10-15
(onboarding-and-settings.md, 2 and 3).*

Under `PersonalVoiceAskPolicy.fromSettings`, Voice Settings' Personal
Voice card offers **Ask to Use Personal Voice**, a standard button,
explained in the words above it: what Personal Voice is, to choose Allow
when iOS asks, and that iOS asks only once. The rules:

- **One question.** A second press while iOS still asks (a double tap, or
  a held look before the question covers the screen) asks nothing more
  (`SpeechService.isAskingForPersonalVoice`), and Settings holds its idle
  reset until the answer lands (`SettingsIdleHold.personalVoiceRequest`).
- **The answer moves nothing.** While the button shows, the card's words
  keep room for the words of every answer iOS can give
  (`PersonalVoiceGuidance.outcomesOfAsking()`). Once used, the button's
  place holds passive words ("Answered. …") until the screen closes, laid
  out at the same size, so no control takes its frame.
- **No new button on the visit that asked.** Whatever the answer, the
  card adds no control until the screen opens again
  (`PersonalVoiceGuidance.make`, `askedOnThisVisit`). A refusal shows the
  written path, and Open Personal Voice Settings is back on the next
  visit. A button that leaves Brickson must not appear beside the spot
  just activated; with iOS's question in between, where a dwell user's
  look rests after answering is the question's own button, which only
  chain scoring can follow (docs/HANDOFF.md, *Known gaps*, "Chains of
  activations through Settings' screens").

The app's policy is still `.atLaunch`, so the button does not show to
people yet ("Personal Voice permission is asked at launch, for now").
Debug launches can ask for it: `--personal-voice=ask-from-settings` with
the device's own permission, for device check D1, and
`--personal-voice=stand-in-refuses` with a stand-in that refuses, so the
UI tests reach the button (`LaunchOptions`, `StandInPersonalVoice`). A
release build reads no launch arguments.

## Voice Settings, reached with a held look

*Default, adopted 2026-11-12 by the thread that built it: reversible if
the owner objects. It follows "The Library's question screens".*

Family Setup's Voice Settings row opens Voice Settings, whose controls
act on how Brickson speaks: a speed sets the speed from then on and
plays a sample, Hear plays a voice, Use changes it, and where the
Personal Voice card offers Open Personal Voice Settings, it leaves
Brickson for the Settings app. Under AssistiveTouch Dwell, head
tracking, Eye Tracking or Switch Control's auto-select the look is
still where the row was. On the frames CI drew on `main` (run
43180245909, at `3f92a8b`), a look held anywhere on the row met "70% of
normal speed" on the iPhone 17 at the default text size, by nearest
centre and by nearest edge, and on the 13-inch iPad in portrait by
nearest edge (`VoiceSettingsChainsTests.theScreenAsOnMainMeetsASpeed`),
so a stray dwell in Settings changed the person's voice speed (AGENTS.md,
invariant 10). So the screen is placed from the row:

- **Back to Family Setup** takes the row's frame as it showed when
  chosen: its frame in Family Setup's content less what Family Setup
  had scrolled (`SettingsLanding.voiceRow`, `SetupAnswersPlace.shown`),
  kept within what shows, as wide as the row and at least as tall. It
  only goes back, as the standard Back button does, and Family Setup
  keeps its scroll, so the look meets the Voice Settings row again and a
  repeated activation goes back and forth between two controls that
  only open screens.
- **Everything else follows as one block**, unchanged inside (the
  "Speaking with …" line, the Personal Voice card, Speed, the seven
  speeds, Voice and the voices), placed as a Library question's choices
  are, with no words between it and the way back (`LibraryQuestionPlace`,
  `LibraryQuestionLayout`): it starts where every point of the way back
  and the gap around the row is nearer the way back than a row at the
  block's top, by centre and by edge, with 8 points to spare. Above the
  way back the screen is empty, and nothing moves while it is open. The
  screen's words stay with the controls they explain.
- **The place follows the scroll**, as Go Through Setup Again's and the
  Library's questions' do (and as Set Up Step by Step's does not yet:
  *The first step's own rows*, *Where Go Through Setup Again showed,
  scrolled or not*). Placed from the content instead, with the row
  scrolled up to the top of what shows on the phone, the look would rest
  over Family Setup's navigation bar on Voice Settings, and a chain from
  the row meets Back to Talking, which closes Settings under the look
  (`VoiceSettingsChainsTests.placedFromTheContentAScrolledRowMeetsBackToTalking`).
- **A row that showed only in part.** Where only the row's top showed,
  above the foot of what shows, the way back is kept within what shows,
  but a look or a pointer can rest lower, where the rest of the row was
  (Snap to Item can pick the row's hidden centre). The modelled sweep
  found it on the phone at the largest text size, Family Setup scrolled
  so that the row's top just showed: the pointer at the row's centre was
  nearer the first speed than the way back. So the block starts clear of
  the whole row, not only of the way back, and the Library's questions
  take the same rule (`LibraryQuestionPlaceTests.aRowPastTheFootKeepsTheChoicesClearOfAllOfIt`).
  Keeping the way back within what shows needs the screen's frames,
  which `SettingsScreen` gives only to what it holds, so the screen's
  content reads them from inside it, as a Library question does; read
  outside it, as first written, they were always missing and the way
  back reached past the foot (found in review on pull request #105).
- **What it costs.** One more button on the screen for touch,
  VoiceOver, Voice Control and Full Keyboard Access. On a phone the
  speeds and voices start lower, at the largest text size below the
  first screenful, so a family scrolls further to reach them.
- **Scored by the one chain engine** (`SettingsChains`): Voice Settings
  is a screen of the Settings surface, with a kind of hazard of its own,
  a held look that acts on the voice (`actsOnTheVoice`), and an effect
  for leaving Brickson, which is a hazard (`leavesBrickson`). Modelled on
  CI's five windows at every scroll of Family Setup that shows the row,
  with and without the card's Ask button and with a stand-in for
  whatever control comes first (`VoiceSettingsChainsTests`), and on the
  frames the app draws on CI: where the row shows whole on Family
  Setup's first screenful, and from a scrolled Family Setup at the
  largest text size, with the row whole and, on the phone, with only
  its top showing (`SettingsOnHomeTests`). CI's run 43307160244, on
  `4729b20`, passed it on the iPad and the iPhone where the row showed
  whole; the arrival from a row that showed only in part was added
  after that run (`192f8db`). A look on the part of the row hidden under
  the navigation bar or past the screen's foot is left out; whether a
  dwell can rest there is unproven until docs/DEVICE-CHECKS.md, "B4.
  Held looks on rows the navigation bar covers", answers (*The Library's
  question screens*, whose rule for these looks the owner accepted on
  2026-12-19).
- **Not scored:** iOS's Personal Voice question, which shows only under
  `PersonalVoiceAskPolicy.fromSettings` ("Personal Voice permission is
  asked at launch, for now") and only on a device that supports Personal
  Voice, so where a look rests after answering it is part of device
  check D1 (docs/DEVICE-CHECKS.md); a look resting on the screen's own
  words (Speed and its sentence, Voice), just above controls that change
  the speed or the voice, as before. Step 3 of Set Up Step by Step shows
  the same content and is followed from 2026-12-07, where a look held on
  the second step's Next meets it (*The later setup steps, reached with
  a held look*).

## The later setup steps, reached with a held look

*Default for the chains, adopted 2026-12-07 by the thread that built
them: reversible if the owner objects. It follows "One chain engine for
dwell safety" and "Voice Settings, reached with a held look". The three
hazards it finds are open, not accepted: invariant 10's exceptions are
the owner's to accept, and this entry accepts none.*

Set Up Step by Step has six steps, and Next sits in the same place on
every one. Until now the chains followed the first two: a look held on
the second step's Next walked on into the voice, turning on what was
chosen, keeping Brickson open and the summary, whose Next reads Done
and returns to Family Setup, unscored. The chain engine now follows all
four, for each way the steps open (from Set Up Step by Step, from the
check-in card's Go Through Setup Again, and after the card was
answered), on modelled frames (`LaterSetupStepsChainsTests`) and on the
frames the app draws on CI's iPad and iPhone (`SettingsOnHomeTests`),
with Eye Tracking alone and Head Tracking alone chosen too, since the
step that turns on what was chosen shows only the ways chosen. On CI's
run 47797760510, at `5be1c1d`, a held look meets three hazards, each
through the bar:

- **The voice under Next** (`theVoiceUnderNext`). A look held on the
  second step's Next meets the voice step's content, which is Voice
  Settings' own (`VoiceContent`): a speed, which sets how Brickson
  speaks from then on and plays a sample, or Hear or Use on a voice. On
  the iPhone 17 at the default text size, 70% and 80% of normal speed;
  on the 13-inch iPad at the default size, Hear and Use Automatic; at
  AX5, 90% and Normal speed; in landscape, 110% and Normal speed. With a
  check-in due, a chain that starts on the card's Stop Asking and goes
  on through Set Up Step by Step and Next twice also meets 90% on the
  iPhone and 110% on the iPad at AX5 (CI's run 47875642116, at
  `0b25a31`); on the iPhone it starts at the centre of the partly shown
  Stop Asking row, below the window, where a look may never rest. Mostly
  with the pointer back where the person looks, by nearest centre and
  by nearest edge. Not on the iPhone at AX5, where the speeds start
  below the window. On the iPhone, 80% lies under the bar; whether a
  pointer can rest on a control drawn there, as the chains assume, is
  the device check *The late-stage profile* already names.
- **The Dwell Control link under Next** (`theDwellLinkUnderNext`). With
  Eye Tracking alone chosen, a look held on the voice step's Next meets
  Open Dwell Control Settings on the step that Next opens, which leaves
  Brickson for the Settings app: on the iPhone at the default size.
  With Head Tracking alone the link sits higher and is not met, but
  only because a look on that part of the voice step's Next meets a
  speed first; once the voice step is placed, it may be.
- **The check-in under Done** (`theCheckInUnderDone`). With a check-in
  due and the steps opened from Set Up Step by Step, a look held on the
  summary's Done, which returns to Family Setup as it was, meets the
  card's Go Through Setup Again or Not Now and answers the check-in: on
  the iPhone at the default size and the iPad at AX5. A look held on
  Next from any step after the voice walks on to the same place.

**Open, not accepted.** The three were on `main` before this change,
unscored; following the steps finds them, it does not add them. Each fix
moves controls on these steps: the voice step's speeds and voices, and
the link, below where a look on Next rests, and Done against the card's
rows. Where each control sits on these screens waits for the new
design, so nothing moves here. Like *Open hazard, not accepted: Yes and
No border the message*, each is not an exception: it stays on Q2's open
list in docs/ROADMAP.md until a placement removes it or the owner
accepts it. The report below keeps the UI tests green while measuring
them; it is not an exception to invariant 10. The owner decides, by
merging this or asking otherwise, whether they wait for the new design
to place the steps or are moved now (Codex's, cubic's and CodeRabbit's
reviews of pull request #139), as with the six edges in *Colour tokens
in four appearances*. The three are named as open
(`SettingsChains.OpenHazard`), each by the activation that leads into
it, Next or Done on the step before, and by what it meets, so the same
control met any other way, and every
other hazard, still fails. `SettingsOnHomeTests` attaches them to its
report and does not fail on them. On the frames CI measured on the
iPhone at the default size, `LaterSetupStepsChainsTests` pins them as a
strict known issue
(`theHazardsRecordedAsOpenAreFoundOnTheFramesCIMeasured`) and checks
that nothing else is named (`noOtherHazardIsNamedAsOpen`). The pull
request that places the later steps removes `OpenHazard` and that known
issue, so any of them still there fails. *(the new design's build)*

**A false alarm in the model, fixed.** Once the check-in was answered,
Family Setup's Back led in the model to Settings' first screen, whose
row opened Family Setup with the card's rows as if the check-in were
still due: on the iPad at AX5 a chain went through Done, Back and the
Family Setup row and met Go Through Setup Again. In the app the card is
gone once answered. Back there now leads to a first screen of its own
(`SettingsChains.rootAfterCheckIn`), whose row reopens Family Setup
without the card; that is not read, so chains end there.

- **Not scored:** Family Setup reopened that way; the later steps
  scrolled; the step that turns on what was chosen with ways chosen
  other than Eye Tracking alone, Head Tracking alone or none, and at
  larger text sizes with either; resting over the steps' own words; and
  the Settings app once the link has opened it. Where a pointer rests
  after an activation, and how Snap to Item picks, need a real device
  (docs/HANDOFF.md, "Checks that need a real device").

## Personal Voice is never written to a file

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

Brickson speaks a Personal Voice live and never renders it into an audio
file or buffer to keep (`AVSpeechSynthesizer.write`). A file of someone's
own voice could leave the device in a backup or a share sheet and be
reused to sound like them; spoken live, it exists only
while they choose to speak. Recorded phrases, when they come, are the
person's own recordings, not synthesized ones. A feature that seems to
need a rendered file (sending a phrase as audio, Calls) is decided again
here first.

## Accessibility API coverage

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

[`docs/ACCESSIBILITY.md`](ACCESSIBILITY.md) lists every Apple
accessibility feature and API in the project's map of Apple features by
ALS stage, with its iOS version, its release and how it is checked. The
choices it makes:

- **The list stays current.** A pull request that adopts, changes or
  drops an API edits its row. The pull request that moves Brickson to a
  new major Xcode also reads Apple's update pages and adds what is new.
- **Full screen in Assistive Access, and no separate scene.** Brickson
  declares `UISupportsFullScreenInAssistiveAccess` (ROADMAP R0, item 7),
  so it keeps its own layout there. It never adopts the `AssistiveAccess`
  scene or `UISupportsAssistiveAccess` for its main interface: the system
  would choose control sizes and placement, so controls would sit
  somewhere else in Assistive Access than everywhere else (invariant 8).
  `AppBundleTests` pins both (2026-10-23). Inside Assistive Access, the
  family can open the full Settings app only after leaving it (Apple's
  Assistive Access User Guide, *Change settings*), so Settings' guides
  offer no Open … Settings button there: the written path stays, and a
  line says to leave Assistive Access first (`SettingsAppLink`,
  `accessibilityAssistiveAccessEnabled`). Assistive Access cannot start
  or end while Brickson is open, so nothing appears or goes under a
  resting pointer.
- **Brickson never takes over the device.** It never calls
  `requestGuidedAccessSession` (only for supervised devices, and it could
  trap a person) or `configureForGuidedAccess` (it could turn off the
  person's only way to use the device). Families start Guided Access
  themselves, with setup text.
- **Assistive-technology flags only suggest.** The VoiceOver, Switch
  Control, AssistiveTouch, Guided Access and Assistive Access flags may
  choose setup text or suggest a profile; none changes Home (*Who chooses
  the input profile*, above; invariant 8). Apple offers no flag for Voice
  Control, Eye Tracking, Head Tracking, Dwell or Full Keyboard Access, and
  Brickson never guesses one.
- **Phrases keep the person's voice with VoiceOver on.**
  `prefersAssistiveTechnologySettings` stays false: a phrase is for the
  listener.
- **Late-stage boards are a profile, not new screens.** The map's Yes/No
  mode and rest board become one R1 profile of the layout engine: Yes,
  No, Get Attention and Emergency keep their relative places and grow,
  and the phrase area shows fewer, larger tiles from a category the
  family chooses. Emergency stays visible (invariant 2). *Built
  2026-11-01* (*The late-stage profile*), showing only the chosen
  category; its tiles are fewer and larger only in some windows, and
  elsewhere give height to Yes and No.
- **Waiting, each with a work file first:** a watch app, a start-only
  Get Attention control (never a toggle), an on-device partner view,
  custom VoiceOver rotors, pronunciation with SSML or IPA, keyboard
  shortcuts, and Guided Access restrictions of Brickson's own.
- **HomeKit tiles wait on the owner.** They would control lights, doors
  and other devices beyond the iPhone or iPad, so whether they fall under
  invariant 9's hard stop on network code is the owner's decision, as for
  caregiver alerts. Nothing is planned or built until the owner records an
  exception here; then they start with a work file and add a permission,
  an entitlement and a privacy-policy section.
- **Not used in 1.0:** AlarmKit and critical alerts (Get Attention plays
  inside Brickson and needs no permission; revisit if it must sound with
  Brickson closed); `mixToTelephonyUplink` (calls go through microphone
  injection, R0 item 8); Liquid Glass styles on Home's speaking and safety
  controls, whose contrast would depend on what is behind them.
- **Never:** a person's phrases as an `AppEntity`, in Spotlight or in the
  keyboard's conversation context; Foundation Models; custom eye, head,
  pointer or switch input (invariant 9).

## Solid fills on Home, system glass elsewhere

*2026-10-21. Default, adopted 2026-10-21: the owner left these choices to
the project. Reversible if the owner objects.*

Home's controls use solid, measured fills, not Liquid Glass. Apple's
guidelines (materials page, read 2026-10-21) keep Liquid Glass for
navigation and controls floating over content and ask for it sparingly in
custom controls; Home's buttons are the content, and glass takes its
colour from what lies beneath, so a contrast ratio measured once could
not be promised (invariant 6). Standard system components on the family
screens (navigation bars, toolbars, sheets, the file picker, the in-app
Safari sheet) keep the glass the system gives them, unstyled, only once
they measure: invariant 6 covers system components too, so each one is
captured in light, dark, Increase Contrast and Reduce Transparency over
the content it floats over, and its words and edges are measured from
the captures. One that fails gets an opaque backing or Brickson's own
measured control instead of glass. None is measured yet.

One measured colour per role, the same value in light and dark: phrase
`#0A60D6` (`AccentColor`), control `#5A6474` (`ControlFill`) and
emergency `#C8161E` (`EmergencyFill`), as `Palette` has them, and two for
the alarm: Get Attention `#B45309` and Stop `#0F766E`. The alarm's two
are hues of their own, so neither reads as a phrase or as Emergency, and
the amber avoids system orange's 2.2:1. White labels on every fill are
5.0:1 or better, and every fill's edge is 3.5:1 or better on white and on
black. The typing field's edge is `#767676` in both appearances, because
the field's own fill barely differs from the screen: 4.07:1 against the
field and 4.54:1 against the screen in light, 3.75:1 and 4.62:1 in dark.
A pair enters the code only with its pin in `PaletteTests`.
Which control takes which role, and where each sits, is "Home's slot
plan". docs/DESIGN.md, *Colour* and *Apple's guidelines and Liquid
Glass*, has the measurements and the review.

Before: `Palette` had the three fills and no rule about glass.

Since 2026-11-15 each role's colour is a token with four slots, each
holding the value above (*Colour tokens in four appearances*).

## Colour tokens in four appearances

*2026-11-15. Default, reversible: an engineering choice the owner leaves
to the project. No colour changed.*

Every colour set in the asset catalog has the four slots Apple's colour
sets offer: any (light), dark, high contrast, and dark with high
contrast. Apple asks this of every custom colour: "If you define a custom
color, make sure to supply light and dark variants, and an increased
contrast option for each variant that provides a significantly higher
amount of visual differentiation" (Human Interface Guidelines, Color,
read 2026-11-15; the same words in *Adopting Liquid Glass*), and its
dark-mode article names the asset catalog as the place ("specify
different color values for both light and dark appearances. You can
also specify high-contrast versions of your colors", *Supporting Dark
Mode in your interface*, read 2026-11-15).

**Each slot holds the value the role always had**, so the app looks
exactly as before and no screenshot changes. Choosing a value for each
slot is the owner's design of the app's look; until then the slots are
plumbing that design can fill without touching a view.

**Why the asset catalog, not code.** SwiftUI's `Color("Name")` picks the
slot from the environment's `colorScheme` and `colorSchemeContrast` with
no code of Brickson's, and UIKit's trait resolution reads the same
slots, which is how `PaletteTests` measures Increase Contrast (SwiftUI's
environment cannot set it: *Apple's current frameworks first*, the
`UIColor` and `UITraitCollection` row). A colour built in code would
need UIKit's dynamic provider in the app, a closure the renderer calls
off the main thread (the crash `OffMainThreadCallbackTests` guards
against), and a row in that table; and the slots are visible and
editable in Xcode's colour-set editor.

**The words on fills are a token too.** `FillLabel` (`Palette.fillLabel`),
white in all four slots, is what Home's controls, Settings' rows and the
Library's chosen-picture check draw on a fill, where they drew
`Color.white`. Each label pair has two sides; with only the fill a token,
an appearance could not carry its own words (dark words on a luminous
fill, which Apple's own dark and Increase Contrast dark system colours
favour: by their published values they carry black words far better than
white) without touching every view.

**What `PaletteTests` measures**, ported from a colour search's
checked arithmetic (`BricksonTests/ColourArithmetic.swift`, cross-checked
against that search's Python and Sharma, Wu and Dalal's published
CIEDE2000 pairs in `theArithmeticMatchesTheColourSearch`), except that
contrast keeps WCAG's own luminance coefficients (0.2126, 0.7152,
0.0722), as `PaletteTests` always did: the search's longer CIE Y
coefficients move a ratio in its fourth decimal, enough to pass `#B60015`
on black at 3.0002:1 where WCAG gives 2.9998:1
(`theContrastFormulaMatchesWCAG` pins it):

- **Every slot's value**, from a table of tokens, and every colour set in
  the catalog's source has exactly the four slots, in sRGB, and is in the
  table (`everyTokenHasFourSlots` reads the catalog's source; the
  simulator reaches the files of the machine that built the tests).
- **The contrast budget** (`everyFillKeepsItsContrastBudget`): wherever a
  fill is drawn, in each appearance, its words at 4.5:1 and what meets
  the screen at its edge at 3:1, on the base screen and on the lifted one
  iPad multitasking can give a window. What meets the screen is the fill,
  or a border drawn over its edge: on Home it is whatever
  `HomeButtonLook` draws there (the primary-ink border in dark mode); on
  the system's bordered prominent buttons tinted with a fill (Settings'
  rows, Voice Settings' speeds, setup's choices) and the typing fields'
  edge it is the fill. The two pull against each other on dark screens:
  white words at 4.5:1 leave a fill at most 3.78:1 from the lifted gray.
- **Increase Contrast never lowers contrast**
  (`increasedContrastNeverLowersContrast`): its words and its fill
  against the screen measure at least what they do without it. Measured
  on the base screen, which Increase Contrast leaves white or black; the
  lifted gray is itself lighter under Increase Contrast, an Apple value
  no token can change, and the budget holds 3:1 there.
- **Fills that mean different things never look alike**
  (`theFillsTellApartInEveryVision`): every two of the five fills at
  least 15 apart in CIEDE2000, with typical colour vision and as
  simulated for protanopia, deuteranopia and tritanopia (Machado,
  Oliveira and Fernandes, 2009, at full severity), in each appearance.
  Apple: "Avoid using the same color to mean different things" (Human
  Interface Guidelines, Color). 15 is the colour search's step for
  colours that must not be taken for each other (its rules R3 and R4,
  from the field's thresholds: 10 "clearly different at a glance", 15
  for colour-blind checks). Greyscale is not asked: with words at 4.5:1
  the search proved there is no room for these fills to differ in gray,
  so their words and icons carry it, as Apple asks.

The earlier pins stay: the fill label on every fill, every fill against
the base screen, every ring ink on every fill, and primary ink on the
base and lifted screens.

**Today's values miss in two places, and the misses are recorded, not
fixed.** Each is a strict `withKnownIssue` citing this section, listed
in `PaletteTests` (`knownEdgeFailures`, `knownLookalikes`) and in
docs/HANDOFF.md, *Known gaps*, as inputs for the design: the accent and
control fills on system buttons and the control fill as the typing
fields' edge, on the lifted dark screen with and without Increase
Contrast (6); and eight pairs of fills under 15 for one of the three
colour visions, in all four appearances (32), Emergency and Get
Attention at 2.7 for deuteranopia the closest. The day a value passes,
its known issue is not recorded and the test fails, until its line is
removed. Nothing was changed to pass: a new colour, or a border on
Settings' buttons, changes how the app looks, which is the owner's call,
and no test was weakened.

**The six edges are not accepted.** They break invariant 6 on the lifted
dark screen today, as they did before this change, when nothing measured
them (the base recorded only the message field's edge). A known issue
keeps CI green while measuring them; it is not an exception to the
invariant. The owner decides, by merging this or asking otherwise,
whether they wait for the design of the app's look or get the border now
(Codex's review of pull request #113). The 32 look-alike pairs break no
invariant: 15 is the colour search's target, not a rule here.

**Every fill is its colour set by name, never `Color.accentColor`**
*(added 2026-11-15, pull request #116; a correctness fix, no colour
chosen)*. The Simulator run recorded in pull request #115 found the phrase
tiles, the selected category and Back to Talking drawn `#084DAB` with
Increase Contrast in light and `#1A7BFF` in dark, although their colour
set, `AccentColor`, holds `#0A60D6` in all four slots. They were filled
with `Color.accentColor`, the app's accent, which the system treats as a
colour for words and symbols: with Increase Contrast on it draws the
accent darker in light mode and lighter in dark mode, on top of whatever
the colour set's high-contrast slots hold (they held `#0A60D6` and the
accent still changed). Under the tiles' white words the lighter blue
measured 3.95:1, and in light the black pressed ring came to 2.66:1 on
the darker one: invariant 6 broken on both sides, while every test here
passed, because they read the catalog through UIKit, not the colour a
view draws.

- `Palette.phraseFill` is `Color("AccentColor")`, the same colour set
  loaded by name like every other fill. In that run every fill loaded by
  name kept its colour set's value under Increase Contrast, so this one
  should be drawn as the catalog holds it: `#0A60D6` in all four
  appearances, words 5.74:1 and the pressed ring 3.66:1, as the budget
  measures. Without Increase Contrast nothing changes; with it, these
  controls should keep the blue they show without it (in light, a
  little lighter than the system drew them). Measured on the rendered
  pixels in the iOS 27.2 Simulator on 2026-11-16: `#0A60D6` with its
  white words at 5.74:1 in all four appearances, on an iPhone 17 and a
  13-inch iPad Pro, on every control measured that this fill draws (all
  but two, named in the log), and the pressed ring at 3.66:1 in light;
  the same scripts on a build with `Color.accentColor` put back
  measured `#1A7BFF` and 3.95:1 again
  ([`log/2026-11-16-tile-contrast-pixels.md`](log/2026-11-16-tile-contrast-pixels.md)).
  A real screen is still the device check the next point names.
- `everyFillIsDrawnFromItsColourSet` fails if any of `Palette`'s fills,
  or its fill label, is made any other way. It checks `Palette`, not the
  views: a view that drew a colour of its own instead of `Palette`'s
  would still pass it. SwiftUI's environment cannot set Increase
  Contrast, so no unit test can resolve the drawn colour there; the
  test pins the cause. The Simulator's measurement of the rendered
  pixels, above, confirms the result there; a real device's is still
  pending (docs/HANDOFF.md, *Checks that need a real device*, its row
  on buttons under Increase Contrast and Reduce Transparency).
- Why not new Increase Contrast values instead: the system's change
  comes after the slot is read, so no slot value fixes a fill drawn with
  `Color.accentColor`. And in dark mode, with white words and a black
  screen, the words' ratio and the fill's edge multiply to 21, so a
  darker slot gains words only by losing edge; `#0A60D6` is the value
  that lowers neither (`increasedContrastNeverLowersContrast`).
- The colour set keeps its name and stays the app's global accent
  (`project.yml`), so system controls that use the accent for their
  words and symbols still get the system's adjustment, which suits a
  colour drawn as words.

Before: each colour set had one value for every appearance, and
`PaletteTests` measured that value in the four appearances against the
base screen; the words on fills were `Color.white`.

## Concentric corners

*Default, adopted 2026-11-17 (pull request #121): an objective call left
to the project, reversible. Nothing a person sees changed: no screen uses
it yet.*

Apple's current design builds rounded shapes from three kinds of corner,
in its own words: "fixed shapes have a constant corner radius. Capsules
use a radius that's half the height of the container. And concentric
shapes calculate their radius by subtracting padding from the parent's"
(WWDC25, *Get to know the new design system*, read 2026-11-17). Its
guide to the new design asks apps to keep "a sense of visual continuity
in your interface by using rounded shapes that are concentric to their
containers", with SwiftUI's `ConcentricRectangle` and
`rect(corners:isUniform:)` (*Adopting Liquid Glass*). A concentric
corner shares its container's centre, as a sheet's corners follow the
screen's; a grid of tiles that all share one fixed radius, whatever the
window around them, is the plainest way a screen looks unlike Apple's
own. Home's controls draw one fixed 12-point corner today
(`HomeButtonStyle.cornerRadius`). This entry adds the rule and the
shapes the app's coming look is built from; which kind each control
takes is that look's to decide, the owner's.

- **The rule, as numbers:** `CornerRule` (`Brickson/Layout/CornerRule.swift`,
  plain Foundation, no device). Its `Kind` holds the three kinds; a
  concentric corner's radius is its container's less the room between
  them, never less than its minimum and never negative; a capsule's is
  half its shorter side; no corner is rounder than a capsule. The layout
  engine and the tests can know a corner's radius without drawing it.
- **The shapes, drawn by SwiftUI:** `CornerRule.Kind.shape`
  (`Brickson/Home/CornerShapes.swift`) gives a `RoundedRectangle` with
  the continuous curve for a fixed corner, a `Capsule` for a capsule,
  and SwiftUI's own `ConcentricRectangle` with
  `.concentric(minimum:)` for a concentric one, which takes its radius
  from the nearest container shape: the window's corners, or a view's
  `concentricContainer(radius:)`, which sets `containerShape(_:)` to a
  continuous rounded rectangle. Brickson computes no window radius:
  SwiftUI knows it, and no code names a device.
- **Always a minimum.** "When the system calculates a zero radius, the
  corner is square" (`concentric(minimum:)`, Apple's documentation), as
  it does for a tile deep in a grid, far from any rounded corner.
  Interactive shapes are never sharp, so Brickson's concentric corners
  have no form without a minimum. `CornerRule.minimum` is 12 points, the
  corner Home draws today, so a control that adopts the concentric shape
  is never sharper than it is now; the look may change it, in one place.
- **Rings inside a tile.** SwiftUI measures every concentric corner from
  the nearest container shape, never from the shape around it, and
  `ConcentricRectangle` cannot itself be a container shape. A ring drawn
  inside a concentric tile therefore uses `CornerRule.minimum(_:insetBy:)`,
  the tile's minimum less the ring's inset, and stays concentric with the
  tile both where the tile follows the container and where it has fallen
  back to its minimum. Every ring a Home control draws today ends less
  deep than the minimum, so each keeps a round corner.
- **Room across and down alike.** The rule is written for a shape set
  the same distance in from its container across and down, as an even
  padding sets it. What SwiftUI does when the two differ is not measured
  yet; the change that first pads a concentric shape unevenly measures
  it with the test below and adds it to the rule.
- **Tested both ways.** `CornerRuleTests` (Swift Testing, plain numbers;
  also run on Linux while this was written) pins the rule: the
  subtraction, the minimum, a ring's concentricity across a sweep of
  containers, tiles and rings, the capsule, and that no kind is square.
  `CornerShapesTests` draws each kind with `ImageRenderer` at 2x inside a
  40-point container and measures the corner SwiftUI drew, as the
  rounded rectangle of nearby radii, with either curve, that matches its
  pixels best: a concentric shape 10 points in must measure 30, one 32
  or 56 points in the minimum, a ring 6 points inside a tile the tile's
  less 6, a fixed corner its own radius and a capsule half its shorter
  side, each to half a point. It also pins the minimum to Home's
  corner.
- **Not done here, for the change that adopts it:** which controls take
  which kind (for example capsules for a row of controls, which Apple's
  guidelines favour for a horizontal row, or tiles concentric with the
  window), all the owner's look; that a larger corner keeps every label
  clear of its curve, since a label fits a rectangle (`HomeButtonStyle`
  keeps its words inside a 12-point curve today); and that a rounder
  hit shape (`contentShape`) still meets each profile's target floor at
  its corners. The adopting change measures each of these on CI's
  simulators before it ships.
- **Settings' rows keep one corner, and their words keep room inside
  it.** *2026-12-13, pull request #144: an objective fix of a defect,
  reversible; the look may take another corner whose curve every label
  clears.* Every row drawn with the system's bordered prominent button
  (`settingsRowStyle`, and the choices of Voice Settings and setup)
  takes a fixed corner of half the height of a row of one line
  (`SettingsRowButtonStyle.shape`, 39 points: the label's 64-point least
  height and the 7 points the system keeps above and below it, measured
  on CI). A row of one line is the capsule it was; a taller row is a
  rounded rectangle with that corner. The system's own shape, on iOS 26
  and later, rounds a row of any height by half its height, which on the
  Move question's tallest places, about 288 points tall on CI's iPhone
  and 113 on its iPad, put the start of the first and last lines and the
  icon off the fill, white on white, 1:1 (AGENTS.md, invariant 6, and
  *Words never break*); docs/HANDOFF.md had recorded the cut icon on
  rows several lines tall. That is a defect, not a style: a family
  member cannot read words that are not there. Apple's guidelines say
  how a taller button is shaped only for the Mac, where a
  flexible-height push button, "for two lines of text or a tall icon",
  uses "the same corner radius and content padding" as a regular one
  "so they look consistent with other buttons in your interface" (*Human
  Interface Guidelines*, Buttons, read 2026-12-13); their iOS section
  says nothing of it. This follows that rule. The corner alone is not
  enough: in CI's trees the icon of a row whose words fill it sits
  beside the first line, 14.3 to 14.5 points in and 8.5 to 8.7 down,
  from on the 39-point curve to 0.25 points past it, and a full last
  line's end, 14 points in from the trailing edge and 7 up from the
  foot, works out 1.6 points past the bottom corner's curve. So at the
  standard text sizes a row's words keep 4 more points above and below
  them inside the label's least height (`SettingsMetrics.wordsRoom(at:)`):
  a row of one line, or of two at the default size, is centred in that
  height and does not change; a row whose words fill it is 8 points
  taller, its icon about 3 points inside the curve and its last line's
  end about 1.5. Four is the least step of the spacing scale that keeps
  the icon 2 points inside (2 leaves it 1.4 inside); the same room below
  keeps the words centred. At the accessibility sizes the system leaves
  more room by itself (17 points down and 27 in at the largest, on CI's
  iPad), and the room would make every row of one line taller there, so
  none is added. `LibraryTests` measures every built place's icon
  against the corner on CI, with 2 points to spare;
  `SettingsRowLabelTests` pins the room and that a row of one line keeps
  its least height at every standard size; the dimmed look draws its
  edge with the same corner round the same label, as a
  `RoundedRectangle` of that radius, since the system's border shape
  stroked on its own drew a capsule round a row two lines tall
  (`SettingsRowEdgeTests`). The same pull request first took
  this out, on the view that a row's shape is the look's to choose,
  and put it back the same day once the Mac's audit showed the cut
  words and icon on the screen people use (docs/log/2026-12-09-backup-resource-budget.md,
  *Settings' rows: one corner again*). Chosen *over the system's shape
  with the cut ends recorded as a gap*, which leaves words a family must
  read unreadable, *over the corner alone*, which leaves an icon on its
  curve, *over a smaller corner on every row* (about 31 points clears
  that icon, as would the system's `.roundedRectangle`), which changes
  every row of one line, the look's to choose, *over a corner worked
  out from each row's height*, which measures every row and keeps no
  one shape, *over room above the words only*, which puts them off the
  row's centre, and *over the room at every size*, which makes every
  row taller at the largest text sizes.

Before: one fixed 12-point radius written into Home's button style and
reused by its message field, the same number written again in Settings'
card and the Library editor's field, and a capsule drawn round a dimmed
Settings row, now the rows' one corner (above). They stay as they are
until the look adopts the shapes.

## Show Borders and the Large Content Viewer on Home

*2026-10-23. Default, adopted 2026-10-23: the owner left these choices to
the project. Reversible if the owner objects.* The second part of ROADMAP
R0 item 3's accessibility work (docs/ACCESSIBILITY.md, section 6;
[`log/2026-10-23-show-borders-and-large-content.md`](log/2026-10-23-show-borders-and-large-content.md)).

- **Show Borders draws a border inside every Home control.** With the
  setting on (`accessibilityShowBorders`; Apple deprecates
  `accessibilityShowButtonShapes` and UIKit's `buttonShapesEnabled`),
  Home's button style draws a 2pt primary-ink border inside each
  control's edge, so the edge stands out from the screen at 4.5:1 or
  better (21:1 on Home's screen) instead of a fill's 3.5:1 on black. It
  is drawn inside the frame, so nothing moves or changes size. A control
  that is off has always had this border.
- **The pressed and selection rings change with it,** so that pressed,
  selected and neither still look different in light and dark mode: the
  pressed ring doubles to 4pt, and the selection ring takes the screen's
  colour (still white in light mode, black in dark). In dark mode primary
  ink is white, like the usual selection ring, so without the change a
  selected control would look the same pressed as not. The rings drawn
  from the edge stay within the label inset (4pt), which a label's words
  never cross; the selection ring keeps its place, 2 to 5pt in. With the
  setting off nothing changes (but see the next point for dark mode).
- **In dark mode every control draws the border, Show Borders on or
  not** (2026-11-02, the owner's choice on pull request #74, from three
  offered: this, a wider gap between the late stage's controls, or
  recording the finding below as Apple's false positive, with a strict
  expected failure and a report to Apple). Apple's accessibility audit
  failed the Conversation rest board on the 13-inch iPad simulator at the
  largest text size in dark mode, with "Potentially inaccessible text"
  belonging to no element, on CI and on the owner's Mac (Xcode 27.2,
  iOS 27.2). Masking parts of the screen there showed it read the first
  lines of the first two phrase tiles, "Give me a" and "Can you", as one
  line across the black 15pt gap between them; in light mode the white
  gap kept them apart, and every word was in its own button's label.
  With this border in dark mode, the audit passed on that board, on the
  other boards and on every other Home state tried, with nothing moved.
  A late-stage gap of 20, 24 or 30pt cleared it too, but re-set the first
  tile's words, so those runs could not show which change did it
  ([`log/2026-11-01-late-stage-profile.md`](log/2026-11-01-late-stage-profile.md)).
  The border also gives every control in dark mode a 21:1 edge against
  the black screen instead of a fill's 3.5:1, and an edge measured at
  4.5:1 or better (`PaletteTests`) against the lighter screen iPad
  multitasking can give a window, where the accent, control and
  Emergency fills' own edges come to 2.84 to 2.96:1 against `#1C1C1E`,
  UIKit's value as CI read it on 2026-11-15 (docs/HANDOFF.md,
  *Known gaps*). The pressed and selection rings follow it as under Show
  Borders, so in dark mode the pressed ring is 4pt and the selection ring
  black. Light mode with Show Borders off is unchanged. Settings' safety
  bar (Back to Talking, and Learn About Each Way's Done: `SettingsSafetyBar`)
  uses Home's button style, so it draws the border in dark mode too,
  inside its frame, with nothing moved. The UI tests' word reader
  counted the border's rows as words and misread a whole "No" as "I";
  it now leaves out rows drawn all the way across a capture (AGENTS.md,
  *Gotchas*, "Accessibility frames do not prove visible words fit").
- **Measured, not eyeballed** (invariant 6). The rings are drawn in plain
  black and white. `HomeButtonLook`, a plain type, says which rings each
  state and setting draws (`HomeButtonLookTests`); `PaletteTests`
  measures every ring colour against every fill in light, dark and
  Increase Contrast, and checks that primary ink and the screen's colour
  are the system's label and background colours. Settings and setup use
  the system's bordered style, which follows the setting itself (a device
  check), except Settings' safety bar (Back to Talking, and Learn About
  Each Way's Done), which uses Home's button style and draws its border
  under Show Borders and in dark mode.
- **No Large Content Viewer on Home's controls, except Settings' gear**
  (measured 2026-10-23 on Yes, No and the phrase tiles). The coverage
  list planned it for every label the fitting type shrinks, and PR #35
  first built it (`accessibilityShowsLargeContentViewer` on each Home
  button), then held it back: for UIKit's own controls Apple documents
  that, with the viewer, a touch held on one control that slides onto
  another activates the second when the finger lifts
  (`largeContentViewerInteraction(_:didEndOn:at:)`), so a touch begun on
  Yes might say "No.". On iPhone 17 and iPad Pro 13-inch simulators at
  the largest text size (AX5), with XCTest's touches and a test build
  that gave Yes, No and the phrase tiles the viewer, no touch activated
  the control it ended on. Something worse happened instead: a press on
  Yes of 0.2 s or longer said nothing, lifted in place (0.2 to 1.5 s) or
  slid onto No, and so did a held slide between tiles and (measured on
  the iPhone) a half-second press on No and on a tile; only a 0.1 s tap
  spoke. A slow press is what
  a weak or unsteady hand makes, and the people who would see the viewer
  are those at accessibility text sizes (it was off at the default size
  and on at AX5; sizes between were not tried), so it would break
  invariant 2 (every phrase speaks on the first activation, by any input
  method) for the people it is meant to help. The shipped build, with no
  viewer on these controls, spoke for every press from 0.1 to 1.5 s, and
  a slide from Yes onto No said Yes or nothing, never No
  ([`log/2026-10-23-large-content-and-iphone-duo.md`](log/2026-10-23-large-content-and-iphone-duo.md)).
  So none of Home's controls gets the viewer: not Yes, No, Again,
  Emergency, Get Attention, Stop, the categories or the phrase tiles.
  Again, Emergency, Get Attention, Stop and the categories were not
  measured; they are the same SwiftUI `Button` in `HomeButtonStyle` and
  are expected to behave alike. Adopting it "only where no neighbouring
  control can be hit" would not help, since the harm is the press it
  swallows, not a neighbour it reaches. `SlowPressTests` fails if Yes or
  a phrase tile gets it. Labels never shrink below the default size, and
  the system's Zoom enlarges any of them.
- **Settings' gear keeps the viewer** where it shows alone (PR #33,
  "Settings on Home"): from 304pt of content up to 332pt, or from 328pt
  up to 358pt with Bold Text. Measured on iPhone Duo's outer display
  with Bold Text on at AX5, where the gear shows alone (78pt wide): a tap
  opened Settings; a 1.5 s hold, lifted in place or slid onto the
  category beside it, the category above or the phrase tile below,
  opened nothing and changed nothing; and in that window slow presses on
  Yes (0.2 to 1.5 s), No and a tile still spoke. Settings never speaks,
  so a held press that opens nothing costs a family member a quicker
  second tap. If a slide from the gear ever activates the control it
  ends on, the gear loses the viewer.
- **Revisit** if a real finger behaves otherwise on a device, or a new
  Xcode changes SwiftUI's viewer: `HeldSlideProbeTests` (opt-in) reruns
  the measurement.

*Before:* Home's button style did not read Show Borders, and on Home only
Settings' gear had the Large Content Viewer (PR #33); the coverage list
had the rest as R0-3 work.
Until 2026-10-23 the viewer was held back from Home's speaking controls
pending a device check of what a slide does; the simulator measurement
above replaced "held back" with "off". It also answered the old check's
"hold Yes and lift: does it speak once?" with "not at all", from a press
of 0.2 s.

## Colour emoji in a person's words

*Owner's call, 2026-12-19, pull request #144: asked "Allow Apple's
contrast check to pass over two unfixable findings?", this one and
"Words under the navigation bar", the owner answered "Yes, allow both".
Proposed on 2026-12-13, because it adds an exception to how invariant 6
is checked (`AGENTS.md`, Code Review Rules;
[`log/2026-12-09-backup-resource-budget.md`](log/2026-12-09-backup-resource-budget.md)).*

**Decision.** A UI test whose screen shows a person's own words with
colour emoji says so (`colourEmojiShowing:`), and its accessibility
audit then runs Apple's contrast check on its own first. There a
contrast finding is excused only on a control whose words are the
person's own (a Home phrase tile, a Library phrase row or a place of the
Move question; `ColourEmojiContrast.showsAPersonsWords`) and hold a
colour emoji (`ColourEmojiContrast.drawsInColour`). Apple reports such a
finding on the control's words, an element with no identifier and the
control's frame, so the finding is matched by its frame, to within half
a point on every edge, to the buttons on screen as the audit starts
(`ColourEmojiContrast.excusedControl`). A finding on no element, on any
other control, or on words with no colour emoji fails the test. Every
other kind of check then runs on the same screen with no exception.

- **Why.** The Move question of a full category failed Apple's
  contrast check on CI's iPhone. A run on the Mac traced the finding to
  one place, a phrase of about 140 flag emoji: in that run the check
  failed whenever that row was on screen and passed on the same layout
  with plain words and on the places of family emoji, though later runs
  did not always name it (*Why no rule that it is used*). The flag's
  red, measured from CI's capture, is
  1.58:1 on the Settings row's fill, 1.52:1 on Home's phrase tiles and
  1.55:1 on Emergency's fill, under the 3:1 a control's graphics need.
- **Why no fill can fix it.** An emoji is a picture the system draws
  in its own colours. One fill gives 3:1 against a black square only
  with a relative luminance of at least 0.10, against a white square
  only at 0.30 or less, and against this red only at 0.04 or less or
  0.76 or more. No colour meets all three, and a person's words can
  hold all three.
- **Why an exception fits.** WCAG's own guidance on non-text contrast
  (1.4.11) names flags as essential: "Flags may not be identifiable if
  the colors are changed to have sufficient contrast." The words are
  the person's own, which nothing may rewrite (invariant 7), so the app
  cannot strip or recolour their emoji. Every fill and every pair of
  the app's own colours stays pinned in `PaletteTests`.
- **Why so narrow.** In the audit's full run this finding names no
  element, because the run's own Dynamic Type sweep rebuilds the rows;
  the contrast check alone names the row's words and frame. Excusing
  every contrast finding, or one on no element, would hide a failure of
  the app's own colours.
- **Why no rule that it is used.** Apple's check names the flags
  place on some runs and not others. On CI on 2026-12-13 it failed it
  on the iPhone and passed it on the iPad; the same day the Mac's
  simulators did the opposite, with the place the same size on both
  iPhones. A test that failed when nothing was excused, or when a row
  of colour emoji was, would fail at random, and a gate that fails at
  random gets retried or switched off. So the audit passes whether
  Apple reports the finding or not, and the exception is narrow only in
  what it may excuse.
- **Where it applies.** Only the Move question test declares it, where
  Apple's audit runs with the flags place showing and again with the
  places of family emoji, so words of colour emoji are audited by every
  kind of check on an iPhone and an iPad. The Move question's own
  colours are audited in full, with no exception, on the starter
  library, whose places are plain words, in light and dark
  (`auditTheScreens`).
- **Revisit.** Seen on 2026-12-13 on CI's iOS 27.2 simulators and on
  the owner's Mac's (iOS 27.2, build 24B8117), both with Xcode 27.2
  (27B52). The exception does not end itself, so with each new major
  iOS the move to its Xcode runs the Move question's test without it
  (docs/ACCESSIBILITY.md, "Keeping this list current"); if Apple's check no
  longer names a row of colour emoji, it goes.
- **Not findings.** This entry is the record *Not findings* means by
  "a gap the base branch already records as accepted"; `AGENTS.md`
  itself does not change.

Rejected: *moving the test's screen* so the flags row is off it, which
`AGENTS.md` forbids and which leaves the finding true of the screen;
*another fill*, which no colour makes work and which would change every
row's look; *an expected failure on the whole audit*, which would hide
every other finding there; *removing or recolouring emoji*, which
rewrites the person's words; *excusing every contrast finding, or one on
no element*, which would hide the app's own colours failing.

*Before:* every contrast finding failed its test, and no audited screen
showed colour emoji until the Move question of a full category was
audited.

## Words under the navigation bar

*Owner's call, 2026-12-19, pull request #144: asked "Allow Apple's
contrast check to pass over two unfixable findings?", this one and
"Colour emoji in a person's words", the owner answered "Yes, allow
both". Proposed on 2026-12-13, because it adds an exception to how
invariant 6 is checked (`AGENTS.md`, Code Review Rules;
[`log/2026-12-09-backup-resource-budget.md`](log/2026-12-09-backup-resource-budget.md)).*

**Decision.** A UI test whose audit runs with a list scrolled under the
navigation bar says so (`listUnderTheBar:`), and its audit then runs
Apple's contrast check on its own first. There a contrast finding is
also excused on a control whose words are the person's own
(`ColourEmojiContrast.showsAPersonsWords`) and whose top is above the
bar's foot, matched by its frame to the buttons on screen as the audit
starts (`BarCoveredContrast.excusedControl`). A finding on the bar's own
controls, on a control whole below the bar, on any other control, or on
no element fails the test.

- **Why.** On CI's iPad on 2026-12-13 the Move question's first place,
  "Leave “Maybe.” Here", was the one contrast finding: it started above
  the bar's foot, its words under the bar, where the system's scroll
  edge effect fades what passes beneath. Every other place, the same
  fill and the same words' colour, passed whole below the bar. An
  engineer at Apple reproduced the same finding on rows under a
  navigation bar (and behind a bottom search field), none between them,
  and asked for a bug report; there is no fix to apply
  ([Apple Developer Forums](https://developer.apple.com/forums/thread/854036)).
- **Why the test cannot avoid it.** On the iPad the list shows 64
  points under the bar and the places stand 16 points apart, so a
  scrolled list always has a place under it; only the list's top has
  none, and the places the test must audit, the ninth and eleventh of
  a long category's first page, are below it.
- **Why no rule that it is used.** The same day the Mac's iPhone
  simulator named a place under the bar and CI's iPhone did not, since
  on CI the place's centred words sat below the bar's foot. Whether a
  place's words are under the bar depends on where the list stops, and
  whether Apple names it varies by run, so, as for colour emoji, the
  audit passes whether it is reported or not.
- **Revisit.** Seen on 2026-12-13 on CI's iOS 27.2 simulators and on
  the owner's Mac's (iOS 27.2, build 24B8117), both with Xcode 27.2
  (27B52), and by Apple's engineer on iOS 27.2.1. With each new
  major iOS the move to its Xcode runs the Move question's test without
  it (docs/ACCESSIBILITY.md, "Keeping this list current"); if Apple's check
  no longer names a row under the bar, it goes.
- **Why so narrow.** The bar's own Back button and title are still
  judged, and so is every place whole below the bar, which has the
  excused place's colours. Excusing every finding near the top would
  hide the bar's own contrast.
- **Where it applies.** Only the Move question test declares it, where
  it audits places scrolled to below the list's top.

Rejected: *a hard scroll edge effect* or *hiding the effect*, which
change what every person sees to suit a test; *auditing only the
list's top*, which never reaches the places the test is for;
*moving the screen until no place is under the bar*, which no position
allows; *an expected failure on the audit*, which would hide every other
finding there.

*Before:* every contrast finding failed its test, and the Move
question's audit far down the list failed on the iPad on the place
under the bar.

## Tests

*2026-10-10. Default.*

Unit tests use Swift Testing and run inside the app on a simulator
(`BricksonTests`, scheme `Brickson`). UI tests use XCTest and launch the
real app (`BricksonUITests`, scheme `Brickson-UI`), because only XCTest
could drive an app before Xcode 27.3, and Swift Testing's UI tests are
not yet checked for Brickson (*Apple's current frameworks first*, its
first row). A test that drives no app uses Swift Testing in the
unit tests, even when what it checks lives with the UI tests, which is
then compiled into both (*Apple's current frameworks first*). GitHub
runs both on every pull request (`.github/workflows/tests.yml`); a pull
request merges only when they pass.

- **2026-10-30, default, reversible:** the unit job may run for 60
  minutes and the UI job for 120 (`timeout-minutes` in `tests.yml`).
  The unit job had 40, and that day a normal run took 36 to 39 minutes,
  half of it starting the simulator and building, which a slow machine
  stretches by up to six minutes; one run each of #69 and #70 was
  stopped at 40 with nothing failed. Sixty leaves room for a slow
  machine and new tests and still stops a hung run within the hour.
  The owner committed the change, because a cloud agent cannot push
  workflows. Record:
  [`log/2026-10-30-unit-test-time.md`](log/2026-10-30-unit-test-time.md).
- **2026-11-03, default, reversible:** the UI tests run as one job per
  device family, "UI tests on iPad" and "UI tests on iPhone", at the
  same time, with 90 minutes each, and the check the `main` ruleset
  requires, "UI tests", is a small job that passes only when both
  passed. It runs `if: always()`, because GitHub reads a skipped
  required check as passed. The families are two jobs, not a matrix,
  so "UI tests" reads each one's own result: a matrix reports one
  result for all its legs, and that summary was reported to read as
  passed when a leg never got a machine (CodeRabbit's review of pull
  request #76). `scripts/test-runner.py` checks that the two jobs stay
  the same apart from the family. Before, one job ran both families one after
  the other and took about 105 of its 120 minutes; each family takes
  about 50 minutes or less. The cost is a second build on a second
  machine. The owner committed the workflow, because a cloud agent
  cannot push workflows.
- **2026-11-03, default, reversible:** on a simulator `scripts/test.sh`
  started itself, `scripts/simulator-load.py` pauses (SIGSTOP) the
  lock-screen wallpaper extensions for the whole run, and lets them
  run again when the run's tests are over; on every
  simulator it writes the processes that used the Mac's processors to
  `build/TestResults/simulator-load-<family>.txt`. About five minutes
  after a simulator starts, iOS prewarms its wallpaper gallery, and on
  GitHub's three-processor machines that starved the app until iPad UI
  tests timed out, four runs in a row. No
  test shows the lock screen. A simulator someone else started is
  watched but never paused. A watcher that has not begun 15 s after it
  was started is left to begin, not stopped: just after a simulator
  had started, one on GitHub's machine had not, and stopped then it
  paused nothing and the iPad stalled again. Measure again, and drop the pausing if it
  no longer matters, when Apple changes the prewarm or GitHub's
  machines get more processors. Record:
  [`log/2026-11-03-ui-test-stall.md`](log/2026-11-03-ui-test-stall.md).
- **2026-11-04, default, reversible:** the watcher lists processes with
  the Mac's own process calls (libproc and Mach, from Python's
  `ctypes`), never by starting `ps`: on GitHub's starved Macs `ps` ran
  past its limit reading after reading and one reading took about
  160 s, so extensions iOS started meanwhile were not paused. While
  pausing, it also reads the list every second between its five-second
  lines, because iOS starts new wallpaper extensions during the prewarm
  even with the first ones paused, and each runs flat out until a
  reading finds it. Record:
  [`log/2026-11-04-watcher-without-ps.md`](log/2026-11-04-watcher-without-ps.md).
- **2026-11-13, owner, reversible:** UI tests launch the app with
  UIKit's animations off. `launchedApp` passes `--uikit-animations=off`
  unless a test sets `keepsUIKitAnimations`; the app reads it only in a
  debug build with test storage, and then calls
  `UIView.setAnimationsEnabled(false)` before any view
  (`LaunchOptions.applyUIKitAnimations()`). After every action XCTest
  waits until each UIKit animation it saw start has finished. On
  GitHub's iPad simulators that wait stopped being answered after
  typing ended on Home, as the keyboard went, and every later wait in
  that launch ran out at 60 seconds: in 10 of 65 iPad runs from
  2026-11-05 to 11-12 that reached the typing tests, costing about 3 to
  13 minutes each and twice stopping the job at its limit; in none of
  68 on the iPhone. Other projects that met the same message stopped it
  the same way (FRUS-Explorer on iOS 27, plusplus). With animations off,
  a change UIKit would animate happens at once. *Corrected 2026-12-22:*
  this said that left nothing for XCTest to wait for. It ended the
  stall on Home, but UIKit still runs some animations of its own, and
  the stall came back at one of them in the Library (2026-12-22,
  below). The cost: UI tests no longer see UIKit's own
  animations (the keyboard's, a cover's presentation), so a UIKit
  animation that never ends could no longer show up in them; every
  frame they compare is read at rest, and Brickson has no animations of
  its own. The opt-in probes of what a person's touch meets
  (`HeldSlideProbeTests`, `PhraseDragProbeTests`) keep them. Release
  builds read no launch arguments (`LaunchOptions.readsLaunchArguments`),
  and in a debug build the option needs test storage
  (`LaunchOptionsTests`, `LaunchAnimationsTests`), so a person's launch
  animates as before. Revisit with each new Xcode, by running the typing
  tests about 20 times on a CI iPad with `keepsUIKitAnimations`: the
  option can go if no wait runs out. An agent chose this, and Codex's
  review asked for the owner's decision, since the UI tests give up
  seeing UIKit's animations; the owner chose to keep it, cost included,
  over adding a weekly CI run with animations on, or leaving them on
  and raising the iPad job's time limit (2026-11-13). Record:
  [`log/2026-11-13-ipad-ui-test-stall.md`](log/2026-11-13-ipad-ui-test-stall.md).
- **2026-11-16, default, reversible:** the UI tests run in three parts
  per device family, six jobs that run at the same time as GitHub has
  Macs free, each with 90 minutes; this replaces one job per family
  (2026-11-03). That morning the iPad's job ran past 90 minutes, on
  `main` and on pull requests, and the iPhone's took up to 89, so
  nothing could merge: each job spent 9 to 19 minutes starting the
  simulator and building, then ran all 81 tests one after another, 48
  to 70 minutes and more on a slow machine. `scripts/ui-test-parts.py`
  names the test classes of every part but the last; the last runs
  every other class, so a new class always runs somewhere and no class
  can be left out of every part. `scripts/test.sh` runs one part when
  `UI_TEST_PART` names it and everything without it. The parts are
  balanced by measured time, about 18 to 28 minutes of tests each on
  CI; move classes between them when one grows. A part keeps the full
  run's order where a test depends on it, and the check enforces it
  (`RUNS_AFTER`): `LibraryTests` runs after `KeyboardProbeTests` in the
  same part, as it always did. *Corrected 2026-11-17:* the reason first
  given here, that `KeyboardProbeTests` showing the keyboard first fills
  its suggestion bar before `LibraryTests` audits New Phrase with the
  keyboard up, did not hold. On CI that day the bar had its words in
  `KeyboardProbeTests` and was empty again in `LibraryTests` about two
  and a half minutes later, and Apple's audit reported its empty
  buttons. On the Mac, on simulators made new or erased for the check,
  the keyboard's three suggestion buttons stayed without words, and so
  without labels, for the whole first showing of the keyboard: 120
  seconds after typing, and 60 seconds before typing and 20 after, so
  no wait can fix it. Showing the keyboard again gave the bar its words
  at once. So `LibraryTests` now waits for the bar's words before that
  audit and, when the first showing has none, leaves New Phrase and
  opens it again, then audits once; if the bar is still empty, the test
  fails saying so (`BricksonUITests/KeyboardSuggestions.swift`). The
  trade-off: the test no longer audits the empty bar of the keyboard's
  first showing on a cold simulator. That bar is Apple's keyboard, not
  Brickson's, and the audit itself is unchanged: no finding is excused
  or retried. A named exception for the keyboard's suggestion cell was
  not chosen, because it would let more through the audit. The
  trade-off is the owner's to accept (AGENTS.md, *Code Review Rules*),
  by merging the pull request that makes it. The order
  stays until a change that also edits its check drops it. Record:
  [`log/2026-11-17-keyboard-suggestion-bar.md`](log/2026-11-17-keyboard-suggestion-bar.md).
  `scripts/test-runner.py` checks that every UI test class runs in
  exactly one part, that each family runs every part, and that the six
  jobs differ only in family and part; "UI tests" passes only when all
  six passed. Nothing is dropped: every test still runs on both
  families on every pull request. The cost: each part starts its own
  simulator and builds the app, so a run uses about a third more Mac
  time, and GitHub runs at most five Mac jobs at once, so with the unit
  job two parts wait for a free machine. Running two simulators in one
  job was not chosen: GitHub's Mac has three processors, and the
  simulator-load records show one simulator and its tests already
  keeping them almost fully busy. Revisit when a part's job
  takes more than about 45 minutes on a normal day (rebalance, or add
  a part), or when GitHub's Macs get more processors (fewer parts). The
  same day, a run whose tests all passed failed because its simulator
  had already shut down when `scripts/test.sh` asked it to: a simulator
  already shut down now counts as cleaned up, and one still running
  still fails the run. Record:
  [`log/2026-11-16-ui-test-parts.md`](log/2026-11-16-ui-test-parts.md).
- **2026-11-17, default, reversible:** every wait in the UI tests goes
  through one helper (`BricksonUITests/Waiting.swift`) with a named limit
  (`BricksonUITests/UIWait.swift`), so a slow machine and a broken app
  fail differently. Each wait watches a real condition and ends as soon
  as it holds; the limit only decides when a stuck app fails. A look
  that starts before the limit counts even if it ends after it, and no
  look starts after it, so a pause that ends late cannot pass a strict
  limit (`UIWait.watch`, unit-tested with a clock of its own). On CI
  `scripts/test.sh` passes a scale of 3 (`BRICKSON_UI_WAIT_SCALE`, at
  most 5), which stretches every limit but a strict one: a launch 30
  seconds (90 on CI), one action's response 10 (30), a quick response
  the tests always gave 5 (15), a phrase's speech ending 30 (90),
  Settings' idle reset 30 (90), and a watch for something that must not
  happen 3 (9), stretched too because an overloaded Mac gives the app
  less of each second it is watched. A wait
  that runs out says how long it waited, against which limit, how many
  times it looked, how long its slowest look took and when it ended (to
  find in the simulator-load record); a look over 5 seconds is named as
  XCTest's own query being slow, a sign of an overloaded machine, and is
  printed even when the wait ends well. **Safety bounds stay strict**:
  the tests that prove a phrase speaks on the first tap, Emergency shows
  its phrases and Get Attention sounds keep the limits they had (10, 5
  and 10 seconds) on every machine, so a load before speaking still
  fails there; the person's own bound, a response within half a second,
  is measured on a device (*Every release passes the quality bar*), and
  the app's own time limits are unit-tested with injected time. Why: on
  2026-11-16 and 2026-11-17 UI tests failed on GitHub's Macs while
  their apps worked: the Mac at 300% of its three processors with a load
  average of 370 to 650, a single query of the app taking 5 to 12
  seconds, the simulator's voice taking more than 30 seconds to say
  "Yes." (once more than a minute), and a failure that could not say
  whether the app or the machine was slow. Load average was not used in
  the words: it is in the hundreds on passing runs too. Nothing is
  retried, skipped or loosened. Only the time a stuck app is given
  changed, and on a Mac each wait keeps the number of seconds it had,
  with two exceptions, both shorter: the three waits for the first
  screen after a launch had 60 seconds and have 30 (`scripts/test.sh`
  launches the app once before the tests, so the first test does not
  meet a cold simulator), and two waits for Again after a phrase had 15 and have
  10, as the first-tap test always had. A review of #122 asked for the
  owner's acceptance first, since a CI run now passes where "Speaking"
  shows for up to 90 seconds rather than 30. Declined as a default: no
  wait stretched here bounds what the person meets. The person's bounds
  are measured on a device, the app's own time limits are unit-tested,
  and a phrase that never ends, a screen that never opens or a control
  that never turns on still fails on every machine; only the time an
  overloaded simulator is given before that failure grew. The owner
  sees it in the pull request and decides by merging it or not.
  `scripts/ui-test-waits.py` (run by `scripts/test-runner.py`) refuses a
  bare wait anywhere in the UI tests but the two helper files, wherever
  its arguments break across lines: a number
  of seconds handed to XCTest's waits, an XCTest waiter or predicate
  expectation, a sleep, a run loop held for a time or a deadline of the
  test's own. *2026-12-25:* the last two files with waits of their own,
  `HomeAccessibilityOrderTests.swift` (9) and `KeyboardSuggestions.swift`
  (2), moved onto the helpers, and the script no longer lets any file
  off. The order test's waits had failed 13 CI jobs since 2026-11-04,
  every time while their only look at the app was still unanswered, a
  look the helpers wait for. On a Mac two limits got shorter: that
  test's wait for Again has 10 seconds, not 15, and each showing of the
  suggestion bar 10, not 15 and 30, since an empty first showing never
  fills and the next has its words at once (2026-11-16, above). On CI
  both have 30, so an empty first showing costs 15 seconds more. The bar
  counts as having no buttons only when a look that starts after the
  3-second watch (9 on CI) still finds none, so one slow look never
  decides that. Record:
  [`log/2026-12-25-order-test-waits.md`](log/2026-12-25-order-test-waits.md).
  Revisit if a stretched limit runs out on CI with only quick looks: that
  is a stuck app, or a limit too short for that step. Record:
  [`log/2026-11-17-ui-test-waits.md`](log/2026-11-17-ui-test-waits.md).
- **2026-11-19, default, reversible:** on a simulator, `scripts/test.sh
  ui` waits before its first test until the Mac has settled. After the
  build and the warm-up launch, `scripts/simulator-load.py settle` reads
  the Mac's load (its own count of tasks running or waiting for a
  processor, averaged over a minute) every five seconds, and the tests
  start once three readings in a row are under 50 for each of the Mac's
  processors, 150 on GitHub's three, or after twenty minutes, whichever
  comes first. Why: every simulator on GitHub's machines starts for the
  first time, a first start begins hundreds of iOS's own background
  tasks, and on that Mac they held the load at 400 to 550 and brought it
  under 150 only about 15 to 20 minutes after the start, while the
  tests began at about minute five. In the 320 UI test jobs of
  2026-11-12 to 11-19, one test in 10,504 that started under a load of
  150 failed with a wait run out, against about 8 in 1,000 that started
  above 350; no test step stalled in about 7,400 minutes of tests under
  a load of 250, and 50 did in about 2,520 minutes above it. So the
  nineteen jobs that week whose waits ran out were not nineteen faults
  but tests run on a starved Mac, and a longer wait in one test only
  left the next test to fail the same way. The wait changes when the
  tests start and nothing they check: no test is retried, skipped or
  given a longer limit, an accessibility audit runs as before, a Mac
  that never settles is tested anyway with a warning, and so is one
  whose wait could not run. The unit tests do not wait: none of their
  failures that week was a wait run out. The cost is minutes in every
  UI job: on the first CI run with it the wait was 3.8 to 13.2 minutes,
  a middle of 8, the tests were not measurably quicker, and a part's
  job took 34 to 45 minutes where it took 28 to 35. On a Mac with more
  processors the limit is higher and the wait is the ten seconds its
  three readings take.
  Not chosen: longer waits in the tests that failed; stopping iOS's
  background tasks, which changes the system the tests run on; a larger
  paid machine, which hides the cause; and keeping a started
  simulator's data between runs, which would remove the start-up work
  instead of waiting for it but needs a workflow change, a new action
  and its own experiment, so it is the follow-up if the wait proves
  long. The wait runs in the foreground, as the build and the tests
  do, so a TERM signal sent to `scripts/test.sh` alone is answered when
  the wait ends, as it is for them. CodeRabbit's review of pull request
  #128 asked for the wait to be made interruptible; declined, because
  the build before it and the tests after it, each longer, would still
  hold the script the same way, and a change to how the script answers
  signals belongs to all its steps together. The wallpaper pausing
  (2026-11-03) is unchanged: measure it
  again now that the tests start settled, one change at a time. This
  does not explain the jobs GitHub cancelled before their tests began
  (docs/HANDOFF.md, *Known gaps*). Revisit when a wait often reaches its
  twenty minutes, when a part's job often takes more than about 45
  minutes (the slowest of the first six took 44.7, so this is close),
  or when a wait runs out in a test that started settled, which would
  show the cause is another for that test. Record:
  [`log/2026-11-19-ui-tests-wait-for-a-settled-mac.md`](log/2026-11-19-ui-tests-wait-for-a-settled-mac.md).
- **2026-11-22, default, reversible:** on a simulator `scripts/test.sh`
  started, the simulator's own start-up work runs in macOS's background
  band (darwin background, which `taskpolicy -b` sets) from the moment
  it has finished starting, or a minute after its boot, whichever comes
  first, until the build (and the UI tests' warm-up launch) is done;
  that setting is then taken off every one of its processes (iOS's own
  background processes stay as iOS runs them), launchd_sim, SpringBoard
  and backboardd are read back at normal priority, and only then does
  the wait for the Mac to settle begin. The
  unit tests now wait for the Mac to settle too. Why: at least twenty Mac jobs from 2026-11-13 to 2026-11-22
  (twelve "Unit tests", eight iPad UI jobs, never an iPhone one) were
  cancelled by GitHub's own agent on the machine, and the three whose
  agent log was kept say the same: the agent's requests to GitHub timed
  out after 100 seconds, its session lapsed, and it cancelled the job as
  it shut down, 9.3 to 10.9 minutes after the simulator began to start;
  each agent's log has no line at all for four to six minutes before
  that, so the agent itself was hardly running.
  In all seven such jobs whose timeline could be read, the build had run
  for under 20 seconds: the Mac was swamped by iOS's own start of the
  simulator, at a load of 750 to 860 on three processors, within seconds
  of it. On the owner's Mac a first start of the iPad simulator did about
  725 processor-seconds of work in 388 processes, and a second start of
  the same simulator still about 417, so building first, limiting the
  build's parallel tasks or keeping a started simulator between runs
  could not make that load clearly lower; and `nice` did not move the
  priority of threads that carry a quality-of-service class there, as a
  program's threads usually do. In the background band a process runs,
  reads and writes, and uses the network only when nothing outside the
  band is waiting to, so GitHub's agent, the build and the watcher come
  first and the start-up work still has every moment they leave. iOS
  itself runs about two thirds of a started simulator's processes in that
  band; this adds the rest, for the start-up only. Held there from the
  boot itself, a first start on the owner's Mac had not finished after
  almost seven minutes, where it takes 19 seconds at normal priority,
  and finished two seconds after it was returned to normal priority (on
  Apple silicon the system runs background work on the efficiency cores
  when it can); in the captured jobs the agent kept in touch for the
  first three to four and a half minutes; so the band begins once
  `simctl bootstatus` says the simulator has started, or a minute after
  the boot if it has not said so by then. The script says both with
  files it creates with the shell alone, which the watcher, already
  running, reads every second: in the self-cancelled jobs, the program
  started once `bootstatus` returned came up only 7.9 to 10.9 minutes
  after the boot in five of seven and never in a sixth, while the
  watcher, once running, wrote its lines five to nine seconds apart at a
  load of 850. While the start-up work is lowered, the load average does
  not see it (below), so the fix is judged by no job cancelled by itself,
  by how soon the start-up work is lowered after the boot (a minute at most), by how soon an ordinary
  program starts during the start-up (in 70 jobs before, `simctl bootstatus`
  printed its first line 1.3 to 5.4 minutes after the boot, and the
  watcher began up to eleven minutes after it), and by the record, which
  now begins before the boot and says on each line how much of a
  processor GitHub's agent got, at what priority, and how many of its
  threads were waiting. **The return is checked, not assumed:**
  `scripts/simulator-load.py restore` makes the watcher stop lowering,
  returns launchd_sim first (every later process takes its band from it)
  and every process under it, in passes until a pass finds none it had
  not returned, so one started after the first batch is returned too, and
  then reads launchd_sim, SpringBoard and backboardd back, which iOS never
  runs in the background. Returning a process clears only the setting the
  script made: on the owner's Mac a round trip left every one of a
  settled simulator's 209 processes at the priority it had before.
  The return comes before the wait because the load average leaves out
  threads in the background band: on pull request #132's first CI run,
  with the wait before the return, every wait ended on its first
  readings and the start-up work, back at normal priority, ran during
  the tests (loads of 203 to 454). Adding the lowered simulator's
  threads running or waiting to the load, tried on the second run, did
  not hold the wait either (14 to 35 of them at the wait, and loads up
  to 419 in the UI jobs' tests and 527 in the unit job's): work held in
  the band also waits on the disk and the network, which a count of
  runnable threads does not see. With
  the return first, the wait reads the load as it was calibrated on
  2026-11-19, with the rest of the start-up work counted in it. A watcher that has not begun when the return
  comes is ended (it would lower the simulator once it began), and one
  that does not answer is asked to stop before it is killed. The same
  run showed GitHub's agent at priority 20, the utility band, below the
  simulator's daemons at 31: before this change the start-up work
  outranked it.
  **When the return cannot be confirmed, the run stops before its first
  test and fails,** saying what it found in the log and the record.
  Chosen over testing anyway with a warning: on a throttled simulator the
  strict limits of the tests that prove a phrase speaks on the first
  activation could run out and read as the app's fault, while a failed
  job that says why is seen and run again. No test, limit, retry or audit
  changes. The unit tests' wait reverses the 2026-11-19 line "the unit
  tests do not wait": with the start-up held in the background until the
  wait ends, unit tests started before it would meet that work at full
  priority, and twelve of the twenty cancelled jobs were "Unit tests".
  The cost, measured on this pull request's runs, is in its record. Not
  chosen: `nice` on GitHub's agent (above); the band from the boot
  (above); stopping iOS's background tasks, declined on 2026-11-19;
  keeping a started simulator between runs, which needs a new action and
  would remove less than half the work (above). Review findings
  declined on pull request #132: that `setpriority` with
  `PRIO_DARWIN_PROCESS` can change only the calling process (the
  zero-only rule is `PRIO_DARWIN_THREAD`'s; the record shows lowered
  processes at priority 4, and every CI return was confirmed by its
  read-back); that `restore` could signal a process given a dead
  watcher's number (macOS numbers processes in sequence, so the number
  would have to come round during the build, and `stop` already signals
  the same number); that a return that fails when the watcher stops
  early is only written to the record (no test runs on that path, the
  run shuts down the simulator it started, and `restore`, the only path
  to a test, fails the run on anything it cannot confirm); and that the
  record names the Mac and simulator it measured on (AGENTS.md asks for
  that). Revisit if a job is
  cancelled by itself again (read its `github-agent-log.txt` and the
  agent's lines in the simulator's record), if a return fails on CI, or
  when GitHub's Macs get more processors. Record:
  [`log/2026-11-22-simulator-start-in-the-background.md`](log/2026-11-22-simulator-start-in-the-background.md).
- **2026-12-13, default, reversible:** the Python checks that need no
  build and no simulator (`test-docs.py`, `test-hooks.py`,
  `test-privacy.py`, `test-agent-bridge.py`, `test-forbidden-code.py`)
  run in a job of their own, "Script checks", beside the unit tests (it
  waits for no other job), instead of inside "Unit tests" before the
  build. On a Mac, run them with `scripts/test.sh checks`;
  `scripts/test.sh unit` no longer runs them. They had come to fill the unit job's 60 minutes
  (2026-10-30, above): on main's last run before this change they took
  19.4 of the job's 44.9 minutes, and on pull requests #143 and #144
  they took 30.3 and 30.2, with the same 247 bridge tests taking 12.3
  minutes on one machine and 20.0 on another. Five runs of #144
  (8c04c52, 39e5f37, 35bebea, eb83f74, 275f067) and two of #143
  (06c4704, 66d1f75) were stopped at 60 minutes, with no test failed in
  the two whose logs were read in full (eb83f74, 66d1f75), and two more
  passed with 58.3 and 59.6 minutes used. Chosen over raising the unit
  job's limit to 90 minutes, which leaves the suites growing inside one
  job; the machine time stays about the same, since the suites move
  rather than multiply. **Required without a change to the ruleset:** the `main`
  ruleset requires "Unit tests" and "UI tests" by name, so "UI tests",
  which already runs however its parts ended, now also waits for
  "Script checks" and fails unless it passed; neither required name
  changes. **On a Mac image, not Linux:** the guard, the privacy hook and
  the bridge run on the owner's Mac, so their tests run on macOS too; the
  bridge's test of names that differ only in capitals runs only on a
  disk that does not tell capitals apart, as macOS's does, and is
  skipped elsewhere (one test, with three such cases, on #143's branch);
  and the scripts promise Python 3.9, the Mac's own `/usr/bin/python3`,
  which the job keeps using (it follows the Xcode the job chooses, as in
  the unit job before), where a Linux machine's newer Python would let a
  later feature through. **Sixty minutes of its own:** the slowest
  machine seen ran the hooks' tests 1.45 times and the bridge's
  1.62 times as long as main's last run; #143's larger bridge suite on
  such a machine comes to about 44 minutes with the checkout and the
  Xcode choice, so 60 leaves a quarter of the job spare and still stops a
  hung run within the hour. **Every check runs even after one fails,**
  and the run then names each that failed, so one push shows every
  failure; before, the first failure stopped the rest. Pull request
  #147, open at the time, adds two quick suites and source-check
  installs to the unit job; its suites belong in the checks mode, and
  `scripts/test-runner.py` now fails while any `scripts/test-*.py` runs
  in no job. Revisit if "Script checks" passes 45 minutes on a run.
  Record:
  [`log/2026-12-13-script-checks-job.md`](log/2026-12-13-script-checks-job.md).
- **2026-12-20, default, reversible:** a UI test slower than the
  3-second test limits launches with idle limits of a day
  (`--long-timeouts`, `AppTimeouts.long`; `idleLimits: .long` in
  `launchedApp`), not the real ones. Settings' idle reset stays 90
  seconds for people ("Settings resets when idle and never closes"), and
  launch arguments are read only in debug builds, so no build a person
  installs can have the long limits. They are one more value of the
  debug-only switch that already gave tests the 3-second limits
  (`--short-timeouts`), not a new kind of option. The test of the idle
  reset keeps the 3-second limit, and one quick test, `SettingsTests`'s
  privacy policy test, keeps the real limits (docs/LESSONS.md, "Machine
  load causes false failures"). Why: on CI a test's pace is set by the
  machine, not by a person. A single wait may last 90 seconds there
  (the scale of 3, 2026-11-17, above), and XCTest's own looks at one
  screen took over a minute on loaded runners, so the real limit ran out
  part way through tests that were not about it: Settings went back to
  its first screen, as it should, and the test then found the wrong
  screen. It failed `LibraryTests` on pull request #144's run of
  `96ba297` and on `main`'s run of `5ec638d` (after 77 seconds of
  looks, one per row), and `HomeSizesTests` on pull request #153's run
  of `b6f2a78` (after 66 seconds waiting for a screen to leave). The
  only difference a test could see from the real limit is a reset part
  way through it, which fails it, so the real limit tested nothing about
  the app there and added a race against the machine. **Reverses** the
  choice in
  [`log/2026-12-09-backup-resource-budget.md`](log/2026-12-09-backup-resource-budget.md),
  *CI on `96ba297`*, of a held drag between two audits over a longer
  idle limit, made so that test would still run Settings as it ships:
  the drag fixed one stretch, and the next stretch of the same test
  failed on `main` the same way. Chosen over more such drags (every slow
  stretch of every test would need one, and they change what the tests
  do) and over making each test fast enough (no test can promise that
  on a machine where one look can take a minute). Revisit if a test
  about an idle timer is written that cannot use the short limits.
  Record:
  [`log/2026-12-20-idle-reset-and-launch-crashes.md`](log/2026-12-20-idle-reset-and-launch-crashes.md).
- **2026-12-22, default, reversible:** a UI test that goes Back with the
  keyboard still up closes the app within a step or two, and goes on in
  a new launch with the same storage. In `LibraryTests`,
  `goBackWithTheKeyboardUp` taps Back, runs the checks given to it and
  closes the app itself, also when a check fails, and `back(to:in:)`
  fails when a keyboard is up, so no launch can go on past such a step
  by mistake. Why: on 2026-12-22
  `testAPhraseIsAddedChangedMovedAndDeleted` took 2,925 seconds on CI's
  iPad, against 38 to 90 in the 86 passing runs kept from 2026-12-08 on.
  From a tap on Back with the keyboard up, 48 of XCTest's waits for
  UIKit's animations ran out at 60 seconds each, and the job stopped at
  its limit, although animations were off (2026-11-13, above). XCTest
  keeps one count of running animations inside the app while a test
  drives it. The app was idle, answered every other question at once and
  drew almost nothing for those 48 minutes, so what stuck was the count.
  UIKit still runs an animation as Back takes a keyboard away with its
  screen: in the bundles of 72 passing UI test jobs, 36 of which take
  such a step, XCTest was waiting for one after 59 of 110 such Backs,
  always done within about a second of the tap, and after none of 108
  Backs from the same editors with the keyboard already away. Other
  projects that attached a debugger found the count wrong at the
  keyboard's own animation, with nothing left running
  ([FRUS-Explorer](https://github.com/joshbotts/FRUS-Explorer/pull/1320),
  [plusplus](https://github.com/plusplusinc/plusplus/pull/84),
  [persona](https://github.com/nwverse/persona/issues/7623)); in
  Brickson's build that part is inferred, not seen. A person cannot meet
  the wait, since nothing counts outside a test. The count goes with the
  app, so closing it limits a stall to about three minutes. It does not
  prevent one: about 1 such Back in 500 stalled in the bundles kept from
  2026-12-08 to 12-22. **What is checked:** what Back shows, and what
  the edit did to Home, before the app closes, since a new launch reads
  Home's phrases afresh and would hide an edit that never reached it;
  the tests now also show that a phrase and its change survive the
  closing. **What is given up:** no UI test goes on in the Library in
  the same launch after such a Back; docs/DEVICE-CHECKS.md, B2, step 5,
  does, on a device. **Where it does not apply:** Settings opened from
  typing on Home (`TypingOnHomeTests`) takes the keyboard away without a
  Back, and in 18 iPad bundles with that test XCTest never waited for an
  animation, so it goes on in the same launch. The cost is two more
  launches for each family, about 30 to 40 seconds on CI (87 to 96 on
  the iPad and 81 to 85 on the iPhone in three runs, against medians of
  54 and 53 in the 86 kept passing runs of each). Not chosen: closing
  the app after Save on New Category too, which also changes screens
  after typing (its field is turned off while the category saves, so the
  keyboard goes first, and in six runs on the owner's Mac XCTest was
  never waiting for an animation there); putting the keyboard away
  before every Back, which people do not do, and the iPhone's keyboard
  has no key for it; changing the app, which does nothing wrong and
  keeps the keyboard up after Save on purpose, ready for the next
  phrase; a longer job limit, which only buys more waiting; XCTest's
  private switches. So an "App animations complete notification not
  received" line right after such a step is this fault, cut short by the
  closing; anywhere else it is new and needs a look. That is only how to
  read a log: no check looks for the line yet, so none is told to ignore
  one. Revisit with each new Xcode, as for 2026-11-13. Record:
  [`log/2026-12-22-keyboard-up-back.md`](log/2026-12-22-keyboard-up-back.md).
- **2026-12-22, default, reversible:** UI tests launch the app so that
  it draws a new text size as soon as its run loop next turns, ahead of
  the screen's refresh. `launchedApp` passes `--text-size-redraw=first`;
  the app reads it only in a debug build with test storage, and then,
  each time the text size changes, queues a run loop block that lays out
  its windows (`LaunchOptions.applyTextSizeRedraw(in:)`). Why: Apple's
  two text-size checks (Dynamic Type and clipped text) run inside the
  app. For each of twelve sizes they set the size, turn the run loop for
  about a fifth of a second and measure whatever is drawn, without
  asking whether the app has drawn yet. The app draws on the screen's
  next refresh, on the owner's Mac about 4 thousandths of a second into
  that wait. When the app gets no processor time until the wait is over,
  that size is never drawn, the check measures the size before it, and
  it can report almost every text on the screen at once as "partially
  unsupported". Pausing the app there gives what four CI iPad runs showed
  from 2026-12-15 to 12-22
  ([issue #149](https://github.com/MiddleAgedBanana/Brickson/issues/149)):
  every sweep that failed was short of one size, on screens whose text
  grows at every size. A block queued from the change runs in the first
  turn of the check's own wait, ahead of that refresh, so a late turn no
  longer loses the size. Apple's documentation does not promise that
  order; with the app paused at the start of every wait, none of 1,656
  sizes went undrawn. **Nothing is excused:** no finding is retried,
  skipped or loosened, the check still measures what Brickson draws, and
  a text that does not grow was still reported in every measured sweep,
  with the option and without it. It also closes a hole: a size that is
  never drawn was never checked, and the check does not always say so
  (on the owner's Mac, 6 of 16 sweeps that missed sizes reported nothing
  on Brickson's own text). With the app paused at the start of each
  wait, `LibraryTests.testLongListsShowAPageAtATime` failed 6 of 6 runs
  there without the option and passed 12 of 12 with it. A person's
  launch draws on the next refresh, as every app does, and no fault a
  person could meet was found: a size the check missed was one it
  replaced a fifth of a second later. The cost: UI tests no longer see
  how soon after a change the app would have drawn by itself, which no
  test measures. Not chosen: trying the audit again or excusing the
  finding, which would hide a text that truly does not grow; fewer sizes
  or a check of our own, which would test less than Apple's; keeping
  iOS's wallpaper extensions from starting, which only makes a busy
  moment rarer; and drawing inside the change itself, which also ended
  the failure but adds each redraw to the check's wait: the longest
  sweeps already take up to 13 seconds on CI, and Apple's check gives up
  at about 15. Revisit when Apple's check waits until a size is drawn,
  or if a sweep misses a size again. Record:
  [`log/2026-12-22-text-size-check-race.md`](log/2026-12-22-text-size-check-race.md).
- **2026-12-24, default, reversible:** `LibraryTests` goes back to a
  restore question's end by fast swipes, and only when another check
  still needs it there; held drags stay for the crossings that prove
  something. Why: from 2026-12-20 the iPhone's part 2 took 65 to 84 of
  its 90 minutes. At the largest text a question is 5,200 to 5,900
  points long, and each of Apple's two text-size checks leaves it near
  its top; the way back was 21 to 24 held drags, about 95 seconds, ten
  times over in five audited questions. **What is still checked:** every
  kind of the audit starts with the last choice whole in view
  (`showWhole`), and the Restore question twice and the recovery
  question once are still crossed whole by held drags, which show that
  a question moves only with the finger. **What is given up:** the
  held-drag crossings that happened only as a way back. By the same
  change `HomeRestBoardTests` run in part 1 and `HomeReachabilityTests`
  in part 3, so part 2 holds `LibraryTests` and the class it must run
  after. In the two runs measured, the iPhone's part 2 took 55 minutes,
  on a machine as slow as the 84-minute run's, and 47; the next longest
  UI test job, the iPad's part 2, took 45 and 49. Not chosen: a longer
  job limit, which only hides the slowness; a fourth part, more Mac time
  for a problem one class makes; fewer kinds of audit or text sizes,
  which would check less. That is clear of the 90-minute limit, but
  still about the 45 minutes at which the 2026-11-16 entry asks for
  another look. The next step is `LibraryTests` split in two classes,
  left for a change of its own. Record:
  [`log/2026-12-24-ci-headroom.md`](log/2026-12-24-ci-headroom.md).
- **2026-12-25, default, reversible:** the test that the command guard
  answers its longest commands in time (`assertInTime` in
  `scripts/test-hooks.py`) keeps its limit of 4 seconds by the clock,
  and measures an answer past it again, up to three times: it fails when
  all three are past it, and at once at 10 seconds, when Claude Code
  stops the guard. Why: one slow moment of GitHub's machine turned
  "Script checks", and the required "UI tests" with it, red on three
  pull requests that touched neither the guard nor its tests (#158, #161
  and #162: 5.1, 5.6 and 4.6 seconds), in runs that took an ordinary time
  as a whole. The guard writes nothing down between two answers, so a
  slow one is slow every time and still fails. **What is given up, for
  the owner to accept with the pull request:** the test passes as soon as
  one of three answers takes under 4 seconds, so a guard that takes 4 to
  10 seconds in only some answers, even two of every three, can pass, and
  so can one that has grown to about 4 seconds. Not chosen: the guard's
  processor time in place of the clock (this pull request's first
  version), which let a guard that waits 4 to 10 seconds every time pass
  and helped little, since on the cloud machine where it was measured a
  slow moment counted as work too; a longer limit, which would let a
  guard grow slower unseen. Revisit if the check fails again for a guard
  that did not change. Record:
  [`log/2026-12-25-guard-timing-check.md`](log/2026-12-25-guard-timing-check.md).
- **2026-12-31, default, reversible:** the agent bridge's tests run in as
  many processes at once as the machine has processors, and the twenty
  that fail when something took too long (`by_the_clock`) run after them,
  on their own. `python3 scripts/test-agent-bridge.py` does this by
  itself, so no command, workflow or habit changes; with a test's name it
  runs that one as before. Why: "Script checks" took 35.1 minutes on main
  and 38.7 and 40.5 on the two runs of the next bridge pull request, of
  which the bridge's tests took 25.3, 29.1 and 30.8, one after the other
  on a Mac with three processors. The bridge's next changes add some
  sixty tests, which would bring it to the 45 minutes at which the
  2026-12-13 entry above asks for another look, and past its limit of 60
  on the slowest machine seen there. Chosen over a longer limit, which
  hides the growth; over a second job, which takes one more of the few
  Macs GitHub gives a run; over fewer tests; and over running the checks'
  files beside each other, since the guard's tests time its answers
  (2026-12-25, above). **What keeps it honest:** a failure in any process
  fails the run and is shown whole; a process that ran fewer tests than it
  was given fails it too, whatever it said; and most tests that time
  something without the mark fail a test. A run told to stop interrupts
  the commands of each process and lets it end the test it is in, so
  nothing a test started is left; told again, or after a minute, it ends
  every process with all that the system still shows as started by it. Not
  followed there: a command in a session of its own whose starter has
  already ended, which then belongs to nobody. Finding it would take a
  reading of every process all through every run, and could still miss one,
  for a command that ends by itself (the longest one in these tests waits
  ten minutes) and that the first stop lets its own test clear away.
  Revisit if a bridge test fails in a full run and passes alone.
  Record:
  [`log/2026-12-31-bridge-tests-side-by-side.md`](log/2026-12-31-bridge-tests-side-by-side.md).

## Guards for Apple's look

*2026-11-15. Default, under the owner's standing word of 2026-11-15 that
objective engineering is the threads' to decide; reversible if the owner
objects ([record](log/2026-11-15-guards-for-apples-look.md)).*

The owner wants Brickson to read as an app Apple made. Some of what
that takes, from Apple's Human Interface Guidelines and API pages and
from AGENTS.md, can be decided from the code alone.
`scripts/forbidden-code.py` checks those rules in the same run as *A
check for code the app must never contain*, so a review can no longer
miss such a regression. Each finding names its rule, why it matters to the person using the app, and
what to do instead. Nothing the app shows or does changed.

- **What it refuses**, in the Swift of the targets that ship: Liquid
  Glass or a see-through material added by the app (`glassEffect`, the
  glass button styles, `Material`; invariant 6 and *Solid fills on Home,
  system glass elsewhere*, whose system bars keep their glass with no
  code); a `PrimitiveButtonStyle` or a call to its `trigger()`, which
  decide themselves when a button fires (invariants 1 and 9); a button
  that repeats while held (invariant 10); a picture that is not an SF
  Symbol, in code or as a file, the app icon and custom symbols
  (`.symbolset`, named by a literal) apart; Ultralight, Thin and Light
  weights; a fixed text size (`.system(size:)` or UIKit's system font
  with a number, bare or in `CGFloat(…)` or `Double(…)`; a custom font's
  `fixedSize:`; `UIFont(name:size:)` with a number in a file that never
  scales a font with `UIFontMetrics`); circular corners and the deprecated
  `cornerRadius(_:antialiased:)`; an accessibility setting or Bold Text
  written into the environment, which hides the person's choice; a
  `ButtonStyle` that never reads `configuration.isPressed` or another
  value's `isPressed`, in its own code or in a view of its file that it
  names (another style's press state, or a property of its own called
  `isPressed`, does not count); `.textCase(.uppercase)`; a context menu, swipe action, swipe to delete, drag to move or drag and
  drop (invariants 1 and 3); a system alert, confirmation dialog or
  action sheet (invariants 3, 4 and 10; *Settings is a cover with a fixed
  safety bar*), since the system places its buttons itself: measured in
  the iOS 27.2 Simulator, a confirmation dialog opens with its first,
  destructive item nearest the spot just activated, and on the iPhone
  directly under it, so a repeated activation by Dwell, Snap to Item or
  a switch's auto-select meets that item next (docs/EXPERIMENTS.md,
  SIM-13, measured in pull request #115); a toggle (invariant 10); a view given the button trait,
  a default accessibility action or "responds to interaction"
  (invariants 1 and 2); an empty `catch` (invariant 5); the old clocks
  (`CACurrentMediaTime` and the like; AGENTS.md, *Workflow rules*); a
  hover effect that lifts. `onTapGesture` and the other gestures were
  already refused.
- **Choices made.** Glass is refused in the whole app, not only Home:
  this decision gives the system's components their own glass and the
  app none. Repeating is refused on every button, not only the speaking
  ones, because which control speaks cannot be read from the code and
  every control can be reached with a held switch or a dwell. Named
  accessibility actions, escape and magic tap are allowed: they add a
  way in, not a second meaning for one.
- **Scope.** The targets that ship: every target that is not a test,
  except an application target that `project.yml` leaves out of every
  archive, so it is never uploaded (`SKIP_INSTALL` true for every build, where XcodeGen reads it: under
  `base`, or straight under `settings` only when it has no `base`,
  `configs` or `groups`) and naming no settings group, which could turn
  it back off, such as the experiments' probe app, which keeps every
  other rule. A framework or extension ships
  inside the app whatever its own setting says. If every application
  target is marked so, the check stops with status 2.
- **Known exceptions.** Where today's code breaks one of these rules and
  the fix would change what a person sees, the place is named in
  `KNOWN_EXCEPTIONS` (rule, file and type, with how many times its code
  breaks the rule) and in docs/HANDOFF.md, *Known gaps*, as an input to
  the new design. It excuses nothing else, not even one more break of
  its rule in its type (a call to `trigger()` is a rule of its own, so
  the exception for a `PrimitiveButtonStyle` never excuses one), and one
  the code no longer needs as often, or whose file is gone or in no
  target that ships, is a finding of its own. A file moved with its whole folder is not: the check
  cannot tell that from another repository's checkout, so its tests fail
  instead, and the moved code is checked at its new place. There are two,
  both in Settings: `SettingsRowButtonStyle` and `SettingsPairLabel`.
  Adding one is an exception, which *Code Review Rules* flags for the
  owner. These two were proposed in pull request #114, not accepted by
  it: the owner's merge accepts them until the new design replaces
  both places, and declining them means that design
  comes first, since fixing either now changes what a person sees.
- **Not guarded, and why.** Each needs judgment, a screenshot or a
  device, or would raise false alarms: two layers and hierarchy;
  colour's meaning, placement and four appearances (the colour tokens'
  own tests hold those); concentric and capsule shapes and sharp
  corners (geometry); symbol meaning and rendering modes; motion and
  Reduce Motion; sizes and places (the layout engine's tests hold
  them); words, branding, the app icon and inactive windows; a setting
  for appearance inside the app (the only `preferredColorScheme` is the
  UI tests' launch option); system typefaces (Apple allows a custom
  headline font that follows Dynamic Type and Bold Text; its fixed size
  is refused); Heavy and Black weights (Apple prefers Regular to Bold
  but warns only against the light ones); an error interpolated into a
  crash message (whether it can hold a person's words is judgment);
  intervals between `Date`s (right for calendar time people read); caps
  on Dynamic Type (`textSize` caps on purpose); menus, steppers and
  sliders (allowed on family screens); an empty handler for one kind of
  error (`catch is SomeError {}`), which can be the recovery, as where
  removing a draft finds the file already gone and every other error is
  thrown on (only a bare `catch {}` is refused); words typed in capitals
  (`Text("DELETE")`), which a script cannot tell from an acronym such as
  "OK" or "SOS"; a custom UIKit font with a fixed size in a file that
  scales another font, since `UIFontMetrics` often scales a font in
  another statement and a script cannot follow which.

## Personal details stay out of the repository

*2026-11-06. Default, asked for by the owner through the project's
coordinator; the owner keeps the private list and sets it up (below)
([`log/2026-11-07-privacy-check.md`](log/2026-11-07-privacy-check.md)).*

The repository is public, and so is everything pushed to it. A commit
stays readable on GitHub after it is undone: in the pull request that
carried it, in forks and in copies other people have made. So a name or
detail that must not be public has to be stopped before it is pushed.
Before this, nothing looked for one: `scripts/test-site.py` looks only
for words about price, and GitHub's secret scanning looks for passwords
and keys, not names. A local script compares the text with the list
and the built-in patterns. It sends neither the list nor the text to a
scanning service. The pre-push hook does contact the push destination
to learn which commits it already has.

**What it looks for** (`scripts/privacy-check.py`):

- **Words on a private list** the owner keeps: names, nicknames, user
  names, addresses, anything that must appear nowhere in the repository.
  The list is never committed and never printed, and agents never read
  it. An entry matches as whole words in any capitals, with its words
  joined by spaces, line breaks, punctuation, markup (HTML or SVG tags,
  a Markdown link's address, RTF's formatting) or nothing (camelCase),
  where the paragraph before it is kept apart (an HTML block's tags and
  RTF's paragraphs, lines, tabs and cells end one), with a plural
  ending, with or without its accents, and with invisible characters and
  HTML, URL, `\u` and RTF escapes undone, and with `\n`, `\r` and `\t`
  (JSON's and code's line breaks and tabs) read as spaces.
- **Built-in patterns**, which need no list: email addresses (except
  those at example domains, GitHub's own (github.com and the addresses
  under it, such as the no-reply ones commits are signed with),
  every address at `openssh.com` itself (not under it), where OpenSSH
  writes the names of its key types (`sk-ssh-ed25519@openssh.com`, which
  a security key's signature holds), the services agents sign commits
  with, a picture's scale in its name
  (`icon@2x.png`), and the support address the website publishes, which
  may appear only on the website's pages and as the address the owner's
  own commits are signed with); phone numbers written with separators,
  brackets or a leading `+`, however they are spaced, dashed, ended or
  escaped (an HTML entity, a `tel:` link's `%2B`), with or without an
  extension, and any number a `tel:`, `sms:`, `callto:` or `facetime:`
  link holds (except numbers kept for fiction, such as 555-0100); a home
  folder's name (`/Users/<name>`, `/home/<name>`, `C:\Users\<name>`,
  also after a compiler flag such as `-I` and under
  `/System/Volumes/Data`, except stand-ins such as `/Users/you`); the
  place a photo or video was taken, recorded inside it (in XMP, a
  coordinate with any number but zero, however many zeros it starts
  with; zeros alone are what a camera with no fix writes); and a second
  support address on the website.
- **Everywhere text can hide:** every file and every file's name, in
  UTF-8, UTF-16, UTF-32 or Windows Latin text; the text inside files people do
  not read as text, never their pixels: a picture's camera notes,
  comments, XMP and IPTC (PNG, JPEG, GIF, HEIC, TIFF, WebP, and the
  profiles ImageMagick writes into a PNG), a PDF's information,
  bookmarks and page text (compressed with Flate, ASCII hex or ASCII85,
  written in hex or UTF-16, or shown through a font's ToUnicode map;
  read as one run, piece by piece, and line by line, joined within a
  line and apart where the page moves to another),
  the files inside a ZIP and the documents built on one (Word, Excel,
  PowerPoint and OpenDocument, whose words formatting splits are read
  joined within a paragraph, and Pages, Keynote and Numbers, whose text
  sits in compressed `.iwa` records), RTF (whose words formatting splits
  are read joined within a paragraph), sound and video tags (MP3, MP4, M4A,
  MOV, WAV) and the place a video records, and pictures embedded in a
  page as `data:` addresses; commit messages, and the names and
  addresses commits are signed with (the name, the address and
  whatever else the line holds by every rule text gets, so an address
  written with accents or escapes, or a phone number, is found, and
  every address in the address's place, which git keeps as it is
  given: with a trailing dot, a comment or a second address joined on);
  branch names, and tag names,
  taggers and messages, including the tags a tag points to; what a
  commit changes in a file that is not UTF-8, read both ways, as the
  whole file is; a file's content the GitHub API is sent in base64 (the
  Contents API, a Git blob), decoded, and the file name the Contents
  API's address gives it; and on GitHub, a pull request's
  title, description and branch name. Text read
  exactly from a file's fields gets every rule. Text only guessed from
  runs of readable bytes is checked for list words, lower-case addresses
  and home folders alone, because random bytes look like the rest.
- **How a push is read.** Each change is read with three unchanged lines
  around it, so a name whose parts sit on neighbouring lines is found
  when a commit joins them, by adding one of the lines or by removing
  those between; what unchanged neighbouring lines already held is not
  new. A file whose changed lines do not hold its text as the file is
  read is read whole, as a binary file is: a PDF or another format git
  takes for text, text in UTF-16 or UTF-32 (which git shows as lines
  when the `diff` attribute says so, or by itself where UTF-16 holds no
  zero byte), and a picture's base64 wrapped below its `data:` address.
  A merge is read for what it adds beyond merging cleanly (one of
  three or more branches, against its first parent), and so is a merge
  still being committed. Commits and tags are read as a push sends them,
  whatever `git replace` or git's display settings (signatures,
  `log.showRoot`, the encoding `i18n.logOutputEncoding` writes text in)
  show: each commit both as git shows it in UTF-8, converted from the
  encoding the commit names, and as git keeps it, since a label can
  misdescribe the bytes and git shows a message only up to a zero byte,
  with every header but the object ids of its tree and parents, each
  with its continuation lines, and a merged tag (`mergetag`), read as a
  tag is. A signature's armor is read as text, as it can hold a
  comment, and the bytes its base64 holds by their format, as they can
  name the signer: an OpenPGP signature's signer's user ID, policy and
  readable notations, an X.509 signature's certificates' names and
  addresses, and an SSH signature's readable runs, as a binary file's
  are. The base64 itself is not read as text, as it is full of runs
  that look like words; a block that is not a signature's is. Text that is not UTF-8 is read both as
  UTF-8 and as Windows' Latin, UTF-16 as UTF-16, and text with zero
  bytes also without them and as UTF-16 and UTF-32; a place that
  several readings find is reported once. A push of a tree or a blob, or of a tag of one, is
  refused, as its files would go unread.

  **Reversal, 2026-12-09, revised 2026-12-11 (#145).** The hook used to
  trust a local tracking ref when the remote's fetch address matched the
  push address. A deleted branch, a change of destination or a forged ref
  can leave a commit in that local record even though the destination
  lacks it. The hook now skips only history reachable from existing tips
  Git supplies for the refs being updated and from refs advertised by
  the destination. Only objects available locally that resolve to commits
  count, including annotated tags of commits. One `git cat-file --batch-check`
  checks all advertised IDs.

  For a network push this costs an extra network call. The hook passes
  Git's resolved location to `git ls-remote --refs` in an isolated bare
  Git directory so a remote name or URL rewrite cannot redirect it a
  second time. Git expands includes when reading the original settings.
  The lookup copies selected connection and authentication settings even
  from included files, but leaves out the include directives, remote
  aliases and URL rewrites. A key without a value means true. The lookup
  disables Git's terminal prompt and limits `ls-remote` to ten seconds.
  As with the push, Git can still run configured programs, including
  SSH commands, credential helpers, proxies, permitted transport helpers
  and askpass programs. These can have their own prompts.

  The checker reads Git's records as bytes. Only a line feed ends a
  record. A tab separates an advertised ID from its ref, and single
  spaces separate the four hook fields. Unicode in a ref stays in its
  name. Bad hook input stops the push. If the lookup fails or any record
  is malformed, the checker warns before reporting findings and discards
  the whole advertisement. The existing tips Git supplied still count.
  For new refs alone, the check then reads all reachable history, so it
  may report a finding in a commit already published.

  **Known gap.** The separate `--outgoing` check still uses local tracking
  refs. It also runs before a destination is chosen, including in the
  agent bridge, so it stays local. A stale or forged ref can hide an
  unpublished commit from it. An agent without the list and hook gets
  only this estimate with built-in patterns from `--outgoing --no-list`.
  CI runs after publication.
- **No exceptions.** No line can be marked as allowed, and the list has
  no allowances: an entry holds only what may appear nowhere, so leave
  out what the repository publishes on purpose, such as the developer's
  name on the website. When an entry also matches ordinary words, make it
  longer (a full name rather than a first name) or start it with `=` to
  match its capitals only; `--status` says how many places each entry
  matches, by the entry's number, never its words.

**Where it runs.** Every gate but the last acts before anything is
public:

1. **Before every push, on the computer pushing.** Git's pre-push hook,
   `.githooks/pre-push`, checks the commits, branch and tags the push
   would send, and refuses the push when it finds something. Git runs it
   only in a checkout that has turned it on, once, with
   `git config core.hooksPath .githooks` (every worktree of that
   checkout shares the setting). It needs the list: without one it
   refuses every push and says how to set one up. Never skip it
   (`--no-verify`). Git runs the hook in the checkout the push is made
   from, whichever branch the push names, and says nothing when that
   checkout has none: from a checkout of a branch made before the check
   reached main, every push, of any branch, goes unchecked until
   `origin/main` is merged into the branch checked out there (with a
   merge commit, never a rebase). `--status`, run there, says so.
2. **Before a commit or a post, in Claude Code**, where the guard runs
   (AGENTS.md, *Guardrails for agents*). The guard checks a commit's
   message and trailers (a message file as UTF-8, or, where it is not
   UTF-8, also as Windows' Latin and as Latin-1, which is how git
   writes such bytes, and as UTF-16 where it starts with a byte order
   mark; one kept in another encoding that `i18n.commitEncoding` names
   is read at the push), and a message or author it takes from another
   commit as git does, both converted to UTF-8 from the encoding that
   commit names and as git keeps it, which git copies where
   `i18n.commitEncoding` names the same encoding, each read like a
   message file (`-C`, `-c`, `--fixup`, `--squash`, `--amend`, a pending
   `MERGE_MSG` or `SQUASH_MSG`, a cherry-pick's author); its author and
   committer, as given in the
   command and as git reads them where the commit runs, configured ones
   included, by the rules a commit's are checked by; its staged changes
   and the files the same command adds (each from the folder its
   `git add` runs in, and ignored files too when the add is forced); and
   the text a command or GitHub tool would put on GitHub: a pull
   request, an issue, a comment (`reopen --comment` too), a review, a
   label, a gist and its files' names (a renamed one's too), a key added
   to the account or a repository (`gh gpg-key add`, `gh ssh-key add`,
   `gh repo deploy-key add`: its file, or stdin, and its title), an
   autolink, a file, a branch's name (`gh issue develop`'s too), a
   release's tag, a repository's or a fork's name (a new repository
   named after its `--source` folder, or made by the GitHub tool, too),
   a topic, a project's text, an Actions variable, by gh's own names
   for a command (`gh pr new`) as well, a request's body read from a
   file it names (`gh api --input`, curl's `-d @file`, and HTTPie's
   `field=@file` and standalone `@file`, which HTTPie sends whole, as if
   from stdin), and base64 in a request however
   its JSON spells it, and every word a gh command that publishes is
   given as written (so a value option it reads as a switch hides
   nothing). It
   reads the command a program runs as its own: after `env`, `timeout`,
   `stdbuf`, `setsid`, `caffeinate`, `xcrun`, `chrt` and the like, and in
   `find -exec` and `-execdir` (also inside find's `( )`), `flock`,
   `watch` and `script`, with their options read as those programs read
   them (an abbreviated long option as getopt reads it, `script -t` both
   as a Mac's and as Linux's `script` reads it, and an option it does not
   know refused), and a `sh -c` script find runs with the found files as
   its arguments. A GraphQL request
   writes only through its query, so its other fields are read as
   variables. The guard refuses an `--author` that is not
   `Name <address>`, which git takes as a pattern for the latest
   commit whose author it matches: which commit that is depends on the
   locale, the log encoding and `.mailmap`. It refuses a push from a checkout whose pushes skip
   the hook or whose branch has none (made before the check reached
   main), whichever branch the push names; a push after a command in the
   same call that may change what it runs, because the guard reads the
   hook before the call runs: a `git config` change to `core.hooksPath`,
   the `core` section or an included file, another branch or commit
   checked out (a new branch made where HEAD is changes nothing), or a
   file written, removed or given another mode in `.githooks`, git's own
   folder or settings files or `scripts/privacy-check.py`, or where the
   guard cannot place it (inline code, a patch, a stash, a target the
   shell builds); `gh repo create --push`, which pushes the source
   folder's commits itself, past the guard's push rules (create the
   repository, then `git push`), with it `gh repo create` given no words,
   which asks and may then push, and one given an option or operand the
   shell builds or expands (a variable, braces, a pattern); any gh
   command under `script` or `unbuffer`, through a shell or another
   program they run too, whose terminal lets gh ask for what it is not
   given (a title, a body, an editor's text) and read answers the guard
   does not, and lets `gh pr create` with no `--head` ask where to push
   the branch and push it; a recovery file (`gh pr create` or `gh issue
   create --recover`), whose title and body gh publishes; text gh takes
   from an editor even with no terminal (`gh pr comment` and `gh issue
   comment --editor`, and `gh gist edit` given no file to put in, add or
   remove); a title and body `gh pr create` fills in from the branch's
   commits (`--fill`, `-f`, `--fill-first`, `--fill-verbose`), which with
   `--head` need not have been pushed, so the hook has not read them;
   `gh copilot`,
   which runs the Copilot CLI agent; a gh option before the command's name
   (`gh pr --squash=true merge 5` merges; `-R`, `--repo` and `--help`
   excepted), which gh reads as the command's own; a gh command that is
   not one of gh's own or an alias gh had before the call (an extension,
   `gh extension exec` among them, or an alias the call sets), and an
   alias used after the call changes
   gh's aliases or may write its configuration; a shell alias the
   command defines, which the shell expands on a later line; a release
   asset upload (`gh release create` given files, `gh release upload`,
   or a request to GitHub's uploads host), whose contents, an archive's
   included, it cannot read; a git command in a folder the
   shell computes, a commit that chooses another repository, work tree
   or index than its folder's (`--git-dir`, `--work-tree`,
   `core.worktree`, `GIT_DIR`, `GIT_INDEX_FILE` and the like, whose
   staged changes the check cannot follow: commit with `git -C`
   instead), any command that names the list, the config folder
   that holds it (a recursive read of that folder reaches the list
   without naming it) or a glob that could reach either, at the default
   place and where `XDG_CONFIG_HOME` puts it, in any case (the Mac's file
   system finds `Brickson` at `brickson`), read from each folder the
   command runs in or reads from (after a `cd`, its options and its
   redirections, and a program's own `-C`, also in a cluster, as
   `--dir` and in tar's old first word), through `..`, `~` (the
   account's home when `HOME` is unset), `~+`, `$HOME`,
   `$XDG_CONFIG_HOME` (as the command sets them, with `=` or `+=`, from
   `~+` or `$PWD` too, and the hook's where the shell builds them), the
   shell's defaults for them (`${XDG_CONFIG_HOME:-$HOME/.config}`, read
   both ways), `$PWD`, a link (`..` after one is taken as the system
   takes it), braces (every number of a range; braces in quotes are
   text) and each part of `CDPATH`, or of an assignment, that a `:`
   starts; a glob alone at the start of a relative word that could name
   a config folder (`.*`, as a regular expression writes it too) where a
   part of the command runs near one, or in a folder the guard cannot
   tell, where code an interpreter or another program that runs code
   (awk, php, lua, make; each known by its name with or without a
   version on it) runs in the command may move it, or a program
   it starts, to another folder (`chdir`, a shell's `cd`, or a folder
   it gives a call) or names the home folder (`expanduser`, `HOME`
   written out as it is, in capitals and as a word of its own, however
   the code around it is spelled, and the like; not a name the code
   builds from pieces or spells another way, a variable whose name only
   ends in `HOME`, a tilde, or the home folder found some other way),
   words in
   the code's own text included, where the command hands the glob to code
   the guard cannot read (a script, or a program run from its file
   whatever its name and even with its code on the command line, given
   the glob as a word of its own, or code read from a pipe, as a
   GNU sed script that runs a shell command is; an option of sed, awk
   or a script runner that the guard does not know as one that loads no
   code counts as one that does, and so does a word after a script
   runner's inline code unless the program's own documentation says it
   hands that word to the code), or where a word in it hands a program
   the home folder, a folder above it or a config folder
   (`find ~ -name '.*'`), but not
   elsewhere, so that a search in the repository goes through
   (*Owner's call, 2026-12-11*: keep that narrowing, with these checks
   for what it freed beyond the folder a command runs in, so long as
   they take back no ordinary search; judging all such code, or every
   word the guard cannot place, would have refused 45 and 41 of a set
   of 172 real commands with such a glob, so neither is done); any that sets `HOME`, `XDG_CONFIG_HOME`, `CDPATH` or a
   variable git reads (`GIT_DIR` and the like) with `for`, `select`,
   `read`, `mapfile`, `getopts`, `printf -v`, `${NAME:=…}` or a
   `declare -n` reference, whose value it cannot read; a command whose
   `cd` lines, each of which may fail, leave more than 1024 folders to
   follow, or that needs more than 400 answers from git on the way (a
   `cd` followed by `|| exit`, or after `set -e`, leaves no second
   branch; or make each step a subshell, `(cd sub && make)`); and any
   that prints the whole environment. It runs before the file tools too, and
   refuses them the list and its folder at both places (and Grep a
   folder that holds them). It also
   refuses what it cannot read before the command runs: text the shell
   builds from a variable or another command (an unquoted here-document
   holding `$` or a backtick included, and a word whose text appears
   elsewhere in the command in quotes: the guard cannot tell which of
   the two a value came from), a process substitution, stdin
   from anything but the command's own here-document (`gh gist create`
   and `gh gpg-key add` given no file read it), a file the same
   command writes and then publishes or commits (a redirection after
   `( … )` writes its target; a copy writes only its destination), a
   change to the index in the same command as a commit from it
   (`git apply --cached`, `--index` or `--3way`, `git am`,
   `git stash pop` or `apply`), a commit identity the same command
   sets with `git config` (`user.*`, `author.*`, `committer.*`), and a
   commit that reuses a commit by a name, or takes a pending message or
   a cherry-pick's author, after an earlier command in the same call that
   can move it or leave one (a reset, a branch checkout, a merge, a
   commit, a cherry-pick, a write in git's folder for `HEAD`; a fetch,
   a tag, a stash, a note or a reflog entry taken out for other names;
   reads and path checkouts move nothing, a listing such as `git tag -l`
   is a read, and `git tag -a` is not), a reflog or `ORIG_HEAD`-like
   name after a settings change, and a pending message the same call
   writes: it reads them before the call runs. A `--no-` form
   (`--no-author`, `--no-file`, `--no-message`) undoes the option
   before it, as in git. Write
   the text in the command, in a quoted here-document (also as
   `"$(cat <<'EOF'`, the text, then `EOF` and `)"` on the next line,
   whose body is text, never shell code), or in a file written by an
   earlier command and passed with `-F`, `--file` or `--body-file`.
3. **By hand.** `python3 scripts/privacy-check.py --outgoing` checks the
   branch name, commits outside local tracking refs (see the gap above),
   staged and unstaged changes, untracked files and files left in
   conflict. It reads conflicted files whole.
   `--text -` checks a draft given on stdin, such as a pull request's
   description or a comment, before it is posted (`--text FILE` reads a
   file, and names it by number when its name holds a finding);
   `--history` checks
   every commit on every branch.
4. **In CI, the alarm.** A job of its own, "Privacy check", runs main's
   own copy of the check, with the list from the repository secret
   `BRICKSON_PRIVATE_WORDS`, over every file, the commits being merged
   and the pull request's text. Its log is public, so it shows only how
   many of each kind it found, never where. By then the commits are on
   GitHub, so a finding there means what it found is already public
   (below). The list reaches that job alone, on a machine of its own,
   where nothing from the pull request runs: a value a job is given
   stays in its machine's memory for the whole job, where any later step
   could read it. Main's copy runs there with nothing from the run but
   what it needs, so the pull request's own code never reads the list
   (`scripts/test-runner.py` fails a workflow that gives the list to
   another job or step, runs anything beside it, or names it in a
   comment, where GitHub reads `${{ }}` too). "Unit tests", a check the
   `main` ruleset requires, waits for that job and fails unless it
   passed. The workflow file itself is the exception: for a
   branch of this repository, GitHub runs the pull request's own copy
   of the workflow, with the repository's secrets, as soon as it is
   pushed, before anyone has read it. Cloud agents cannot push workflow
   changes; whoever can (the owner, an agent on the owner's Mac) reads
   every change to `.github/workflows/` before pushing it, and never
   gives the secret to another job or step. A run GitHub gives no secrets
   (a fork's pull request, Dependabot) checks the patterns only, and
   says so. Until main has the check, the pull request that adds it runs
   its own copy in "Unit tests", without the list.

**When something is found:**

- Not yet pushed: change it, then `git commit --amend` for the last
  commit, or `git reset --soft @{upstream}` (`origin/main` on a new
  branch) and commit again. Commits that were never pushed may be
  rewritten; pushed ones never are (AGENTS.md, *Workflow rules*).
- Already pushed: stop, and tell the owner the place and the kind the
  check printed, nothing more. What to do about published history is
  the owner's decision.
- Never repeat, quote or describe what was found, anywhere: in a
  command, a message, a thread, a log record or a pull request.

**What it cannot catch:**

- a detail that is not on the list and matches no pattern, such as a
  description rather than a name;
- words drawn in a picture's pixels or a scanned page, so look at every
  picture and screenshot before committing it;
- page text in a PDF font with no ToUnicode map, or in a stream encoded
  with a filter other than Flate, ASCII hex and ASCII85 (such as LZW);
  a list word a PDF shows in pieces on a rotated line after other text;
  an XMP coordinate written in an element nested in its own
  (`rdf:value`) rather than as its text or an attribute;
  encrypted PDFs and archive entries;
  anything past 64 MB of inflated content in one file, or nested more
  than four files deep;
- a list word shorter than eight letters in metadata the check does not
  read field by field (a format not named above);
- a phone number with no separators (ten digits in a row), a
  seven-digit local number, or one written the national way outside
  North America (with a leading 0, no `+`), unless a phone link holds
  it: each looks like too many other numbers;
- a name whose parts are more than three lines from any change in a
  commit, which only the whole-file reading (CI, or the script with no
  options) finds;
- text a person writes on GitHub's website, and a pull request's title
  or description edited after its last push (CI reads them when the pull
  request opens or is pushed to; check an edit with `--text -` first);
- in the guard, a file written by a program it does not recognise (a
  script, a build tool, `git checkout`, `restore`, `merge`, `reset` or
  `pull`) in the same command that commits or publishes it; a GraphQL
  request that never says `mutation`, which it takes for a read;
  environment printing other than the forms it refuses (`ps eww`, a
  script); commit names set through `--config-env` or a configuration
  file another one includes; commits that `git am`, `cherry-pick`,
  `revert`, `merge -m`, `commit-tree` or a rebase make (the hook reads
  them all before a push); a git alias defined earlier in the same
  call, and a mistyped command that `help.autocorrect` runs; a hook
  changed by a program it does not recognise, or by a merge, pull or
  rebase, in the same command as a push; a recursive read of a folder
  that holds a config folder (`grep -r . ~`); a glob alone that a
  program matches in a folder the command does not show the guard
  (code in a script's file or from a pipe, a folder code names other
  than the home folder, or a folder a variable or a pipe gives a
  program), which the guard refused, before that narrowing, only where
  the command's text held `.*` alone;
  a relative path after a
  `cd` it cannot place (to a folder the shell builds otherwise than
  through `$HOME`, `$XDG_CONFIG_HOME` or `$PWD`, or gives as a default
  it builds, `cd -` and `~-`, or a `cd` that `eval` or `source` runs, or
  a `cd` after `set -P`, which makes it follow links), through a link
  the same command makes, or through a glob that matches a link and is
  followed by `..` (`~/l*/../b*`); a word longer than 64 KB, and the
  words past the 1024th, or past 2 MB of text, that braces make; a
  command run by a program it does not know as one that runs commands;
  a `find -execdir` inside find's `( )`, whose folder it does not place;
  a terminal a program gives what it runs in its own language
  (`expect`, `socat`, `ssh -t`), where gh can ask for text and read
  answers the guard does not;
  a GitHub host whose letters curl's IDNA library maps to ASCII where
  Unicode's compatibility mapping and case folding do not; inline code
  that writes in git's folder without naming git, `HEAD` or `refs`,
  before a commit that reuses another's message or author; and base64
  of eight bytes or fewer, which is too short to tell from other words;
- a file name that is not UTF-8 (a Mac cannot make one), or a branch
  or tag name a push names that is not: a file's text is still read
  from commits, and a binary one stops the check;
- in the guard, an encoding's name a setting (`i18n.commitEncoding`)
  writes into a commit, which the push reads;
- in an SSH signature, or one in a format the check does not read
  field by field, a name or address that is not a run of eight
  readable bytes, as text guessed from a binary file's bytes must be;
  and an OpenPGP notation's name, which names the notation, not a
  person;
- in text, an address joined to another by `+`, `%` or `_`
  (`one@example.com+two@...`), as an address in text cannot start
  after them; in an identity's address it is read;
- a push from a checkout with the hook off, from a checkout of a branch
  made before the check reached main (whichever branch the push names),
  or from a cloud thread where the guard does not run, which CI then
  finds only after it is public.

One commit from before the check holds the published support address in
a log record, which `--history` reports; it is the address the website
publishes, so nothing private is exposed, and pushed history is never
rewritten.

**Where the list lives.** The owner's choice; all three are
recommended:

- **The owner's Mac:** `~/.config/brickson/private-words.txt`, readable
  by the owner alone (`chmod 600`). It sits outside every checkout, so it
  cannot be committed; the check refuses a list inside a checkout that
  does not ignore it. The
  agents' Read and Edit tools are denied it (`.claude/settings.json`),
  and the guard refuses the file tools and commands that reach it, here
  or where `XDG_CONFIG_HOME` puts it.
- **GitHub:** the repository secret `BRICKSON_PRIVATE_WORDS`, for CI,
  one entry per line, as in the file. GitHub hides each whole line of a
  secret wherever it appears in a log (the check never prints them
  anyway), so a line holding one entry, with no `;`, is hidden on its
  own, and an entry written with `=` is hidden only with its `=`; a
  secret written in base64 would hide only the base64 text, not the
  words a step decodes from it.
- **Cloud sessions:** the environment variable `BRICKSON_PRIVATE_WORDS`,
  in the one-line base64 form below, with the setup script line
  `git config --global core.hooksPath .githooks`, so a cloud thread's
  pushes run the hook. The trade-off: every cloud session then has the
  list in its environment, where an agent could read it. Set both or
  neither: with the line and no variable, the hook refuses every push
  from a cloud thread. With neither, a cloud thread checks what it
  pushes with `--outgoing --no-list` (the patterns alone) and says so in
  its pull request (AGENTS.md, *Workflow rules*), its pushes are checked
  against the list only by CI, after they are public, and wherever the
  guard runs, a thread with no list can neither commit nor post.

The list's format: one entry per line, or entries separated by `;`; `#`
starts a note, to the end of its line (so an entry cannot hold a `#`);
an entry that starts with `=` matches only in its own capitals. The
whole list may instead be written as `base64:` followed by its Base64
form, which keeps it on one line for the cloud environment's variables.

**Setting it up.** An agent on the owner's Mac can do every step but
the cloud environment's variable, which is set in the project's
settings. First, on the Mac, in Terminal:

```sh
mkdir -p ~/.config/brickson && touch ~/.config/brickson/private-words.txt
chmod 600 ~/.config/brickson/private-words.txt
open -e ~/.config/brickson/private-words.txt
```

Before typing, turn off TextEdit's Edit, Spelling and Grammar, Correct
Spelling Automatically, which can quietly change an unusual name. Write
the entries in the TextEdit window that opens, one per line, read them
over, then save. Next, before the pull request that adds the check
merges (main's first run after it needs the secret), give GitHub the
list: on the repository's page, open Settings, then, under Security in
the sidebar, Secrets and variables, then Actions; on the Secrets tab,
choose New repository secret; name it `BRICKSON_PRIVATE_WORDS`, paste
the whole text of the TextEdit window as its value, and choose Add
secret. The page then lists the secret by name. (With GitHub's
command-line tool installed and signed in,
`gh secret set BRICKSON_PRIVATE_WORDS --repo MiddleAgedBanana/Brickson < ~/.config/brickson/private-words.txt`
does the same.) For cloud sessions,
`{ printf 'base64:'; base64 < ~/.config/brickson/private-words.txt | tr -d '\n'; } | pbcopy`
copies the one-line form. In the project's settings, open the Cloud
environment menu and the gear beside the environment, add it as an
environment variable, `BRICKSON_PRIVATE_WORDS=` followed by that line
(the check reads it from the session's environment), and add the setup
script line above under Setup script.

Once main has the check, in Terminal, in the checkout on `main`:

```sh
cd ~/code/brickson && git pull && git config core.hooksPath .githooks
python3 scripts/privacy-check.py --status
```

`--status` says how many entries it read ("3 entries from
~/.config/brickson/private-words.txt."), names by number any entry that
matches a place in the repository, and ends "Pushes from this checkout
run the privacy hook." With no list it ends "No private list was found
here" instead, and fails. After changing the list, set the secret and
the variable again.

### Avery's decision of 2026-11-08

*The owner, Avery Dedmon, on 2026-11-08, while the check's pull request
(#86) was set up on their Mac
([`log/2026-11-08-privacy-check-follow-ups.md`](log/2026-11-08-privacy-check-follow-ups.md)).*

- **What may be public.** Avery's own name, their brother's first name
  and Avery's own email addresses may appear in the repository, its
  commits and its pull requests. The Claude session links in commit
  messages and pull requests stay: they open only for Avery's own
  account, and they help find what a session did. None of these is a finding for a
  reviewer, and nothing already pushed is rewritten for them. The check
  still reports an email address other than the website's published
  support address outside the website's pages and commit signatures, so
  an agent adds no other address of Avery's; Avery may add one.
- **What stays out.** The brother's medical and hospice details, his
  phrases, his device and its settings, quotes from family
  conversations, and the Mac's account name. The rest of this decision
  still holds for every other name and detail.
- **The list stays minimal.** Avery does not want sensitive details
  written into any list stored anywhere, so the private list (the file on
  the Mac and the `BRICKSON_PRIVATE_WORDS` secret) holds one entry, and
  the built-in patterns do the real work. Never ask Avery for more
  entries; propose a pattern instead when a kind of detail needs one.

## A check for code the app must never contain

*2026-11-13. Owner: the check, approved through the project's coordinator
as the first recommendation of a read-only audit of which AGENTS.md rules
a script could enforce. What it checks and how: default, reversible if
the owner objects
([`log/2026-11-13-forbidden-code-check.md`](log/2026-11-13-forbidden-code-check.md)).*

AGENTS.md's rules are words. Agents and reviewers read them, but nothing
stopped a slip before a reviewer happened to see it.
`scripts/forbidden-code.py` checks the rules a script can decide with no
judgment and fails when the code breaks one. Its tests,
`scripts/test-forbidden-code.py`, run it over the checkout, and
`scripts/test.sh checks` runs them beside the guard's and the privacy
check's tests, in CI's "Script checks" job, so the required "UI tests"
check fails on a pull request that breaks one (until 2026-12-13,
`scripts/test.sh unit` ran them before the build and "Unit tests" failed;
"Tests", 2026-12-13). It needs only Python, so a cloud session
runs it in seconds. On 2026-11-13 `main` broke none of its rules.

- **What it reads.** The Swift files of every `project.yml` target that
  is not a test (the app, and any extension or framework it would ship),
  with comments and the words inside strings left out, so a phrase or a
  comment that names a forbidden thing is never a finding; the test
  targets' Swift files, for the test rules; `project.yml` and every
  `.entitlements`, `.plist` and `.xcconfig` file, whatever its name; the
  workflows and every action kept in the repository (any `action.yml`);
  `CLAUDE.md`. It reads what git tracks and new files git does not
  ignore, changes nothing, and prints where and which rule, never a line
  of the code. It reads YAML's one-line mappings and lists, anchors and
  tags, and values carried over several lines as their block forms, and
  a path in `project.yml` written in another letter case as the same
  path, as the Mac does. A `project.yml` that includes other specs,
  builds targets from templates, gives a target no type, compiles a
  source outside the checkout or gives the app target sources that hold
  no Swift file, or a workflow whose permissions it cannot read, stops it
  with status 2 rather than passing.
- **In the app** it refuses, each with the rule it backs: network code,
  cloud sync, the Keychain, accounts, ads and tracking, and the
  frameworks that exist for them (invariant 9; AGENTS.md, *The privacy
  policy is a promise*); system sounds and setting the system volume
  (invariant 4); a choice by device, screen or orientation (AGENTS.md,
  *Layout on every device and window*); gestures, hover handlers and
  tracking code of the app's own (invariants 1 and 9); a hidden Back
  button, navigation bar (even one hidden only some of the time) or
  blocked swipe (AGENTS.md, *Design rules for dwell, switch and pointer
  input*); `ModelContext.rollback()` (invariant 5); `ViewThatFits`
  (AGENTS.md, *Gotchas*); SwiftData opened without
  `cloudKitDatabase: .none`, including through `.modelContainer(for:)`,
  `Self(` in an extension, a container given no configurations or
  `configurations: []`, or an `.init(` whose type only its context says
  (a declaration, or a name declared with the type in a scope that holds
  the use; a typed function, property or closure, written `SwiftData.`
  or not, and a `return` anywhere in it; each branch of an `#if`; an if
  or switch expression, a ternary or `??`; an array of configurations),
  which take the default configuration; and a notification observer not
  on the main queue inside `MainActor.assumeIsolated`, which one with a
  selector never is (AGENTS.md, *Workflow rules*).
- **Frameworks.** The app imports only the frameworks the script lists in
  `APP_IMPORTS`. A new one fails until the pull request that needs it adds
  it there, so a reviewer weighs it against the hard stops and the privacy
  policy. UIKit, SafariServices, Dispatch, notification observers,
  key-value observation, Combine (its publishers too, which SwiftUI brings
  in without an import), Core Data, SiriKit and XCTest appear only in an
  app file that the table in *Apple's current frameworks first* names, in
  backticks, in the Where cell of a row for it. UIKit's own colours count
  however they are written (`Color(.systemBackground)`, `.init(.label)`);
  Foundation's typed notification messages (`addObserver(of:for:)`) are
  the current way, not legacy observers; the values
  SwiftUI's `keyboardType` and `textContentType` take do not, as *Apple's
  current frameworks first* says. The table stays the record; the script
  reads it.
- **In `project.yml` and beside it:** any package, SDK, binary framework
  or git submodule (*No outside packages*); an iCloud, push, Sign in with
  Apple or network capability, a tracking, App Transport Security, local
  network or Bonjour key (as an `INFOPLIST_KEY_` setting too), or a
  background mode that fetches; warnings no longer errors, or silenced
  (*Warnings are errors*), where keeping one group as warnings
  (`-Wwarning`, `SWIFT_WARNINGS_AS_WARNINGS_GROUPS`) counts like turning
  the setting off, and a setting for some builds only (`[config=Debug]`,
  `[sdk=…]` after its name) counts like one for all, and `compilerFlags`
  anywhere in `project.yml` count like the build settings; an iOS
  deployment target, in `project.yml` or an `.xcconfig` file, other than
  *Minimum iOS, iPhone and iPad*'s (a target for another platform keeps
  its own).
- **In the workflows** (AGENTS.md, *Code Review Rules*): a
  `pull_request_target` or `workflow_run` trigger; a workflow that runs a
  pull request's code (pull requests, their reviews and comments, the
  merge queue) without read-only permissions set at its top; event text
  (`github.event`, `github.head_ref`, the whole `github` context) inside
  a `run` command, directly or through `env` values read as
  `${{ env.NAME }}`, however many pass it on; an action not published by
  GitHub or kept in the repository; a path filter on the workflow that
  runs "Unit tests" and "UI tests". It reads every `env` value a name is
  given, in the workflow, its jobs and steps, as one: a name that holds
  event text anywhere counts as holding it wherever it is read, even
  where a job or step gives it fixed text. That errs toward a false
  alarm, never a miss; name such a variable apart rather than weaken the
  rule. (Resolving each step's own environment, as GitHub does, was a
  review suggestion on the pull request that added the check, declined
  for now: a large change to avoid a false alarm no workflow here
  raises.)
- **In the tests:** a known issue (`withKnownIssue`, `XCTExpectFailure`)
  that is not strict or whose comment does not cite its decision as
  `docs/DECISIONS.md, "<title>"`; a skip, a `.disabled` or an `.enabled`
  with no reason, which is a string in its own unlabelled message or
  comment, never one in its condition or in `file:`.
- **Apple's look**, in the app that ships: *Guards for Apple's look*.
- **`CLAUDE.md`** holds only `@AGENTS.md`.
- **Changing what it allows.** Every finding names its rule and what to
  do. A file that needs a legacy API gets a row of the frameworks table,
  or its name in one, with why; a new framework goes into `APP_IMPORTS`;
  the safety fix that turns warnings back into warnings for one target
  names that target, in backticks, in *Warnings are errors*. Each is a
  change a reviewer sees. Widening or dropping a rule edits the script and
  its tests together, and *Code Review Rules* flags it like a weakened
  guard.
- **What it cannot catch.** A forbidden API reached by a name built while
  the app runs, a web address given to an API that loads one
  (`Data(contentsOf:)`, `AVPlayer`), a value whose type Swift works out
  from somewhere the check does not look (a parameter, a generic, a
  typealias, a variable holding `.hidden`, a name declared with both of
  SwiftData's types and used where neither declaration's scope reaches),
  a Combine operator or a
  UIKit-, SiriKit- or CloudKit-style name used in one app file when
  another app file declares the same name (a declaration is the app's
  own, file by file it cannot tell), YAML or Swift written in a form its
  small readers have never seen, code written to get past it, and every
  rule that needs judgment: placement, contrast, words, dwell chains.
  Reviews still read every rule.
- **Scope.** The framework rules hold the app's code only. The UI tests'
  row of the table does not name every file that uses UIKit today, so
  holding the test targets to it waits for the owner's decision on two
  UI-test files, which are not accepted gaps (docs/HANDOFF.md, *Known
  gaps*). `rollback()` is refused in the app
  only: a disabled unit test calls it on purpose, to record the crash.
- **Not built.** The approval covered this check only: no Claude Code
  hook that runs it after each edit, and no line of AGENTS.md trimmed.
  Every rule keeps its line there; the script backs some of them and
  replaces none.

## A probe app for the experiments, kept out of Brickson

*2026-11-14. Default, from the thread that prepared the hands-on
experiments, on the owner's choice that day of the safe way: public
sources and public API only, no reverse engineering. 2026-11-15, owner:
the exceptions below are accepted, for the probe only
([`log/2026-11-14-experiments-run-sheet-and-probe.md`](log/2026-11-14-experiments-run-sheet-and-probe.md)).*

The research of 14 November 2026 asked for one small test app with one
test screen, built only to learn and never shipped. Building it in this
repository, instead of a throwaway project, means CI compiles it with
Brickson's settings, `scripts/forbidden-code.py` checks it, and the Mac
session and the owner build it with the commands they already use.
[`EXPERIMENTS.md`](EXPERIMENTS.md) says how to run it and what each
station answers.

- **Where.** `BricksonProbe/`, an application target of its own in
  `project.yml`, with its own bundle identifier (Brickson's with
  `.probe` after it), so installing it never replaces Brickson on a
  device. `SKIP_INSTALL` is on, so an archive of it holds no app and it
  cannot be uploaded. The `Brickson` scheme builds it only for testing:
  the unit-test job compiles it on every pull request, and no Brickson
  run, profile or archive includes it. The `BricksonProbe` scheme runs
  it. Nothing of it is in the `Brickson` target.
- **Which rules hold.** Everything `scripts/forbidden-code.py` checks
  holds in the probe as in the app, because it is a target that is not a
  test: standard SwiftUI controls only; no gestures, hover code, or
  custom input, switch, head or gaze code; no network code; no
  third-party packages; no choice by device. Its plain logic is in
  `BricksonProbe/Logic` and is tested in the unit tests
  (`ProbeLogicTests`); its speech delegate is tested off the main thread
  (`OffMainThreadCallbackTests`). It keeps its log in memory only and
  shares it only when the person chooses Share.
- **What it does that Brickson must not, on purpose.** Each is what an
  experiment measures, and each holds for the probe only. On 2026-11-15
  the owner was asked about the five that matter most (the screen may
  lock, dimmed and hidden buttons, the main thread held busy, English-only
  words, no Emergency or Get Attention), said yes to all five, and said
  that objective coding choices like the rest of this list are the
  agents' to make; the thread accepted the rest on that basis:
  - it shows dimmed, hidden, non-responding and trait-only elements, an
    activation point moved over another button, hover effects, and
    Apple's own button styles and glass (A-1, A-7, A-8, A-28, D-01 to
    D-24 in the run sheet);
  - it keeps the screen on by default but lets the person switch that
    off, so the screen can lock (A-22, A-23, G-25); Brickson always keeps
    it on (invariant 12);
  - it declares Assistive Access's own scene and
    `UISupportsAssistiveAccess` (D-13); Brickson never does
    (*Accessibility API coverage*; `AppBundleTests`);
  - it holds its main thread busy for three seconds when asked (A-43);
  - its speech does not recover from an interruption or a reset of the
    system's media services (invariant 4): it only measures speech, and
    the run sheet says to close and reopen it if speech stops;
  - it says a Voice Control command and a Siri test sentence aloud, and
    posts announcements (A-16, A-18, A-31, A-40);
  - its words are English only, written with `Text(verbatim:)`, with no
    String Catalog, and a button's words shrink to fit where a fixed
    size cannot hold them (the Rings station's 44-point button, a
    phone's narrow slots) rather than break mid-word: only the person
    running an experiment reads them;
  - it has no Get Attention, no Emergency and no safety bar, and no
    chain-engine scoring. Nobody uses it to communicate, and the run
    sheet says so before every session on a device.
- **What it never holds.** A person's phrases, Brickson's starter
  library, anything from the private list, Apple's private API, or
  anything learned by taking Apple's software apart. It speaks neutral
  test words only (docs/DEVICE-CHECKS.md, *Keep the repository's rules*).
- **Revisit when** the experiments in docs/EXPERIMENTS.md are done: the
  owner chooses whether the probe is removed or kept to run them again after a new
  iOS.

## A design review sheet in debug builds

*2026-11-19. Default, under the owner's standing word of 2026-11-15 that
objective engineering is the threads' to decide; reversible. Nothing a
person sees changed: the sheet is in debug builds only.*

*2026-12-23: its purpose has changed.* The new design starts from the
ground up ("Design comes first"): nobody judges it from this sheet, and
whoever draws it is not shown the sheet. So what this entry says about
judging the new design, picking its colours or running the script when
the design changes is history. The sheet and its script stay as described
below, for checking a fix to today's blocks.

The app's new design will be judged from a picture of every visual
building block on `main`, drawn by the app itself in each appearance the
system offers, and the owner will pick colours from it by eye. So the
picture must be real renders, never a drawing of them, and every contrast
it prints must be measured from those renders.

- **Where.** A screen in the `Brickson` target that only debug builds
  compile, `DesignReviewScreen` (`Brickson/DesignReview/`), opened by the
  launch argument `--screen=design-review` in place of Home, as the
  keyboard probe is (`--screen=keyboard-probe`). A release build has no
  such screen and reads no launch argument (`LaunchOptions`). Not the
  experiments' probe app: the sheet must draw with Brickson's own
  `Palette`, `HomeButtonStyle`, `FittedLabel`, `settingsRowStyle` and
  `CornerRule` shapes, which the probe does not compile.
- **What it shows.** Built from the app's own lists, so a token or step
  added to them shows up (`DesignReviewTests` fails if the catalogue's
  own list of roles leaves out a fill, and the capture script refuses a
  sheet that never showed one of the specimens it expects): every fill in
  `Palette.fills` with `Palette.fillLabel`
  on it, primary ink on the screen at the message's and the status line's
  sizes, every step of `Spacing.steps`, the three kinds of corner of
  *Concentric corners*, Home's controls in each fill on, selected, off
  and pressed, two phrase tiles and Settings' rows on and off.
- **An exception, the owner's to accept: the sheet's words are English
  only, `Text(verbatim:)`, outside the String Catalog** (AGENTS.md,
  *Workflow rules*: words people see go through it). Only the person
  reviewing the design reads them, in a debug build, as only the person
  running an experiment reads the probe app's (*A probe app for the
  experiments, kept out of Brickson*, whose English-only words the owner
  accepted on 2026-11-15); in the catalog they would be strings to
  translate and ship in every release for a screen no release has. The
  owner's merge of the pull request that adds the sheet accepts it;
  declining it means the sheet's words go through the catalog.
- **Appearances come from the system, never from the app.** The sheet
  writes no setting into the environment (*Guards for Apple's look*) and
  sets no colour scheme. A script on the Mac (`scripts/design-review/`)
  sets each appearance on the simulator: Apple's `xcrun devicectl device
  settings appearance` for light and dark, Increase Contrast, Reduce
  Transparency, Show Borders and the text size, and the simulator's
  accessibility defaults for Bold Text and Differentiate Without Colour,
  which devicectl does not offer. The sheet prints the settings the app
  received at its top, and the script refuses a capture whose line does
  not name the appearance it set, so "nothing changed" can never be a
  setting that did not arrive. An inactive window is a real one: an iPad
  in Windowed Apps with another app's window in front.
- **Measured from the pixels.** The script reads each specimen's frame
  from the accessibility tree and measures its fill, words, edge and the
  screen around it in the screenshot, converted to sRGB, with WCAG 2's
  formula as `PaletteTests` uses it (`ReviewPixels.swift`, tested in
  `ReviewPixelsTests`). The sheet itself prints no ratio: a colour the
  system changes after the token is read, as it once did to
  `Color.accentColor` (*Colour tokens in four appearances*), shows up only
  in the pixels. A pressed control is pressed for real, with a touch held
  while the screenshot is taken.
- **Side by side.** The script crops each specimen at its own pixels, never
  scaled, and lays one column for each appearance with the measured ratios
  under each crop, plus Home, Home while typing (Apple's keyboard),
  Home with the alarm sounding and Settings in each appearance.
- **Not in CI.** It needs AXe, `devicectl` and simulators whose settings it
  changes, so it runs on the Mac when the design changes. Its unit tests
  (`DesignReviewTests`, `ReviewPixelsTests`) run in CI with the rest; the
  script's own checks run by hand (`python3 -I
  scripts/design-review/test_review.py`).

## Reviews, updates and GitHub settings

*2026-10-10. Default; the owner applies the settings in GitHub, so check
them there before relying on them.*

The repository's settings live on GitHub, not in these files. This is
what they are meant to be, and why, so a change to the workflows or the
review setup does not quietly break them.

### Code review

- **2026-11-07, owner: a roster of reviewers, each configured in the
  repository.** The owner keeps several AI reviewers on purpose: models
  with different training and tools each see things the others miss,
  and one stands in when another is out of credits or reviews for the
  hour. So cubic joins Codex, CodeRabbit and Greptile (it does not
  replace Greptile, as a proposal of 2026-11-06 had it),
  and each reviewer's settings live in a file here, where agents and
  reviewers read them, rather than only on its website:
  - **`.coderabbit.yaml`** (the owner approved its contents).
    `inheritance: false`, so the file and CodeRabbit's defaults are the
    whole configuration, and anything set on CodeRabbit's website stops
    applying. What the website held was not read (CodeRabbit did not
    answer `@coderabbitai configuration`); its review ran on the Chill
    profile, the default, which the file keeps.
    Off: the "Docstring Coverage" pre-merge warning (it warned on every
    pull request from #76 to #83, at 0 to 77 per cent against its 80
    per cent bar, and Brickson has no docstring rule);
    LanguageTool's style suggestions on prose (style only, *Not
    findings*, yet each is a conversation the ruleset requires
    resolved); and all six finishing touches that write commits or
    open pull requests (docstrings, unit tests, simplify, fix comments,
    fix CI, resolve merge conflicts). The brief's draft missed fix CI,
    which is on by default and which open-source projects get.
    `docs/archive/` and the JSON and text captures in `docs/evidence/`
    are skipped. Every other tool stays on. On 2026-11-26 both docstring
    keys left the file: CodeRabbit's schema now says the Docstring
    Coverage check and docstring generation are retired and their
    settings have no effect, so what it does did not change.
  - **`cubic.yaml`.** Reviews turned on (it reviews when a pull request
    opens and after each push, and an agent asks only if it has not: the
    2026-11-26 bullet below); never approves;
    never resolves its own threads (the agent answers each finding and
    resolves it); writes no pull request description (the first two
    lines of every description are attribution lines agents keep); and
    every fix feature off ("Fix with cubic" buttons, fixes asked for in
    a comment, auto-fix); and, since 2026-11-26, the same records
    skipped as CodeRabbit and Greptile. cubic reads it from `main` only,
    so it applies from the merge on. Its GitHub app is the owner's to
    install.
  - **`.greptile/`.** The one-credit Base review, once per pull request
    when it opens (pushes do not spend credits), logic and syntax
    comments but no style ones, the same skipped records as CodeRabbit,
    and `AGENTS.md` named as the rules to review against. Greptile runs
    the highest tier any of its settings ask for, so this holds only
    while its website's default tier is Base or Auto with no tier rule
    above it.
  - **Reviewers never write the code.** No agent asks one to, by any
    command or button (AGENTS.md, "Reviews and updates on GitHub"):
    CodeRabbit's `@coderabbitai autofix` and some other commands that
    commit have no setting that turns them off, so the rule is what
    holds them.
  - **What each one does with the code** (their own pages, read
    2026-11-07; the repository is public, so none of this was a reason
    to leave one out). CodeRabbit's privacy notice says "We use OSS to
    train our systems", and it treats a public repository as open
    source. cubic's terms (section 7.1) let it train its own AI on
    customers' code unless a separate agreement says otherwise, and say
    its model providers do not train on it. Greptile keeps the code on
    its servers until its access is removed, and trains on
    de-identified data unless "Help us improve Greptile" is turned off
    (Settings → Organization → Data & Privacy, the owner's choice).
    Codex trains on a personal plan's tasks unless ChatGPT's "Improve
    the model for everyone" is off, and its separate "Include
    environments" setting covers more (the owner's choice; docs/HANDOFF.md,
    "Next steps, in order").
  - Every reviewer's conversations must be resolved before a merge
    (*`main` ruleset* below), so each new reviewer is more to answer;
    the owner chose the coverage. Record:
    [`log/2026-11-07-reviewer-roster.md`](log/2026-11-07-reviewer-roster.md).
- **2026-12-19, owner: every agent asks for Copilot's review the same
  way, with one script.** The rule below stands: one Copilot review on
  each pull request that changes code, asked for right after it opens,
  none on a pull request that changes only documents. But the only
  allowed way to ask was the GitHub tool `request_copilot_review`, which
  cloud threads and Codex do not have, so pull requests #139, #143,
  #144, #145 and #147 were never asked for, while #137, #140, #142, #146
  and #148, opened where the tool was, were (#144's was made by hand on
  2026-12-19). The owner's direction that day: "there's no reason not to
  ask, even if i did cancel, the worst possible thing would be it saying
  it has no credits... but not requesting it all, actually has negative
  consequnces with no positive upside." So:
  - Every agent asks with `python3 scripts/request-copilot-review.py
    <number>`, which needs only a signed-in `gh`: a cloud thread, the
    owner's Mac, Codex and Antigravity all have one. It asks through
    GitHub's endpoint for Copilot code review
    (`POST /repos/{owner}/{repo}/pulls/{number}/copilot-code-review`,
    [GitHub's documentation](https://docs.github.com/en/rest/pulls/copilot-code-review)),
    chosen over adding Copilot as a reviewer (what the tool does) because
    it answers at once with GitHub's reason when it will not start a
    review, and with 409 when one is already pending.
  - The script decides "changes code" from the pull request's files, so
    no agent judges it differently: when every changed file, and every
    renamed file's old name, is a `.md` file or sits under `docs/`, it
    asks nothing; anything else is code, and so is a file list GitHub
    cuts short. That matches every documents-only pull request before it
    (#127, #141, #150, #151).
  - "Once" is held by GitHub's own record, which every session on every
    machine reads alike: a Copilot review request or a Copilot review in
    the pull request's timeline means none is owed, and a timeline or
    comment list too long to read whole asks nothing, since it cannot
    show that none was made. The guard's record
    in one clone's Git folder knew only that clone's requests, so it and
    its hook after the tool are gone; a
    `.git/brickson-copilot-reviews.json` left in a clone is no longer
    read and can be deleted. Two runs at the same moment are not locked
    against each other, a review finding declined on purpose: only the
    session that opens a pull request asks, GitHub answers 409 while a
    request is pending, and a lock every machine shares would need a
    server.
  - When GitHub declines (a 422 with its reason, such as no credits left,
    or a 403 `ACTOR_FLAGGED`), the script leaves one comment on the pull
    request saying so, and the agent says so in its thread: never asked
    again on that pull request. Anyone can comment on a public pull
    request, so only that comment word for word, left by the owner or
    someone the repository lets write, counts. If it cannot be left,
    running the script again asks once more, which a decline makes free,
    and records the answer.
    Anything else (409 pending, 429, a token without the right)
    spends nothing and records nothing, so it can be run again. An
    answer that never came back, or GitHub's own failure (5xx), may hide
    a request or record GitHub took: the script says it is not known,
    and running it again reads the history first. The
    2026-11-26 rule that none is asked for until the next month after a
    decline ends: by the owner's direction every code pull request is
    asked, and a decline costs nothing.
  - A missed request is caught: `--check <number>` asks nothing and exits
    1 while a request is owed (4 when GitHub cannot be read, which is
    not a miss); the verifier (`.claude/agents/verifier.md`)
    runs it before any pull request is called ready, and the pull
    request template asks about it. `scripts/test-copilot-review.py`
    runs in CI's "Script checks".
  - The guard keeps the one door: it refuses `request_copilot_review`
    (which skips the script's checks), `gh` or `curl` sent straight to
    the endpoint, and, as before, Copilot as a reviewer or assignee and
    every Copilot task. `.claude/settings.json` denies the tool too.
  - The ruleset's automatic Copilot review stays off, on purpose: the
    owner turned it off so the reviews are staggered and an agent asks
    at the right moment (*`main` ruleset* below).

  Record:
  [`log/2026-12-19-copilot-request-script.md`](log/2026-12-19-copilot-request-script.md).
- **2026-11-08, owner: Copilot reviews again, once per code pull
  request; AI Scan is off.** *How an agent asks, how "once" is held and
  what follows a decline changed on 2026-12-19 (the bullet above); the
  rest stands.* The owner keeps the Copilot Pro plan, so
  the 2026-11-04 bullet below no longer holds. The owner's figures, from
  GitHub's AI usage page: AI Scan for pull requests used 1,044 of the
  plan's 1,500 monthly AI credits in October and 1,288 in the first
  three days of November, and found nothing; Copilot's 16 reviews used
  644 (about 31 to 46 each) and caught real bugs on pull requests #72,
  #73, #75 and #76. So the owner turned AI Scan off, keeps Copilot
  Autofix on (CodeQL's suggested fixes, which spend no credits), and
  has room for 35 to 50 Copilot reviews a month:
  - The agent that opens a pull request that changes code requests
    Copilot's review **once**, right after opening it. Before opening,
    it runs Codex's local review (`codex review --base origin/main`,
    read-only) and answers its findings, so Copilot sees the fixed code
    and does not repeat Codex's findings. Codex's automatic review on
    GitHub, set up in the owner's Codex app, is not part of the step: it
    reviews in its own time, and on pull requests #89 and #92 it posted
    a notice to set up an environment instead of a review, so waiting
    for it could
    leave the request waiting for nothing (the coordinator's decision of
    2026-11-08, which keeps the owner's "after Codex's review"; record:
    [`log/2026-11-08-copilot-right-after-opening.md`](log/2026-11-08-copilot-right-after-opening.md)). A
    pull request that changes only documents gets none. The agent asks
    itself, through the GitHub tool `request_copilot_review`, so a pull
    request does not wait for the owner; every other way of asking for
    Copilot, and every Copilot task, stays refused. A request that fails
    (no credits left) is said in the pull request and the thread, and
    the pull request goes on without it: no retry.
  - The guard lets that tool through and records each request that
    succeeded in the clone's Git folder (`brickson-copilot-reviews.json`,
    never committed), and refuses a second one on the same pull request
    from any worktree of the clone, as it did from 2026-11-03 to
    2026-11-04 (the bullets below). `.claude/settings.json` no longer
    denies the tool, and runs the guard after it, with `onFailure:
    "block"`, so a crash while recording is shown to the agent. A
    record that exists but cannot be read refuses every request, and is
    never overwritten, until the owner reads it and moves it aside
    (Codex's local review: read as empty, it let a second request
    through and lost its entries). No
    record was left in the owner's Mac clone (checked 2026-11-08). A
    fresh clone, such as a new cloud session, starts with an empty
    record, and a cloud thread may not run the guard at all (AGENTS.md,
    *Guardrails for agents*), so there "once" rests on AGENTS.md and
    review; "changes code" and the local review first always do.
  - The ruleset's automatic Copilot review stays off: an agent asks at
    the right moment instead (*`main` ruleset* below).
  - Autofix's suggestions are read like a review comment, and the fix
    is written by the agent, failing test first: reviewers never write
    the code.
  Record:
  [`log/2026-11-08-copilot-review-policy.md`](log/2026-11-08-copilot-review-policy.md).
- **2026-11-08, owner: no `@codex` comments.** Pull request #88 added
  to AGENTS.md that a pull request changing privacy or a workflow asks
  Codex for a security review with a comment, `@codex security review`,
  credited to the owner. It was the coordinator's recommendation, not
  the owner's, and the owner withdrew it the same day: Codex's review
  runs from the owner's Codex app, so no agent writes an `@codex`
  comment of any kind (some have Codex push code). Codex's GitHub
  review runs a security review by itself when a pull request opens
  (its summary on #90), but on #89 and #92 it posted a notice to set up
  an environment instead. So, as CodeRabbit's review of #92 asked, the
  agent says so in the pull request and the thread, and a pull request
  that changes privacy or a workflow waits for the owner to run Codex's
  security review from the Codex app, or another security review,
  before it merges. So does one whose privacy or workflow change came in
  a push after it opened: Codex's security review runs when a pull
  request opens (its triggers, listed in its summary on #90, are
  opening, leaving draft and an `@codex` comment), so it never saw that
  change (CodeRabbit's second review of #92). Record:
  [`log/2026-11-08-copilot-right-after-opening.md`](log/2026-11-08-copilot-right-after-opening.md).
- *Until 2026-11-08 (the 2026-11-08 Copilot bullet above replaces it).*
  **2026-11-04: Copilot is no longer a reviewer.** The month's AI
  credits ran out on pull request #78, whose one request Copilot could
  not review; the subscription ends on 2026-11-09; and the owner's
  instructions for this project say there is no Copilot review and
  never to request one. So the step below goes now rather than on
  2026-11-10, as it said it would: no agent requests a Copilot review or
  starts a Copilot task, and the guard and `.claude/settings.json`
  refuse `request_copilot_review` again, as they did before 2026-11-03,
  and the guard refuses the other Copilot tools, `gh`'s reviewer,
  assignee and agent-task commands, the REST reviewer, assignee and task
  endpoints, a GitHub tool's reviewer or assignee field and a GraphQL
  agent assignment. Other GraphQL requests and an `@copilot` mention
  in a comment or review are held by the rule alone, as the guard is a
  guard against mistakes, not a sandbox (AGENTS.md, *Guardrails for
  agents*). The guard's record of requests and its hook after a call
  are gone; a `.git/brickson-copilot-reviews.json` left in an older
  clone is no longer read and can be deleted. Codex, CodeRabbit
  and Greptile review as before, and the agent answers every round.
  *2026-11-06:* CodeRabbit no longer reviews by itself: the owner's
  trial has ended, and it gives a repository with fewer than 10 stars no
  automatic reviews, so a pull request asks for one with a comment,
  `@coderabbitai review`.
  `.github/copilot-instructions.md` and `.github/skills/code-review/`
  stay: they cost nothing, and they are the instructions Copilot would
  read if the owner ever added it again. Record:
  [`log/2026-11-04-device-procedures.md`](log/2026-11-04-device-procedures.md).
  Before: the bullet below.
- *Until 2026-11-04 (the bullet above replaces it).*
  **2026-11-03, owner, reversible:** Copilot reviews a pull request
  once, after Codex's round is answered, until the owner's Copilot
  subscription ends on 2026-11-09 (the owner had already cancelled
  it). The owner turned off automatic Copilot review in
  the repository's settings that day (it was already off for the
  organisation), so Copilot reviews only when asked. Codex reviews when
  a pull request opens and on each push; the agent answers and fixes
  Codex's findings first, then Copilot is added once, so it sees the
  fixed code and Codex's threads and does not repeat their findings.
  CodeRabbit and Greptile also review by themselves, as far as their
  free plans allow (the owner, that day), and their rounds are answered
  before Copilot's too. A pull request that changes only
  documents gets no Copilot review. The same day the owner chose that
  the agent requests Copilot itself, so a pull request does not wait for
  the owner overnight: once, through the GitHub tool
  `request_copilot_review`, which the guard and `.claude/settings.json`
  now let through. Every other way of asking for Copilot (`gh`, the
  API, a pull request's reviewer field) and every Copilot task stay
  refused. The guard records each request that succeeded in the clone's
  Git folder and refuses a second one on the same pull request, from
  any worktree of that clone (Codex's and CodeRabbit's review of pull
  request #76: without it, "once" rested on AGENTS.md alone). A fresh
  clone, such as a new cloud session, starts with an empty record, so
  there "once" is still held by AGENTS.md and by review, and "after
  Codex's round" always is. Where the guard does not run, as in a
  Brickson cloud thread on 2026-11-03 (AGENTS.md, *Guardrails for
  agents*), AGENTS.md and review hold all of it. Before: Copilot reviewed each pull request
  once, when it opened (the bullet below), and earlier that day the
  owner added it by hand. The month's AI credits were nearly spent by
  2026-11-03, so a request that fails for lack of them, or because the
  subscription has ended, is said in the pull request and the thread,
  and the pull request goes on without Copilot: no retry, and the owner
  does not add it, which would spend the same credits. When the subscription ends, the Copilot step goes:
  no Copilot review from 2026-11-10, and a pull request removes it.
  Record:
  [`log/2026-11-03-ui-test-stall.md`](log/2026-11-03-ui-test-stall.md).
- **2026-10-23, owner, reversible:** follow AGENTS.md, "Pushing to an open PR", to batch fixes and stop restarting green CI for polish; reason: PR #17. Before: only batching before each push was explicit.

- *Until 2026-11-03 (the bullet above replaces the automatic review).*
  Codex reviews every push to a pull request. GitHub Copilot (the owner's
  Copilot Pro plan) reviews each pull request **once, when it opens**,
  through the `main` ruleset's "Automatically request Copilot code review"
  rule, at Balanced effort. It does not review every push: each Copilot
  review is paid from a monthly allowance of AI credits (GitHub estimates
  $0.25 to $5 a review at Balanced; Pro includes $15 a month), and Codex
  already reviews every push. When a pull request changes a lot after
  review, the owner can choose **Re-request review**.
- *Added 2026-10-12.* Dependabot's pull requests get no automatic review
  from Copilot or Codex: PR #7, Dependabot's first, got neither, while
  PR #8, opened by an agent, got both. Since 2026-11-08 Copilot reviews
  only a pull request whose agent asks (the 2026-11-08 bullet), so the
  owner reads each Dependabot pull request (AGENTS.md, "Reviews and
  updates on GitHub").
- Review guidance lives in AGENTS.md, *Code Review Rules*, which Codex,
  Copilot and Claude Code all read. `.github/copilot-instructions.md` only
  adds what is specific to Copilot and points back to AGENTS.md, so the
  rules exist in one place.
- *Added 2026-10-12.* `.github/skills/code-review/SKILL.md` gives Copilot
  the steps of a review: learn what is built, find the rules the change
  touches, trace a path from a real input, and write the finding. It holds
  the method only. What counts as a finding is decided in AGENTS.md, which
  the skill cites by invariant number and section title, and the skill
  says nothing about which features are built, how many there are or how
  they are set, so it stays true as the app grows. A new review rule goes
  in AGENTS.md, not the skill, and renaming a section the skill cites
  means updating the skill. GitHub's documentation says Copilot code
  review uses a skill in `.github/skills` when it is relevant to the
  review, and that a review-focused folder name such as `code-review`
  makes that likely; `.github/copilot-instructions.md` also points to it.
  The owner asked for this skill, so it is an accepted reviewer
  instruction file outside AGENTS.md. *Tests, workflows and the rules
  themselves* still flags every change to it and every new file of its
  kind for the owner to decide.
- Copilot's review runs on a Linux machine and cannot build an iOS app, so
  there is no `copilot-code-review.yml`; the Tests workflow is the build.
- Copilot never approves a pull request (its "Auto-approval" settings stay
  off). An AI approval does not stand in for the owner's merge.
- No `CODEOWNERS` file: the owner is the only maintainer and appears as
  the author of every pull request agents open, and GitHub never asks an
  author to review their own pull request.
- **2026-11-19, the record catches up: eight reviewers, all the
  owner's.** The owner said on 2026-11-16 that every review bot on
  Brickson's pull requests is theirs. Besides Codex, CodeRabbit,
  Greptile, cubic and Copilot (above), three more comment by themselves,
  and no agent asks them:
  - **Gitar** (`gitar-bot`) posts a review comment as pushes arrive.
    The "Approved" in that comment is Gitar's own label, never a GitHub
    approval. Its auto-apply is off and stays off, because reviewers
    never write the code (above; AGENTS.md, "Reviews and updates on
    GitHub").
  - **Graphify** (`graphify-labs`) posts one summary review per pull
    request (one each on #112, #114, #116, #117 and #119, whatever their
    pushes), so its review may not cover a later head. Removed on
    2026-12-08 (*SonarQube Cloud and Graphify removed*, below).
  - **SonarQube Cloud** (`sonarqubecloud`) posts a quality-gate comment
    and check runs of its own; none of them is a required check. Removed
    on 2026-12-08 (*SonarQube Cloud and Graphify removed*, below).

  cubic's app was installed on 2026-11-15 and has reviewed since #114.
  None of the eight approves, and every conversation any of them opens
  is one the ruleset requires resolved (*`main` ruleset*, below).
- **2026-11-26: who reviews when, and when an agent asks.** What each
  reviewer does now, from its own words on the pull requests:
  - **Codex** reviews every push by itself; no agent asks it.
  - **Greptile** reviews once, when a pull request opens
    (`.greptile/config.json`, `"autoReview": ["open"]`), so no agent
    asks it.
  - **CodeRabbit** reviews when asked, at most once an hour: its
    footer on #135 says "Your plan provides up to 1 included review per
    hour". An agent asks once, after a round's last push, and never
    again within the hour.
  - **cubic** reviews by itself when a pull request opens and after
    each push (`incremental_commits: true`): it did on #133 and #134
    with no ask. An agent asks once a round (`@cubic-dev-ai review this
    PR`) only if it has not reviewed. `cubic.yaml` now skips the same
    records as the other two, and cubic's documentation says its file
    filters apply to requested reviews too.
  - **Copilot** has nothing left to review with until 2026-12-01: on
    #132 it said the requester "has insufficient remaining quota". A
    request that fails that way is said in the pull request and the
    thread and never retried, and none is asked for until the 1st of the
    next month: GitHub's Copilot billing documentation says the
    allowance resets on the 1st of each month at 00:00 UTC. *This held
    until 2026-12-19; since then every code pull request is asked, as a
    decline costs nothing (the 2026-12-19 bullet above).*
  - **Gitar** still comments as pushes arrive, but its trial ends about
    2026-11-29 (its footer on #135, 2026-11-25: "Your trial ends in 4
    days"); after that it gives summaries only. Auto-apply stays off.
  - **Graphify** and **SonarQube Cloud** go: the owner chose to remove
    both on 2026-12-08 (*SonarQube Cloud and Graphify removed*, below).
    Before: Graphify was paused (on #130 to #133 it posted "Graphify
    reviews are paused for this workspace" instead of a review; it
    reviewed again on #140), and SonarQube Cloud was unchanged.

  Why: an ask a reviewer cannot serve either fails or spends its one
  review of the hour on a head that is about to change, and each extra
  review is more conversations to resolve, so each reviewer is asked
  only when it can answer. Rule: AGENTS.md, "Reviews and updates on
  GitHub". Record:
  [`log/2026-11-26-reviewer-rules.md`](log/2026-11-26-reviewer-rules.md).

### Dependencies

Brickson has no packages (invariant 9), so the actions
in `.github/workflows` are its dependencies, with one tool a workflow
installs (below). Dependabot proposes new
versions once a month in one grouped pull request, waiting seven days
after each release (`.github/dependabot.yml`); security fixes come at
once through Dependabot security updates. Those need three switches in
Settings → Advanced Security that the file cannot turn on: the dependency
graph, Dependabot alerts and Dependabot security updates. Security
updates were on when checked on 2026-10-10, and GitHub allows that only
with the other two on; keep all three on. The workflows name each action
by its full version tag, not a commit hash: GitHub only raises security
alerts for tag references, and all of them are GitHub's own actions. The
commit each tag stood for is held apart, in the lockfile (below).

*Added 2026-11-07, owner:*

- **No checkout leaves the job's token behind.** Every
  `actions/checkout` step sets `persist-credentials: false`. By default
  checkout keeps the job's token where every later step's `git` can
  use it, and no step here runs `git` against GitHub; nothing uploaded
  includes the checkout either, so this closes a door rather than a
  leak (zizmor's `artipacked` check, run on 2026-11-06).
  `scripts/test-runner.py` fails a checkout without it, in any workflow.
- **Dependency review on every pull request.**
  `.github/workflows/dependency-review.yml` runs GitHub's
  `actions/dependency-review-action`, which fails a pull request that
  brings in an action version with a known security advisory, in any
  scope. It runs on Linux, free for a public repository, and checks
  out nothing: the action compares through GitHub's API. With six
  dependencies, all GitHub's own, it will nearly always pass; it is a
  tripwire. It is not a required check: making it one is the owner's
  call in the ruleset.
- **Only GitHub's actions, and the owner's own, may run** (the
  owner's setting, in Settings → Actions → General → "Actions
  permissions": "Allow MiddleAgedBanana, and select
  non-MiddleAgedBanana, actions and reusable workflows", with "Allow
  actions created by GitHub" ticked and nothing else). GitHub then
  lets a workflow use only GitHub's actions (the `actions` and `github`
  organisations), local actions and reusable workflows, and the owner's
  own: that choice always allows the owner's own actions too (GitHub's
  documentation, read 2026-11-07, which words it as actions "within
  your organization"). Brickson uses none of the owner's own, and
  *Code Review Rules* still flags one, as it flags every action not
  published by GitHub. Trying an action from the Marketplace stays
  possible: the owner adds it to that setting's list, and the pull
  request that uses it is reviewed like any other. For a workflow in
  the lockfile (next), GitHub checks this setting against the locked
  commit, not the tag, so an entry written as a tag would stop
  matching; the list holds none, and "Allow actions created by GitHub"
  names no tag.
- **A lockfile holds what runs** (`.github/workflows/actions.lock`,
  written by GitHub's `gh actions-lock`, generally available since
  2026-10-28). For each workflow it records the commit of every action,
  and of the actions those actions run, with the numeric identity of
  the repository behind each name. GitHub runs the locked commit, so a
  moved tag cannot change what runs, and a run refuses an action the
  lockfile does not record or a commit no longer reachable from its
  tag. The workflows keep readable tags, and Dependabot's pull requests
  update a workflow and the lockfile together, with no setting. The
  first run of `gh actions-lock` narrowed each short tag to its full
  version (`@v7` to `@v7.0.1`); each pair was one commit on 2026-11-07,
  so no code that runs changed. It holds seven entries: the six
  actions, and the older `actions/upload-artifact` that
  `actions/upload-pages-artifact` runs. It does not cover reusable
  workflows from another repository or container images, and Brickson
  uses neither. AGENTS.md, *Gotchas*, says how a pull request changes
  an action.
- **"Verify lockfile" on every pull request.**
  `.github/workflows/verify-lockfile.yml`, GitHub's own sample with
  this repository's names, runs `gh actions-lock --verify` on each pull
  request and each push to `main`, on Linux, free for a public
  repository. A run's own refusal is not enough: no pull request runs
  `pages.yml`, so a stale entry there would first show as a website
  that does not publish, and a workflow left out of the lockfile runs
  on plain tags with no complaint. It is not a required check: making
  it one is the owner's call in the ruleset, and it has no path filter
  so that it can be. It has no weekly run, which the extension's skill
  mentions and GitHub's sample does not: a tag that moves cannot change
  what runs. `scripts/test-runner.py` holds the workflow to this, and
  checks with no network the `uses:` lines of steps written in plain
  block form; `--verify` checks every form.
- **The extension is the one dependency that is not an action, and the
  one pin Dependabot cannot move.** `verify-lockfile.yml` installs
  `gh actions-lock` at a named release, because it runs on each pull
  request and a newest-release install would run code nobody read.
  GitHub marks the release immutable and signs it (`gh release verify`
  passed for v0.4.1), and the job's token is read-only. Neither
  Dependabot nor "Dependency review" watches it, so a fix to the
  extension raises nothing here: a thread that runs it moves the pin
  when a newer release exists (AGENTS.md, *Gotchas*). Only a lockfile
  in a newer format shows a stale pin by itself, by failing the job.
- **Someone reads a lockfile's diff.** A changed `commit` is new code
  the workflows will run, and a changed `owner_id` or `repo_id` means
  another repository now holds that name. GitHub suggests `CODEOWNERS`
  for this; Brickson has none (*Code review*), so *Code Review Rules*
  in AGENTS.md carries it. CodeRabbit skips every `*.lock` by default,
  so `.coderabbit.yaml` brings the pattern back, beside a `**` that
  keeps its checkout whole. Dependabot's pull requests get no AI
  review, so the owner reads those.
- **"Require lockfile" stays off, for the owner to decide.** GitHub's
  policy (the repository's Settings → Actions → Policies) blocks any
  workflow that is not in the lockfile. Every workflow is in it, so it
  could go on, but "Verify lockfile" already reports one that is not,
  and Evaluate mode, which shows what a policy would block, is for
  GitHub Enterprise Cloud only.

### Code scanning

*Revised 2026-10-12; languages corrected 2026-10-21.* CodeQL's default
setup scans the workflow files in `.github/workflows` and, since
2026-10-13, the Python scripts in `scripts/` (GitHub added Python by
itself once `scripts/test-site.py` landed; checks "Analyze (actions)" and
"Analyze (python)"). CodeQL does not scan the Swift code, on purpose:

- Default setup can only build Swift that has a committed Xcode project
  or Swift package. Brickson's project is generated by XcodeGen and not
  committed (*Build and test* in AGENTS.md), so default setup's one Swift
  attempt, on 2026-10-10, failed ("`autobuild` detected neither an Xcode
  project or workspace, nor a Swift package"), and GitHub then removed
  Swift from default setup by itself. Ticking Swift there again fails
  the same way.
- Scanning Swift would take advanced setup: a workflow of our own, on a
  Mac runner, that generates the project and builds the app while CodeQL
  watches the compiler. It replaces default setup for every language. Not
  chosen, because:
  - CodeQL's Swift checks (CodeQL 2.27.2, read 2026-10-12) look for code
    Brickson does not have: network requests, web views, regular
    expressions, SQL, `NSPredicate` or `String(format:)` built from
    outside text, running other programs, XML, hashing or encryption,
    links opened from other apps, mixing `String` and `NSString` lengths
    (such as an `NSRange` built from `String.count`), and values whose
    names suggest secrets or private information (a password or token,
    but also a phone number, an emergency contact or a medical detail)
    written to logs, settings or the network. None of them applies to
    today's code.
  - It would add a third Mac job to every pull request, estimated at 10 to
    20 minutes (never run). GitHub runs at most five Mac jobs at a time
    for an account, and the ruleset's code scanning rule would make each
    merge wait for it.
  - CodeQL learns to read each new Swift version weeks or months after
    Xcode ships it: 31 to 115 days for Swift 6.0 to 6.3, and 10 to 45 days for their
    point releases (Swift 6.3.3, in Xcode 26.6, took 24). Today it covers
    Swift up to 6.3, which Xcode 26.6 uses, and not Swift 6.4 (Xcode
    27). Every Xcode upgrade could break the job or hold up merges.
  - Since CI moved to Xcode 27 (*Build with Apple's current Xcode*,
    above), advanced setup could not scan Swift at all: GitHub's changelog
    of 2026-10-19 says that with Xcode 27 installed CodeQL cannot trace a
    Swift build, and that it does not support Swift 6.4 on any platform.
    Its advice to pin macOS 26 and Xcode 26 is not taken, because the
    owner's toolchain decision comes first.
- The earlier text here said CodeQL "cannot follow Xcode 27 builds yet"
  and that GitHub "has announced a Swift scanner that needs no build". The
  first is true, but it does not stop scanning today, because default
  setup scans only the workflow files and the Python scripts, which need
  no build (when this was written, CI also still built with Xcode 26.6);
  it matters only for advanced setup (above).
  The second does not hold for CodeQL, whose Swift support has only the
  `autobuild` and `manual` build modes; no mode that skips the build has
  been announced. It probably meant AI Scan, below.
- **Since 2026-11-08 AI Scan is off** (the owner: it used most of the
  month's AI credits and found nothing; *Code review* above), so no
  GitHub scan reads the Swift code (SonarQube Cloud did until
  2026-12-08: *SonarQube Cloud and Graphify removed*, below); Copilot's review of each code pull request and
  Copilot Autofix's suggestions for CodeQL alerts remain. Before, in
  the bullet below:
- *Until 2026-11-08.* GitHub's **AI Scan for pull requests** (a public
  preview) was on for this repository, checked through GitHub's API. It reads each pull
  request's changes without building anything, when the pull request
  opens and after every new commit, and its job logs show it reading
  Swift files. It skips pull requests from forks and from Dependabot.
  Its findings are advice: GitHub's documentation says they do not block
  a merge and no ruleset can require them. By this project's practice,
  each one still gets an answer and is resolved like a review comment.
  GitHub's documentation also says its use spends AI credits, most
  likely from the owner's Copilot allowance (not confirmed).
- Dependabot's first pull request, PR #7, merged with no CodeQL analysis
  of its own: its CodeQL check said "1 configuration not found" and
  analysed nothing, and nothing blocked the merge. Its workflow change was
  scanned after the merge, on `main`. GitHub's documentation does not say
  why; check the next Dependabot pull request.
- Keep default setup on. The ruleset requires CodeQL results, and GitHub
  blocks every merge when a required tool is not set up.
- The failed Swift attempt left an error on the Tool status page (the
  repository's **Security and quality** tab, under the … menu if it is
  hidden, then **Code scanning**, then **Tool status**). It changes
  nothing else: pull request checks leave it out, and the code scanning
  rule passed on the merges after it. *2026-11-08:* deleted, with the
  owner's yes: its three failed analyses were removed through GitHub's
  API (`DELETE .../code-scanning/analyses/<id>?confirm_delete`, newest
  first), which the page's … → **Delete configuration** also does. Default
  setup for `actions` and `python` is untouched.

Revisit when CodeQL can analyse Swift without a build (`none` under
`build_modes` in `swift/codeql-extractor.yml` in `github/codeql`), or
default setup can build a generated project; when Brickson adds code that
CodeQL's Swift checks look at (network code such as caregiver alerts,
opening files or links from other apps, web views, SQL, encryption, or
storing, logging or sending values whose names suggest secrets or private
information, such as an emergency contact's phone number); if the owner
turns AI Scan back on, when it stops reading Swift or leaves the
preview with new terms; or when a Swift error appears on the Tool
status page again.

### SonarQube Cloud's alerts

*2026-12-08:* the owner chose to remove SonarQube Cloud (*SonarQube
Cloud and Graphify removed*, below, which says what happens to an alert
that still arrives). What this section says about answering an alert
before a merge, asking the owner to dismiss one, and the last
paragraph no longer applies. The verdicts, those of the ten alerts left
open on 2026-12-08 among them, and the rule for how a script hands a
value to another program stay: the rule closed a real gap, and
`scripts/privacy-check.py` and `scripts/forbidden-code.py` cite this
section for it.

*2026-11-17, default, reversible.* SonarQube Cloud analyses `main` and
every pull request by itself (its automatic analysis, set up on its
website; the repository holds no settings file for it), Swift included,
and sends its security findings to GitHub's code scanning page beside
CodeQL's. On a pull request they arrive as review comments, so each one
needs an answer before a merge (*`main` ruleset*, below). They do not
block a merge otherwise: the ruleset's code scanning rule names CodeQL
only.

On 2026-11-17 four of its findings stood open on `main`, all of one
kind: a value from outside a Python helper script (an argument, or a
file's text) handed to another program, which could read it as an
option of its own ("argument injection"). None is in the app. Each was
checked against the code:

- **Alert 7, `scripts/privacy-check.py`: fixed.** The path it named, the
  folder after `git -C`, was safe: git reads the word after `-C` as a
  folder even when it starts with a dash. The same call had a gap it did
  not name: a `--commits` range went to `git log` as given, so
  `--commits=--output=<file>` emptied that file before the check
  stopped. A range that starts with a dash is now refused before git
  runs, and the folder is resolved to an absolute path first, which
  never reads as an option whatever git does. Tests:
  `test_a_range_that_starts_with_a_dash_is_refused_before_git_reads_it`
  and `test_git_is_given_the_repository_as_an_absolute_folder`.
- **Alert 4, `scripts/forbidden-code.py`: hardened.** The same safe
  path; the folder is now resolved first too
  (`test_git_is_given_the_checkout_as_an_absolute_folder`).
- **Alert 6, `scripts/agent-bridge.py`, the brief's text: declined, a
  false positive.** The brief reaches `codex exec` and `agy -p` as the
  prompt only after the bridge's fixed preamble ("You are working on
  Brickson…"), so that argument never starts with a dash.
- **Alert 5, `scripts/agent-bridge.py`, `--background`: declined, a
  false positive.** The bridge starts itself again with the arguments its
  own parser already accepted, minus `--background`. They reach no other
  program and allow nothing its user could not type.

*2026-12-08.* Ten alerts were still open on `main` when the owner chose
to remove SonarQube Cloud, and deleting its configuration deletes them,
so each was checked against the code first. None is a defect:

- **Alert 45, `scripts/agent-bridge.py`, `start_background`:** alert 5
  again (as 41 was on #140), at a new line; the same verdict.
- **Alerts 34 to 39, `scripts/design-review/review.py`, "path
  traversal":** the output folder comes from the command line of the
  person running the script, who could write there anyway;
  `output_folder()` resolves it and refuses anything outside their home
  folder or inside the repository, and every name below it is one of the
  script's own (an appearance or device family it lists, or a file it
  wrote).
- **Alerts 20 to 22, `docs/evidence/2026-11-16-tile-contrast-pixels/nav.py`,
  "path traversal":** the output folder must resolve inside the clone's
  `build/` folder, and each file name is built from values checked
  against fixed patterns before anything runs.

The owner dismissed alerts 5 and 6 on GitHub as false positives with
these reasons on 2026-11-17, and SonarQube Cloud's own API then showed
both as resolved false positives, so a dismissal on GitHub reaches it.
An agent's dismissal through the owner's `gh` on the Mac was refused by
Claude Code's permission check there, so dismissing stays with the
owner. If alert 4 or 7 is still open after this change reaches `main`,
SonarQube Cloud does not count a resolved path as safe; the owner then
dismisses it with the reason above.

**How a script hands a value to another program**, so the finding does
not return: a folder or file goes as an absolute path
(`Path(...).resolve()`); any other value from outside (an argument, a
file's text, an environment variable) is refused if it starts with a
dash, or with any other character the receiving program reads
specially (some programs read `@name` as a file of more arguments),
checked after any prefix the script strips; a dash may instead be
answered by putting the value after `--` where the program reads that
as the end of its options; and no script builds a shell command from
it. The repeated answers to this finding on pull
request #119 came from new measuring scripts that took their arguments
from the command line.

**Answering one on a pull request** (*until 2026-12-08*). Check it like any reviewer's
finding (AGENTS.md, *Code Review Rules*). Where the code follows the rule
above, answer once, naming this section, and ask the owner to dismiss
the alert on GitHub as a false positive with that reason, in the
thread's report rather than in a comment. An alert reported again after a fix
means the fix missed a path: look again before answering it a second
time.

### SonarQube Cloud and Graphify removed

*Owner, 2026-12-08.* The owner chose to remove SonarQube Cloud and
Graphify: neither gave them anything they used. Both were GitHub apps
set up on their own websites; the repository held no settings file,
script or workflow step for either, so the pull request that records
this changes only the documents that described them. AGENTS.md never
named them.

What covers the ground they did:

- **The Swift code:** Swift 6's strict concurrency checking with
  warnings as errors (*Warnings are errors*), the unit and UI tests CI
  runs on every pull request, `scripts/forbidden-code.py` (*A check for
  code the app must never contain*), and the reviewers who read every
  change, Swift included (*Code review*). Once SonarQube Cloud's app
  is uninstalled, no scanner reads the Swift code; *Code scanning* says
  why CodeQL does not.
- **The Python scripts and the workflows:** CodeQL's default setup
  (*Code scanning*), each script's own tests, and the same reviewers.
  The rule SonarQube Cloud's alerts led to stays (*SonarQube Cloud's
  alerts*).

Neither was a required check. The `main` ruleset requires "Unit tests",
"UI tests" and code scanning results from CodeQL alone (read through
GitHub's API on 2026-12-08), so no merge rule changes.

**Until the owner's steps below are done**, either app may still post on
a pull request. No agent asks either tool for anything or waits for
it. A finding either posts is still checked against the code like any
reader's (AGENTS.md, *Code Review Rules*): a real defect is fixed, and
otherwise the agent resolves the conversation, which the ruleset
requires (*`main` ruleset*), with one line naming this section. The
owner is no longer asked to dismiss SonarQube Cloud's alerts: deleting
its configuration (below) clears them.

**The owner's steps, outside the repository:** delete the SonarQube
Cloud organization `brickson`, whose only project is Brickson; uninstall
the SonarQube Cloud and Graphify GitHub apps (GitHub's Settings,
Applications, Installed GitHub Apps); then, on the repository's code
scanning Tool status page, delete SonarQube Cloud's configuration
("SonarCloud"), which removes the alerts it left open (ten on `main` on
2026-12-08). Deleting the configuration last means no later analysis
brings the alerts back.

Revisit when Brickson adds code that a scanner's checks look for, such
as network code for caregiver alerts (the same trigger as *Code
scanning*). Before: both ran on pull requests by themselves (*Code
review*, 2026-11-19 and 2026-11-26). Record:
[`log/2026-12-08-remove-sonarqube-and-graphify.md`](log/2026-12-08-remove-sonarqube-and-graphify.md).

### Security review context

*2026-11-08, approved by the owner in the security-policy chat.* The root
[SECURITY.md](../SECURITY.md) summarizes the existing security boundaries,
properties, finding criteria and evidence limits for Codex Security and
other reviewers. It covers the app, developer tooling, CI and the static
website. It includes the existing third-party keyboard restriction
("Third-party keyboards refused in 1.0", above). It adopts no new accepted
risk, blanket exclusion or severity cap, and does not relax AGENTS.md or
this document. [.github/SECURITY.md](../.github/SECURITY.md) remains unchanged
as the private-reporting and supported-versions policy. Adding context
does not complete a security scan or change the review workflow. Record:
[log/2026-11-08-security-policy.md](log/2026-11-08-security-policy.md).

### `main` ruleset

Recommended to the owner, and matching GitHub's settings when checked
through its API on 2026-10-15:

| Rule | Setting | Why |
|---|---|---|
| Require a pull request before merging | 0 approvals; merge commits only | Nobody pushes to `main`. The owner cannot approve pull requests that show them as author, so any approval count would block every merge. Merge commits keep the commit hashes HANDOFF cites on `main`. |
| Require status checks to pass | "Unit tests" and "UI tests" | The job names in `tests.yml`. Renaming a job blocks every pull request until the ruleset is changed to match. |
| Require branches to be up to date | Off | Each update reruns the Mac tests; `main` is tested again after every merge anyway. |
| Require conversation resolution | On | Every reviewer's comment (Codex, CodeRabbit, Greptile, cubic, Copilot, Gitar), and every CodeQL alert posted on the pull request, gets an answer before a merge. Graphify's comments and SonarQube Cloud's alerts were answered too until 2026-12-08 (*SonarQube Cloud and Graphify removed*, above). AI Scan findings were answered too, by practice, while it was on (until 2026-11-08, *Code scanning* above). |
| Require code scanning results | CodeQL: errors, high or higher | A workflow change that CodeQL flags as an error, or as a high or critical security problem, cannot merge. It did not cover Dependabot's first pull request, which got no CodeQL analysis before merging (*Code scanning* above). |
| Automatically request Copilot code review | Off since 2026-11-03 (on before, with new pushes and drafts off) | The agent asks for Copilot's review once per code pull request, right after opening it (since 2026-11-08, *Code review* above), with `scripts/request-copilot-review.py` (since 2026-12-19). Off on purpose: the owner turned it off so the reviews are staggered and an agent asks at the right moment (the owner, 2026-12-19). |
| Block force pushes, restrict deletions | On | History on `main` never changes. |
| Bypass | Repository admin, for pull requests only | The owner can still merge in an emergency, such as GitHub's Mac machines being down, but never push straight to `main`. |

## AGENTS.md puts first what Codex reads

*2026-11-03. Default, from notes the owner passed on; reversible if
the owner objects
([`log/2026-11-03-agents-md-for-codex.md`](log/2026-11-03-agents-md-for-codex.md)).*

**2026-11-12: AGENTS.md is one short file.** The owner asked for
AGENTS.md to follow agents.md, OpenAI's Codex documentation, Anthropic's
Claude Code documentation and reputable guides, rejecting both a rule
file split across two documents and an 81,000-byte file that kept every
rule word for word. So AGENTS.md is one file of commands, conventions and
hard limits: no history, no measurements, nothing an agent can find in
the code, the scripts, the hooks or CI, and no rule said twice. The
reasons behind its rules stay here and in docs/LESSONS.md. The order
below still holds, and `scripts/test-docs.py` now also fails when the
whole file passes the 32 KiB Codex reads by default (31,985 bytes and
556 lines on 2026-11-12).

**2026-11-17: room kept.** With the guards' line for Apple's look and the
UI test parts' commands, AGENTS.md reached 32,883 bytes, past the limit.
Its introduction, *Build and test* and *Gotchas* were tightened to 32,349
bytes, keeping every rule: padding and repeated words went, the two
bullets on cloud agents and the owner's Mac became one, the Swift Testing
filter's example is the one in *Build and test*, and the gotcha that
simulator audio is unreliable went, since *Workflow rules* already says
simulators prove nothing about sound. The introduction now says the check
fails when the whole file passes 32 KiB, not only when the sections Codex
must read end past it.

Its length is deliberate. Claude Code's guidance is under about 200 lines
per file, but this project's safety, privacy, review and guard rules do
not fit in that without dropping rules, and the ways Claude Code offers to
load rules only when needed (path-scoped rules, nested files) do not load
in a project's cloud threads, so they would hide rules there. A rule that
can have no exceptions belongs in a hook or a check, and also as one short
line here, because hooks do not run in cloud threads
([`log/2026-11-12-agents-md-trim.md`](log/2026-11-12-agents-md-trim.md)).
The entry below is as it was written on 2026-11-03.

Codex reads `AGENTS.md` itself, but by default only the first 32 KiB of
the AGENTS.md files on its path. OpenAI's documentation says Codex
"stops adding files once the combined size reaches the limit defined by
`project_doc_max_bytes` (32 KiB by default)"
([Custom instructions with AGENTS.md](https://developers.openai.com/codex/agent-configuration/agents-md),
read 2026-11-03), and Codex's own code cuts the file at that byte with
nothing but a log line (`codex-rs/core/src/agents_md.rs` in
`openai/codex` at `6b2a275`, read the same day; its issue #13386, open,
reports the silent cut). On 2026-11-03, with pull request #76 merged,
`AGENTS.md` was 64,681 bytes and the cut fell inside *Code Review
Rules*: a Codex at default settings never saw *Not findings*,
*Workflow rules*, *Guardrails for agents*, *Working with the owner* or
*Gotchas*.

- **The rules that protect people, the review rules and the workflow
  come first.** `AGENTS.md` opens with *What this is and what's at
  stake*, *Non-negotiable invariants*, *The privacy policy is a
  promise*, *Layout on every device and window*, *Apple's current
  frameworks first*, *Design rules for dwell, switch and pointer input*,
  *Code Review Rules*, *Workflow rules* and *Working with the owner*, in
  that order, and they end within the first 32 KiB (at byte 30,645 on
  2026-11-03). *Build and test*, *Guardrails for agents*, *Where things
  are*, Apple's documentation, *Skills* and *Gotchas* follow. The
  sections were moved; the only other changes are the ones the log
  lists (the sentences added, the rewritten `ViewThatFits` gotcha, a
  narrowed gotcha headline and "below" made "above"). Within *Build and
  test*, the commands and its rules come before how the script and CI
  work.
- **What a Codex at default settings no longer reads.** On `main`
  before this, *Where things are* and *Build and test* came second and
  third, so their rules were inside the cut; now these are past it.
  From *Where things are*: that the reference app is reference only
  (never pushed to, never given a pull request), that neither its own
  `AGENTS.md` nor `docs/recon/` overrides this file, that an agent reads
  the sections of `docs/LESSONS.md` that touch its work and follows it
  without access to the reference app, that a feature starts with a
  work file in `docs/work/`, and that a pull request that adopts,
  changes or drops an accessibility feature or API edits its row, and
  the website's accessibility page where its words become untrue, a
  page that says only what is in place and how it was checked. These
  are repeated in *Workflow rules* ("Rules that also live further
  down"), so Codex still reads them. From *Build and test*: the rest of "Build with
  Apple's current Xcode" (the cut falls in it; never pinning a version
  is also a review rule, in *Tests, workflows and the rules
  themselves*), including the two rules that set the deployment target;
  "Reviews and updates on GitHub" (one Copilot review per code pull
  request since 2026-11-08, and AI Scan off since that day; a
  Dependabot pull request treated as not
  security-reviewed); committing the String Catalog a unit run brings up
  to date, which CI also checks; and how `scripts/test.sh` and CI work.
  These are not repeated: the deployment target's two rules are
  recorded in "Minimum iOS, iPhone and iPad" (the owner set the first
  and left the rest to the project), which every session reads at its
  start (*Workflow rules*, "Start of a session"); the Copilot
  step only adds a review, so an agent that misses it loses that
  review and nothing else, and the guard holds its "once" where it
  runs ("Reviews, updates and GitHub settings", *Code review*); CI fails a catalog that does not match
  the code; and repeating more would push *Build and test*'s own rules
  past the cut in their place.
- **Everything still binds.** The introduction says what Codex reads,
  that the rest binds every agent just the same, and that an agent whose
  copy ends before *Gotchas* reads the rest from the repository before
  changing anything.
- **A check holds the order.** `scripts/test-docs.py`
  (`CODEX_MUST_READ`, `codex_cut_problems`) fails when those sections
  stop opening the file in that order, when the introduction stops
  naming `project_doc_max_bytes`, or when they end past byte 32,768.
  When it fails, move how-it-works detail below *Working with the owner*
  or shorten without dropping or weakening a rule; if neither is enough,
  the owner decides.
- **Why not every rule.** Reordering cannot put every rule within 32 KiB:
  everything above *Gotchas* came to 49,240 bytes, and the sections
  that come first already take 30,645 of its 32,768. Fitting every rule
  would mean rewriting the invariants and the review rules much shorter,
  which risks weakening them (*Code Review Rules*, *Tests, workflows and
  the rules themselves*). A Codex on the owner's Mac reads the whole
  file once `project_doc_max_bytes` in `~/.codex/config.toml` is at
  least the file's size (131072 leaves room to grow). Whether Codex's
  code review on GitHub or Codex cloud apply the same limit is not
  documented, so the order assumes they might.

Before: *What this is and what's at stake* was followed by *Where
things are* and *Build and test*, ahead of the invariants; *Guardrails
for agents* came between *Workflow rules* and *Working with the owner*;
and *Gotchas* came last, as now.

## A one-line index of every decision

*2026-11-24. The owner asked on 2026-11-23 never to have to explain the
reason behind a past decision again, to anyone or to any agent. How this
works is a default, reversible if the owner objects, and the owner
decides on the merge
([`log/2026-11-24-decision-index.md`](log/2026-11-24-decision-index.md)).*

**Decision.** `docs/DECISIONS-INDEX.md` holds one line per decision in
this file, grouped by subject: the exact title to search for, then what
it chose, over what, and why, in a sentence. `AGENTS.md`, which every
agent reads at the start of every session (Claude Code through
`CLAUDE.md`), sends every agent to it: its opening says to read the
groups the work touches before deciding anything, and *Workflow rules*
starts each session with those groups and their full entries here. The
full entry always wins over its line.

- **Why an index.** This file is over 8,000 lines, too long to read
  before every change, so jobs acted without the reason behind an
  earlier choice and the owner was asked to explain it again. A line per
  decision tells a job which entries to read before it changes
  something.
- **Why a pointer, not the index loaded into every session.** The first
  version of this change loaded the whole index (about 14 KB) into every
  Claude Code session through a symlink in `.claude/rules/`. Chose a
  short pointer in `AGENTS.md` instead: whatever loads at the start stays
  with a job for its whole length, whether or not it decides anything,
  while a job that decides something still reads the index first; the
  pointer reaches Codex and Antigravity as well, inside the first 24,000
  bytes Antigravity reads; and agent instructions stay in `AGENTS.md`,
  never in an agent-specific file. The index stays under 15 KiB, so it
  is one quick read.
- **The start of a session reads the index, not this file whole.**
  *Workflow rules* told each session to read all of this file, which at
  over 500 KB no session does; it now names the index groups the work
  touches and their entries here.
- **A check keeps it true.** `scripts/test-docs.py`
  (`decision_index_problems`) fails when a `##` or `###` decision here
  has no line, or more than one, across the index and its archive; when
  a line is malformed or names a title that no longer exists; when a
  superseded line's `see "Title"`, in any letter case, names no
  decision; or when the index passes 15 KiB (`DECISION_INDEX_LIMIT`;
  what happens then: "When the index reaches its limit", below).
  `agents_md_index_problems` fails when, within the first 24,000 bytes
  of `AGENTS.md`, its opening stops sending agents to the index before
  they decide or *Workflow rules* stops starting each session with the
  index groups the work touches. Each test expects its own problem and
  no other. It runs in CI with the other document checks.
- **The rule.** Whoever adds or changes a decision adds or changes its
  line in the same change; after a summary, a job re-reads its work
  file, `AGENTS.md` and the index first (`AGENTS.md`, *Workflow rules*).
- **The owner's decision.** `AGENTS.md`, *Tests, workflows and the rules
  themselves*, leaves a new file that agents and reviewers read, and a
  change to the rules they follow, to the owner. The index is such a
  file and the start of a session changed, so the pull request lists
  both for the owner, and the merge is that decision.

## When the index reaches its limit

*2026-11-26. A default, reversible if the owner objects; the owner
decides on the merge
([`log/2026-11-26-reviewer-rules.md`](log/2026-11-26-reviewer-rules.md)).*

**Decision.** When a change would take `docs/DECISIONS-INDEX.md` past
15 KiB (`DECISION_INDEX_LIMIT`), it first shortens long lines, then
moves whole lines to `docs/DECISIONS-INDEX-ARCHIVE.md`, under the same
group headings, until the index fits. Superseded lines (those that say
"History; see", in any letter case) move first, then the lines of the
earliest-dated decisions. No line is dropped and the limit never rises.
Once the archive holds a line, the index's opening names it, and an
agent reads the groups its work touches in both files.

- **Why not raise the limit.** Every agent reads the index before it
  decides anything, at about 100 bytes a line. A limit that rises with
  each decision stops being one quick read, which is the reason the
  index exists ("A one-line index of every decision").
- **Why superseded lines first.** They hold no rule of their own: each
  points to the decision that replaced it, which keeps its line in the
  index.
- **Why the oldest next.** The earliest decisions, from October 2026,
  are mostly foundations `AGENTS.md` already states as rules (no outside
  packages, warnings are errors, the generated Xcode project), so an
  agent meets them before it opens the index.
- **Why beside the index, not in `docs/archive/`.** `.coderabbit.yaml`,
  `.greptile/config.json` and `cubic.yaml` skip `docs/archive/`, and the
  archived lines still bind: a reviewer should see a change to them.
- **No archive yet.** With this decision's line the index is 14,234 of
  15,360 bytes, room for about ten more lines, so the first change that
  needs the archive creates it, with the index's pointer in the same
  commit.
- **A check keeps it true.** `decision_index_problems` in
  `scripts/test-docs.py` reads both files: each decision has exactly one
  line across them, every line and every `see "Title"` in either names a
  decision that exists, the index's opening names the archive once the
  archive holds a line, the archive holds a line that is not superseded
  only once no superseded line is left in the index, and only the index
  counts against the limit. When the index passes it, the failure says
  to move superseded lines, then the oldest, to the archive, and never
  to drop a line or raise the limit.
- **What the check does not judge.** It cannot tell which lines are the
  oldest, because an index line carries no date, so the order after the
  superseded lines rests on the person making the change and on review.
  Nor does it check that a moved line sits under the group it left: a
  line's former group cannot be read from the text, and a group can
  empty out in the index while it fills in the archive.
- **The archive needs no change to `AGENTS.md`.** That file is within a
  few bytes of its 32 KiB limit, and the index's opening is where an
  agent reading the index learns of the archive.

## The agent bridge

*2026-12-07. The owner asked for the bridge to work every time, whatever
it takes; how it does so is a default, reversible if the owner objects,
and the owner decides on the merge
([`log/2026-12-07-bridge-every-time.md`](log/2026-12-07-bridge-every-time.md)).*

**Decision.** `scripts/agent-bridge.py` keeps the hardened core it had
(the no-push environment, the bridge's own git with hooks,
`core.fsmonitor` and filters off, the guard put back, the
privacy-checked commit, process groups, the lock) and rebuilds the job
layer: checks before a job, settings the job chose, and an outcome read
from the agent's own records. Chose rebuilding the job layer over a
rewrite, because about thirty behaviours earned in review are pinned by
its tests. [`docs/AGENT-BRIDGE.md`](AGENT-BRIDGE.md) is how a thread uses
it.

- **The model is chosen per job, never inherited.** `--model` and, for
  Codex, `--effort`, or the brief's front matter, checked against what
  the agent offers at that moment (`codex debug models`, `agy models`),
  over a default or a list kept in the bridge: the owner chooses per job,
  a silent default hides which model ran, and a kept list goes stale.
  agy takes no effort: it is part of the model's name, and agy's
  Orchestrator picks its own models.
- **What ran is read from the agent's own record.** Codex's session
  record, with every subagent session it starts (Codex runs a review in
  one), for the model, effort, sandbox, approvals, tool groups and
  refusals, and agy's transcript (each step's model, thinking, context),
  over the flags the bridge passed or the agents' event streams: Codex's
  `--json` events leave out commands run inside its code-mode `exec`, and
  agy's first event cannot show its agent mode. A record that does not
  show what was asked is a problem, never a pass.
- **Checks before anything starts.** Signed in, quota left, the model
  valid, the brief at most 64 KiB, the guard hook refusing `git add -A`
  when asked; a failure is exit 2 with the reason, before any folder or
  branch exists, except for the checks a Codex job makes in its set-up
  (below), which take away what they made. Chose refusing a long brief over cutting it, because a
  cut brief is a different job; 64 KiB leaves a wide margin under every
  model's context, and long material goes in a file the agent reads.
  agy's sign-in is read only through `agy usage --json`, because a job
  started while agy is signed out opens a sign-in page on the owner's
  screen. Codex's quota is read from its newest session record, because
  Codex reports its limits only inside a session; a full window refuses
  the job even with paid credits left (a review's finding, declined),
  because a job runs only within the plan's usage limits, never on
  credits, as agy's jobs run with AI credits off. The guard, asked
  directly, must name its rule when it refuses and let `git status`
  through, because a hook that cannot run the guard refuses every call.
  agy's guard is asked only once agy's folder is clean and at the latest
  `origin/main`, because asked directly it runs that folder's code
  outside agy's sandbox. Codex's is asked only once the job's clean copy
  of the guard is registered, through that copy ("The guard from a clean
  copy"), never through the checkout's own code; until 2026-12-09 a read
  job or a review asked the checkout's own guard, which Codex's hook ran
  on every call anyway.
- **Codex itself is seen running the guard.** Whenever the hook's
  settings may have changed (any `hooks.json`, `config.toml` or
  `requirements.toml` Codex reads, the system's, the owner's and the
  `.codex` folders of the job's checkout and the main checkout; Codex's
  version, the adapter, `CODEX_HOME`), Codex runs `git add -A --dry-run`
  read-only with everything off but the job's own plugins, at the job's
  model's lowest effort, in
  the checkout the job runs in (a write job's new worktree too, which is
  taken away again if the check refuses), and its record must show the
  guard's refusal; only a pass is kept, and one with plugins on stands
  for those alone and for the hooks Codex lists them with, since a plugin
  can bring hooks of its own and an update changes them with nothing said
  in Codex's settings. Chose this over reading Codex's trust hashes,
  because how Codex computes them is its own and may change, and over a
  check before every job, because the settings are what decide and one
  small model call each time they change is enough. Chose the whole of
  `config.toml` over its hook tables, because which settings turn hooks
  off is Codex's to decide and the bridge stays on Python 3.9, which
  cannot read TOML; an unrelated edit costs one more check. Codex skips
  a hook it no longer trusts and `codex exec` says nothing, so the
  direct check alone could pass while every job ran unguarded.
- **Codex keeps its settings file, with everything a job did not ask for
  turned off.** Chose `--disable` and `-c` switches over
  `--ignore-user-config`, because Codex loads the guard's hook only from
  its settings. Browser, computer use, memories and every plugin,
  connected app, MCP server and picture maker the brief does not name are
  off, because a Brickson job has no business in mail or files ("a job's
  tools are chosen by name", below); what a brief may name is the owner's
  own decision ("What the job-giver may grant without asking"). A write
  job's commands cannot reach the network (its wall, below, which Codex's
  record must confirm), as a read-only job's cannot, so the sandbox stops
  a push too, not only the guard; Codex's own web search stays, for Apple's
  documentation.
- **agy works in a clone of its own, through a project of its own with
  no standing permissions.** Chose a new clone, `~/code/brickson-agy`,
  over a worktree of `~/code/brickson`, because agy's sandbox cannot
  reach a worktree's git folder; and over reusing the old folder, because
  its project's standing grants applied to every job, and a granted
  command may run outside the sandbox. The bridge refuses a project, or
  agy as a whole, that grants any, and refreshes the clone to
  `origin/main` before every job, because the old folder had fallen weeks
  behind, with an old guard.
- **agy's permissions and agent mode are given per job, never Auto.**
  Each job passes its own settings (read-only denies writes in the
  folder; every MCP tool the brief does not name, running URLs and
  downloads are denied; reading
  developer.apple.com is allowed; AI credits are off), over agy's own,
  and names its agent mode, agy's Default mode for a read-only job (an
  empty `agentMode`) and accept-edits for a write job, where a step that
  needs approval ends the job (`ended-by-permission`), over leaving the
  setting out, which since agy 1.5.4 means Auto mode and ran a command
  outside the sandbox without asking in a control run. A command that ran outside the sandbox anyway
  is `unsafe-settings`.
- **A job's tools are chosen by name** (2026-12-30,
  [`log/2026-12-30-bridge-job-tools.md`](log/2026-12-30-bridge-job-tools.md)).
  A brief names the plugins, MCP servers and tools its job needs, the
  same way for both agents, and every other plugin, server and connected
  app is off, over switching on whatever the owner has added: an agent
  offered a hundred tools picks worse ones, and a job has no business in
  most of them. Of what is on, a Codex job may also use the tools that
  only read, and an agy job the named ones alone (below). Measured with
  codex-cli 0.180.0 and agy 1.6.6:
  - **Each name is matched against the agent's own list at the time**,
    never a list kept here, and a name it does not have refuses the job
    before it starts. Codex is asked through `codex app-server`, over
    `codex plugin list`, which hung on the owner's Mac.
  - **Codex is asked what is on once the switches are given**, over
    trusting them: it takes a switch it does not understand without a
    word (a plugin's id in quotes, as its documentation shows, left the
    plugin on). A server the brief names is switched on, whatever the
    owner's settings say, and one that then offers no tools refuses the
    job, over a job that runs without it.
  - **In Codex, a tool that changes something runs only when named**, for
    every server and connected app (`writes`), over Codex's own default,
    under which a tool that changes something but calls itself harmless
    ran with nobody to approve it. **The bridge names every tool, not the
    brief's alone**, and reads the settings back, because Codex merges a
    switch into its settings: a tool the owner had once allowed for good,
    or one a plugin's own file allows, otherwise ran in a job whose brief
    did not name it.
  - **A tool goes to the server of exactly the name given**, and to a
    close one only where a single one is close, over the first that is,
    so leave meant for one server never reaches another. Two servers agy
    runs under one name refuse the job, because its rules cannot tell
    them apart.
  - **Codex's hook check has the job's plugins on and their MCP servers
    off**, over the plugins as the job has them, because a plugin can
    bring hooks, and the check is no place for a tool that changes
    something.
  - **In agy, a job may use exactly the tools named**, over allowing a
    whole server, because agy does not say which tools only read. The
    others are denied one by one, over `mcp(*)`, which would win over the
    named ones; and over leaving them out of the rules, because agy ends
    the whole run at a tool no rule names.
  - **agy's other plugins are hidden through `.agents/plugins.json`** in
    its folder for the length of the job, over changing the owner's
    settings, because agy has no switch for one job.
  - **Pictures are copied into the job's folder**, from inside the
    agent's own picture folder alone, never through a link to a file or a
    folder, because each agent keeps them where a thread would not look.
  - **A refused tool is never a success** (`tool-refused`), nor is a
    plugin that never arrived (`plugin-missing`) or a picture that was
    not kept (`picture-missing`), because an agent that lacks a tool
    writes an answer anyway.
- **A brief names the websites its job may read** (`sites`, 2026-12-30,
  [`log/2026-12-30-bridge-sites.md`](log/2026-12-30-bridge-sites.md)), the
  same way for both agents, over one list kept in the bridge and over the
  whole web. An agy job could read Apple's documentation alone, so on
  2026-12-22 one that was to check 31 of Apple's support pages read none.
  Reading a public page installs nothing and signs in to nothing, so the
  job-giver names them ("What the job-giver may grant without asking").
  Whole websites, never `*`: agy opens what its web tools may read to its
  commands too. For the same reason an agy job is never given GitHub,
  where a command could push or write.
  - **That an agy job's commands only read there is asked of it, not
    held** (2026-12-31). agy has no switch that takes the network from its
    commands and leaves it a way to read: in a job it has no other way than
    a command (agy 1.6.7). Chose to name websites and say so over giving
    agy none, and over a go-between of the bridge's own that lets only
    reading through (`sandboxProxy`), which would have to open every
    page's encryption: a job has nothing to sign in with, so what a
    command could send to a website is what any stranger could. The owner
    accepted it on 2026-12-31, told that a job cannot reach their sign-ins
    or passwords: the bridge is to stop real risks, not give up what a job
    can do for one that is only possible.
  - **An agy job is told no key or password** (2027-01-01). What the owner
    was told was tried on their Mac, with made-up names: a job's command
    saw no keychain, and neither its folder nor `~/.ssh` was open to it,
    but it was told a variable the bridge had been started with, in the
    same job that reached a website. So the bridge keeps back every
    variable named as keys and passwords are (`JOB_UNTOLD`). By name over a
    list of the few a job may have: what a program needs is not known
    beforehand, and one kept back by mistake would fail in a way nobody
    could read. From agy itself, since its documents name no setting that
    keeps one from its commands alone; so an MCP server of agy's that takes
    its key from one gets none in a job. Such a list does not know every
    name: not one that says nothing of a key (`DATABASE_URL`), nor a key's
    with a number after it (`STRIPE_KEY_2`), as git numbers its settings.
  - **A page of another website ends a Codex job `other-website`**
    (2026-12-31), over saying in the guide alone that the list holds. The
    list holds Codex's search; its web tool still opened a page the brief
    did not name, at OpenAI, where no setting or hook of ours is asked.
    So the job is told not to, and Codex's own record is read for the
    websites it got pages from. A write job's work is still committed:
    without `sites` the same job may read any page.
- **A job says what it left undone, and silence is not "done"**
  (2026-12-30, the same log). That job answered "not found" 31 times and
  ended `finished`. Every job given by a brief is now asked to end on a
  line that begins `Not done:`, and one that names something there, or has
  no such line, ends `not-done`. A Codex review has no brief of ours and is
  not asked. Chose a line in the final message over a form the
  agent must fill in, because every agent and version can write one and a
  person reads it as it stands; and chose to fail a job that forgot the
  line over trusting it, because reading one answer costs less than
  believing a job that did nothing. A write job's work is committed all
  the same, with those words in its message.
- **A Codex job's commands read this repository and what they work with,
  and no other folder of the owner's** (2026-12-31,
  [`log/2026-12-31-bridge-job-wall.md`](log/2026-12-31-bridge-job-wall.md)).
  The owner's rule for the bridge's limits, given that day: one stays
  where it stops an obvious, real risk, and none is there for a risk that
  exists only in theory. This risk was real. Codex's read-only and write
  sandboxes let a command read the whole Mac, the owner's sign-in files
  and private files among it, and what a job has read can end in its
  answer, its commit or a web search. Measured with codex-cli 0.180.0:
  - **A permission profile of Codex's own**, as a room has, over its
    older sandbox settings, which cannot shut a folder to reading. `codex
    exec` and `codex exec review` both keep to one.
  - **What is open is listed, over what is shut.** A list of private
    places is out of date with the next app, and would tell a public
    repository where they are. Everything at the top of the disk is open
    but the folders people keep their own files in, because that is where
    programs, libraries and Xcode are. Of the owner's own there are this
    repository's git folder, git's settings, the skills Codex offers and
    the programs it brings for them, each found at the time by asking
    Codex and git; and the two folders the owner's own skills are in,
    whole, because Codex lists a skill where its files are and names it to
    its model by the link that leads there, which a real job could not
    follow. The checkout's own skills open nothing, and nothing at the top
    of the disk that leads into people's folders is open: a branch could
    make a skill lead anywhere, and the owner can have a link there.
  - **The system's own folders for temporary files and caches stay open**
    (`/private/tmp`, `/private/var/folders`), though Copilot asked on #177
    for a list of the system's folders that leaves them out. A job that
    writes must have its own of them, and a list of what macOS and Xcode
    read elsewhere under `/private` is out of date with their next version.
    The owner's own programs leave temporary files and caches there, which
    a job can so read; what they hold on the owner's Mac was not looked at.
  - **git's settings are the owner's own, never a checkout's**, because a
    job can change a checkout's, and one could name any file for git to
    read. git is asked in the checkout, over asking for the owner's file
    alone, because that file can bring in another for a checkout with a
    certain remote. Each file is opened by itself, over the folder they
    are in, where git's credential store may keep sign-ins.
  - **A file from elsewhere is copied into the checkout**, over a line in
    the brief that opens a folder: no job has needed one, and a thread
    that copies one file has looked at what it gives.
  - **The wall is asked for and tried before every job, and read back
    after it**, as a room's is, over trusting the switches. That includes
    the network of a job that only reads, whose older sandbox never had
    one. Codex must say that it has exactly the settings the bridge gave:
    a profile of the same name in the owner's settings would add to the
    job's, and a trial looks in a few places only. Chose asking over
    finding it in Codex's record after the job, when a command may have
    used what stood open.
  - **Commands are told no variable that is named as a key or password
    is** (`JOB_UNTOLD`), of those the bridge was started with. Codex gives
    its commands every variable it has unless told otherwise (codex-cli
    0.180.0), so a sign-in kept in one was as open as
    one in a file. Chose a list of how such variables are named over one
    of all that a command may have, which a program would miss something
    of; a command has no network to use a key on. Not Codex's own list,
    whose `*KEY*` also takes git's `GIT_CONFIG_KEY_0`, by which the bridge
    keeps a job's git from publishing. Where the owner's own Codex settings
    give every command a variable with such a name, no job starts
    (Copilot and CodeRabbit, on #177). Codex adds those after it has kept
    the others back, and the one switch that takes them out is the list of
    all that a command may have, turned down above. Chose stopping over
    emptying the variable for the job, because every other Codex session's
    commands are told that key too, and the owner should hear of it.
  - **Commands run without a login shell**, which would look for the
    owner's own settings and, kept from them, find macOS's python3 before
    the one the checks are run with.
- **A Codex job may build and test the app, with no limit of its own for
  it** (2027-01-02,
  [`log/2027-01-02-codex-builds-the-app.md`](log/2027-01-02-codex-builds-the-app.md)).
  The owner's decision, made knowing what a trial had shown: the build
  server runs beside the wall, and so does the code it builds, which read
  a made-up file that the job's own commands were refused. It is no looser
  than a Claude session on the same Mac, and the owner trusts neither
  agent less than the other. Chosen over a Claude thread reading each
  change before it is built, which costs a round for every error Codex
  cannot see; over keeping the web from such a job, so that no page could
  talk it into using the way round; and over a Mac account of its own for
  such jobs, with Xcode's simulators set up twice. The wall above stays as
  it is for the job's own commands, and a job whose brief does not name
  the server never builds.
  - **The server is told to report to nobody and to open no window**, for
    the job alone, over changing the owner's settings. It sends its maker
    an error report unless told not to, which could hold this Mac's paths
    and our code. Codex must say that it took this, as it must of every
    switch. The bridge knows the server by the program it starts, over its
    name, which the owner can change.
  - **Codex waits for a build as long as the job may take**, over the
    minute it gives any other server's tool, after which it would go on
    without the result.
  - **A job's test numbers are Xcode's own**, read by the bridge from each
    run's result bundle, over the agent's words or the server's: that
    server named 14 passing tests of a run of 16 and left out the two that
    fail as their suite expects. Xcode's verdict on the run stands beside
    them, because tests that could not start are in no number. Chose the
    bridge's reading over opening the server's folder to the job's
    commands. Only a result last written while a call to run tests ran,
    and no other call with it, is that call's, over trusting any result an
    answer names, or any new one in the server's folder, which could be an
    earlier run's or another job's (Codex, before the pull request).
  - **The server's own word for which of its tools only read counts here
    as it does for every server**, over holding this one to the tools the
    brief names (Codex, before the pull request): with more of it switched
    on in the owner's settings, tools that type into the simulator or
    change its looks count as reading. They reach the simulator and nothing
    else, and the owner wants no limit here that a Claude session does not
    have.
- **On a Mac the bridge asks macOS for each process by itself**
  (2027-01-02,
  [`log/2027-01-02-codex-builds-the-app.md`](log/2027-01-02-codex-builds-the-app.md)),
  over `ps`. `ps` asks for all of them at once, and that answer stands
  still while a simulator starts: a good job lost its commit to one look
  that took 16 seconds. The simulators' watcher left `ps` for the same
  reason on 2026-11-04. Chosen over letting a look that fails count for
  nothing when a later one works, which was tried and taken back: helpers
  do start while `ps` stands still, and one that moved away then would
  have been missed with no word about it (Codex, before the pull
  request). The rule stays: one look that could not be taken, and the
  bridge commits nothing. Chosen, too, over one question to the kernel
  for its whole list, which stood still with `ps`. macOS also says which
  process started each, and remembers it once that one has ended, so most
  helpers that leave their group are now found. A process is asked for its
  own number before and after the rest, over taking two answers for one
  process's: its pid could have gone to another in between, which a stop
  would then reach (Codex, before the pull request). The list is read by a
  small program of its own, because a stop or the job's time limit can
  end a program and cannot end a question inside the bridge. There is no
  way back to `ps` on a Mac: a list this program does not understand fails
  loudly, and the strict rule then holds.
- **A room, for a job that must not see the project** (2026-12-30,
  [`log/2026-12-30-bridge-rooms.md`](log/2026-12-30-bridge-rooms.md)).
  `codex --room NAME` runs a job in a folder of its own whose commands
  can read nothing else of the Mac, because a designer who has seen
  today's screens draws them again ("Design comes first") and an ordinary
  job reads the whole repository. Measured with
  codex-cli 0.180.0:
  - **Codex's own permission profile makes the wall**, over a sandbox of
    the bridge's own round Codex, because Codex and its plugins still need
    the network, their sign-in and their settings, which the job's
    commands must not have.
  - **The wall is tried before every job and read back after it**, over
    trusting the switches: Codex takes one it does not understand without
    a word. Chose Codex's own sandbox command for the trial, which needs
    no model, over asking an agent to try. It opens a listener on this Mac
    for that moment, over a trial that opens none: only a server that is
    there shows the wall, and not an empty line, kept a command from the
    network, and "no network code" is a rule about the app. Codex must
    also say it has exactly the wall's settings as the bridge gave them,
    because it adds what the owner's hold to them, and no trial could look
    for every hole that could make.
  - **A room takes no MCP server**, because one runs on the Mac outside
    the wall. A plugin that brings one is refused from what Codex says of
    the plugin, over asking the server for its tools first, which starts
    it. Every server Codex knows must read as off in the settings it says
    it has, over trusting the switch, because the owner's are on for every
    other session. Connected apps stay, because they run at the service.
  - **No hook but the guard's runs beside a room**, because Codex starts
    one outside the wall. The bridge switches every other hook off for that
    job alone, by the name Codex gives it, over refusing the job, which was
    the first choice and would have stopped every room job on a Mac that
    has any hook of its own until its owner switched it off by hand. The
    owner's settings stay as they are, and one that is still on is refused.
    The program those settings may name for the end of a turn (`notify`)
    is off for the job too, for the same reason.
  - **Codex is started by its program's own path in a room**, over the link
    on PATH, because it starts itself again by the path it was given to
    open a picture for the job, and the wall lets a room read the program,
    not the folder of links, which shows what else is installed. The room
    reads the program and the ones of Codex's own beside it, over their
    folder, which may hold anything, and over any file there that has
    Codex's name and is no program.
  - **The desk is listed by the bridge itself**, over git, which leaves
    out what a job's own `.gitignore` names and stops at a file it cannot
    read.
  - **Web search answers from developer.apple.com and the websites its
    brief names alone**, over the open web, because this repository is
    public. GitHub is never one of them. A page Codex opened elsewhere
    ends the job `other-website` ("A brief names the websites its job may
    read").
  - **The job is not given this repository's rules**, over naming the few
    that matter, because they describe the app. The brief carries what the
    job must know, and what comes out is judged against the rules by a
    thread that has them.
  - **A picture comes to the desk only when it is whole**, by the end its
    form has, over one that has not changed for a moment, because the job
    takes what is there for finished. Looking for new ones gives way to a
    stop and to the time limit between one file and the next, and only the
    look after the job sees everything.
  - **The check that Codex runs the guard's hook only reads the desk**,
    over running it behind the job's own wall as it is, because a model
    answers it too, and what it left there would pass for a job's.
  - **Rooms are kept until a thread removes them**, over a new folder for
    each job, because a second round needs the first one's work. The
    bridge marks a room it makes, and leaves any other folder alone. The
    mark is a plain file, over a record kept elsewhere: it is there against
    a mistaken name, and no job can write it, since it stands off the desk.
  - **A command in a room is told the owner's account name and home**, over
    names of the bridge's making, because the desk's own path holds both.
    The wall keeps what is in that home shut.
- **The bridge commits both agents' work.** agy's sandbox keeps git's
  folder read-only, as Codex's does, so chose committing agy's work the
  way Codex's already was over opening git's folder to the sandbox,
  which would let a job change git's settings and hooks. Work is
  committed only when the agent's own record was read (for agy, a
  transcript naming the model of at least one step, because an empty or
  unknown one shows nothing of how the job ran) and the job either
  finished cleanly or ended with nothing but a refusal, an unconfirmed
  model, no thinking or a missing server; anything else, including an
  outcome added later, leaves the work uncommitted for a thread to read.
  Chose this default over a list of outcomes that hold the work, because
  a job that stopped part way at an approval, ended with no final
  message or ran with tools it should not have had was otherwise
  committed like a clean one. Commit
  messages write the home folder as `~`, because an agent's answer names
  files by full path.
- **Agent commits are reviewed before they enter an owner's checkout.**
  agy's summary sends the thread through the bridge's `review` command.
  The bridge fetches without writing `FETCH_HEAD` and keeps a private ref
  for each usable review so Git can retain its objects. The recorded full
  IDs of the target base, tip and ordered commits authorize integration.
  The bridge shows each commit with external diff and text conversion
  off. Inspect files Git omits at the recorded commits. Judge changes since the job's
  recorded start, because the destination and main can each have owner
  edits. Protect hooks, agent configuration, the bridge, the checker, the
  guard's adapter source (`scripts/agent-hooks/`, which the owner copies
  into the hook folders) and standard-library import names. Both
  commands require isolated Python.
  On Python 3.9 use the interpreter's built-ins and its own library and
  extension folders because it has no standard module list.
  Before writing a merge or pick, compare its proposed protected entries
  with the owner's alone. A source path check misses edits carried into
  hooks by destination renames. Leave ignored local files alone during
  conflict checks while still refusing collisions before writing files.
  Check the destination again immediately before applying a step and
  keep the reviewed branch at each checkpoint. We cannot lock another
  terminal out of Git. The owner should avoid switching branches in
  this checkout until the local operation ends.
  Choose unsigned integration commits over prompting for an owner's key
  in an unattended job. Keep signing and privacy hooks configured for
  ordinary work. Finish each Git command under the checkout lock.
  Save progress before honoring a stop so the owner can continue or abort.
  Check local files against the preview's destination paths too, because
  Git can move new files into a renamed folder. Clear branch merge options
  for this merge alone because the preview ignores them. Compare each
  completed tree with the preview or the owner's staged resolution before
  advancing. Record each expected tree before applying it so a
  hard stop after a commit can be recovered by checking its parents and
  contents. Abort can restore the base on the same branch if the base
  is still an ancestor. Confirm that a merge includes the reviewed tip
  before closing its review, even if Git reports success.
  Record empty picks dropped during conflict resolution. This keeps the
  reviewed order without relying on a mutable Git sequence.
  Record an empty pick before Git skips it, so a hard stop between the
  two can never replay it. Check that this Git can preview a step
  before showing a review, rather than pin a Git version, so no review
  is shown that this Git cannot integrate. Publish the first record
  whole or not at all. A finished or aborted review never authorizes
  another merge, pick or reset; `--continue` on it only removes the ref
  or record its cleanup left behind.
  Refuse a detached HEAD at review, and a record that names no branch
  at integration, because the work would land on no branch. Mark each
  listed commit as the job's own or main's, because a merge brings in
  both. Name a conflict's files and the way on, because Git prints them
  where a failed command's message leaves them out. Record an abort
  before Git undoes anything, so a stop part way through leaves a review
  only `--abort` finishes, never one `--continue` applies again
  (CodeRabbit, on #143). Not done: checking protected files that the
  checkout's index marks assume-unchanged, which Git's status leaves
  out, because only the owner sets that flag, in their own checkout, and
  preview refuses an incoming change to a protected file before Git
  writes anything (CodeRabbit, on #143).
- **One outcome word.** `summary.json`'s `outcome`, the most serious
  problem first, with `ok` true only for `finished`, and exit 0 only
  then, over the agent's exit code, because `agy -p` exits 0 after
  refusals. When the agent did not finish, checks that would only restate
  that (an empty answer, the model, thinking) are skipped.
- **Background jobs wait in steps.** `--background` prints the job folder
  once the job is set up (or why it was refused) and runs the job
  detached, under `caffeinate`; `wait` returns
  within 45 minutes (9 by default), because a Remote Control session
  stops after about 60 idle minutes and a tool call must end before it.
- **Only the bridge marks a job done.** The bridge keeps its own record,
  outside the checkout, of each `summary.json` and `result.md` it wrote,
  and `jobs`, `result` and `wait` call a job done only when the folder's
  match, and show the very bytes they checked, over trusting the
  folder's `done`, because a write job's agent can write in its job
  folder and a later job's agent in an earlier one's.
- **Commands the agent leaves running are stopped.** The bridge looks at
  what runs below the agent while it runs and once more before stopping
  it, then stops whatever is left and reports it (`left_running`), over
  stopping only the agent's process group, because Codex runs each
  command in a session of its own and a real timed-out job left one
  running. One in a group of its own whose starter came and went between
  two looks can still be missed
  ([`docs/AGENT-BRIDGE.md`](AGENT-BRIDGE.md), *Known limits*); a job
  where something may still run ends `left-running` (below).
- **A named MCP server that never arrived is a problem.** A brief's
  server with no tools in Codex's record ends `server-missing`, because a
  real job that named one got none and guessed its tools' names.
- **One pull request.** The rebuild and its tests cannot be divided, and
  a second pull request for the late fixes would have left the first
  shipping a fault real runs had found (a command left running after a
  stopped job), with tests that pin the code they arrive with. It
  changes about 5,000 lines, most of them the bridge and its tests.
- **Codex only from `~/.codex`.** While `CODEX_HOME` names another
  folder, no Codex job starts, over reading Codex's settings and records
  from that folder, because the bridge read them in `~/.codex` while
  Codex used the other (every job was refused for want of Codex's record,
  saying only that), and one plain check does what following the folder
  would do through the hook, its settings, the session records and the
  quota. The hook must be the adapter installed in `~/.codex/hooks/`,
  never a file of that name elsewhere (Greptile, Graphify and Copilot, on
  #140).
- **A worktree a write job is given is checked on the job's branch**, as
  a new worktree is, because the branch starts from `origin/main` after
  the first checks and Codex reads that branch's own `.codex` settings. A
  refusal there puts the worktree back on what it held and takes the new
  branch away, never the worktree, which the bridge did not make
  (Greptile, on #140).
- **A write job's guard is asked where the job runs**, once its branch
  starts from `origin/main`, over trusting the kept pass of the hook
  check, because Codex's hook runs the guard code of the checkout the job
  runs in, and the kept pass covers Codex's settings, not that code
  (cubic, on #140). The MCP servers a write job's brief names are looked
  for there too, not in the checkout it was started from (CodeRabbit, on
  #140). A write job asks the guard, and has Codex run its hook check,
  there alone, never before in the checkout it was started from or in a
  worktree it is given while that holds other work, over refusing
  before anything is made, because both run that checkout's guard code
  outside any sandbox and the job never runs that code (Codex's security
  review, on #140); a refusal there takes away the new worktree or
  branch. Since 2026-12-09 every kind of Codex job asks them only there,
  through a clean copy of the guard from `origin/main`, which Codex's
  hook then runs for the whole job ("The guard from a clean copy").
- **A job that cannot be set up is taken back**, over taking
  back only what a failed check made, because a step after the checks
  could fail too and leave a branch, a listed job that never ran, or a
  Python error (CodeRabbit and cubic, on #140). Everything a job makes
  before its agent starts (its worktree or branch, job folder,
  `brief.md`, Codex's answer folder, `command.json` and the agent's
  output files, and the folder that keeps `gh` signed out) is made in one
  set-up, for Codex jobs, Codex reviews and agy jobs alike; a step that
  fails takes back what was made, in reverse, and ends the job plainly
  (exit 2): a new worktree and its branch removed, a given worktree put
  back on what it held, agy's folder left detached at the `origin/main`
  it was refreshed to, each without the new branch. Of what the job made
  in the checkout, only the empty, git-ignored `build/agent-bridge`
  folder (and `build/`, if it made that too) and the lock file in its git
  folder can stay, unless a take-back fails: each says what it could not
  take back, to be removed by hand, and the rest still run; a newer
  `origin/main` fetched for it, and the bridge's
  own records outside the checkout, stay too. The job is listed, and its
  folder printed, only as the last step of the set-up, so a job refused
  by a check or an earlier step is never listed; one whose folder cannot
  be printed (its output closed) is listed already, and `jobs` lists it
  as one whose folder is gone (removed after the job, or taken back),
  over a mark in the list for this case alone, since the job's own
  refusal already said it could not start. Taking it back frees its
  folder's name, so a job of its kind started in the same second gets
  the same folder: `jobs` lists each folder once, as the latest job
  started there (as `result` and `wait` already read it), over listing
  every entry, which showed the earlier one as killed beside the job
  running there. From the
  review before the last push: a new
  worktree's branch is made first and the worktree then, each taken back
  on its own, over `git worktree add -b`, which keeps the branch it made
  when the worktree cannot be made; a topic whose branch is already
  there (an earlier job's) is refused, naming it and the steps that
  remove it in an order git accepts (the worktree that has it first,
  where that is the one the bridge made for the topic or one already
  gone; a thread's own worktree is only named to be switched off it),
  over git's own error, and that branch is never taken away, since it is
  not this job's; while a job still runs in the worktree that has it,
  the refusal names nothing to remove and says to wait for that job,
  since following the steps would remove that job's checkout under it
  (the bridge asks by taking the worktree's lock and letting it go at
  once); whether a write job's worktree is new is decided once,
  so a folder that appears while the job is checked never turns the job
  to the checkout it was started from; a take-back that fails is named
  and the rest still run; and a file the bridge cannot open in the job
  folder, or an output that cannot be printed, takes the job back like
  any other step (what the closed output still holds is then sent
  nowhere, over Python's flush on exit failing on it again and ending
  the bridge with exit 120; the same for a refusal or summary the bridge
  cannot print, so the exit is always the bridge's own). With
  `--background` the job's own output is its log: a job set up there
  runs on, and the command that started it exits 0 and, where it can,
  says the folder could not be printed and that `jobs` lists it, over
  stopping a job that was set up because the command that started it
  can no longer print. A stop signal during set-up is one of these
  since 2026-12-08 (below).
  Taken back nothing when another job holds a new worktree by the time
  this job holds it, over removing it, because that would remove the
  other job's checkout under it; the refusal names the worktree and
  branch left (CodeRabbit, on #140).
- **What the bridge says of a job is what it saw**, from #140's second
  review round (CodeRabbit): `left_running` calls a command stopped only
  once a reading of `ps` shows it gone, and a failed reading is tried
  again before KILL is given up; the record of a job's end holds the
  hash of the final message the bridge wrote, never of a later reading;
  `result` prints and exits from one reading of the job; a job name two
  jobs share is refused, over showing the newer; a stop while Codex's
  hook check ends starts no job; and an agy job, and `status`, hold agy's
  folder before reading its state or the guard hook's files, since a
  running job's agent may change them (each first asks git only whether
  the folder is agy's clone, and one that is not is never held, nor its
  guard run); while a job or another `status` holds it, `status` says so
  rather than reading the folder, and an agy job is refused saying the
  same; a Codex checkout's refusal names another bridge job alone, since
  `status` holds no other checkout (cubic, on #140, and the review
  before the last push). From the
  last push's review (CodeRabbit): a job is listed before its folder is
  printed, so `result` finds its process at once, and a helper a command
  starts while TERM works is kept and stopped with the next signal.
  From the review after it (CodeRabbit): after TERM and KILL, the bridge
  sends KILL again, up to three more times, to whatever it has seen
  running that no signal has reached (a helper started in the moment
  KILL is sent), and `left_running` names every process it still sees,
  signalled or not. From the review before the last push: when `ps`
  fails at the end, the latest reading the stop itself took decides, over
  calling every process it saw end not seen to end (a reading from while
  the agent ran never does: it cannot say what ran when the agent
  ended), and once a reading fails even when tried again, no further one
  is tried.
- **Files an agent can replace are read as plain files only**, never
  through a link and never from a named pipe, over reading whatever is
  there, because a pipe left in a job's folder or a checkout's `.codex`
  hung `result`, `jobs`, `wait` and the next job's checks (Greptile and
  Codex, on #140).
- **Declined in #140's first review round**, each after checking it:
  - `GIT_CONFIG` kept in a job's environment (Copilot): git reads it for
    `git config` alone. With git 2.56.1, `git remote get-url --push`
    ignored a push URL set there, while one set through
    `GIT_CONFIG_GLOBAL` is found by the bridge's own look at the
    checkout; a test shows the second.
  - A command started by an agent that ends within the first half second
    (Copilot): one that stays in the agent's group is stopped with the
    group, and one that left it before the first look shares nothing the
    bridge recorded, the limit above; a real agent makes a model call
    before it runs any command.
  - A process number reused before the bridge stops it (Graphify): each
    signal goes only to a process whose start time, in a reading of `ps`
    taken just before the signal, matches the one seen. The moment
    between that reading and the signal is left open, since macOS gives
    no handle that holds a process to its number (CodeRabbit, on #140).
  - Line breaks in a test's stand-in hook (Graphify): its text is an
    ordinary string, so the hook it writes has real ones.
  - SonarQube Cloud's alerts 40 to 43 on `scripts/agent-bridge.py`
    (*SonarQube Cloud's alerts*): 41 is alert 5 again, the bridge starting
    itself for `--background`, at a new line; 40, 42 and 43 are paths the
    bridge reads from its own record of jobs or from the thread's own
    arguments, and a job's files are shown only when they match the
    bridge's record. 40's reader now reads plain files only, and on
    `b92207d` SonarQube Cloud marked 40 fixed and raised 44, the same
    finding at that reader. Dismissing 41 to 44 is the owner's.
- **Declined in #140's last review** (CodeRabbit): saying a job's state
  is not known, over *ended without done*, when its bridge is not in the
  list of jobs. The job is listed before its folder is printed, so that
  happens only when the list cannot be written, which the bridge then
  says on the job's error output (its log, for a background job); `wait`
  already waits on such a job, and `wait`, its tests and the guide key on
  those words.
- **Stops are acted on at set points, never where they land** (the
  follow-up to #140, 2026-12-08). From a job's checks to its end, INT,
  TERM and HUP are only noted, and the bridge acts on a noted stop where
  it can do so cleanly: before each step of the set-up, so what was made
  is taken back and the job is refused (exit 2); inside a fetch, a
  question to the guard or a check that runs an agent's command, which
  is ended at once with everything it started (TERM to its process
  group, then KILL after 5 s), never waiting on its output, which a
  helper it started can hold open (git's https remote, say); before the
  agent starts, which then never starts; and while it runs, when it is
  stopped. Every process the bridge starts (its own git, `ps`, the
  privacy check, and such a fetch, question or check) runs in a session
  of its own, so a terminal's Ctrl-C reaches the bridge alone, which
  ends what it must and says it was told to stop, over sharing the
  bridge's group, where Ctrl-C ended them first: the bridge then
  reported the guard broken or the fetch failed, and git cut off as it
  made a job's branch or worktree, or put a checkout back, left them
  behind (Codex, on #142). A fetch can then never ask for
  a password at the terminal, which the bridge already turns off for
  https. Only steps a stop cuts short may wait on the network (the
  fetch, and the privacy check, which reads git's objects): every other
  git the bridge runs through `git()` runs with `GIT_NO_LAZY_FETCH` (its
  reads of git's settings run outside it, and read no objects), so
  in a partial clone a step no stop cuts short fails at once for an
  object it lacks, and the job is taken back, over fetching it on demand
  from a remote that can stall (Codex, on #142). Only a git with the
  fixes of git's April 2024 security releases obeys that setting on
  every path (read in git's source), so the bridge tests the git it
  runs, once a run and before a command makes anything: in a throwaway
  partial clone, `reset --hard` must fail with the setting and work
  without it. Where it was not seen to, a test that could not be made
  or that took over 60 s among it, each such step in a partial clone
  (`extensions.partialClone`, a `remote.<name>.promisor` not plainly
  false, or any `remote.<name>.partialCloneFilter`, as git's own code
  reads them, read before every step, since an agent can change them) is
  refused before it runs, and a full clone works as ever (CodeRabbit,
  on #142). Chose a test over reading git's version, which a vendor's
  build need not match, and over refusing every partial clone, which a
  git that obeys the setting runs safely. A stop
  noted as such a step's command ends still ends what it left in its
  group, and one noted before the bridge's last look for a stop, right
  before the agent is started, means it never starts. A job once listed
  ends `stopped` with `done` however many stops come, including one
  after its agent ended, up to the moment its verdict is chosen, which
  now ends Codex jobs `stopped` as it did agy's. Each look for a stop
  has a last instant after it, since no look can be made at the same
  moment as the step after it, and each is named (CodeRabbit and cubic,
  on #142): the last look before the job is listed is the cutoff for
  taking a job back, so a stop noted as it is listed ends the listed job
  `stopped` (exit 1), never taken back, even when its folder can then
  not be printed, as after a hangup that closes the terminal (Codex, on
  #142); one noted between the last look
  and the agent's start is read at the first wait on the agent, within a
  fifth of a second, which stops it with whatever it started; and one
  noted between the last look and git moving a write job's branch still
  commits, with the job ending `stopped` and `bridge_commit` naming the
  commit, which the privacy check has already passed and nothing has
  pushed. `status`, which makes nothing, notes a stop the same
  way and ends at the line under way, with the question it was asking
  ended, never with a line that reads the stop as a failed check.
  Chose this over raising an exception from
  the signal handler, because one raised where a signal lands can come
  between any two steps: inside a take-back, or while the agent is
  being started, which left a branch behind, a Python error with no
  `done`, or the agent running (the four gaps docs/HANDOFF.md recorded
  after #140), or as `status` had just started a question, which it
  left running. A stop waits at most a fifth of a second to be read
  while the bridge waits on a child, including a look at what the agent
  runs, which gives way to it and counts as never taken, as it does to
  the job's time limit (CodeRabbit, on #142). An agent's exit is read up
  to that limit, in the wait and after a look alike; one that comes in
  the few milliseconds the bridge takes to end and reap the look's `ps`
  at the limit is read as the agent having ended, not timed out, since
  `poll()` gives no time of exit and a check of the clock there would
  call an agent that ended during the look timed out (cubic and Codex,
  on #142). What a stop then stops gets TERM and up to 5 s before KILL,
  and a helper still ending after its command has ended is given that
  time too (CodeRabbit, on #142). After KILL the bridge waits with no
  limit for a check it started (a fetch, a question to the guard or to
  an agent's own command, a look at `ps`) and everything in its group
  to end, sending KILL again each time it sees the group still there,
  over waiting for the check alone (CodeRabbit, on #142) or giving up the
  wait, because a process held inside the system (a read that cannot be
  interrupted) ends only when that read returns, and a take-back, or
  the checkout given up, while it may still hold the checkout is what
  stopping it is for (CodeRabbit, on #142). The agent itself is given
  5 s after KILL, as on `main`; if it has not ended, `may_still_run` is
  true (below). Every other step a stop lets finish is short (git on
  the Mac's own disk, the bridge's own files); the longest is the test
  of git above, which a stop also lets finish, since it can come first
  in a take-back: about a tenth of a second, and at most 60 s. The one reading of `ps`
  a stop takes before it signals the agent's group is let finish, at
  most 10 seconds and normally a few hundredths, over signalling first,
  because it finds what the agent started while their parents still
  lead to it.
- **A job that may have left something running is not committed.** A
  stop that may have left a process running (one it could not send a
  stop, one sent a stop but not seen to end, one seen that no stop
  reached, or the agent itself), or any reading of `ps` that failed,
  means the bridge commits nothing (commits the agent made stay, and
  `commits` lists them), `ok` is false and `may_still_run` is true, and
  Codex's hook check refuses in the same case. The job ends
  `left-running` only when no outcome the bridge ranks before it
  applies: `stopped`, `guard-changed`, `wrong-folder`,
  `changed-read-only`, `privacy-check` and `unsafe-settings` each win
  (CodeRabbit, on #142). Whichever wins, `jobs` and `status` say beside
  it that something may still run, so whoever reads the list checks
  before using the checkout again (Codex, on #142). Chose this over
  committing with a note in `left_running`, because what still runs can
  change the checkout after the commit; a failed reading counts even
  when every later one was clean, because what ran between readings is
  unknown.
- **Stopping names only what a signal reached.** Processes are kept by
  number and start time; `left_running` calls stopped only those a
  signal reached and a later reading showed gone, and names apart those
  gone before any signal reached them and those it could not send one.
  A process group the bridge saw is followed from the reading that
  first sees a member of it until one more reading after its last member
  it saw, as long as its leader is the one seen or no leader runs, so a
  helper a command starts as it is stopped (in a TERM trap) is found by
  its group, even when the command was seen at one reading only (Codex,
  on #142), or only once it had ended and was not yet
  reaped, which still holds its group's number (Codex, on #142), and a
  group number given to something else later is not followed. Once a
  stopped check's command is reaped and its group is seen gone, or a
  signal finds it gone, that number is never asked about or signalled
  again (Codex, on #142). Two instants remain, as after every look: a
  group can end, and its number go to a new group, between the question
  whether it is left and the signal after it; and a number given out
  again within the one reading a group is followed past its last
  member, to a new group whose leader has already ended, is taken for
  the group seen, whose members are then stopped. Codex asked, on #142,
  for proof that such a group is the one seen before its members are
  stopped; no reading of `ps` can always give it, since a helper started
  in a TERM trap looks the same, and following the group for that
  reading is what finds the helper, so the instant is named instead.
  cubic asked, on #142, the same of the first instant: for the agent's
  own group it is `main`'s (`stop_group` is unchanged), and for a
  check's group it is new, since `main` never signalled a check's group
  once its first process was reaped. Both are rare: in XNU's published
  source (`forkproc` in `bsd/kern/kern_fork.c`) a new process number is
  the one after the last given out, up to 99998 and then from 100,
  skipping any number still in use by a process (one not yet reaped
  included), a process group or a session, and the owner's Mac gives them out in order, so the counter
  has to come round to exactly that number in that instant. Rare is not
  never: over a long job the counter can come most of the way round.
  A stopped check's group is waited for until it is seen gone, with no
  time limit: on the Mac, launchd reaps a group's ended members within
  milliseconds. Where nothing reaps them (a Linux container whose first
  process does not), a group of ended members would hold that wait
  forever; the bridge runs only on the Mac, so that is left as it is
  (Codex's sixth review, before this pull request opened).
  *Avery's decision of 2026-12-08*: both instants are accepted as named,
  over closing them, which would leave what the bridge cannot prove is
  the job's running and named, and the job's work uncommitted (for a
  check, keeping its first process unreaped until its last signal
  would close the first instant, in a pull request of its own).
  A look goes over the whole process table again for each group it
  finds, over indexing the table by group first (CodeRabbit, on #142),
  because the change would only make the look faster, in code that
  decides what to stop, and nothing the look finds is wrong.
- **agy's adapter is the one Codex's hook runs.** Before an agy job asks
  the adapter in agy's folder anything, and in `status`, its bytes must
  be those of `~/.codex/hooks/brickson_guard_adapter.py`, as the setup
  installs them, over checking only that it is a plain file and asking
  it two questions: an adapter an agent changed could answer both, let
  the rest through and start the next job once its put-back failed, and
  the bridge runs it outside any sandbox (review of #140). Chose
  comparing with Codex's copy over pinning a hash in the bridge, because
  the tests' stand-in adapters would need a way round a security check,
  and a hash would refuse every agy job after the owner reinstalls the
  adapter until a pull request changed it. Cost: agy jobs need Codex's
  adapter installed, and a change to both copies together is not
  caught. Codex's copy is outside every job's folder, and in a real agy
  write job agy's sandbox refused a terminal command that wrote there
  (2026-12-08). What agy's own file tools could do there had not been
  tried; since #178 a job's settings refuse them (the next section, *A
  job's own settings deny writes there*).

## The guard from a clean copy

*2026-12-09. The owner chose on 2026-12-08 that no Codex job may change
the guard code Codex's hook runs; how is a default, reversible if the
owner objects, and the owner decides on the merge
([`log/2026-12-11-guard-clean-copy.md`](log/2026-12-11-guard-clean-copy.md)).*

**Decision.** Before every Codex job, and in `status`, the bridge copies
the guard's code (`.claude/hooks/guard.py` and the
`scripts/privacy-check.py` it loads) from `origin/main` in the owner's
own clone, `~/code/brickson`, as last fetched there, into a folder of
its own outside every checkout, read-only, and
registers that copy for the job's checkout. The guard adapter Codex's
hook runs (`scripts/agent-hooks/brickson_guard_adapter.py`, installed
in Codex's own hooks folder) then runs the copy for every call of a
Codex session started in that checkout, whatever the job does to the
checkout's own guard. A Codex job that changes the guard's code, or any
file that runs outside the sandbox or decides what does, ends
`guard-changed`, and nothing of a write job's work is committed: a job
can still propose such a change in words, for a thread to make.

- **Why `origin/main`'s guard.** Only the owner merges to `main`. A
  read job or a review runs in a thread's worktree, whose branch, or a
  pull request's under review, may change the guard; taking the copy
  from there would let the work under review choose the guard it is
  judged by (Codex's review of this decision's pull request, before it
  opened). A write job started from `~/code/brickson` or one of its
  worktrees has just fetched it there, other jobs and reviews run the
  guard as last fetched there, and `status` fetches it first (the next
  item). A branch that fixes a wrong refusal is judged by `main`'s
  guard until it merges. The bridge
  reads that commit and the guard's files with git's replacement objects
  off, so a `git replace` in the checkout cannot put other code in their
  place (Codex's second review, before this pull request opened).
- **Why the owner's clone.** Every copy, a job's, `status`'s and the
  one kept for sessions started outside Brickson (below), is taken from
  `origin/main` in `~/code/brickson`, never in the checkout a job, a
  review or `status` runs in. That checkout may be a worktree of
  another clone, a fork's say, whose `main` the owner never merged, and
  the copy kept for sessions started elsewhere serves the whole Mac
  (Codex's fourth review, before this pull request opened). The bridge
  uses the clone only once it is the folder `~/code/brickson` names,
  reached without a link; a Brickson checkout; a repository of its own,
  its git folder inside it, which no job's sandbox reaches (a Codex job
  writes only in its own worktree, agy only in its own clone); and a
  clone of the public repository, by the origin the clone names. It
  does not check the address git would fetch from after a rewrite in
  git's settings: those settings are the owner's own or in that clone's
  git folder, where no job can write, and whatever could write there
  could as well change `main` there or the copies themselves; and
  checking the rewritten address would refuse the owner's clone after an
  ordinary switch to reaching GitHub over SSH. The bridge's check of
  agy's clone reads its origin the same way (Codex's fifth review,
  before this pull request opened). Otherwise no copy is made and no
  Codex job starts. `status` fetches `main` there first, within 20
  seconds, so running it brings every copy up to date; when the fetch
  fails or runs out of time, it says so and makes the copies from
  `main` as last fetched, so it works offline. That fetch moves only
  `origin/main` there, never the owner's branch or files: AGENTS.md
  (*Build and test*) allows a fetch in `~/code/brickson`, and a pull
  there is the owner's. This reverses "`status` does not fetch for it".
  A copy is behind `main` only between a merge and the next fetch there
  (every `status` run fetches there, as does a write job started from
  `~/code/brickson` or one of its worktrees), and then it is the
  guard `main` had before, never code the owner did not merge.
- **Why a registered copy.** Chose it over Codex's permission profiles,
  because a profile stops only the job's own commands from writing,
  while the hook and `status` run outside the sandbox and would still
  load the checkout's code; and over an environment variable from the
  bridge, because Codex builds a hook's environment from its session and
  `hooks.json`, not from the command that started it. The registration
  sits in the bridge's folder, named by the checkout's resolved path,
  and holds only a commit id; the adapter builds nothing from what a job
  can write.
- **The folder Codex was started in chooses the guard**, never the
  folder a call names. Codex runs the hook in the folder it was started
  in, but the call it passes names the folder a command runs in, which
  the agent chooses. The adapter used the second, so a call could make
  the hook run guard code from a folder other than the checkout's,
  outside the sandbox (found while building this, 2026-12-09, by asking
  the adapter directly; not shown with a real job). A session started
  outside every Brickson checkout (the home folder, a folder above
  one) has a call whose folder, as Codex gives it, is in one judged by
  the clean copy of `main`'s guard that the bridge keeps for such
  sessions, never by code from the folder the call names. The bridge notes which copy that is (a commit
  id in its folder, `guard/outside`) each time it makes one, for a
  Codex job or for `status` run from any folder, whatever adapter is
  installed, so it is `main`'s guard as last fetched in the owner's
  clone (above), and `status` names its commit. This pull request first
  refused those
  calls; that is reversed, because the owner would then have had to
  start Codex inside the checkout to work there, a workaround for the
  bridge's sake (the owner, before this pull request opened). Such a
  call is refused only while there is no copy to run (the bridge has
  never run on that Mac, its cache was cleared, or a job found the copy
  changed and removed it, until the next job or `status` makes it
  again), and the refusal says in plain words to run
  `python3 ~/code/brickson/scripts/agent-bridge.py status` in Terminal,
  and which of its lines shows the copy is there: the bridge in the
  owner's clone, which makes the copy from any folder (Codex's fourth
  review). The adapter knows a checkout by its guard and checker; knowing a
  registered one by its registration as well belongs to the pull request
  for every Codex session (docs/HANDOFF.md, *Next steps, in order*;
  Codex's third and fifth reviews). Until then, a command from a session
  started outside every checkout, run in a job's worktree whose guard
  file the job has removed, is not checked, as on `main` before this
  pull request: the installed adapter and this one answer it alike.
  Nor is a command from such a session that moves into a checkout
  itself (a `cd` inside the command, from a call whose folder is
  outside every checkout): the adapter goes by the folder Codex gives a
  call, as the adapter installed before this pull request did.
  Following such a move changes the adapter, which the bridge's next
  pull request changes anyway, so the owner installs it once, there,
  rather than twice; it is that pull request's first item
  (docs/HANDOFF.md, *Next steps, in order*; Codex's sixth review, before
  this pull request opened).
- **The registration is looked for first**, before the checkout's own
  guard, so a job that deletes or moves that guard cannot switch the
  guard off for its later calls. One the adapter cannot follow (a copy
  missing or incomplete, a file it cannot read) refuses every call.
- **The adapter never makes that copy itself**; it only reads which
  copy to run, over having the hook make one when there is none. The
  hook runs before every command, outside every sandbox: making a copy
  there means running git in the checkout the command names, and git
  reads settings and objects there that a job can change, so the hook
  would run with what the agent chose, the very thing the copy exists
  to avoid. The bridge reads each copy back after a job and removes one
  that changed, and a hook making copies while a job runs would be a
  second writer racing that check. And the hook has 20 seconds of the
  30 Codex allows, while making a copy can take longer; Codex lets a
  command run when its hook fails, so a slow hook would let it through.
  The record holds only a commit id, like a registration, so the
  adapter builds nothing from what a job can write.
- **The guard always runs isolated** (`python3 -I`), Codex's and agy's
  alike, so a module left beside it never loads in the standard
  library's place.
- **The adapter never imports from its own folder.** agy's copy sat in
  agy's folder until 2026-12-30, which an agy job can write, and Python looks in a
  script's own folder before the standard library, so the adapter takes
  that folder off its search path before it imports anything, however
  its hook line runs it (Codex's third review). This pull request first
  changed agy's hook line to run the adapter isolated (`python3 -I`);
  that is reversed: the line installed on 2026-11-08 stays as it is, so
  nothing changes in agy's folder, and `main`'s bridge, which accepts
  only that line, goes on running agy jobs between the adapter's
  install and this pull request's merge (the owner, before this pull
  request opened). Codex's line stays as it is too.
- **The copy never changes.** Its files and folders are read-only, so
  not even Python's bytecode cache is written there; a new copy is made
  beside the others and renamed into place, one another job already
  made that holds the same is used as it is, never removed under that
  job, and a copy no registration names is removed seven days after it
  was last used. After the job the bridge reads the
  copy back: one that changed is removed, and the job ends
  `guard-changed`.
- **The bridge checks the installed adapter before every Codex job.** It
  asks which guard the adapter would run (`--which-guard`) for a call in
  the checkout and for one naming another folder it makes to look like a
  checkout, then asks the guard through that second call: the copy must
  answer both, and the other folder's code must not run. An adapter
  older than the bridge refuses the job, saying how to install the new
  one (docs/AGENT-BRIDGE.md, "Installing the guard adapter"). The guard
  checks and Codex's hook check now run inside the job's set-up, once the
  copy is registered, for every kind of Codex job: before it, they would
  run the checkout's own code.
- **Where a job's sandbox may write.** Until 2026-12-31 every Codex job
  passed `sandbox_workspace_write.writable_roots=[]`, so that Codex's own
  settings could not add a folder; its wall replaces that ("The agent
  bridge", *A Codex job's commands read this repository and what they
  work with*), because those settings do not count beside a permission
  profile. After the job, the bridge reads where each turn's sandbox let
  commands write from Codex's record: a turn that could write the copy's
  folder, or anything else its wall does not give, ends the job
  `unsafe-settings`, as a record that does not say does. Every turn's settings count, a later one's and a
  subagent's as much as the first's: turns that disagree on the model,
  effort, sandbox, network or approvals name every value, which no job
  asks for, so a read job whose later turn could write is not taken for
  read-only (Codex's third review). The folders every write sandbox
  writes whatever its settings, the folder Codex runs in, /tmp and
  $TMPDIR, are known before the job and checked then: where one of them
  would reach the copy's folder, or $TMPDIR is not set, the job is
  refused before anything is made, copied or registered for it (Codex's
  third review). A folder reaches the copy's when it is that folder, a
  folder inside it or one above it, by real path or by what each folder
  is on disk, since macOS's file system does not tell capitals apart and
  another spelling names the same folder (Codex's second review). A
  managed Codex setting, which outranks the bridge's switches, could
  still add a folder: that is found after the job, not prevented.
- **Files that run outside the sandbox.** A Codex or agy job of any
  kind that changes anything in the folders that hold Claude Code's
  hooks, git's hooks, or Codex's and agy's settings for the checkout, or
  Claude Code's settings files, the shared one and the personal one
  (`HOOK_FILES` in the bridge), ends `guard-changed`, and a write job's
  work is not committed, over committing it for review: each of them runs, or
  decides what runs, outside any sandbox on the owner's Mac. A file
  counts by its exact name, and a folder by its name or as the folder a
  file sits in, so a file that only begins the same way, such as
  `.claude/settings.json.example`, is the job's work (Codex's fourth
  review, before this pull request opened). git ignores
  some of them (`.agents/`, the personal settings file), so the bridge
  reads each of these files itself before and after every job, read-only
  ones too, with their permissions (taking a hook's run permission away
  stops it running), as well as asking git after a write job, and refuses to
  stage one when it commits. The line drawn: a file is in the list when
  it runs, or decides what runs, from where the job left it, with no
  person reading it first. The guard's own code is handled as before
  (put back, and the job ends `guard-changed`), except after a Codex
  read job or review: those ran read-only, in a thread's worktree, so a
  change there while they ran may be the thread's own, and is left as
  it is, as are the bytecode caches beside it, which a job given the
  checkout read-only cannot have written, unless Codex's record does
  not show that read-only sandbox (it shows another, or says nothing);
  the registration is settled only once the record is read, so a job
  that ends in an error first leaves it (Codex's reviews, before this
  pull request opened). The bridge itself, the
  adapter's source in `scripts/agent-hooks/` and the app run only after a
  person has read the change, merged it and run or installed it, so a
  job's change to them is committed for review like any other. That is
  a different list from the paths `review` refuses before an agent's
  work is brought in (#143, the bullet above on reviewing agent commits
  before they enter an owner's checkout), and the two fit together: a
  job whose commits change a hook file ends `guard-changed`, and review
  refuses it again; one whose commits change the bridge, the adapter's
  source, the privacy check or another path review protects keeps its
  commits for a person to read, but review refuses to bring them in, so
  such a change reaches `main` only through a pull request.
- **The registration is kept** when something the job started may still
  run, when the guard's code could not be put back, when a read job or
  a review left a change to it for a thread to read, or when a bytecode
  cache beside it could not be removed, so those sessions go on running
  the copy; and a later job there, which cannot tell whether that
  reason has passed, keeps its own in its place rather than taking it
  away, even when it never starts. A job refused before it starts
  because something its checks started may still run keeps its own as
  well, and says so with the command to remove it where its refusal is
  read, since it leaves no summary. One is removed only by hand, once
  its reason has passed: the job's `guard_registration` says why it
  stays, and `status` names it with the command. This errs on the safe
  side at a small cost: a registration is only ever left in a folder
  where a bridge job ran, and it says why it stays and how to remove it
  (Codex's second review, before this pull request opened).
- **The adapter's source is in the repository**, at
  `scripts/agent-hooks/`, with its tests in CI, over keeping it only on
  the Mac (as the 2026-11-08 setup did), because a safety check that
  exists only on one Mac cannot be reviewed or kept in step with the
  guard. Installing it stays the owner's step.
- **Bridge jobs only, for now.** A Codex session the owner starts by
  hand still runs the guard code of the checkout it was started in, so
  an agent there that edits that code is still judged by its own edit.
  Covering every Codex session in a Brickson folder is a pull request of
  its own after #143 and #145 merge, because a copy of the guard taken
  from `main` could wrongly refuse those agents' branches while they are
  being fixed (docs/HANDOFF.md, *Next steps, in order*). agy's hook
  runs from the clean copy since 2026-12-30 (below). The adapter's changes that apply
  to every session ship now: the started-in folder chooses, a call
  whose folder, as Codex gives it, is a checkout, from a session started
  outside one, runs
  the bridge's copy of `main`'s guard, and the guard runs isolated.
- **agy write jobs were paused until agy's hook moved** (2026-12-11 to
  2026-12-30, when the next bullet replaced it),
  over leaving them on with the hook put back after each job: agy runs
  a command when its hook is missing or fails (measured on agy 1.5.29;
  docs/AGENT-BRIDGE.md, "agy's guard hook"), and a write job
  may write agy's hook folder, so a job that broke the adapter would
  run its later commands unguarded, and the put-back after the job
  comes too late for them. The pause is one constant in the bridge,
  checked before anything is made, with no flag to lift it, so lifting
  it is a reviewed change; the tests run every agy write case through a
  copy of the bridge with only that line changed. Read jobs, whose
  sandbox cannot change the adapter, run as before.
- **agy's guard hook runs from the guard store, and every call agy made
  must be one it allowed** (2026-12-30), which lifts the pause above. agy
  still runs a command when its hook fails, so two things together replace
  the pause: a job cannot reach what the hook runs, and the bridge reads
  afterwards whether each command was judged. The choices in it:
  - *The bridge writes the hook itself*, before each job and in `status`,
    over an installed one it only compares. The one file agy reads names
    the program, the guard and its adapter in the bridge's own store, all
    from `origin/main`'s clean copy, so the owner installs and copies
    nothing, and an adapter fixed on `main` is agy's at the next job, which
    fetches `main` in the owner's clone first, as `status` does. This
    reverses the rule of 2026-12-08 that agy's adapter must be the same
    file as the one installed for Codex.
  - *A job's own settings deny writes there and to the whole folders that
    hold hooks and settings*, over denying the one file: a denied file
    can be moved aside with the folder it is in. agy applies its
    `write_file` rules to its terminal's sandbox as well as to its file
    tools. They deny the folders where the owner's agents keep their own
    hooks, settings, skills and servers too (`~/.agents`, `~/.claude`,
    `~/.codex`, `~/.gemini/config`), over trusting agy to ask about a
    place outside its folder: its documentation says it does not where the
    owner lets it work outside its folders, which a job now has off
    (Greptile, on #178). Not all of `~/.gemini`, since agy's tools keep
    what they write for a conversation in there.
  - *A small program between agy and the adapter*, over giving agy the
    adapter: it turns a crash, a slow adapter or an answer agy cannot read
    into a refusal, and notes each call before it asks and its answer
    after. The shell line that starts it refuses when it cannot run at
    all. It allows itself 25 seconds of the 60 agy gives the hook, so agy
    never gives up first and runs the command.
  - *The job's record is held against that log*, over trusting that the
    hook ran: a call in agy's own transcript, a helper agent's too, that
    ran with no answer allowing it ends the job `guard-changed`, and
    nothing is committed. A hook that fails in a way nobody foresaw is
    then found, not assumed away.
  - *Each call is matched by its conversation and its number there*
    (2026-12-31), over its words: one allowed and then cancelled would
    have covered the same words run again without a hook (Codex, before
    the pull request). agy asks its hook under the number of the step that
    holds the call's result (583 of 583 calls in its records on the
    owner's Mac), so its words are only compared as well, and a command
    that agy's short record cuts still has its number.
  - *Every tool, over a list of those that run commands*: the guard is
    asked about each call whatever its tool, and agy has at least three
    that reach a shell (`run_command`, `send_command_input` and
    `manage_task`, which types into a running one). In the last two the
    adapter hands the guard every argument, since no record of agy's shows
    which one holds the text, over leaving out those seen to hold a name
    (Copilot, on #178): the guard lets a name through. A list of words
    there is refused, and so is a command, or the name of a file or folder,
    that is no text, or a command that is not where agy puts it, over asking
    the guard about nothing, or about another place, and taking that for a
    yes (cubic, on #178). Nor does a call say in which folder the running
    command is, so the guard is asked from the top folder of the Mac as
    well: it refuses to publish a file it cannot find, over reading another
    of the same name (Codex, before the pull request).
  - *A call agy cancelled needs the guard's word too* in a job that did
    all it was asked, over leaving it out: nothing shows that it never ran
    (Copilot and cubic, on #178). Where the run ended over another call,
    agy cancels the rest of that step, and whether it asked its hook about
    them is not known. Counting those would make every such ending look
    like a broken hook, and nothing of such a job is committed anyway.
  - *A record with a step missing counts as not judged*, over reading what
    is there: agy numbers its steps from 0 without a gap (115 of 115
    conversations), so the numbers of its other record, its stream and the
    guard's log show what one that ends early leaves out, and so does a
    call without its result, unless the job ended in the middle of it.
    One that did all it was asked did not (none of 119 conversations on
    the owner's Mac had such a call, 2026-12-31), so there it always
    counts, a helper's too, even where the guard was asked: whether the
    call ran is not known. A record that is not there at all counts the
    same (2026-12-31), over only leaving the model unconfirmed, which would
    have let work agy committed itself be integrated. In a job that was
    stopped only what ran unasked counts, since its record can end before
    its log does.
  - *A hook whose program or guard changed is replaced by one that refuses
    every call* until the next job, or `status`, makes both again, over
    putting back one that names what the job changed.
  - *No switch to pause it again*: a job whose hook does not refuse `git
    add -A`, let `git status` through and note both is refused before agy
    starts.
- **Declined in #146's first review round**, after checking it: letting
  through a command that hands `ls` the home folder beside a lone `.*`
  (cubic). `main` refuses it too, and the owner's call of 2026-12-11
  keeps a glob alone refused wherever a word hands a program the home
  folder (docs/DECISIONS.md, "Personal details stay out of the
  repository"). **Left for the bridge's next pull request** from the same
  round: the adapter's own refusal of a clean copy reached through a
  link, and of a call whose input is not an object (Copilot), since
  that pull request changes the adapter anyway and the owner installs it
  once; the bridge's check after each job already finds and removes
  such a copy (docs/HANDOFF.md, *Next steps, in order*).

## What the job-giver may grant without asking

*2026-12-08. The owner's decision, given for the agent bridge's staged
plan ([`work/agent-bridge-next.md`](work/agent-bridge-next.md)).*

**Decision.** A thread that gives a bridge job may switch on, for that
one job, anything the owner has already added to that app (a plugin, MCP
server, connector or skill installed and signed in to), whether it is
on or off in the app's settings. Anything new to install, and any new
sign-in, is asked of the owner. An agent's words never count as the
owner's approval, and what a tool does that leaves the Mac and cannot
be undone (sending a message, posting, paying) still asks the owner
first. Since 2026-12-30 a brief grants plugins, MCP servers and tools by
name ("The agent bridge", *A job's tools are chosen by name*), and
`summary.json` records each grant and each tool used.
