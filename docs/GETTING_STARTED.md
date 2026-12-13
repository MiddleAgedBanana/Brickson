# Local development setup

You need a Mac with the **current release of Xcode** and **Homebrew** (from
[brew.sh](https://brew.sh)). Xcode is free from the Mac App Store, whose
page lists the macOS version it needs. Brickson is always built with
Apple's newest Xcode, so install Xcode updates when the App Store offers
them. The commands below are typed into
**Terminal** (in Applications → Utilities, or search for it with ⌘Space),
or into iTerm2 or Warp if you use one of those.

1. **Open Xcode once** after installing it, so it can finish setting up.
   If it offers to download the iOS platform, accept: that gives you the
   iPhone and iPad simulators (apps that pretend to be a device on your
   Mac).

   A simulator runs on a *runtime*, a copy of iOS made for the Mac. Xcode
   may install two runtimes with the same iOS version, for example two
   called "iOS 27.2" with different build numbers in brackets. One is
   only for iPhone Duo, Apple's folding iPhone, and the other is for every
   other iPhone and iPad. Keep both. To see which is which, run
   `xcrun simctl list runtimes` in Terminal: the Duo's line ends with an
   identifier that names the device after the version (such as
   `iOS-27-2-iPhone19-4`), and the other's ends with the version alone
   (`iOS-27-2`).

2. **Install XcodeGen**, the tool that creates the Xcode project (more on
   why below). If you have just installed Homebrew, first run the commands
   its installer printed under *Next steps*; until you do, Terminal answers
   `brew: command not found`. Then:

   ```sh
   brew install xcodegen
   ```

   Optional, but it makes test output much easier to read:
   `brew install xcbeautify`.

3. **Download the code.** Move to the folder you keep projects in (for
   example `cd ~/Developer`; create it first with `mkdir -p ~/Developer`),
   then:

   ```sh
   git clone https://github.com/MiddleAgedBanana/Brickson.git
   cd Brickson
   ```

4. **Create the Xcode project** and open it:

   ```sh
   xcodegen generate
   open Brickson.xcodeproj
   ```

5. **Run the app.** At the top of the Xcode window there are two menus
   side by side. In the first (the *scheme*), choose **Brickson**, not
   Brickson-UI. In the second, choose an iPad simulator, for example
   "iPad Pro 13-inch". Then press **⌘R** (Product → Run). The simulator
   starts and shows Brickson's Home screen. Choose a phrase to hear it.

6. **Run the tests.** With the **Brickson** scheme chosen, press **⌘U**
   (Product → Test). A green check mark beside each test means it passed.
   Or, from Terminal in the project folder:

   ```sh
   scripts/test.sh
   ```

   It ends with **All unit tests passed.** when everything passes. Anything
   else, including a list of failures, means something needs fixing. The
   script shuts down only the simulators it started. It leaves a simulator
   that was already running alone, so other work can continue.

7. **The UI tests** launch the real app and press its buttons. Choose
   the **Brickson-UI** scheme and press ⌘U for the selected simulator.
   From Terminal, `scripts/test.sh ui` runs the full suite on iPad and
   then iPhone. Allow an hour or more. A successful run ends with
   **All UI tests passed.** GitHub runs both families in parallel on
   every pull request. If “Speaking” stays on screen, see
   [If speech stalls in the simulator](#if-speech-stalls-in-the-simulator).

8. **Before you push to this repository**, turn on the privacy check
   once, in the project folder:

   ```sh
   git config core.hooksPath .githooks
   ```

   From then on, every `git push` from this folder first checks what it
   would publish for personal details, and stops the push if it finds
   one, saying where and what kind, never the words. It reads a private
   list kept outside the project, at
   `~/.config/brickson/private-words.txt`; without the list it stops
   every push. How to write the list, and why, is in
   [docs/DECISIONS.md](DECISIONS.md), "Personal details stay out of the
   repository". `python3 scripts/privacy-check.py --status` says whether
   both are in place: when they are, it ends "Pushes from this checkout
   run the privacy hook."

### Run it on your own iPhone or iPad

The device needs iOS or iPadOS 26 or later, and Xcode needs to know which
Apple account signs the app (its *team*).

1. **Find your Team ID.**
   - With a paid Apple Developer Program membership: sign in at
     [developer.apple.com/account](https://developer.apple.com/account)
     and look under *Membership details*. It is ten letters and numbers.
   - With a free Apple Account: in Xcode, open Settings → Accounts and add
     your Apple Account; Xcode creates a *Personal Team* for it. Then, in
     the project, select the Brickson target, open **Signing &
     Capabilities** and choose that team in the **Team** menu. Its ID now
     appears in **Build Settings** under *Development Team* (search for
     "team"). The choice made in Xcode is thrown away the next time the
     project is generated, which is why the ID goes into `project.yml`.
2. **Put it in `project.yml`**, on the `DEVELOPMENT_TEAM:` line near the
   top, between the quotes. If you are not the app's owner, also change
   `APP_BUNDLE_ID` to something of your own (for example
   `com.yourname.brickson`), because a bundle ID belongs to one team, and
   keep both changes on your Mac: don't commit them.
3. **Connect the device** with a cable, unlock it, and tap **Trust** when
   it asks whether to trust this computer.
4. Run `xcodegen generate` again, choose your device in Xcode's device
   menu, and press ⌘R. The first time:
   - **Developer Mode:** the switch appears in Settings → Privacy &
     Security only after the device has been connected to Xcode. Turning
     it on restarts the device.
   - **Trust the developer:** Settings → General → VPN & Device Management.

> **Don't rely on a free-account install.** An app installed with a free
> Personal Team stops opening after **7 days** until it is installed again
> from Xcode. For someone who depends on Brickson to communicate, that
> could take their voice away without warning. Use a paid membership
> (installs last a year) or, later, the App Store or TestFlight.

## Source checks

The app has no package dependencies. To run the same source checks as the
unit job on GitHub, install the command-line tools once on your Mac.

```sh
brew install swiftlint ruff shellcheck
scripts/lint.sh
```

Success ends with **All source checks passed.** The command checks that
Xcode can read the formatter settings. It checks Swift
in the app, probe, tests and tools, Python in the scripts and Claude hook,
and the shell scripts and Git hook. It leaves files unchanged. The normal
app build and simulator tests still run without these tools.

Xcode's [swift-format](https://github.com/swiftlang/swift-format) uses
SwiftSyntax. The project keeps both out of the app. The formatter and
[Ruff](https://docs.astral.sh/ruff/formatter/) can preview formatting on
one file. For example, these commands print the proposed changes without
writing them.

```sh
xcrun swift-format format Brickson/Settings/VoiceList.swift
ruff format --diff scripts/test-tooling.py
```

Formatting is optional. Keep edits focused on the code you're changing.
Use `python3 -I scripts/test-tooling.py` to check the review settings and
the lint runner without installing any of the tools.

### Checking for unused Swift code

For an occasional cleanup, [Periphery](https://github.com/peripheryapp/periphery)
can read Xcode's record of which Swift declarations the app and tests
use. Run both `scripts/test.sh` and `scripts/test.sh ui` in the same
worktree first. With both builds finished and Xcode closed, use the
default build folder like this.

```sh
brew install periphery
periphery scan --project Brickson.xcodeproj --schemes Brickson Brickson-UI \
  --skip-build --index-store-path build/DerivedData/Index.noindex/DataStore \
  --disable-update-check
```

Check each result against the source and tests. An old index can include
files that have moved. A stored property may keep an observer alive, and
Swift can use fields in generated equality or encoding code. The report
also misses callers outside the built targets, such as standalone tools.

## Codex, Claude Code and Antigravity

Start each tool at the repository root. Codex and Antigravity read
[`AGENTS.md`](../AGENTS.md) directly. Claude Code loads the same file
through [`CLAUDE.md`](../CLAUDE.md). Keep the instructions there so all
three see the same rules.

Codex needs no repository-specific `.codex/config.toml` to work here.
If you use [local environments](https://developers.openai.com/codex/app/local-environments/)
in the desktop app, `xcodegen generate` prepares a new Mac worktree.
For shortcuts, use `scripts/lint.sh` for source checks and
`scripts/test.sh` for a build and unit tests. Keep personal hooks,
account settings and simulator IDs on your Mac.

## Testing a pushed branch

To test a remote branch on the owner's Mac, use its own detached worktree.
Replace `<branch>` and `<topic>` with the pushed branch and a unique short
name. Leave the main checkout and its work alone.

```sh
cd ~/code/brickson
git fetch origin <branch>
git worktree add --detach ~/code/brickson-<topic> origin/<branch>
cd ~/code/brickson-<topic>
xcodegen generate
```

After another push, fetch that branch again and run
`git checkout --detach origin/<branch>` inside the detached worktree.
Return any String Catalog diff to the original session to commit there.
After merge, remove just this worktree with
`git -C ~/code/brickson worktree remove ~/code/brickson-<topic>`.

For MobileBuildMCP use the worktree's full `Brickson.xcodeproj` path,
scheme `Brickson`, a simulator ID from `list_sims`, `derivedDataPath`
under the worktree's `build/` and `persist: false`. Run `build_sim`
with `buildForTesting: true`, then `test_sim` with its `testProductsPath`.
If the 60-second wait expires, inspect the result bundle with
`xcrun xcresulttool get test-results summary --path <bundle>`.
Check that tests actually ran. Run the Python checks separately.

## If speech stalls in the simulator

Keep the failed result bundle. Read the app and simulator logs at the
time of the tap. If the audio queue failed to start, check the
[simulator's sound output](https://developer.apple.com/documentation/xcode/configuring-the-environment-of-a-simulated-device)
in Device Hub under **Device → Sound → Sound Output**. The **System**
choice uses the Mac's current output. Check whether that output works
outside the simulator too.

Record any change of output alongside the result. Keep the original
time limit and every accessibility finding. Even a passing simulator
run cannot show whether someone heard the phrase on a real device.

## Why there is no .xcodeproj file in the repository

An Xcode project file (`.xcodeproj`) is a large, machine-written file that
is hard to read and causes conflicts when two people (or agents) change it.
So Brickson describes the project in a short, readable file,
**`project.yml`**, and the tool **XcodeGen** writes the `.xcodeproj` from it
on each Mac.

Two rules follow from that:

- **Run `xcodegen generate` after you add, remove or rename a file**, and
  after pulling changes. (`scripts/test.sh` does it for you.)
- **Change project settings in `project.yml`, not in Xcode's project
  editor.** Anything changed in Xcode's editor is thrown away the next time
  the project is generated.


Return to the [project overview](../README.md).
