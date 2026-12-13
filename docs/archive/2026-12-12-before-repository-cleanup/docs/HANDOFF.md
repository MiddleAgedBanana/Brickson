# Handoff excerpts before repository cleanup

Saved from `331f9d7`. These excerpts are historical records.

## Lines 9 to 29

**State as of 2026-12-09: `main` is at `6e74340`, pull request #141,
which records the owner's choice to remove SonarQube Cloud and Graphify
([`log/2026-12-08-remove-sonarqube-and-graphify.md`](log/2026-12-08-remove-sonarqube-and-graphify.md)),
merged 2026-12-08, after #140, rebuilding the agent bridge and proving
it with real Codex and agy jobs
([`log/2026-12-07-bridge-every-time.md`](log/2026-12-07-bridge-every-time.md)),
and #139, following held-look chains through setup's later steps
([`log/2026-12-07-later-setup-steps.md`](log/2026-12-07-later-setup-steps.md)),
both the same day, and #138, Dependabot's update of the dependency review
action, on 2026-12-02.** Before those, #135 (the design review sheet's
README), #134 (`docs/DECISIONS-INDEX.md`, one line per decision), #133
(Settings resets only after use), #120, #132, #115 and #136 (when agents
ask each reviewer,
[`log/2026-11-26-reviewer-rules.md`](log/2026-11-26-reviewer-rules.md))
merged between 2026-11-23 and 2026-11-28, after #109 (the agent
bridge), #122 to #124 and #127 to #131 from 2026-11-20. Open pull
requests: #137, which marks the word being spoken in Home's message,
and #142, which closes the gaps #140 left in how the bridge stops a job
([`log/2026-12-08-bridge-stops.md`](log/2026-12-08-bridge-stops.md)).
Device checks wait for the Team ID (*Next steps, in order*, step 4).


## Lines 1134 to 1137

- English only. `scripts/test.sh unit` brings the String Catalog up to
  date (xcodebuild alone does not), and CI fails when the committed one
  is stale. The voice sample sentence in `SpeechService` is not in it
  yet (Voice Settings no longer shows `SpeechRateSteps`' rate names). *(Test seams and CI evidence)*

## Lines 1412 to 1425

8. Optional since 2026-11-12, when `AGENTS.md` was cut to fit within
   the 32 KiB Codex reads by default (docs/DECISIONS.md, "AGENTS.md puts
   first what Codex reads"); done on your Mac on 2026-11-04, and it only
   adds room. For another Mac, in
   Terminal, run this one line; it adds the setting at the top of
   Codex's settings file, creating the file if needed, and changes
   nothing if a line of the file already sets it, however the name is
   written (a line starting with `#` is a comment and sets nothing):
   `f=~/.codex/config.toml; mkdir -p ~/.codex; touch "$f"; command grep -Eq "^[[:space:]]*(\"project_doc_max_bytes\"|'project_doc_max_bytes'|project_doc_max_bytes)[[:space:]]*=" "$f" || { printf 'project_doc_max_bytes = 131072\n' | cat - "$f" > "$f.new" && command mv "$f.new" "$f"; }`
   Success: `command grep -n project_doc_max_bytes ~/.codex/config.toml`
   prints a line reading `1:project_doc_max_bytes = 131072` (if your
   file already set it, it prints your own line instead; any number
   larger than the file, under 32,768 bytes today, works). Codex reads
   it when a new session starts.

## Lines 1616 to 1620

The agent bridge's next pull request takes the guard that Codex's hook
and `status` run from a clean copy no job can write to, and refuses a
Codex job that changes the guard's code, the owner's choice of
2026-12-08 ([`log/2026-12-08-bridge-stops.md`](log/2026-12-08-bridge-stops.md),
*Follow-ups*).

## Lines 1853 to 1879

- Codex reviews every push to a pull request; Copilot reviews a pull
  request that changes code once, when the agent asks right after
  opening it, its local Codex review answered (since 2026-11-08; AI
  Scan is off since that day; Copilot has no credits until
  2026-12-01);
  Greptile reviews once, when a pull request opens; cubic reviews when
  one opens and after each push, and is asked with
  `@cubic-dev-ai review this PR` only if it has not reviewed; CodeRabbit
  reviews when a comment asks, `@coderabbitai review`, at most once an
  hour, asked once after a round's last push. Since
  2026-11-07 each one's settings are in the repository
  (`.coderabbit.yaml`, `cubic.yaml`, `.greptile/`), with every feature
  that writes code and has a setting turned off, and AGENTS.md's rule
  holds the rest (docs/DECISIONS.md, *Code review*).
  One more of the owner's reviewers never approves and no agent asks
  it: Gitar comments by itself (its auto-apply off; its trial ends
  about 2026-11-29, then summaries only; docs/DECISIONS.md, *Code
  review*, 2026-11-19 and 2026-11-26). The owner chose to remove
  Graphify and SonarQube Cloud on 2026-12-08; until their apps are gone,
  each conversation either opens on a pull request is checked against
  the code like any finding and, unless it shows a real defect,
  resolved with one line naming docs/DECISIONS.md, *SonarQube Cloud and
  Graphify removed*.
  None reviews Dependabot's pull requests by itself. The AI credits
  Copilot's reviews use show only in Settings → Billing → AI usage;
  the owner budgets 35 to 50 reviews a month (docs/DECISIONS.md,
  *Code review*).

## Lines 1880 to 1887

- The [website](https://middleagedbanana.github.io/Brickson/), its
  [privacy policy](https://middleagedbanana.github.io/Brickson/privacy/)
  (Effective October 24, 2026, since typing came to Home; the page since PR #40) and its
  [accessibility page](https://middleagedbanana.github.io/Brickson/accessibility/)
  (since PR #40; the App Store's Accessibility URL, updated 2026-10-27 for
  current Home, Settings and simulator checks, with Largest Text layout fixes
  and a Safari VoiceOver walk on iOS 27.0:
  [`log/2026-10-27-website-review.md`](log/2026-10-27-website-review.md)) publish after each

## Lines 2025 to 2043

  AGENTS.md was rewritten short on 2026-11-12 (owner's request, after
  agents.md, the Codex and Claude Code documentation and well-known
  guides): one file of 31,985 bytes, from 83,866, with commands,
  conventions and hard limits and no history; the whole file fits inside
  Codex's 32 KiB. Keep it that way: short, concrete rules, the reasons in
  docs/DECISIONS.md. Record: [the change](log/2026-11-12-agents-md-trim.md).
  `scripts/test.sh` runs the docs cross-reference check
  (`scripts/test-docs.py`), the guard's tests, the privacy check's tests
  (`scripts/test-privacy.py`), the agent bridge's tests and the check for
  code the app must never contain (`scripts/test-forbidden-code.py`)
  before the unit tests. That check fails the "Unit tests" job when the
  code breaks a rule of AGENTS.md a script can decide: network code, a
  device check, a package, a workflow given a write token and the rest in
  docs/DECISIONS.md, "A check for code the app must never contain"
  ([record](log/2026-11-13-forbidden-code-check.md)), and the rules of
  Apple's look a script can decide in the app that ships: glass, a
  `PrimitiveButtonStyle`, a toggle, a system alert, a picture that is not
  an SF Symbol and the rest in "Guards for Apple's look"
  ([record](log/2026-11-15-guards-for-apples-look.md)).
