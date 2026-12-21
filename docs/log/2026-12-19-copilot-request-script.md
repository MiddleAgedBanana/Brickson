# Every agent can ask for Copilot's review, once

*2026-12-19. Pull request #153 (`claude/project-thread-ybp9f2`). A Claude
Code cloud thread, at the owner's direction.*

## What changed and why

The rule since 2026-11-08 is one Copilot review on each pull request
that changes code, asked for right after it opens, and none on a pull
request that changes only documents (docs/DECISIONS.md, "Code review").
The only allowed way to ask was the GitHub tool
`request_copilot_review`, and the guard refused every other. Cloud
threads and Codex do not have that tool, so five code pull requests
(#139, #143, #144, #145, #147) never got the request, while the ones
opened where the tool existed (#137, #140, #142, #146, #148) did. #144's
was made by hand on 2026-12-19. The owner's direction that day:
"there's no reason not to ask, even if i did cancel, the worst possible
thing would be it saying it has no credits... but not requesting it
all, actually has negative consequnces with no positive upside." The
ruleset's automatic Copilot review stays off on purpose, so the
reviews stay staggered and an agent asks at the right moment.

Now every agent asks with one script, `python3
scripts/request-copilot-review.py <number>`, which runs wherever `gh`
is signed in (a cloud thread, the owner's Mac, Codex, Antigravity), and
a missed request is caught before a pull request is called ready.

Decisions, each with its reason (recorded in docs/DECISIONS.md, "Code
review", 2026-12-19):

1. **One door, a script, through GitHub's own endpoint.** The script asks
   with `POST /repos/{owner}/{repo}/pulls/{number}/copilot-code-review`
   ([GitHub's REST documentation](https://docs.github.com/en/rest/pulls/copilot-code-review)),
   through `gh api`, which every agent here can run. Chosen over the
   GitHub tool (missing in cloud threads and Codex, which is how the
   five were missed) and over adding Copilot as a reviewer through
   `requested_reviewers` (what the tool does underneath): the endpoint
   answers at once with a reason when GitHub will not start the review
   (no credits left, say), and with 409 when one is already pending.
2. **The script decides "changes code" from the pull request's file
   list**, so no agent judges it differently: a pull request whose every
   changed file (and every renamed file's old name) is a `.md` file or
   sits under `docs/` gets no request; anything else is code. When
   GitHub lists fewer files than the pull request changed, it counts as
   code. This matches every past documents-only pull request (#127,
   #141, #150, #151).
3. **"Once" is held by GitHub's record, not a clone's.** Before asking,
   the script reads the pull request's timeline: a Copilot review
   request or a Copilot review already there means none is owed. Every
   session, in every clone and on every machine, reads the same record.
   The timeline and the comments are read to their end (up to 30,000
   entries each, past the 3,000 GitHub allows a file list); a longer
   history asks nothing, since it cannot show that no request was made
   (Codex's review of this pull request found the first version stopped
   at 3,000 and could ask twice).
   The guard's record in a clone's Git folder
   (`brickson-copilot-reviews.json`) only knew that clone's requests, so
   it goes, with its hook after the tool.
4. **A request GitHub declines is recorded on the pull request.** When
   GitHub answers 422 with a reason (no credits left, not eligible) or
   403 `ACTOR_FLAGGED`, the script leaves one comment saying so, with a
   hidden marker, and the pull request goes on without Copilot: never
   asked again. Anyone can comment on a public pull request, so only
   that comment word for word, left by the owner or someone the
   repository lets write (GitHub's `author_association`), counts; a
   quote of it, a bot or a passer-by does not (Copilot's review of this
   pull request found the first version trusted any person's comment
   holding the marker). If the comment cannot be left, the next run asks
   once more, which a decline makes free, and records the answer; the
   first version told the agent to write it in the pull request, which
   the script never reads (also Copilot's finding). A 429, a token
   without the right, or any other refusal spends nothing and records
   nothing, so the script can be run again. An answer that never came
   back, or GitHub's own failure (5xx), may hide a request or a record
   GitHub took, so the script says it is not known, never "nothing was
   requested", and the next run reads the history first (CodeRabbit's
   second review). The 2026-11-26 rule "none is asked for until the next month"
   ends: by the owner's direction every code pull request is asked, and
   a decline costs nothing.
5. **A miss is caught.** `--check <number>` asks nothing and exits 1
   when a request is still owed, and 4 when GitHub cannot be read, so a
   read failure is reported as not verified, never as a miss (Copilot's
   finding on this pull request). The verifier
   (`.claude/agents/verifier.md`) runs it before any pull request is
   called ready, and the pull request template has a line for it.
6. **The guard keeps the one door.** It now refuses the GitHub tool
   `request_copilot_review` (it skips the script's checks), and `gh` or
   `curl` sent straight to the endpoint, as it already refused adding
   Copilot as a reviewer. `.claude/settings.json` denies the tool too.
7. **A new suite, `scripts/test-copilot-review.py`,** runs in CI's
   "Script checks" through `scripts/test.sh checks`.

## Commits

- `de876a0`: the script and its tests, the guard and its settings and
  tests, the runner's checks, the verifier, the pull request template
  and the documents, with this record.
- `28b8df8`: the script reads a pull request's whole history before it
  concludes Copilot was never asked, and asks nothing on a history it
  cannot read whole.
- `36e848f`: `main` merged in, with the handoff's new lines.
- `f7be8cc`: the script trusts only its own decline record from someone
  who can write, asks again when that record could not be left, and
  `--check` tells a read failure from a missed request.
- `200ff98`: every call goes to github.com whatever `GH_HOST` says, the
  decline is still reported when its record cannot even be sent, and
  every command form names `python3`, as the script is not executable.
- `3cf2898`: this record's request command names `python3` too.
- `a69d5a7`: an answer that never came back, or GitHub's own failure, is
  reported as not known rather than as nothing requested or a record
  not left, and docs/SDLC.md says the script refuses a repeat only once
  GitHub shows Copilot was asked or declined.
- `c0905e2`: names each commit above by its hash, adds CI's result for
  `a69d5a7`, and records in docs/DECISIONS.md why two runs at the same
  moment are not locked against each other.
- `30636f3`, after the verifier: the suite's program tests run the
  script on a terminal of its own, so the test that `gh` never gets one
  can fail in CI too; docs/HANDOFF.md names the new suite among what
  `scripts/test.sh checks` runs; and the CI result below names every
  job.
- `11b8ff3`: `main` merged in after the backup recovery pull request;
  the decision index keeps `main`'s lines, with those it moved to the
  archive index, and this branch's "Code review" line.
- `b6f2a78`: names the two commits above by their hashes and adds CI's
  result for `30636f3`.
- `bb71fe0`: `main` merged in after the fix for its failing tests
  (docs/log/2026-12-20-idle-reset-and-launch-crashes.md); no conflict.
- The commit that adds this line: names the two commits above by their
  hashes and adds CI's result for `b6f2a78`.

## Verified

In a Claude Code cloud session on Linux, which cannot build Swift (the
app's code is untouched):

- `python3 scripts/test-copilot-review.py`: 20 tests pass. Each of
  twenty-two changes to the script was tried and made a test fail:
  treating a `docs/` folder deeper in the tree as documents, matching any name
  with "copilot" in it, skipping the timeline, trusting a file list cut
  short, trusting a bot's comment with the marker, asking on a closed
  pull request, taking a 403 without `ACTOR_FLAGGED` as a decline,
  reading only a renamed file's new name, asking on a timeline cut
  short, asking on a comment list cut short, stopping the history at
  the file list's 3,000, trusting a commenter who cannot write, trusting
  the marker without the whole record, refusing a record with Windows
  line endings, `--check` giving a read failure the exit of a missed
  request, leaving the host to `GH_HOST`, reporting a decline as
  nothing requested when the call that records it fails, taking
  GitHub's own failure (5xx) as a refusal, letting a lost answer to the
  request read as "Nothing was requested", calling a lost answer to the
  record a failure, exiting 0 when the request's outcome is not
  known, and letting `gh` inherit the script's terminal. The suite's
  stand-in for `gh` also ran from a folder whose path has a space.
- `python3 scripts/test-hooks.py`, `test-docs.py`, `test-privacy.py`,
  `test-forbidden-code.py`, `test-runner.py`, `test-site.py` and
  `test-select-xcode.py` pass. `test-agent-bridge.py` passes but for one
  check: `test_a_codex_job_runs_a_clean_copy_of_the_guard` asserts the
  guard's copy is read-only with `os.access`, which says writable to
  root, and this cloud session runs as root. CI's "Script checks" runs
  the suite as an ordinary user.
- The guard, run by hand: `python3 scripts/request-copilot-review.py 12`
  and `--check 12` pass through; `gh api -X POST
  .../pulls/12/copilot-code-review` is refused with the message naming
  the script.
- The script itself, on this pull request, from this cloud session:
  `python3 scripts/request-copilot-review.py 153` got 201 from GitHub,
  the pull request's timeline then showed Copilot's review requested,
  and a second run and `--check 153` both said none is owed.
- CI on `a69d5a7` passed every job: "Privacy check", "Script checks"
  (this suite and the others, with the Mac runner's `python3`), "Unit
  tests", all six UI test parts and the "UI tests" gate, CodeQL,
  "Dependency review" and "Verify lockfile". The iPad part whose simulator timed out launching the app
  on `200ff98` passed; this change touches no app or test code.
- CI on `30636f3` passed every job but "UI tests on iPad, part 1 of
  3": the app crashed about 9 s after a launch in
  `SettingsTests.testSettingsOpensOnTheWayBackAndFamilySetup`, before
  Settings appeared, with `EXC_BAD_ACCESS (SIGSEGV)` at address 0 while
  XCTest loaded its automation support library through UIAccessibility.
  Brickson's only frames were the app's entry point under SwiftUI's
  scene setup, like the launch crash in
  docs/log/2026-12-08-remove-sonarqube-and-graphify.md; the same test
  passed on `a69d5a7` and `c0905e2`. The owner allowed one re-run of
  that job before `main` moved.
- CI on `b6f2a78` passed every job but "UI tests on iPhone, part 1 of
  3", where Settings' idle reset fired during
  `HomeSizesTests.testHomeIsLargestUntilAnsweredAndTouchsOnceTouchIsChosen`
  on a loaded runner. That failure and the iPad launch crash above are
  `main`'s, recorded in
  docs/log/2026-12-20-idle-reset-and-launch-crashes.md, which fixes the
  first and lists the second among the known gaps; nothing was re-run,
  and this branch waited for that fix.

## Not verified

- The script on the owner's Mac, from Codex or from Antigravity: each
  needs only `gh` signed in there (the Mac already runs `gh
  actions-lock`), but none ran it for this change.
- What GitHub's endpoint answers when the month's credits have run out:
  its documentation gives a 422 with a reason, and the script's test
  uses a made-up one; the real reason's name is not known until it
  happens.
- The git-ignored hooks that hold Codex and Antigravity to what the
  guard refuses on the owner's Mac (docs/HANDOFF.md): whether they now
  refuse Copilot's review endpoint as the guard does was not run.

## Follow-ups

- The owner pulls `main` on the Mac after the merge, so the guard there
  refuses `request_copilot_review` (AGENTS.md, *Guardrails for
  agents*). Owner.
- A `.git/brickson-copilot-reviews.json` in the Mac clone, if one is
  there, is no longer read and can be deleted. Owner, optional.
