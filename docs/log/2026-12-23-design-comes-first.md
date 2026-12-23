# Design comes first, and today's screens are the old look

*2026-12-23. Pull request #160 (`claude/project-thread-eklrau`). Claude,
in a cloud thread, on the owner's decision of 2026-12-23.*

## What changed and why

Nobody using Brickson notices anything: only documents changed.

For people and agents working on it, the order of work did. The owner
decided that the design phase is the whole queue, and that the new design
starts from the ground up, taking nothing from the earlier ones. Until
now no document said that today's screens are not what Brickson should
look like, so work kept polishing them. The documents an agent meets
first now say so: "the old look, not the target: do not extend them, do
not copy them".

- `docs/DECISIONS.md` gains "Design comes first": the owner's decision,
  what counts as the old look, what carries over into the new design, and
  what work goes on meanwhile.
- `AGENTS.md` says it in one short paragraph after what Brickson is, so
  every agent reads it early. The file was 56 bytes under its limit, so
  words went from the introduction and two other lines. No rule went.
  The link to OpenAI's page about the 32 KiB limit is still in
  docs/DECISIONS.md, "AGENTS.md puts first what Codex reads".
- `docs/HANDOFF.md` says it where it describes today's app and where it
  tells agents what to do next.
- `docs/ROADMAP.md` puts the design phase before Wave 3, and marks R0
  item 9's drawings as the old look.
- `docs/DESIGN.md` and `docs/work/design-screens.md`, the old design's
  reference and its specification, open with the same words.
- `docs/DECISIONS-INDEX.md` gains the decision's line. To keep it under
  its limit, with room for the two open pull requests that lengthen it,
  "Personal Voice permission is asked at launch, for now" and
  "Dependencies" moved to the archive index. They are two of the three
  decisions with the earliest date, 2026-10-10. The third, "Tests",
  stayed because pull requests #158 and #159 both edit its line.

## What the reviews changed

Codex, cubic and the project's own verifier read the first commit.

- The decision let go of "Concentric corners" and an open-ended "and the
  like". It now names the six decisions that stop at the new design, all
  defaults about where today's controls sit or what they are drawn with,
  and says every other one holds, with only today's corner size and
  colours open. Merging accepts that list.
- What carries over is now everything in `AGENTS.md`, where the first
  version named only some of its sections.
- Older instructions that still sent an agent to draw or build a screen
  now say they are paused or history: `docs/HANDOFF.md`'s next steps,
  `docs/ROADMAP.md`'s step zero, Wave 3, Q15 and Q18, `docs/SDLC.md`'s
  design stage, `docs/DESIGN.md`, the plan in
  `docs/work/design-screens.md`, and the purpose of the design review
  sheet in `docs/DECISIONS.md`.
- `AGENTS.md`'s example of running one test says "keep the ()" again: the
  rule itself sits past the part Antigravity reads.

## Commits

- `c3de6ba`: the decision, the notes in the documents above, and this
  record.
- The commit that adds this line: the reviews' findings (*What the
  reviews changed*).

## Verified

- In this cloud session: every Python check `AGENTS.md` lists for any
  machine passed, except one test of `scripts/test-agent-bridge.py`
  (`test_a_codex_job_runs_a_clean_copy_of_the_guard`). It checks that a
  file cannot be written, and this session runs as root, which can write
  any file. It fails here on `main` too; CI runs it as an ordinary user.
- The privacy check on this branch's commits, with `--no-list` because
  there is no private list here. That does not count as a pass of the
  private words.
- `git merge-tree` of this branch with #158 finds no conflict. With #159
  it finds the one place in `docs/HANDOFF.md` where #159 already
  conflicts with `main`, and nothing from this change.

## Not verified

- No app code changed, so nothing was built or run. CI had not finished
  on `c3de6ba` when this was written; the pull request shows its result.
- Whether a reviewer or an agent that reads only the first part of
  `AGENTS.md` acts on the new paragraph.

## Follow-ups

- The owner chooses the new design from pictures. The agent that builds
  it then replaces `docs/DESIGN.md`, marks the decisions about today's
  look as superseded, and plans `docs/ROADMAP.md` again.
- `docs/HANDOFF.md`'s first paragraph, *State*, still opens with the work
  merged in December: #159 is editing those lines, so this change leaves
  them alone. The pull request that next edits it adds the design phase.
