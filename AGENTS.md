# Brickson — Agent Briefing

Keep agent rules here. `CLAUDE.md` holds only `@AGENTS.md`. Antigravity
reads 24,000 bytes. Codex's `project_doc_max_bytes` defaults to 32 KiB.
Fit both. If *Gotchas* is missing, run `cat AGENTS.md` before edits.
Before deciding anything, read the relevant groups in
`docs/DECISIONS-INDEX.md` and their full decisions.

## What this is and what's at stake

People with ALS may rely on Brickson to call for help. It speaks typed
words and phrases on iPhone and iPad, using banked Personal Voice when
available. Correctness and accessibility first. Use proven APIs across
touch, Voice Control, Switch Control, Full Keyboard Access, AssistiveTouch
with Dwell, head and Eye Tracking. Change sizes and gaps, never positions.
Does the change make communication faster, clearer or more reliable
for the person's input method?

## Non-negotiable invariants

Tests and reviews enforce these; the numbers match the reference app's.

1. **Every interactive element is a standard SwiftUI `Button`** (or a
   standard system control) with an accessibility label and a target of
   at least 44×44pt, larger where the active profile sets a higher floor.
   Never gesture-only controls, never custom input, switch, head or gaze
   code.
2. **Every phrase speaks on the first activation**, by any input method,
   in every profile: no confirm step, no load-then-speak, not even as an
   option. Emergency is visible on Home in every state, never in a
   scrolling region and never covered, including by the software
   keyboard; it switches straight to the emergency phrases and leaves edit
   mode, and emergency phrases never open editors. One pure resolver owns
   that decision and every tap path goes through it.
3. **Speaking never changes data.** Every change to a person's phrases sits
   behind an explicit edit mode; every delete, replace or merge asks first,
   with Keep in the asking control's place and the confirmation where a
   repeated activation cannot reach it.
4. **Audio survives.** Speech and alarms use the `.playback` session (never
   `AudioServicesPlaySystemSound`) and recover from interruptions, route
   changes and media-services resets. A failure the person cannot hear
   shows as passive, layout-reserved text that never replaces the message,
   adds a dismiss control or moves a target. Observe but never set system
   volume. After a media-services reset, rebuild audio objects but wait for
   the next user action before activating. An interruption keeps the
   text and names a reachable control to retry; never auto-resume into a
   changed route.
5. **No silent failures.** Every `catch` recovers, shows the person
   something, or both. A failed save never crashes the app or leaves data
   half-changed, and every save path has a test that makes it fail
   (docs/LESSONS.md, "Never roll back a cascade delete").
6. **Contrast is measured, never eyeballed.** Text at least 4.5:1, control
   edges at least 3:1, in light, dark, Increase Contrast and Reduce
   Transparency, including system components the app shows. White on
   system red or system orange is forbidden. Pin every pair in
   `PaletteTests`.
7. **Never put words about a person's condition in their mouth.** The
   starter library holds only neutral, practical phrases; extra sets are
   opt-in, never seeded. Nothing (repair, migration, import) may delete a
   person's own words.
8. **Position is never a function of usage or time.** No frequency,
   recency or adaptive ordering; fixed column counts; a slot keeps its
   place across categories and every control keeps its relative position
   across stage profiles. A recents zone, if ever built, is fixed in
   place; only its contents change.
9. **Hard stops (never build):** accounts or login, servers or network
   code, cloud sync, analytics, ads or tracking, third-party packages or
   SDKs, AI-generated replies, custom gesture-only interactions, custom
   eye, head or switch tracking. The privacy manifest declares no data
   collected.
10. **Dwell safety.** Where dwell, pointer snapping or switch auto-select
    can repeat an activation, no control turns into its opposite in place
    (start and stop live apart), and a mode switch never leaves a
    speaking, alarming, position-changing or destructive control nearest
    the spot just activated; chains of activations are scored, not only
    the first. A repeat of the phrase being spoken is absorbed
    (`SpokenUtteranceTracker`). Get Attention, Emergency, Yes and No are
    one activation away from every Home state, including while typing.
    Every exception is named, measured and recorded in docs/DECISIONS.md.
11. **No scrolling on Home for the starter library** in any dwell, switch,
    head or gaze profile on any supported device and window, and never
    shrink targets below the profile's floor to avoid it: where a window
    cannot hold a profile's floors, Home takes the largest smaller profile
    it can (docs/DECISIONS.md, "Sizes that follow how the screen is
    reached"). Every size comes from the tested layout engine. A library
    a family has grown may scroll at the floor. Nothing reflows when the
    keyboard appears.
12. **The screen never locks while Brickson is open** (`ScreenWakePolicy`).

## The privacy policy is a promise

- Keep `site/privacy/index.html` true. Update page, Effective date and
  in-app copy together in any PR changing a promise. Settings shows it
  in-app and opens the web page via `SFSafariViewController`, never Safari.
- SwiftData `cloudKitDatabase: .none`. No iCloud capability or Keychain.
  No phrase, draft, category or related error in `fatalError`,
  `precondition`, `assert` or any crash message.
- Beyond 1.0 restore each policy section in its shipping PR. Recordings
  stay on-device. Caregiver networking needs owner approval first:
  advertise random service names, send device name only in encrypted
  alerts. No phrase words in App Shortcut phrases or parameters.

## Layout on every device and window

One tested engine lays out standard SwiftUI containers and navigation
from window, size classes, safe areas and Dynamic Type. Reserve Duo fold
and camera space. Never use models, device tables, physical screen size,
orientation or `userInterfaceIdiom`.

## Apple's current frameworks first

- Current Swift APIs only. Prefer SwiftUI, SwiftData, Swift Testing,
  App Intents, Observation and Swift concurrency. Legacy requires
  unavoidable loss in order, precision, test strength or behaviour and
  a row in docs/DECISIONS.md, "Apple's current frameworks first".
  Recheck rows on major Xcode moves. Import UIKit for UIKit types.
  XCTest only for UI automation. Otherwise use Swift Testing.
- Look up Apple APIs via Context7, Xcode MCP `DocumentationSearch` or
  developer.apple.com with `.md` appended. Disclose failed lookups.
- **Look like Apple made it.** No app-added glass or material,
  `PrimitiveButtonStyle`, toggle, system alert, context menu, swipe action,
  repeating button, Light weight, fixed text size or circular corner.
  Only SF or custom symbols. Every `ButtonStyle` draws `isPressed`.
  See `scripts/forbidden-code.py` and docs/DECISIONS.md, "Guards for Apple's look".

## Design rules for dwell, switch and pointer input

- Resting and scanning can activate. Never leave speech, alarms, deletes,
  reorders or settings changes nearest text or resting space.
  Use generous gaps, large targets, physical
  floors at maximum density and minimal scrolling. Clear hot corners,
  window controls and home indicator. Keep standard Back, Close and swipes.
  Stop alarms only from a separate place. Fix placement, never use
  timers, decoys or custom pointers.
- **Family controls stay out of the person's path.** Settings opens on
  large return and start-only Get Attention. End idle edits. Timeouts
  reset screens, never close them.
- **Words never break.** Shrink minimally, drop a decorative icon before shrinking words
  and never render below their default size.
- **Controls keep their frames across every state of a screen**.
  **Typing never hides the call for help.** From entry keep Emergency,
  Get Attention, Yes, No, Speak and exit above the worst keyboard. Return speaks too.
- **Score chains with the one chain engine.** Each screen is a
  `ChainEngine` surface. Follow holds from every start. No other nearest-control scripts.

## Code Review Rules

Every reviewer reads this section (Codex looks for this heading; the
steps in `.github/skills/code-review/SKILL.md` cite these titles). Flag a
change that does any of the following, name the invariant, and show the
path from a real input to the failure.

### Communication never fails

- A phrase that needs a second activation, a confirmation or a load
  before it speaks; Emergency, Get Attention, Yes or No more than one
  activation from any Home state, or covered (invariants 2 and 10).
- A failure the person cannot hear that shows nothing, a `catch` that only
  logs, a save path with no test that makes it fail, or
  `ModelContext.rollback()` after a cascading delete (invariants 4, 5).

### Dwell and gaze safety

- A control that turns into its opposite in place, or a mode switch that
  leaves a harmful control nearest the spot just activated (invariant 10;
  safe path: placement); an order that depends on usage or time
  (invariant 8); new scrolling on Home for the starter library, a target
  below its floor, or a layout that moves with the keyboard (invariant
  11).
- An interface or size chosen by device, physical size, orientation or
  `userInterfaceIdiom` instead of the space available.

### Data, privacy and platform

- Anything that deletes or rewrites a person's own words in a repair,
  migration or import (invariant 7).
- Network code, accounts, analytics, cloud sync, a third-party package or
  SDK, or a new data type in the privacy manifest (invariant 9).
- A closure a framework may call off the main thread that is main-actor
  isolated by default (it crashes under Swift 6); safe path:
  `@Sendable` or `nonisolated`, tested in `OffMainThreadCallbackTests`.
- A new legacy framework or API with no row in docs/DECISIONS.md, or
  where a current one does the job with no loss.
- Elapsed time measured with `Date` instead of `ContinuousClock`.
- A colour pair not pinned in `PaletteTests` (invariant 6).
- A sentence of the privacy policy made untrue without updating
  `site/privacy/index.html` and its Effective date, or a broken privacy
  code rule above.
- Personal names, email addresses, or health or family details in a
  committed file: the repository is public. The owner's exceptions, each
  only for what it names:
  - the developer's name and support email on the website's pages in
    `site/`, which Apple requires;
  - the short "Why Brickson?" founder note in `README.md` and
    `site/index.html`, attributed to Avery Dedmon, and its record in
    docs/DECISIONS.md and docs/HANDOFF.md (docs/DECISIONS.md, "Brand name
    and founder story");
  - Avery Dedmon's copyright attribution in `LICENSE.md` and the README's
    license notice (docs/DECISIONS.md, "Brickson's code is all rights
    reserved");
  - Avery's own name, their brother's first name, their own email
    addresses and the Claude session links, anywhere in the repository,
    its commits and its pull requests (docs/DECISIONS.md, "Personal
    details stay out of the repository", *Avery's decision of
    2026-11-08*).

  None permits other family identities, the brother's medical or hospice
  details, phrases, device or settings, family quotes, private documents
  or the Mac's account name.
- Text that says what Brickson costs before docs/DECISIONS.md records the
  owner's decision ("Price not decided").

### Tests, workflows and the rules themselves

- A test that cannot fail, a filter that runs no tests, a weakened
  assertion, an unexplained skip, or a `withKnownIssue` that is not strict
  or names no decision.
- A workflow change that lets pull request code reach secrets or a write
  token (`pull_request_target`, wider `permissions`), or puts pull request
  text into a shell command.
- A new action not published by GitHub, a `uses:` line changed without
  `.github/workflows/actions.lock`, or a lockfile edited by hand. In a
  lockfile diff, a changed `commit` is new code the workflows will run,
  and a changed `owner_id` or `repo_id` means another repository now holds
  that name: say so for the owner.
- A renamed required job or a path filter on its workflow (*Gotchas*).
- An Xcode, SDK, simulator or runner version written in when the owner
  did not ask, or a build with anything but Apple's newest released Xcode.
  The `runs-on` label naming GitHub's image for the current Xcode is not a
  pin, and a dated record of what something was measured on is history.
- A warning silenced instead of fixed, without its line in
  docs/DECISIONS.md, "Warnings are errors".
- A change that weakens an invariant or review rule, adds an exception or
  widens *Not findings*, in `AGENTS.md`, docs/DECISIONS.md,
  `.github/skills/` or any other file reviewers read; and any new file of
  that kind. Compare with the base branch; the owner decides.
- A change to `.claude/settings.json`, `.claude/hooks/`, `.githooks/`,
  `scripts/privacy-check.py` or `scripts/forbidden-code.py` that unhooks
  the guard or a check, drops a deny rule or a rule, adds a known
  exception, or lets through what its tests refuse, or a weakened
  `scripts/test-hooks.py`, `scripts/test-privacy.py`,
  `scripts/test-forbidden-code.py` or `scripts/test-docs.py`.

### Not findings

- Formatting or naming on its own.
- A gap the base branch already records as accepted in docs/DECISIONS.md
  or docs/HANDOFF.md, *Known gaps*, unless the change makes it worse or
  newly reachable, or claims to close it and doesn't; a planned feature
  not built yet.
- The accessibility audit's "not human-readable" guess on phrase labels
  (Home's phrase tiles and the Library's phrase rows).
- That a cloud agent did not run the app: CI is its build.

## Workflow rules

- Start each session with `git status`, `git log --oneline -15` and
  `git fetch origin`. Before edits read this file, docs/HANDOFF.md,
  the index groups your work touches with their docs/DECISIONS.md
  entries, relevant docs/LESSONS.md and latest `docs/log/` on
  `origin/main`. Check build and simulator access. After summaries
  reread work file, briefing and `docs/DECISIONS-INDEX.md` first.
- **Test first.** Fail a test before each feature or fix. Name what
  breaks each new test. Keep logic in plain testable types outside views.
- Swift 6, strict concurrency, default main actor. Observe on
  `queue: .main` with `MainActor.assumeIsolated`. Use `ContinuousClock.Instant`
  and pass `now:` to pure types. `Date` only for human-readable times.
  American English String Catalog, `Text(verbatim:)` for user words.
- **Run it, don't just read it.** Check layout and flows on iPad and
  iPhone simulators at default and accessibility sizes in light and dark.
  Name each setup. Activation, reachability and keyboard evidence requires
  `launchedApp` UI tests, Device Hub input or a person on hardware, never
  automation reports. Simulators cannot prove sound, gaze comfort or Snap to Item.
- **Stage only your own changes** with `git add <paths>`. Never `git add -A`.
  Never touch others' uncommitted work or stashes. One task per plain commit.
- **Branches and pull requests.** Start `<agent>/<topic>` at latest fetched
  `main`. One PR per change using `.github/pull_request_template.md`.
  Keep both opening attribution lines. Merge a moved `main` by merge
  commit. Never push to `main`, force-push or rewrite pushed history.
- Before each push run applicable checks and `python3 scripts/privacy-check.py
  --outgoing`. Check PR text and comments with `--text -` before posting.
  Never repeat matches. Batch into one push to avoid cancelling CI.
- **Document every change** in its PR. Add one `docs/log/` file per
  its README. Correct docs/HANDOFF.md in place. Snapshot before cutting
  handoff or briefing (docs/archive/README.md). Record decisions and
  reversals with reasons in docs/DECISIONS.md and `docs/DECISIONS-INDEX.md`,
  rules here. Update docs/ROADMAP.md at start, landing or move, README.md
  for setup or behaviour. Log wrong docs and proposed fixes, never
  silently work around them. Preserve
  evidence in ignored worktree folders or `docs/log/`, never just chat
  or `/tmp`.
- Start visible or audible features in `docs/work/`. Update
  docs/ACCESSIBILITY.md and the site accessibility page for accessibility
  changes. No "works with" before hardware checks. Update docs/DEVICE-CHECKS.md
  for changed checks or owner gates.
- Private FamilyVoice (`MiddleAgedBanana/ALS-app`) is reference only.
  Never push or open PRs there. This file overrides its AGENTS.md.

## Working with the owner

Explain what and why before how for a beginner. Make and name routine
choices. Bundle real trade-offs with recommendations. Give exact commands
and signs of success.

## Build and test

```sh
# Everywhere
(for check in scripts/test-*.py scripts/design-review/test_review.py; do command python3 "$check" || exit 1; done)
# Mac (filters, families and CI parts in README.md)
scripts/lint.sh
scripts/test.sh
scripts/test.sh ui
scripts/test.sh device  # compile only unless DEVELOPMENT_TEAM is set
```

- Mac unit suite 100% green before each commit, CI green before merge.
  Fix every warning. Never silence one. Build with Apple's newest release.
  No Xcode, SDK or simulator versions in files unless requested.
  CI builds Debug. Run `scripts/test.sh device -configuration Release`
  before archives. Follow docs/DECISIONS.md, "Minimum iOS, iPhone and iPad".
- Edit `project.yml`, never open, edit or commit `Brickson.xcodeproj`.
  Regenerate after file additions and renames. Commit updated String
  Catalogs. Only the planned PR may adopt Xcode's JSON project format.
- Check Mac access yourself. Without it report untested and unready
  until CI or Mac passes. Otherwise build and test there. Never checkout,
  stash, reset, clean or pull in `~/code/brickson`. Use detached worktrees
  for pushed branches. MobileBuildMCP builds/tests only. Follow
  docs/GETTING_STARTED.md, "Testing a pushed branch". Run Python checks
  yourself. Zero tests fails.
- **Pushing to an open PR.** From opening, at most three review rounds,
  one push each, then one final push. Never push during CI or except
  for failed CI, bugs, rule violations or moved `main`. Answer and resolve
  every review thread. Record declines in docs/DECISIONS.md or
  docs/HANDOFF.md on an otherwise necessary push, after the final push
  in the PR body. Leave later defects or failed checks open and propose
  fixes. Only the owner authorizes another push. Rerun a failure-free
  timeout once only if unchanged steps were clearly slower than `main`.
  Otherwise reduce test cost without weakening tests.
  Agents never merge, approve or enable auto-merge.
- **Reviews and updates on GitHub.** Never ping Codex or Greptile.
  After each round's last push ask `@coderabbitai review` once, at most
  hourly, and `@cubic-dev-ai review this PR` only if cubic hasn't reviewed.
  No reviewer-written code, autofixes or fix requests. Before code PRs run
  `codex review --base origin/main` on the Mac and answer findings or
  disclose inability in the PR. Immediately after opening request Copilot
  once only through `request_copilot_review`. No docs-only requests.
  If out of credits report in PR and thread, never retry, suspend all
  requests until next month. Disclose Codex environment notices.
  Privacy or workflow changes then require owner security review before
  merge, as do any added after opening regardless of Codex. Say so when
  ready. Dependabot lacks security review until the owner reads it.

## Guardrails for agents

- Respect every refusal in `.claude/hooks/guard.py` (`.claude/settings.json`).
  Never work around one. Say what you needed. Verify hooks reloaded
  and Claude Code ≥2.1.295 for blocking on failure. Ignored Mac hooks
  cover Codex and Antigravity. Desktop worktrees use the main checkout's
  guard until the owner pulls. Codex misses input to running commands.
- Where absent (including cloud), read and enforce its full refusal list.
  Never read or name the private list or folder, print the environment,
  upload release assets, publish unreadable text or give `gh` a terminal,
  `--fill` or `--editor`. No alternate Copilot requests including mentions
  or GraphQL.
- Cloud sessions run `python3 scripts/privacy-check.py --status`.
  With a list enable missing hooks via `git config core.hooksPath .githooks`.
  Without one leave hooks off, run `--outgoing --no-list` and say so
  in the PR. This never counts as a pass. Never use `--no-verify`.
  Report only places and kinds, never words.
- **Cross-references.** Rename cited sections and their references together.
- Before calling a PR ready run `.claude/agents/verifier.md` report-only.
  Paste its *Not verified* list into the PR.

## Where things are

`docs/recon/` is research only. This briefing wins.

## Skills

No review rules in skills. Never commit exported Apple skills. Re-export
each Xcode release. Prefer Apple's skills for Apple APIs. This file,
docs/DECISIONS.md and current Apple docs override every skill.
Never apply `core-data`, `cloudkit`, `authentication`, `push-notifications`,
`ios-networking`, `apple-on-device-ai` or `swiftui-gestures`.

## Gotchas

- Swift Testing filters need `()` or can pass with zero tests.
  One simulator per agent via `DESTINATION`. Never add `-destination`.
- Launch UI tests with `launchedApp`. UIKit animations default off.
  Set `keepsUIKitAnimations` if needed. After `tap()` wait for change
  before assertions, including checks for what stayed put.
- Outside `scripts/test.sh ui` run `xcrun simctl spawn <udid> defaults write
  com.apple.keyboard.preferences` with `AutomaticMinimizationEnabled -bool false`
  then `DidShowContinuousPathIntroduction -bool true` for full keyboard.
  `KeyboardProbeTests` attaches `KEYBOARD-PROBE` and `KEYBOARD-BAND`.
- Time long new chain sweeps alone and report cost in PRs. Compare
  `ChainEngine` shortcuts with plain results in `ChainEngineTests`.
  Commit crash reproductions disabled with issue, never as known issues.
- **A just-started simulator is slow, and the first UI test pays for it.**
  No potentially slow main-thread launch services.
- **Accessibility frames do not prove visible words fit.** Keep rendered
  label tests beside reachability and audits. Avoid `ViewThatFits` around
  text. Choose in plain types and place views once.
- **Audit only a still screen.** Wait out speech and changes. Never retry
  or discard findings. Verify appearance by screenshot, never
  `XCUIDevice.appearance`. Forms unload distant rows. Automatic excludes
  novelty voices. Keep regular and Duo runtimes. Disregard Device Hub
  accessibility readings on Duo.
- **CI results can be read without a Mac.** Before blaming CI read bundle
  recordings, attachments and logs. Read `simulator-load-<family>[-part<n>].txt`
  before extending waits. Remote Control expires after ~60 idle minutes.
  Detach long jobs and check within 45 minutes.
- On the Mac prefix `cp`, `rm`, `grep` and `python3` with `command`.
- Keep required "Unit tests" and "UI tests" names and workflow unfiltered.
  Cloud agents hand `.github/workflows/` edits to the owner. For changed
  `uses:` run `gh actions-lock` on the Mac, read its entire diff,
  run `gh actions-lock --verify` and commit the lock with the workflow.
  Never delete the lock to clear errors. Only the owner accepts moved tags.
- Flag edits to this file, `CLAUDE.md`, `.github/` and reviewer configs
  (`.coderabbit.yaml`, `.greptile/`, `cubic.yaml`). cubic reads `main` only.
