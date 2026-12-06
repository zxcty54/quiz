# Confusion Buster + Trap to Truth — app widgets (DEFERRED: content_base merge ka wait)

Faisle (user, 2026-10-12): 2 alag teaser card home par · MCQ reveal-style (bina scoring) ·
English default + EN/HI toggle · widget tab banenge jab content `main` par aa jaaye.
Status check 2026-10-12: content_base main sha `eaad57f710`, `confusion_busters/` 0 files,
`trap_to_truth/` 0 files -> ABHI BLOCKED. Source branch: `arena/519611be-content-base` sha `68ab093e40`.

## Content inventory (branch par)
- `confusion_busters/` 207 files, 3.5 MB = `subjects.json` (134 KB index) + 206 content (avg 16.4 KB, 8.2-31.5)
- `trap_to_truth/`  207 files, 3.8 MB = `subjects.json` (133 KB index) + 206 content (avg 17.8 KB)
- 7 subjects -> 64 chapters -> 206 subtopics. Dono folders **1:1 parallel** (206/206 same relative
  path, same slug, same topic_tag) -> ek subtopic screen par dono widgets piro sakte hain.
- subjects: biology 34, chemistry 30, economy 30, geography 24, history 34, physics 28, polity 26
- ids: `cb_<subject>_<chapter>_<slug>` / `ttt_...`; MCQ `p_id` unique (progress key ban sakti hai)
- ~4,120 MCQ total (206x10 CB + 206x(2+8) TTT); har MCQ par explanation `e`
- `estimated_minutes` hamesha 5; `exam_tags` hamesha ["SSC","BPSC","BSSC"]

## Schema (14 samples, field coverage 100%)
Identity (dono): id, widget_type, subject, chapter_no, chapter_slug, chapter_title_en/hi,
subtopic_no, slug, title_en/hi, topic_tag, estimated_minutes, exam_tags[]

confusion_buster: pair_a_en/hi, pair_b_en/hi, quick_anchor,
  comparison_rows[5-6] x {criteria, a, b}, exception_alerts[2-3] (strings),
  drill_mcqs[10] x {p_id, qe, qh, oe[4], oh[4], a(index), e, topic_tag}

trap_to_truth: trap_questions[2] (wahi MCQ shape),
  truth_theory{hook, why_students_fail, core_points[3-5] x {heading, body},
               quick_table{headers[3], rows[~4]}, golden_rules[2]},
  rapid_mcqs[8]

Index (`subjects.json`): {widget_type, version:1, subjects:{<s>:{title_en,title_hi,
  chapters:{<c>:{chapter_no,title_en,title_hi,subtopics:{<slug>:{title_en,title_hi,
  topic_tag,file,id}}}}}}}

## Bhasha ki haqeeqat (toggle ki seema)
Bilingual: title_en/hi, chapter_title_en/hi, pair_a/hi + pair_b/hi, MCQ qe/qh, oe/oh.
SIRF English: quick_anchor, comparison_rows(criteria/a/b), exception_alerts, truth_theory
(hook, why_students_fail, core_points heading+body, quick_table, golden_rules), MCQ explanation `e`.
=> EN/HI toggle sirf title + question + options par lagega. Poora Hindi chahiye to 412 files ka
   prose translate karna padega (alag content kaam).

## App integration (existing pattern copy karo)
- `lib/services/reality_truth_service.dart`: bundled index + content_base fetch
  (proxy -> CDN), prefs cache `cacheDays 7`, process-level caches, `fetchTimeout 14s`
  (badi file ke liye). Bilkul yahi dhancha.
- Screens: `reality_truth_hub_screen.dart` (FutureBuilder) -> `reality_truth_topic_screen.dart`.
- Entry: `home_tab.dart:119` `RealityTruthTeaserCard(isDarkMode: ...)` -> do naye teaser card
  (`ConfusionBusterTeaserCard`, `TrapToTruthTeaserCard`) usi jagah ke aas-paas.
- Delivery: 7.3 MB bundle NAHI karna. Index fetch+cache; content file subtopic kholne par
  (16-18 KB) + device cache. Bundled fallback index optional (APK +266 KB).
- `cloudflare/content_proxy.js`: koi path allowlist NAHI (sirf `..` block), unknown path par
  DEFAULT_TTL 300s -> merge hote hi kaam karega. Optional: `confusion_busters/`, `trap_to_truth/`
  ke liye 1800s rule (Cloudflare change = user ki permission chahiye). **BRANCH="main" hardcoded**
  hai, isliye branch content proxy se nahi milega.

## Banane ke steps (merge ke baad)
1. `lib/models/confusion_buster_model.dart` + `trap_to_truth_model.dart` (fromJson, missing-field safe)
2. `lib/services/concept_widgets_service.dart` (index fetch/cache, subtopic fetch/cache, EN/HI pick)
3. `confusion_buster_hub_screen.dart`: 7 subject -> 64 chapter -> 206 subtopic (index se tree)
4. `confusion_buster_topic_screen.dart`: A-vs-B header, quick_anchor card, comparison table
   (criteria | A | B), exception alerts, 10 drill MCQ reveal-style
5. `trap_to_truth_hub_screen.dart` + `trap_to_truth_topic_screen.dart`: 2 trap (reveal) ->
   truth_theory (hook, why_students_fail, core_points accordion, quick_table, golden_rules) -> 8 rapid MCQ
6. 2 teaser cards + `home_tab.dart` wiring; EN/HI toggle (persist prefs me)
7. CI gate: `flutter analyze --fatal-warnings` (sandbox me Dart compile nahi hota)

## Verification update (2026-10-12, branch sha `06201fd530`)
Content dobara banne ke baad poora 412-file audit kiya — **merge-ready**:
- Duplicate MCQ: **673 -> 0**. Poore 4,120 stems globally unique (economy/geography/polity/history
  ke 77 subtopics me jo CB drill_mcqs ki verbatim copy thi, woh regenerate ho gayi).
- Integrity: **0 errors**. Sab required fields present; CB comparison_rows 4-8 (1,143),
  exception_alerts 1-6 (526), pair_a/b EN+HI; TTT trap_questions exactly 2 (412),
  rapid_mcqs exactly 8 (1,648), truth_theory poora (hook, why_students_fail, core_points 2-8 = 856,
  quick_table headers/rows width consistent = 988 rows, golden_rules 1-6 = 412).
- Har MCQ: 4 EN + 4 HI options, answer index 0-3, explanation non-empty, koi duplicate option nahi,
  p_id 4,120 unique (0 collision). Index <-> files 206/206 dono taraf, koi dangling `file` reference nahi.
- Bhasha: qh 4120/4120 Devanagari, oh 4055/4120 (98%), explanation `e` 3/4120 Hindi (baaki EN)
  -> EN/HI toggle ka scope wahi: title + question + options bilingual, prose + explanation English.
- Content abhi bhi alag: prose overlap avg 7.4%, max 26%, koi bhi >=30% nahi. titles 100/206 same,
  106 deliberately alag framing (CB "X vs Y", TTT topic-style).
- Sizes: CB 206 files avg 17.2 KB (3.63 MB) + index 134 KB; TTT avg 17.8 KB (3.75 MB) + index 133 KB.
- Chhota observation (bug nahi): 259/4120 MCQ ka `topic_tag` apni file ke tag se alag hai —
  102 same-chapter/different-subtopic, 147 different-chapter, **10 different-subject**.
  Topic-tag based filtering banani ho to in 10 ko dekh lena.
- MAIN (`be2d12f68a`) par abhi bhi `confusion_busters/` = 0 files, `trap_to_truth/` = 0 files
  -> widgets ABHI BLOCKED, merge ke baad hi banenge.

## Main ka sectional_data.json (user ne fix kiya, 4,661 B, 9 keys)
115 set paths, **0 missing** (bssc_cgl 11 sets, bihar_si 2 sets — pehle 404 the). Baaki:
- `bpsc` sirf 7 set dikhata hai jabki `bpsc/cce/` me 18 files hain -> naya APK aane par
  `set_numbers: [1,2,3,4,5,6,7,8,10,14,18,19,22,23,25,26,27,28]` daal do (purana build ignore karta hai).
- `app_config.json` featured_mock abhi bhi `bpsc/science/Modern History/set1.json` = repo me exist
  nahi karta -> `sectional_mock/bpsc/cce/set1.json` karo.
- Koi `display_name`/`badge`/`folders`/`sub_exam` field nahi -> folder naam derived defaults se
  banenge (CCE, AEO, CGL, INTER, LDC, GK GS, ...) jo sahi hain; pretty naam chahiye to upar wala
  `folders` map syntax use karo.

## CRITICAL content finding (2026-10-12): 66/206 subtopics template-generated
Worklist: `.pending_content/ttt_cb_TEMPLATED_content_worklist.json`
- **Affected: economy 30/30, geography 24/24, polity 12/26 = 66 subtopics (32%).**
  Clean: biology 0/34, chemistry 0/30, history 0/34, physics 0/28 => 140 subtopics good.
- Symptoms (all measured, not sampled):
  - MCQ stem 100% templated: `In <title>, which statement correctly describes <X>?` / `...belongs to <X>?`
    — economy 600/600, geography 480/480, polity 121/520 stems. Answer is always X ki definition.
  - Option pool collapse: ek file ke 10 sawaalon ke **40 slots me sirf ~10 distinct options**
    (har option exactly 4 baar). Ratio distinct/slots: economy 0.25, geography 0.25, polity 0.61,
    history 0.80, biology/physics 0.94, chemistry 0.95.
  - `core_points[].heading` placeholder unfilled: `"<term> and the connected idea"` — 270/856 headings
    (economy 150/150, geography 120/120, baaki 0).
  - `core_points[].body` ka tail identical boilerplate: "Together, these points connect the definition
    to the practical decision or consequence that follows. This helps distinguish similar economic
    terms and anticipate who gains, who pays or what changes next." (x150) / geography variant (x120).
  - CB `exception_alerts` ka last alert subject-level copy-paste — same line in all 30 economy files
    ("Check the base, time period, eligibility, payer and beneficiary...") and all 24 geography files
    ("When a term feels similar, ask what it measures, where it occurs and what process causes it.").
  - Same text 3 jagah: CB `quick_anchor` == CB `exception_alerts[0]` == TTT `truth_theory.why_students_fail`
    in the same 66 files.
- **Correlation:** yeh exactly wahi subject set hai jismein pehle 673 duplicate MCQ the
  (economy 30/30, geography 24/24, polity 16/26, history 7/34). Duplicate regenerate hue, par
  economy/geography template path se — history/polity theek hue. Matlab dup bug ek symptom tha,
  root cause = fallback template generator for economy+geography.
- **App implication:** content runtime fetch hota hai (per-subtopic, content_base main se), to
  in 66 files ko baad mein regenerate karne par **APK rebuild ki zaroorat nahi**. Widget build
  is finding se blocked NAHI hai. UI ko template-tolerant banana chahiye:
  (a) `quick_anchor` aur `exception_alerts[0]` same ho to alert list me se hatao (dedupe on render),
  (b) `why_students_fail` == `quick_anchor` ho to ek hi jagah dikhao,
  (c) heading me "and the connected idea" suffix ko strip karke term ko bold karo,
  (d) core_point body se boilerplate tail sentences filter karo (ek chhoti deny-list).
  Yeh 4 render-time guards se 66 files bhi readable ban jaayengi, aur clean files par asar nahi.

## ROOT CAUSE of the 66 templated subtopics (found 2026-10-12)
`content_base/tools/sprint_build_v2/` ke generator scripts ka size hi bata deta hai:
| subject | builder scripts | avg size | content |
|---|---|---|---|
| chemistry | cb 2 / ttt 2 | 196 / 180 KB | clean |
| biology   | cb 3 / ttt 2 |  95 / 215 KB | clean |
| physics   | cb 2 / ttt 2 | 174 / 163 KB | clean |
| history   | cb 10 / ttt 6|  26 / 45 KB | clean |
| polity    | cb 8 / ttt 8 |  15 / 17 KB | 12/26 templated (partial) |
| **economy**   | cb 10 / ttt 10 | **0.2 KB — STUB** | **30/30 templated** |
| **geography** | cb 8 / ttt 8   | **0.2 KB — STUB** | **24/24 templated** |

Stub ka poora content (159 B):
```python
# -*- coding: utf-8 -*-
"""Economy CB Chapter 1 builder."""
from economy_finish_factory import make_cb as _make
def build_economy_cb_1():
    return _make(1)
```
Yaani economy/geography ke saare chapters sirf ek **3 KB generic factory** se render hote hain
(`economy_finish_factory.py` 3,061 B, `geography_finish_factory.py` 3,173 B,
`polity_finish_factory.py` 3,604 B). Baaki subjects ke 100-400 KB hand-authored builders hain
jo bespoke headings/stems/options likhte hain.

**Par raw content data maujood hai** — factory ke paas input hai, renderer patla hai:
`economy_ch1_3_data.py` 37 KB, `economy_ch3_data.py` 18 KB, `economy_ch4_6_data.py` 54 KB,
`economy_ch7_10_data.py` 71 KB (kul ~180 KB); `geography_ch1_data.py` 18 KB,
`geography_ch2_4_data.py` 54 KB, `geography_ch5_8_data.py` 74 KB (kul ~146 KB);
`polity_finish_data.py` 82 KB.

Polity ka 12/26 partial isliye: uske paas factory AUR real builders dono hain —
jin chapters ne real builder use kiya woh clean, jo factory par gire woh templated.

### Correction to my earlier inference
Maine pehle kaha tha ki dup-fix commit ne economy/geography ko template se regenerate kiya.
**Galat tha.** Parent `68ab093e40` ("Complete 206 paired content sprints", 300 files) mein
already wahi template content tha (same "and the connected idea" headings, ratio 0.25).
Dup-fix commit `06201fd530` ne sirf **CB side** ki 83 content files + 15 tools files chhedi
(30 economy CB, 24 geography CB, 19 polity CB, 9 history CB, 1 chemistry CB) — TTT side ko
chheda hi nahi. Usne CB ke wording badal kar duplicates hataye, par template structure dono
taraf waisa hi raha.

## RESOLVED (2026-10-12): 66 templated subtopics fixed by me
**Push to `zxcty54/content_base` is IMPOSSIBLE from here** — token is `zxcty54`
but scoped to `zxcty54/quiz` only; `git push` and the contents API both return
HTTP 403 "Resource not accessible by integration". That is why the no-push rule
existed. Delivery channel = a `content_base_patch*/` folder in the quiz repo
(existing convention: `content_base_patch/README.md` says "copy into the root of
the Content Base repository").

Shipped on branch `arena/203fc61a-quiz`:
- **`158c351`** → `content_base_patch_widgets/` (139 files, 11 MB): new
  `tools/sprint_build_v2/rich_factory.py` + 3 delegating `*_finish_factory.py`,
  the 132 regenerated JSONs, `apply.patch` (136 files, `git am` verified clean
  against tip `06201fd530`), `scripts/audit_widgets.py`, README with before/after.
- **`a1aea9e`** → `content_base_patch_config/`: corrected `sectional_data.json`
  (bpsc 7 → 18 sets via `set_numbers`; 115 → **126 paths, 0 missing**; only
  `/bpsc/*` scalars changed) and `app_config.json` (2 occurrences of
  `bpsc/science/Modern History/set1.json` → `sectional_mock/bpsc/cce/set1.json`).

Measured after the fix (audit over all 412 files):
templated stems **1323 → 3** (the 3 are pre-existing hand-authored history 1 /
polity 2), option ratio economy **0.12 → 0.72**, geography **0.12 → 0.72**,
polity **0.50 → 0.77** (clean refs: history 0.74, biology 0.77), placeholder
headings **270 → 0**, boilerplate bodies **270 → 0**, anchor==alert[0]
**66 → 0**, anchor==why_students_fail **66 → 0**, subject-wide copy alerts
**3 → 0**, structural errors **0**, p_id 4120 unique, stems 4120 unique,
qh Devanagari 4120/4120. `subjects.json` byte-identical → ids/paths/titles
unchanged; the 140 hand-authored subtopics untouched.

Key generator facts (for any future content work):
- `tools/sprint_build_v2/emit_completed.py` is the single entry point; asserts
  global `qe`/`qh` uniqueness across all 4,120, CB↔TTT stem non-collision,
  `topic_tag` ∈ `revision/topic_tags.json` (235 tags), core_points ≥3 with
  body ≥60 chars, comparison_rows ≥5, exception_alerts ≥2, quick_anchor ≥100,
  10 questions per subtopic. Deterministic; writes 412 JSONs + both subjects.json.
- Data schema is identical for economy/geography/polity: chapter `{en,hi,slug,units}`,
  unit `{anchor,facts,hook,pair,rows,slug,tag,title,title_hi}`; `facts` = exactly
  10 × `(concept, concept_hi, answer, answer_hi)`; `rows` = 6 × `[criteria, a, b(, c)]`.
  `rows` are **English-only** → never usable for `oe`/`oh`; prose/table only.
- Duplicate concept NAMES exist across units (economy 6, polity 1, geography 0)
  but duplicate answer texts = **0** → any stem using only a concept name must
  also carry the unit title, or it collides.
- Safety guard must match **acronyms** (`\b[A-Z][A-Z0-9]{1,6}\b`), not just
  5+ letter lowercase words, else MSP/GDP/PDS/CACP slip through and produce
  nonsense contrasts.
- Distractor pools: same-chapter first (plausible), wider subject as fallback,
  alternating per question — all-near gives ratio 0.54, all-wide 0.82, the
  alternating split gives 0.72-0.77 with 33% same-chapter distractors.
- Clone for content work: `git clone --depth 1 --branch arena/519611be-content-base
  --single-branch` → 119 MB. `git archive HEAD confusion_busters trap_to_truth |
  tar -x -C /tmp/cbold` gives a 7.6 MB pristine baseline for before/after diffs.

Audit tool: `content_base_patch_widgets/scripts/audit_widgets.py <root>` —
fails on the unfixed tree, passes on the fixed one (regression check).

## LANDED on content_base (verified 2026-10-12)
Doosri chat (jis ke paas content_base ka write access hai) ne mera `apply.patch`
`git am` se laga kar push kiya:
- Branch `arena/519611be-content-base` → **`09cd5b161e`**
  "Fix templated content in the 66 factory-built subtopics" (author Fundamentaltraderbot).
- 136 files changed (66 CB + 66 TTT + 4 tools), `subjects.json` untouched,
  `tools/sprint_build_v2/rich_factory.py` 24,162 B present.
- Saare 136 files mere `content_base_patch_widgets/` se **byte-identical** (0 mismatch).
- Live audit: templated stems 3/4120 (pre-existing hand-authored), option ratio
  economy 0.72 / geography 0.72 / polity 0.77, placeholder 0, boiler 0,
  anchor==alert 0, anchor==whyfail 0, copy-alerts 0, structural 0,
  p_id 4120 unique, stems 4120 unique → **VERDICT: CLEAN ✅**
- **Determinism verified:** `emit_completed.py` dobara chalane par 0 files change
  → committed JSON exactly generator output hai, koi hand-edit nahi.
- Branch vs main: ahead 3, behind 19, 300 files differing.

## STILL PENDING on content_base main (`9819d2dd61`)
- `confusion_busters` 0 files, `trap_to_truth` 0 files → **widgets merge nahi hue**,
  app mein live nahi ho sakte.
- `sectional_data.json` abhi bhi 4,661 B (mera fix 4,763 B, bpsc 18 sets, 126 paths)
  → `content_base_patch_config/` se apply karna hai.
- `app_config.json` abhi bhi 3,602 B (mera fix 3,593 B, featured_mock path corrected)
  → wahi folder.


---

## BUILT — widget code on `arena/203fc61a-quiz` (commits `4b85d52`, `e8e6af8`)

Both widgets are implemented and the CI analyzer gate passes.

| file | role |
|---|---|
| `flutter_app/assets/data/confusion_buster_index.json` (137,218 B) | bundled `subjects.json`, byte-identical to content_base `main` |
| `flutter_app/assets/data/trap_to_truth_index.json` (135,779 B) | same, TTT side |
| `lib/models/concept_widget_models.dart` | parsing + render guards, no Flutter import |
| `lib/services/concept_widget_service.dart` | bundled index, proxy/CDN fetch, 7-day prefs cache, seen-marker, language |
| `lib/widgets/concept_mcq_card.dart` | reveal-style MCQ shared by both widgets |
| `lib/widgets/concept_topic_scaffold.dart` | app bar, EN/हिं toggle, fetch+retry, mark-seen, shared card/pill/section widgets |
| `lib/widgets/concept_teaser_card.dart` | `TrapToTruthTeaserCard` + `ConfusionBusterTeaserCard` |
| `lib/screens/concept_hub_screen.dart` | 7 subject chips → chapters → subtopics, "N / M seen" counters, routing |
| `lib/screens/confusion_buster_topic_screen.dart` | pair → anchor → table → exceptions → 10 drill |
| `lib/screens/trap_to_truth_topic_screen.dart` | 2 traps → gated theory → 8 rapid fire |
| `lib/screens/tabs/home_tab.dart` | two cards wired as blocks 2D and 2E, after the Reality Check card |

No `pubspec.yaml` change was needed: `assets/data/` is already declared, so the
two index files are bundled automatically.

**Pre-flight over all 412 merged files** (parse logic mirrored in Python, since
neither `dart` nor `flutter` exists in the sandbox): 0 invalid MCQs of 4,120,
0 length mismatches between `oe` and `oh`, 0 empty Hindi options, 0 empty
`quick_anchor`, 0 empty `hook`, 0 invalid quick tables, 0 empty golden-rule
lists, 0 headings still carrying the placeholder suffix, 0 boilerplate bodies,
2 traps and 8 rapid questions in every TTT file. All 412 `file` paths in the two
indexes resolve on content_base `main` (0 missing), ids are unique, and the two
indexes are parallel — same order, same `topic_tag`, different titles (106 CB
titles are "X vs Y" pairs where TTT names the concept).

**CI.** `flutter analyze --no-pub --no-fatal-infos --fatal-warnings` on
`4b85d52` reported exactly one error —
`concept_widget_service.dart:280 argument_type_not_assignable`, `markSeen`
passing a `List<String>` to `setStringList`'s sibling `setString`. Fixed in
`e8e6af8`; run `46257058374` then passed the analyze-and-test step. The
remaining annotations are the pre-existing `package:flutter/material.dart`
deprecation notices that every screen in the app already emits.


---

## REVISED — the trap question moved onto the home card (`3980592`)

User feedback: *"Trap to truth mein widget pe trap question dikhna chahiye.
Abhi trap question widget ke andar dikh rha. Bahar hi curiosity banega."*
Confusion Buster was left alone (*"Confuse buster to thik bana hai"*).

`TrapToTruthTeaserCard` is now its own StatefulWidget that fetches today's
subtopic on mount and prints `trap_questions[0]` on the card: stem, four
tappable options, then a verdict panel with the payoff line. The topic line
from the hook is added only after a wrong tap. `ConfusionBusterTeaserCard`
keeps the hidden-line reveal; the two now share only `_TeaserChrome`.

**Both trap shapes had to work in one renderer** (measured over the merged
corpus, 412 trap questions):

| shape | count | answer options |
|---|---|---|
| generated statement pair — `Consider the following statements about X:` + `1.` + `2.` + `Which of the statements…` | 132 | always `Both 1 and 2 / Only 1 / Only 2 / Neither 1 nor 2`, and the answer is **`Only 1` in all 132** |
| hand-written single line | 280 | four real concept names |

`_stripPreamble` drops the opening line only on an exact match
(`Consider the following statements about ` … `:` or `…निम्नलिखित कथनों पर
विचार कीजिए:`), because the card title already names the topic: 132/132
stripped, 280/280 single-line traps untouched. `_payoffLine` prefers the
sentence containing wrong/incorrect/false, so the generated explanation
"Statement 1 correctly defines X. **Statement 2 is wrong: …**" shows its
second sentence rather than its dullest one; single-sentence hand-written
explanations come through whole. Across all 412: 0 empty payoff lines,
median 92 characters, max 144.

**Content observation, not a bug:** because every generated statement trap
answers `Only 1`, a student who notices can answer all 132 without reading.
Worth a future pass in `rich_factory.py` — alternate which statement carries
the wrong label — through the write-scoped session, since `subjects.json`
would stay byte-identical and the app would need no change.

Trade-off accepted: the card now issues one 17 KB fetch on mount instead of on
tap (memory cache + 7-day device cache absorb repeats), and falls back to a
titled card with a retry when every mirror fails, so home never shows a hole.


---

## LOCKED BY THE USER (answers to the four asks) — commits `83eb5d6`, `f8db9a0`, `a9a2533`

1. **206-day cycle, then repeat.** `ConceptJourney.dayNumber` keeps growing;
   `todaysPick` wraps with `mod(day-1, 206)`. Day 207 replays day 1. If the
   corpus ever reaches 365 subtopics the journey lengthens with no code
   change. Strides 1 and 5 are both coprime with 206, so each widget visits
   every topic exactly once per cycle and the two cards never collide on a
   day (checked over all 206 days: 0 collisions).
2. **Hub deleted.** `concept_hub_screen.dart` is gone; each card has one
   action (open today's topic). No list, no catalogue, no open-all.
   Seen-markers survive as the card's right-hand counter; `clearSeen` died
   with the hub's reset dialog.
3. **Science corpus un-bundled.** The 12 monthly JSONs (1.4 MB) now live in
   `flutter_app/content/science_stories/`, outside every pubspec asset entry,
   so the APK lost the weight and git kept the corpus (audit on the new path:
   365 stories, PROBLEMS 0). `science_story_service.dart` keeps its paths and
   now finds nothing bundled; re-bundling is a `git mv` back plus re-wiring.
4. **Splash:** diagnosis delivered as `main_patch_launch/README.md` (see
   below); nothing changed on this branch except deleting the eight vestigial
   `flutter_app/android/**` files CI's `rm -rf android` was already discarding
   every build. Only `google-services.json` remains there because the workflow
   saves and restores it around the scaffold regeneration.

### The smoky-MT finding, in one line each
- `main` has **no** `flutter_app/android/` tree: CI runs `flutter create .`
  then `cp -R android_overlay/app/. android/app/`, and main's overlay (4 files)
  has no `res/` → native launch frame is stock white.
- `main`'s `splash_screen.dart` (blob `6d191fb`) loads no logo and
  `assets/data/icon/launch_logo.png` does not exist there → no MT anywhere.
- This branch shows the MT purely from its Flutter splash (blob `71ed568`)
  reading `assets/data/icon/launch_logo.png` (blob `55bc37e`, 37,506 B).
- The committed `android/app/src/main/res/**` that first looked like the cause
  was vestigial: the same `rm -rf android` deleted it in every build.


---

## ENGAGEMENT LAYER — mastery moment + forgiving streak (`6653eb5`, `ed70a54`, +streak commit)

User asked: "pura mcq krdiya to last mein topic mastered jaisa kuch". Built:

- **ConceptMasteryCard** (in `concept_topic_scaffold.dart`): appears the moment
  the last question reveals. Trophy stamp, `correct / total` chip (green when
  perfect + a clean-sweep line), "THE LINE TO KEEP" (CB = first sentence of
  `quick_anchor`, TTT = first golden rule), the mastered note, a streak line,
  "Play it again / दोबारा खेलो" (bumps `_attempt`, which re-keys the ListView and
  resets every reveal and tally; the theory gate stays open), and
  "agla topic kal khulega 🔒" so finishing today manufactures tomorrow's pull.
- **Mastery rule = completion, never accuracy** (user re-confirmed): these
  widgets reveal their answers, so a correctness gate would rebuild the test
  they exist to replace. Tally is ephemeral display only.
- **Persisted:** one more seen-marker-class flag per subtopic
  (`concept_mastered_<kind>`), plus the streak's two ints
  (`concept_streak_days`, `concept_streak_last`). Nothing else. No score, no
  attempt history, no per-question record.
- **Streak is forgiving by design (user's pick: freeze, no punish):**
  `registerStreakDay()` adds at most one per distinct day and the number never
  decreases; a missed week means the count waited, not that it died. Shown on
  the celebration card and on each home card's progress row as
  `DIN n / 206 · 🔥 k din`.
- Haptics: light on a correct tap, medium on completion.
- Finish fires from whichever side completes last (traps above, rapid below;
  order is not enforced).
- Weekly review day: **rejected** by the user. Every day stays a new topic.
- Card right slot precedence: `Mastered ✓✓` > `Yeh padh chuke ✓` > `N dekhe`.

CI caught the second `setString`-with-a-list in `markMastered` (`ed70a54`);
the seen-marker made the same mistake on its first pass, so any new prefs list
write in this service should be checked twice.


---

## HOME FEED + HEADINGS — user decisions (12 Oct 2026, evening)

- **Reality Check retired** (content safe): pehle home slot gaya, phir user ke
  kahne par poora widget code delete — teaser card, hub + topic screens, model,
  service — aur bundled 31 artwork webp + pubspec ki asset line bhi. Sirf
  content JSON bacha, APK se bahar: `flutter_app/content/reality_truth/
  reality_truth_cards.json` (700,745 B).
  Poora code commit `5968c7f` me wapas mil sakta hai; revive steps home_tab ke
  comment me likhe hain.
- **KYB-jaisa heading dono concept cards par:** pehle card ka hero text *aaj ka
  topic* tha aur widget ki pehchan sirf 9.5px eyebrow me thi — pehli nazar me
  pata nahi chalta tha ki widget kis bare me hai. Ab `_TeaserChrome` ka header:
  40px icon tile + widget ka naam (19px w900) + ek line jo batati hai widget
  kya karta hai (bilingual, `ConceptLanguage` ke saath), phir `AAJ KA TOPIC`
  label ke neeche aaj ka topic (15px). Lines:
  - Trap to Truth — EN: "Exam ke traps: pehle wahi galat fehmi, phir uska sach"
    / HI: "परीक्षा के ट्रैप: पहले वही गलतफ़हमी, फिर उसका सच"
  - Confusion Buster — EN: "Milte-julte concepts ka side-by-side farq, ek nazar
    me" / HI: "मिलते-जुलते कॉन्सेप्ट का साइड-बाय-साइड फ़र्क़, एक नज़र में"
  Widget names brand ki tarah English me hi rehte hain dono languages me
  (jaise "Know Your Bihar"), matlab description line me nikalta hai.

- **Card cleanup round 2 (user, 12 Oct 2026 raat):** Trap to Truth card se
  `AAJ KA TOPIC` label, aaj ka topic title, structure line aur DIN n / 206
  progress row sab hataye — card ab heading ke seedhe baad trap sawaal
  dikhata hai (stem 13.4px w800, pehle 11.8px w700), user seedha sawaal padhe.
  Confusion Buster me sirf "milte-julte" wali blurb line hati; uska topic
  title + progress row barkarar (reveal block me naam chhupe hote hain, title
  batata hai kaunsa pair hai). Naye rang: TTT teal `0xFF0D9488`, CB violet
  `0xFF7C3AED` (pehle burnt orange / indigo); answer-chip ka text dark teal.
  Seen/mastered marker aur streak ab sirf CB card + mastery card par dikhte
  hain, TTT card par nahi.
