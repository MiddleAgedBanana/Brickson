# The age-check laws read at the source, and a gaze figure put right

*2026-12-28. Pull request #167 (`claude/project-thread-smwnqu`). A Claude
project thread in the cloud. Documents only: the app, its tests and the
scripts are unchanged.*

## What changed and why

**docs/APP-STORE.md, section 6, the age-assurance laws.** The dates there
came from research and "were not checked twice". Each law's own text and
Apple's pages were read on 2026-12-28:

- **Right already:** Texas applies to new Texas Apple Accounts; California
  starts on 2027-01-01; Utah's and Louisiana's developer duties start in
  2027, now with their days (May 6 and July 1).
- **Missing:** Alabama (2027-01-01, with enforcement put off), Colorado
  (2028-07-01), the moment each law names for the request, California's rule
  against a request that no law requires, Apple's own way to ask only where a
  law requires it, and that the Texas law applies while an appeal runs.
- **Too broad:** "no exemption for apps without accounts or purchases".
  Nothing found in five of the laws leaves such an app out, but Colorado
  leaves out an app that does not process its users' personal data.
- **Too strong:** "App Review does not check this". Apple's words are that
  there are no changes to the App Review process, so the section now says
  that.
- **Not true:** "This is listed in the roadmap's decision register". There
  is no such list, and the question was nowhere in docs/ROADMAP.md. It is
  now among the owner questions of *The quality bar*, Q24, which a release
  waits for.
- **What 2027-01-01 brings** is said outright: two laws start, and nothing is
  due from Brickson that day, because no build has been released.

**The launch question is written down as open, not decided.** The section
proposed a check opened from Settings, never at first launch. Five of the six
laws name a moment, download or first launch: California's words are
"downloaded onto, and launched from", and Colorado's "initially launched".
Which way to go changes how the app behaves, so the section lists
what each source says, what nobody has found out yet and what only a lawyer
can say. Two things hold whatever the answer: nothing covers or delays speech
(AGENTS.md, invariants 2 and 10), and docs/DECISIONS.md, "First launch opens
Home; setup lives in Settings", stands unless it is changed.

**The gaze figure in the 2026-10-15 research**
([`als-aac-research.md`](../recon/2026-10-15/als-aac-research.md), section 6)
said that 4 degrees at 45 cm is "119 pt at 163 ppi". The working:

| | Full-size iPad, 132 points per inch | iPad mini, 163 points per inch |
|---|---|---|
| 4 degrees at 450 mm: 2 × 450 × tan 2° = 31.4 mm = 1.237 in | **163 pt** | **202 pt** |
| 3 degrees: 23.6 mm | 122 pt | 151 pt |
| 110 pt | 2.7 degrees | 2.2 degrees |
| 88 pt | 2.2 degrees | 1.7 degrees |
| 119 pt | 2.9 degrees | 2.4 degrees |

119 is what 96 points per inch would give. The two conclusions drawn from it,
that 110 points is consistent with 4 degrees and that 88 points is about 3,
are wrong too. The same sweep's layout blueprint
([`layout-blueprint.md`](../recon/2026-10-15/layout-blueprint.md)) already had
163. One clause of the sweep's [README](../recon/2026-10-15/README.md) blamed
the old mistake on an iPad mini's density, which gives 202. Each sweep is
"kept as it was written" ([`docs/recon/README.md`](../recon/README.md)), so
both reports stay as they were and the corrections stand beside their names in
that index, where the folding-phone note's correction of 2026-12-22 already is.
**No size in the app came from 119:** its floors and the reasons for them
are in docs/DECISIONS.md, "Sizes that follow how the screen is reached", and
the rest board's 206 points is 4 degrees at 46 cm, worked out at 163 points
per inch.

## Commits

- 00ab02d: the corrections, the open question, its place in docs/ROADMAP.md
  and this record.
- 058fdda: what the second reader found (Texas in court, Apple's
  own way to ask only where required, the laws that name a moment, and four
  slips in this record and the Illinois line).
- 9f1f850: what Greptile, CodeRabbit and cubic found.
  The question and the later re-reading of the sources are now in
  docs/HANDOFF.md, *Next steps, in order*; Q24 points at every open part of
  the question, and its step in docs/DEVICE-CHECKS.md names what a thread
  brings the owner. The first commit had corrected the two research reports
  themselves; they are back as they were written, with the corrections in the
  research index.
- The commit that adds this line: the research index had called 163 points the
  sweep's gaze floor; it is the preferred size (CodeRabbit and cubic).

## Verified

- In a cloud session on Linux, which cannot build the app: eight of the nine
  Python checks AGENTS.md lists for any machine passed. The ninth,
  `test-agent-bridge.py`, failed three cases of one test of its 297
  (`test_a_codex_job_runs_a_clean_copy_of_the_guard`), which fails on any
  machine that runs as root, as this one does
  ([2026-12-24](2026-12-24-bridge-test-timing.md), *Not verified*). This
  change touches no script, and GitHub's run decides.
- `python3 scripts/privacy-check.py --outgoing --no-list` found nothing.
  There was no private list there, so the words only that list holds were not
  checked.
- Read on 2026-12-28: Texas SB 2420 (enrolled), California AB 1856 (Chapter
  184 of 2026), Alabama HB161 (enrolled) with the joint motion and the order
  in case 2:26-cv-00897, Utah Code 13-76-202 and HB 498, Louisiana R.S.
  51:1771, 51:1773 and 51:1774, Colorado SB26-051 (the final act, with the
  scanned signed copy's pages on what is covered, on the request and on the
  start date compared),
  Illinois HB 5511 (enrolled, and its status page), the appeals court's order
  on Texas in case 25-51073 and the Supreme Court's docket 25A1390, and
  Apple's age assurance page, its news of 2026-06-03 and its pages on the
  Declared Age Range API and on testing in the sandbox. The quotations were
  compared with those texts.
- The arithmetic in the table was run in a script.
- A second reader (the report-only verifier) checked every date, quotation
  and figure against the sources before the first push. What it found is
  corrected here.

- GitHub's runs, on commits that change no app code. On 058fdda the unit tests
  and five of the six UI test parts passed, and iPad part 2 never got a
  machine. On 9f1f850 iPhone part 2 failed one of its 19 tests, the first,
  `KeyboardProbeTests/testPortraitAtDefaultTextSize`, with "Timed out while
  launching application via Xcode", while the simulator started its wallpaper
  and widget processes (`simulator-load-iphone-part2.txt`, 21:49 to 21:52
  UTC); the same part had passed on 058fdda, and the unit tests and the other
  five parts passed on 9f1f850. The last push runs every part
  again, and its result is in the pull request.

## Not verified

- This is a reading of the laws by someone who is not a lawyer. Whether any
  of them covers Brickson is not settled.
- What a person sees when an app asks for the age of a new California
  account. The Apple pages read do not say, and it has not been tried in the
  sandbox.
- Other court cases. One web search found no challenge to California's or
  Louisiana's law, which does not prove there is none. A challenge to Utah's
  was [filed in February 2026](https://ccianet.org/news/2026/02/ccia-challenges-unconstitutional-app-store-law-in-utah/)
  and [dropped in April](https://www.alstonprivacy.com/challenge-to-utahs-app-store-accountability-act-voluntarily-dismissed-following-statutory-amendments/),
  after the state changed the law. How the Texas appeal ends is not known, and
  whether a petition was filed against Colorado's act was not checked.
- Other countries. Apple's page also names Brazil, Indonesia and the United
  Arab Emirates, and other states may have laws not found here.

## Follow-ups

- Before 1.0 is offered in the US: a lawyer's view on the questions at the
  end of section 6's age-law text. *(Owner.)*
- What a new California account sees when an app asks, in Apple's sandbox,
  once the app can be signed. *(The Settings and first run thread, before it
  designs anything.)*
- Read section 6's sources again before 1.0 is submitted: Alabama's rules,
  Apple's page and the court cases will have moved. *(Whoever prepares the
  submission.)*
