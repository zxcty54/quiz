# Widget content fix — the 66 factory-built subtopics

Repairs the `confusion_busters` / `trap_to_truth` content for economy (30),
geography (24) and polity chapters 5–8 (12) on `zxcty54/content_base`, branch
`arena/519611be-content-base`. Those 66 subtopics were rendered by a 3 KB
`*_finish_factory.py` that pushed every unit through a single template.

**This package cannot be pushed by the agent** — the GitHub token here is scoped
to `zxcty54/quiz` only, and writes to `content_base` return HTTP 403 ("Resource
not accessible by integration"). So the fix is delivered here for you to apply.

Status: **ready to apply.** Verified against the branch tip `06201fd530`.

## What was wrong (measured over all 412 emitted files, not sampled)

| Symptom | Before |
|---|---|
| MCQs whose stem was one of two template forms | **1,323 / 4,120** (economy 600/600, geography 480/480, polity 242/520) |
| Distinct option strings per file ÷ option slots | economy **0.12**, geography **0.12**, polity 0.50 |
| `core_points[].heading` left as the placeholder `"<term> and the connected idea"` | **270 / 856** |
| `core_points[].body` ending in the same two boilerplate sentences | **270 / 856** |
| CB `quick_anchor` duplicated verbatim into `exception_alerts[0]` | **66 / 206** |
| CB `quick_anchor` duplicated verbatim into TTT `truth_theory.why_students_fail` | **66 / 206** |
| One alert line copy-pasted into every file of a subject | **3** (all 30 economy, all 24 geography) |

The worst case was a file whose 20 questions drew all 80 option slots from just
10 distinct strings, so a student who read the first question had already seen
every option for the remaining nineteen.

Root cause is the renderer, not the source data: `tools/sprint_build_v2/` holds
100–400 KB hand-authored builders for biology, chemistry, physics and history,
while economy and geography had **159-byte stubs** that only called a generic
factory. Polity has both, which is exactly why it came out half clean (12/26).

```python
# the entire old build_economy_cb_1.py
from economy_finish_factory import make_cb as _make
def build_economy_cb_1():
    return _make(1)
```

The chapter data modules were never the problem — they hold 540 facts and 324
real comparison rows across the 54 economy/geography units, plus 120 facts for
polity 5–8. So this replaces the renderer rather than rewriting content by hand.

## After

| Metric | economy | geography | polity | clean reference |
|---|---|---|---|---|
| Templated stems | 600 → **0** | 480 → **0** | 242 → **2**\* | history 1, biology 0 |
| Option ratio | 0.12 → **0.72** | 0.12 → **0.72** | 0.50 → **0.77** | history 0.74, biology 0.77 |
| Placeholder headings | 150 → **0** | 120 → **0** | 0 | 0 |
| Boilerplate bodies | 150 → **0** | 120 → **0** | 0 | 0 |
| anchor == alert[0] | 30 → **0** | 24 → **0** | 12 → **0** | 0 |
| anchor == why_students_fail | 30 → **0** | 24 → **0** | 12 → **0** | 0 |

\* the 2 remaining polity stems and 1 history stem are pre-existing
hand-authored phrasings in files this package does not touch.

Unchanged and still passing: all 4,120 `p_id`s unique, all 4,120 stems unique,
`qh` Devanagari in 4,120/4,120, `oh` Devanagari in 4,055/4,120, 0 structural
errors, and `emit_completed.py`'s cross-widget uniqueness assert passes.

**`subjects.json` is byte-identical**, so ids, file paths, titles and topic tags
did not move. The 140 hand-authored subtopics (biology, chemistry, history,
physics, polity 1–4) are untouched — the commit changes exactly 132 content
files plus 4 files in `tools/sprint_build_v2/`.

## How the new generator works

`tools/sprint_build_v2/rich_factory.py` (new) replaces the three thin
`*_finish_factory.py` bodies; their public signatures are unchanged, so the
44 stub builders keep working as they are.

- **Five question families** with rotating phrasings, each written in English
  and Hindi: definition, reverse match (given the definition, name the concept),
  contrast between two concepts, a two-statement pair, and the same pair with
  one definition swapped — the last is what makes the TTT trap items real traps.
- **Distractors come from the other units of the same chapter first**, falling
  back to the rest of the subject, alternating per question so the small
  same-chapter pool is not drained into repetition. 33% of distractors are now
  same-chapter (plausible) instead of 0%. A guard rejects any candidate whose
  own concept words *or acronyms* appear in it, so an option can never also
  describe the concept being asked about — the acronym check matters because
  MSP / GDP / PDS / CACP are too short for a lowercase-word filter, which is how
  the first draft produced "keep *Minimum Support Price* and *MSP is not
  universal purchase* apart".
- **Headings are written as reader questions** ("Why Buffer stock keeps
  appearing in the paper"), bodies compose two of the unit's own facts with one
  of its real comparison rows and a rotating subject-specific closer.
- **`why_students_fail`, `exception_alerts` and `golden_rules` are built from
  the unit's own pair and rows**, so none of them repeats `quick_anchor`.

Only fact-based options are used for MCQs, because `rows` in the source data are
English-only while `oe`/`oh` must stay bilingual. Rows still feed the prose, the
CB comparison table and the TTT quick table.

## Applying it

Any one of these, from a clone of `content_base` on
`arena/519611be-content-base`:

```bash
# 1. as a commit with the full message (verified: git am applies cleanly)
git am content_base_patch_widgets/apply.patch

# 2. as working-tree changes you review first
git apply content_base_patch_widgets/apply.patch

# 3. by copying files, preserving relative paths
cp -r content_base_patch_widgets/{confusion_busters,trap_to_truth,tools} .
```

Then re-verify:

```bash
python3 content_base_patch_widgets/scripts/audit_widgets.py .
# expect: STRUCTURAL ERRORS: 0  and  VERDICT: CLEAN
```

The audit fails on the unfixed tree and passes on the fixed one, so it doubles
as a regression check. Regenerating from source instead of applying the patch
also works: `python3 tools/sprint_build_v2/emit_completed.py` is deterministic
(every choice is md5-seeded from `p_id`) and rebuilds all 412 files.

## Layout

```
content_base_patch_widgets/
├── README.md                    this file
├── apply.patch                  git am / git apply, 136 files
├── confusion_busters/**         the 66 fixed CB files
├── trap_to_truth/**             the 66 fixed TTT files
├── tools/sprint_build_v2/
│   ├── rich_factory.py          new shared generator
│   ├── economy_finish_factory.py    now delegates to it
│   ├── geography_finish_factory.py  now delegates to it
│   └── polity_finish_factory.py     now delegates to it
└── scripts/audit_widgets.py     quality + integrity audit
```

The JSON files and `tools/` mirror `content_base` paths exactly, and were
confirmed byte-identical to the tree produced by applying `apply.patch`
(136/136 files, 0 mismatches).

## Not covered here

Separate `content_base` items, reported earlier and still open:

- `confusion_busters` / `trap_to_truth` are **not merged to `main`** (0 files),
  so neither widget can go live in the app until that merge happens.
- `sectional_data.json` declares 7 BPSC sets while `sectional_mock/bpsc/cce/`
  holds 18 files — add
  `"set_numbers": [1,2,3,4,5,6,7,8,10,14,18,19,22,23,25,26,27,28]`.
- `app_config.json` → `promo_banners[0].json` points at
  `bpsc/science/Modern History/set1.json`, which does not exist in the repo;
  it should be `sectional_mock/bpsc/cce/set1.json`.
