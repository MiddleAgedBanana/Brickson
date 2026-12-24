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
  wrong, and whether the volume fell since Get Attention was last chosen.
- `AudioSafetyMonitor` keeps it. The session's owner tells it who is about
  to use the sound, and the alarm's one status tells it of each failure,
  so no way of failing can forget to.
- Home, Settings and the tests make the policy with one initialiser, so
  the screens cannot come to disagree.

## Commits

- `d1d9320` Let a newer sound problem lead an old alarm warning: the
  rule, its tests, docs/DECISIONS.md, docs/HANDOFF.md (*Known gaps*), the
  work file and the website's accessibility page.
- The commit that adds this record.

## Verified

In the cloud, with Swift 6.4.2 on Linux, the project's language settings
and small stand-ins for Apple's audio types:

- **The new tests failed first.** Against the old rule, 6 of the 9 tests
  in `AlarmWarningOrderTests` failed. The other three hold what must stay
  true: speaking never clears the alarm's warning, one call that stops
  both names the alarm, and a volume that was already low never hides it.
- **170 tests passed with the change:** the new suite and the speech,
  alarm, session, monitor and policy suites, without the few that need
  the app's own launch code or sound file.
- **Eleven deliberate mistakes were each caught** by at least one test:
  speech always first, the alarm always first, any low volume counting,
  low volume never counting, a new alarm problem not noticed, the fall
  forgotten when the alarm stops, a fall before Get Attention still
  counting, speech not noticed, every low reading taken for a fall, any
  interruption taken for a new alarm problem, and only a fresh hold on the
  session noticed.

These Python checks passed too: `test-docs`, `test-privacy`,
`test-forbidden-code`, `test-runner`, `test-site`, `test-select-xcode`
and `test-copilot-review`. `test-hooks` and `test-agent-bridge`, which
cover the agents' tools and nothing this change touches, are left to CI.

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
