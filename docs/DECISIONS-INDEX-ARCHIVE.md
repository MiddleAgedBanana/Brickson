# Decision index archive

Lines moved out of docs/DECISIONS-INDEX.md to keep it short enough to read before every decision (docs/DECISIONS.md, "When the index reaches its limit"). Superseded lines are moved first and come first here, then those of the earliest decisions. Each still names its decision; the full entry in docs/DECISIONS.md wins.

## Home layout
- "Home version 0 is a stand-in": History; see "The layout engine".
- "Home's stand-in layout": History; see "The layout engine".
- "Where the grid still scrolls": History; see "The layout engine".

## Owner and identity
- "App identity": One identity block in project.yml, because the bundle id is public and fixed after the first upload.

## Build and platform
- "Generated Xcode project": Chose XcodeGen from project.yml over a committed project, for reviewable settings and no merge conflicts.
- "No outside packages": Apple's frameworks only, never third-party packages or SDKs.
- "Minimum iOS, iPhone and iPad": iOS 26.0 on iPhone and iPad, because every eye-tracking-capable device runs it.

## Data and saving
- "Versioned storage": Chose a versioned SwiftData schema and migration plan from 1.0 over an unversioned model.
- "No iCloud sync in 1.0": Chose on-device only over sync, so a sync conflict never reaches someone mid-sentence.

## Speech and audio
- "Background audio": Chose the .playback session and one coordinator, so speech goes on when the device locks.

## Devices and windows
- "Orientations": iPhone portrait only for now; iPad all four, as multitasking needs.

## The library and backups
- "Starter phrases": 34 neutral, practical phrases in five categories; if seeding fails, Home speaks them from memory.

## Settings and setup
- "Personal Voice permission is asked at launch, for now": Asked at launch; asking after an explanation waits for onboarding.

## Reviews and GitHub
- "Dependencies": No packages; actions pinned by commit in a lockfile; grouped monthly Dependabot after a 7-day wait.
- "Reviews, updates and GitHub settings": The settings live on GitHub; this records what they are meant to be.
