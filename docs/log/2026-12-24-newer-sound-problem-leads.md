# A newer sound problem is no longer hidden behind an old alarm warning

*2026-12-24. Pull request #162 (`claude/project-thread-s3vjog`). A Claude
project thread in the cloud, which cannot build or run the app.*

## What changed and why

When Get Attention fails or is stopped by a call, the line under the
message says "Alert failed" or "Alert stopped" until Get Attention sounds
again. That can be hours, and all that time the line had no room for
anything else. If a second call then cut off a phrase, or a phrase could
not play at all, a person who can see but does not use VoiceOver was told
nothing about it. They could believe they had been heard when they had
not. The website's accessibility page listed this as a known limit.

Now the alarm's warning leads **until the person speaks again**. After
that, a problem with sound takes the line ("Stopped — Again", "Audio
failed", "Volume low"), and the alarm's warning comes back once that is
over. The same holds for the line at the foot of Settings, in its own
words. The reasons, and the orders not chosen, are in docs/DECISIONS.md,
"Get Attention and Stop on Home", *A newer sound problem takes the line*.

Unchanged: the words, colours, sizes and places on every screen, the
alarm itself, how phrases speak, and what VoiceOver is told and when.

In the code:

- `SinceGetAttention` (`AudioSafetyPolicy.swift`) is a plain value with
  two facts: whether speech was asked for since the alarm last went
  wrong, and whether the volume was already very low when Get Attention
  last started.
- `AudioSafetyMonitor` keeps it. The session's owner tells it who is about
  to use the sound, and the alarm's one status tells it of each failure,
  so no way of failing can forget to.
- Home, Settings and the tests make the policy with one initialiser, so
  these two screens agree. A new screen has to use it too.

## Commits

- `d1d9320` Let a newer sound problem lead an old alarm warning: the
  rule, its tests, docs/DECISIONS.md, docs/HANDOFF.md (*Known gaps*), the
  work file and the website's accessibility page.
- `ed1acf6` This record.
- `f212200` Compare low volume with the start of Get Attention, not with
  any fall: what the reviews of the first version found. They were by
  Codex on GitHub and on the owner's Mac, by Greptile and cubic, and by
  four separate readings of the change, each checked by a second reader
  told to refute it. Two more readings checked the answers.
  - An outside speaker that drops out and comes back read as a fall in
    volume, so "Volume low" hid "Alert stopped" from the very person the
    volume rule protects. The first version noticed falls; this one
    compares with the volume when Get Attention started. The same change
    settles a fall iOS had not reported yet when Get Attention was chosen
    (Codex on the Mac), which used to count as newer than the alarm.
  - Two sentences were untrue. The website and docs/HANDOFF.md said a
    message problem shows once Get Attention sounds again. "Sounding"
    takes the line until Stop.
  - One case had dropped out of the known limits: a phrase already being
    spoken when the alarm goes wrong, cut off later.
  - Tests that were missing: the order of several newer problems, a voice
    sample counting as speaking, and an alarm that stops because of a
    player error or without a word.
  - The "Audio safety" row of docs/ACCESSIBILITY.md (Greptile).
- The commit that adds this line: that last known limit is still open for
  the owner, with why it was left (docs/DECISIONS.md). `f212200` had
  written it down as accepted, which only the owner can decide (Codex and
  cubic on GitHub). The findings above moved under their commit (cubic).

## Verified

In the cloud, with Swift 6.4.2 on Linux, the project's language settings
and small stand-ins for Apple's audio types:

- **The new tests failed first.** Against the old rule, 6 of the first 9
  tests in `AlarmWarningOrderTests` failed. The other three hold what must
  stay true: speaking never clears the alarm's warning, one call that
  stops both names the alarm, and a volume that was already low never
  hides it. The two tests for what the reviews found about volume failed
  against the first version.
- **175 tests passed with the change:** the new suite (14 tests) and the
  speech, alarm, session, monitor and policy suites, without the few that
  need the app's own launch code or sound file.
- **Nineteen deliberate mistakes were each caught** by at least one test,
  among them speech always first, the alarm always first, any low volume
  counting, low volume never counting, two newer problems changing places,
  each way an alarm can go wrong not noticed, speech or a voice sample not
  noticed, the volume read too early, and a low volume remembered past the
  next Get Attention.

These Python checks passed too: `test-docs`, `test-privacy`,
`test-forbidden-code`, `test-runner`, `test-site`, `test-select-xcode`,
`test-copilot-review` and `test-hooks`. In `test-agent-bridge` one test
of 297 fails here, on `main` too: it checks that a file is read-only, and
this cloud machine runs as root, which can write to any file. CI decides.

## Not verified

- **The app itself was not built or run here.** GitHub CI is the first
  build with Apple's frameworks.
- **The line on a screen in these states.** No UI test cuts off an alarm
  or a phrase, because the simulator cannot be made to by a test here. The
  line draws whichever problem the policy names, as before.
- **A real call, Siri or lost headphones** on a device, for this as for
  the alarm's other warnings (docs/HANDOFF.md, "Checks that need a real
  device").

## Follow-ups

- "Message not saved", "Message not restored" and "Message full" still
  wait behind an alarm's warning that nobody acts on (docs/HANDOFF.md,
  *Known gaps*). *(the next typing thread)*
- A phrase already being spoken when the alarm goes wrong, and cut off
  later, still shows only the alarm's warning (docs/DECISIONS.md, "Get
  Attention and Stop on Home"). *(owner)*
