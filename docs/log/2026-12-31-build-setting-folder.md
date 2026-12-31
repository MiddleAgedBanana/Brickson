# A test run leaves nothing in Xcode's shared folder

*2026-12-31. Pull request #173 (`claude/project-thread-immkqx`). A Claude
project thread in the cloud; a Claude session on the owner's Mac measured
what Xcode does.*

## What changed and why

Nothing in the app. Before it chooses a simulator, `scripts/test.sh` asks
Xcode which is the oldest iOS the app runs on. It asked by the target, and
Xcode then left a folder for that checkout in the folder it shares between
all projects (`~/Library/Developer/Xcode/DerivedData`), although every build
of `test.sh` goes into the checkout's own `build/`. Each agent works in a
checkout of its own, so those folders piled up on the owner's Mac.

It now asks by the scheme and with the run's own folder, as every build
does. The answer is the same.

## Commits

- `d64ffed` Ask Xcode for a build setting without leaving a folder behind:
  the script, its test and this record.

## Verified

- On the owner's Mac, both questions asked in one checkout: each gave one
  answer, for the target Brickson, with the same oldest iOS and bundle
  identifier; the new one took 0.7 seconds and wrote only inside the
  checkout.
- `python3 scripts/test-runner.py`: 157 tests pass (6 skipped: they need a
  Mac). The new test failed before the change.
- Codex's review from outside, on the owner's Mac: no findings.

## Not verified

- A whole `scripts/test.sh` run on a Mac with this change: GitHub's checks
  on the pull request are the first.

## Follow-ups

- None.
