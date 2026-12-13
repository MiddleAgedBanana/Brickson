# Brickson

> [!WARNING]
> **In active development.** Brickson is a work in progress and is not yet
> on the App Store. Its features, and its name, may change before release.
> It is not ready for dependable daily communication: physical-device
> accessibility and audio checks are still outstanding, and simulator tests
> do not establish reliability for someone who depends on it to communicate.

**Communication that stays familiar as needs change.**

Brickson is an iPhone and iPad app in development for people living with
ALS. It provides augmentative and alternative communication (AAC): choose
a phrase and the device speaks it, using Apple's Personal Voice when
available and authorized.

The goal is one familiar interface across touch, keyboard, Voice Control,
Switch Control, AssistiveTouch with Dwell, head tracking and Eye Tracking.
As access needs change, target sizes and spacing should adapt while
controls keep their relative positions.

[Website & support](https://middleagedbanana.github.io/Brickson/) ·
[Privacy policy](https://middleagedbanana.github.io/Brickson/privacy/) ·
[Accessibility](https://middleagedbanana.github.io/Brickson/accessibility/) ·
[Development status](docs/HANDOFF.md)

## Why Brickson?

Brickson is a name my brother made up as a teenager. More than twenty years
later, it still makes our family smile.

My brother died of ALS. I’m building Brickson in his memory, to help people
living with ALS keep expressing themselves, in their own words.

— Avery Dedmon, creator of Brickson

## Current capabilities

The initial implementation includes:

- A starter phrase library organized into everyday categories.
- Phrase buttons that speak on the first activation, plus Yes, No, Again
  and an Emergency category on Home.
- Get Attention on Home: one activation sounds an alarm to call someone
  into the room, and a Stop button, in a different place, appears while
  it sounds.
- Typing on Home: Type, beside the message, opens Apple's keyboard;
  Speak or Return says the message, Phrases goes back to the phrases,
  and Clear and Put Back each have a fixed place. The message is kept on
  the device until it is cleared, and nothing on Home moves when the
  keyboard shows. On the smallest windows at the largest text sizes,
  where the keyboard would cover Emergency, Yes, No or Get Attention,
  Type is dimmed instead.
- Settings for the family, opened from Home's Settings button: voices,
  setup guides and the privacy policy.
- Phrases and Categories, in Settings' Family Setup: a family adds,
  changes, moves and deletes phrases and categories (Emergency's
  phrases too, though Emergency itself always stays), gives each
  category a picture, exports a backup through the share sheet and
  restores one from the Files app, adding to the phrases or replacing
  them where nothing the person wrote would be lost. Every delete,
  move and restore asks on a screen of its own first, with the way back
  where the row that asked was. An everyday category shows on Home once
  it has four phrases, so its row of phrases has no gaps; until then it
  is dimmed there, and its screen says how many more it needs.
  Emergency is never dimmed. The editor refuses a phrase with the name
  of Yes, No, Emergency or Get Attention. A phrase with the same name as
  another button on Home, such as "Stop", or one a restored backup
  brings, is kept as written, with a note that Voice Control may ask
  which one is meant.
- Speech through Apple's built-in speech system, with Personal Voice
  selection when permission and availability allow it.
- Local phrase storage with SwiftData, without CloudKit sync.
- Audio recovery logic, visible failure warnings and protection against
  restarting a phrase that is already being spoken.
- Unit tests for core logic and simulator UI tests for Home, typing,
  Voice Settings, Family Setup and the Library.

Home's layout comes from one tested layout
engine. Its sizes follow Family Setup's answer about how the screen is
reached: larger for switches, head and eye tracking where the window
has room (an iPhone keeps touch sizes). For the late stage, a family can
choose a rest board in Set Up Step by Step: Home then shows only one
category's phrases (and the emergency phrases from Emergency), with Yes,
No, Emergency, Again and Get Attention growing taller where the screen
has room, up to 206 points, sometimes at the cost of shorter phrase
buttons, and the other categories stay in place, dimmed. These
sizes still need checking with people on real devices, and validation
across access methods remains planned work. See the [handoff](docs/HANDOFF.md) for verification evidence,
known limitations and next steps.

## Design principles

- **Communication first.** Phrases speak immediately; speaking never edits
  the person's words.
- **Familiar placement.** Controls do not reorder by frequency or recency.
- **Standard accessibility.** Use native controls and Apple's input systems,
  with no custom eye, head or switch tracking.
- **Apple's current frameworks.** SwiftUI, SwiftData and Swift Testing,
  with an older framework only where nothing newer does the job without
  losing something; each such use and its reason is in
  [docs/DECISIONS.md](docs/DECISIONS.md) ("Apple's current frameworks first").
- **Privacy by design.** No accounts, app servers, ads, analytics or tracking.
  The app stores its library on the device; device backups and optional
  features are covered in the [privacy policy](https://middleagedbanana.github.io/Brickson/privacy/).
- **Testable safety rules.** Speech, persistence and interaction decisions
  live in plain Swift types, separate from views.

## Build and run

Requires a Mac with the **current release of Xcode** (Brickson is always
built with Apple's newest Xcode), its iOS simulators, and
[XcodeGen](https://github.com/yonaskolb/XcodeGen). The app targets iPhone
and iPad running iOS/iPadOS 26 or later.

```sh
brew install xcodegen
git clone https://github.com/MiddleAgedBanana/Brickson.git
cd Brickson
xcodegen generate
open Brickson.xcodeproj
```

Select the **Brickson** scheme and an iPhone or iPad simulator, then run.
For first-time Xcode setup and device signing, see the
[local development guide](docs/GETTING_STARTED.md).

`project.yml` is the source of truth for project settings. The generated
`.xcodeproj` is not committed; regenerate it after pulling changes or
adding, removing or renaming files. Do not edit the generated project.

## Tests

Install the [source checks](docs/GETTING_STARTED.md#source-checks) once
with `brew install swiftlint ruff shellcheck`. They run on the Mac and
in GitHub's unit job. They add no dependencies to Brickson.

```sh
scripts/lint.sh          # Check Swift, Python and shell without rewriting files
scripts/test.sh          # Build and run unit tests
scripts/test.sh ui       # Run simulator UI tests
scripts/test.sh device   # Compile for iOS hardware, unsigned without a team
python3 scripts/test-site.py  # Check the static website
python3 scripts/test-forbidden-code.py  # Check the code for what AGENTS.md forbids
python3 scripts/privacy-check.py --outgoing  # Look for personal details before a push
```

The device build checks that the code compiles for iOS hardware. Installing
it requires [signing with a team](docs/GETTING_STARTED.md#run-it-on-your-own-iphone-or-ipad).
It runs no tests.

For simulator tests, the script generates the project and picks the newest
iPad Pro 13-inch simulator that both the app (its deployment target) and
the Xcode in use support, falling back to another iPad. UI tests then run
again on the newest standard iPhone. It picks by device type, so a
simulator you renamed still counts. It shuts down devices it booted after
each run; devices that were already running stay running. To run on one kind only, or on a
specific installed simulator:

```sh
SIMULATOR_FAMILY=iphone scripts/test.sh ui
DESTINATION='platform=iOS Simulator,name=iPhone 17' scripts/test.sh
```

Anything after the mode goes to `xcodebuild`, for example one test (a
Swift Testing name needs its parentheses):

```sh
scripts/test.sh unit '-only-testing:BricksonTests/PaletteTests/theContrastFormulaMatchesWCAG()'
```

Each run prints how many tests ran, fails if none did, and keeps its
results in `build/TestResults/` (open a `.xcresult` file in Xcode to see
each test, with screenshots of any UI-test failure). A unit run also
prints how much of the app's code the tests ran, and updates the String
Catalog (`Brickson/Resources/Localizable.xcstrings`, every string people
see, ready for translation) to match the code. If it changed, commit it
with your change; GitHub's run fails when the committed catalog is out of
date. Beside the results, `simulator-load-<family>.txt` records which of
the simulator's processes kept the Mac's processors busy during the run.
On a simulator the script started itself, it also pauses the lock-screen
wallpaper extensions, which iOS otherwise starts a few minutes after the
simulator boots and which slowed GitHub's machines until tests failed.
Before the first test the script waits for the Mac's load to drop,
usually a few seconds locally and up to twenty minutes on GitHub.
For UI tests on a simulator CI just started, the script waits for a
quiet stretch or two minutes of steady low load. The job log shows
the thresholds and the actual wait. A machine still busy at the limit
runs the tests with a warning.

On a simulator the script boots, startup work runs at background
priority during the build and the UI warm-up launch. The aim is to keep
GitHub's agent connected. The [handoff](docs/HANDOFF.md) tracks that
experiment over about twenty runs on `main`. Before checking the load,
the script restores the simulator's normal priority. It makes up to ten
passes if more processes start, then checks that the main processes
are back at normal priority. If either check fails, the run stops.
When GitHub cancels one of its Mac jobs, the job's results also keep
`github-agent-log.txt`, the lines GitHub's own agent on that machine
logged about the job's cancelling (`scripts/github-agent-log.sh`).

GitHub Actions runs unit and UI tests for pull requests and pushes to
`main`. The UI tests run in three parts on the iPad and three on the
iPhone, six jobs that run at the same time as machines are free (GitHub
runs at most five Mac jobs at once, so some wait for one);
`scripts/ui-test-parts.py` says
which tests each part runs, and every test runs in one part. To run one
part as CI does:

```sh
UI_TEST_PART=2 SIMULATOR_FAMILY=ipad scripts/test.sh ui
```

Passing tests are required before merging. Physical-device checks
are still necessary for audio, dwell, Eye Tracking and other access methods.

## Repository structure

| Path | Contents |
| --- | --- |
| `Brickson/` | SwiftUI app, speech services, phrase library and resources |
| `BricksonTests/` | Unit tests for core logic and safety rules |
| `BricksonUITests/` | Simulator UI and accessibility tests |
| `BricksonProbe/` | A test app for the hands-on experiments, run with its own **BricksonProbe** scheme; never part of Brickson |
| `project.yml` | XcodeGen project configuration |
| `scripts/` | Build, tests, source checks, design review and agent tools |
| `site/` | GitHub Pages website, accessibility information and privacy policy |
| `design/brand/` | Proposed logo artwork; not yet installed as the app icon |
| `docs/` | Setup, decisions, implementation status and reference lessons |

## Contributing

Before reusing or modifying Brickson's code, read the [license notice](LICENSE.md)
and obtain any required written permission.

Read [AGENTS.md](AGENTS.md) before changing code. It defines the project's
accessibility, privacy and safety requirements, along with the review
workflow. These constraints apply to human and AI-assisted contributions.

Start with the [current handoff](docs/HANDOFF.md) and
[recorded decisions](docs/DECISIONS.md). Add a failing test before new
behavior or a bug fix, keep changes focused, and document verification in
the pull request. Local Mac changes require a passing unit suite before
commit; changes made without Xcode remain untested until CI or a Mac run
passes. The maintainer merges pull requests after review and passing CI.

CodeQL scans the GitHub workflow files and the Python scripts in
`scripts/`, not Swift. AI reviewers read pull-request changes, Swift
included, and their findings are answered during review; they do not
enforce a merge gate. See
[Code scanning](docs/DECISIONS.md#code-scanning) for the coverage,
limitations and review requirements.

For bugs, use the **Something went wrong** issue form: it asks for the
steps, the device and OS version, and your input method. Do not
post personal phrases, medical details or private backups in public issues.
Report security vulnerabilities privately using the
[security policy](.github/SECURITY.md).

## Website development

The website is static HTML and CSS, with local artwork and no JavaScript,
analytics or external fonts. Preview it locally:

```sh
python3 -m http.server 8765 --bind 127.0.0.1 --directory site
```

Open [localhost:8765](http://127.0.0.1:8765/). Changes to `site/` deploy through
GitHub Pages after merging into `main`. Keep the existing repository name
and public page paths stable so support, privacy and accessibility links
continue to work. Policy wording changes must include an updated effective
date, and accessibility page changes an updated "Last updated" date.

## Documentation

- [Local development setup](docs/GETTING_STARTED.md)
- [Current state and verification](docs/HANDOFF.md), with a
  [record of every change](docs/log/README.md)
- [Roadmap: what comes in which release](docs/ROADMAP.md)
- [How the project is run, stage by stage](docs/SDLC.md)
- [Design and engineering decisions](docs/DECISIONS.md)
- [Accessibility features and APIs, by ALS stage](docs/ACCESSIBILITY.md)
- [Hands-on experiments: the run sheet](docs/EXPERIMENTS.md)
- [Lessons from the reference app](docs/LESSONS.md)
- [Implementation and porting sequence](docs/PORTING.md)
- [Research behind the roadmap](docs/recon/README.md)

## License

Copyright (c) 2026 Avery Dedmon. **All rights reserved.**

Brickson's original source code and accompanying documentation are
proprietary. Reusing, modifying, or redistributing them requires Avery
Dedmon's prior written permission, except as permitted by applicable law
or the GitHub Terms of Service. Public visibility and permitted viewing or
forking on GitHub do not grant an open-source license or general reuse
permission. Third-party material retains its applicable terms.

See [LICENSE.md](LICENSE.md) for the full notice. To request permission, use the
contact details on the [website](https://middleagedbanana.github.io/Brickson/).
