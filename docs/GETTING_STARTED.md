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

   A simulator runs on a *runtime*, a copy of iOS made for the Mac. From
   iOS 27.3, one runtime holds every iPhone and iPad, iPhone Duo (Apple's
   folding iPhone) included. With iOS 27.2, Xcode installed two runtimes
   called "iOS 27.2", with different build numbers in brackets: one only
   for iPhone Duo, the other for every other iPhone and iPad. If you have
   those, keep both. To see which is which, run
   `xcrun simctl list runtimes` in Terminal: the Duo's line ends with an
   identifier that names the device after the version
   (`iOS-27-2-iPhone19-4`), and the other's ends with the version alone
   (`iOS-27-2`). iOS 27.1's runtime was for iPhone Duo only, under the
   plain identifier `iOS-27-1`.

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
   script starts the simulator first and leaves it running in the
   background afterwards; `xcrun simctl shutdown all` stops it.

7. **The UI tests** (optional) launch the real app on a simulator and press
   its buttons, so they take a few minutes. Choose the **Brickson-UI**
   scheme and press ⌘U, or run `scripts/test.sh ui`, which ends with
   **All UI tests passed.** GitHub runs them on every pull request too.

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

   This setting runs hook files from the branch checked out here.
   For an agy write job, use the bridge to fetch, review and integrate
   the exact commits and to continue after conflicts. It refuses changes
   to this trusted hook and turns hooks off only inside each integration
   command. A Codex write job leaves its work in its own worktree.
   See [After a write job](AGENT-BRIDGE.md#after-a-write-job). Keep this
   setting for ordinary work so the privacy hook still checks later pushes.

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


## Agent skills on your Mac

A *skill* is a folder of instructions that an AI agent loads when a task
needs it, such as Apple's SwiftUI guidance. The skills that Claude Code,
Codex and Antigravity use for Brickson are installed once on your Mac,
not in this repository, so all three load them from the same place in
every folder. Each agent can still leave some out: Codex skips any that
its own settings turn off, and Antigravity leaves out some skills with
long descriptions when it has many skills to list.

- They live in `~/.agents/skills`. The skills tool (`npx skills`) links
  each one into `~/.claude/skills` for Claude Code and
  `~/.gemini/config/skills` for Antigravity; Codex reads
  `~/.agents/skills` itself.
- A skill from GitHub is pinned to the commit an agent read in full
  before installing it, so it never changes by itself. `npx skills check
  -g` does not look past a pin: to find newer versions, an agent
  compares each pinned commit in `~/.agents/.skill-lock.json` with the
  skill's repository, reads what changed, and only then installs the
  new commit.
- Mac apps that bring their own skill, such as RocketSim, update it when
  the app updates. AXe and MobileBuildMCP update theirs only when told
  to after an upgrade: `axe init --client claude --force`, then the same
  with `--client agents`, and likewise with `mobilebuildmcp init --skill
  cli` (the variant installed on the Mac; without `--skill` it picks the
  CLI one).
- Cloud sessions start from a fresh copy of this repository, so they
  have none of these skills.

Xcode includes Apple's own skills. After each new Xcode release, they
are exported into a new folder, named after that Xcode's version, outside
every place agents load skills from. The export opens Xcode, so an agent
asks you before it runs it. This names the folder after the Xcode you
have:

```sh
xcrun agent skills export --output-dir ~/.agents/apple-xcode-skills-"$(xcodebuild -version | head -1 | cut -d ' ' -f 2)"
```

Then the agent adds the ones Brickson uses from that folder with `npx
skills add`, using the same `-g -a claude-code -a codex -a antigravity
-a antigravity-cli` options as before, so they replace the previous
release's. `~/.agents/.skill-lock.json` lists every skill installed
this way, the GitHub ones too: an Apple skill there (an entry whose
`sourceType` is `local` and whose `source` is an Apple export folder)
that the new folder no longer has is removed with `npx skills remove -g
<name>`, so a skill Apple dropped does not stay loaded, and the GitHub
ones are left alone. Apple's skills never go into this repository
(`AGENTS.md`, *Skills*).

Return to the [project overview](../README.md).
