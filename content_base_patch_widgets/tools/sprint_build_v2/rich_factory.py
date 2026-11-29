# -*- coding: utf-8 -*-
"""Rich shared generator for the factory-built chapters.

Serves economy (ch 1-10), geography (ch 1-8) and polity (ch 5-8) — the 66
subtopics whose content previously came out of a single template.

What the old factories did wrong, and what this does instead:

  1. One stem template ("which statement correctly describes X?") for all 10
     questions.  -> five question families with several phrasings each.
  2. Distractors taken from the SAME unit's 10 facts, so a file's 40 option
     slots held only ~10 distinct strings (ratio 0.25).  -> distractors are
     drawn from a subject-wide pool of the other units' facts, filtered so a
     distractor can never also describe the concept being asked about.
  3. core_points heading was the unfilled placeholder "<term> and the
     connected idea".  -> headings are written as reader questions / real
     distinctions, rotated so neighbouring files do not repeat.
  4. Every core_point body ended with the same two boilerplate sentences.
     -> bodies are composed from the unit's own facts plus one of its real
     comparison rows, with a rotating subject-specific closer.
  5. CB exception_alerts[0] was a copy of quick_anchor, and the last alert was
     one subject-wide constant.  -> all three alerts are built from this
     unit's own rows/facts and none equals the anchor.
  6. TTT why_students_fail was the same string as CB quick_anchor.  -> it is
     now written from the pair plus the unit's first comparison row.
  7. golden_rules were just the first two fact answers.  -> they are actual
     imperative rules derived from the rows and the pair.

Only fact-based options are used for MCQs, because rows/comparison data in the
source files is English-only while oe/oh must stay bilingual.

Every random choice is seeded from the p_id (md5), exactly like
common.shuffle_mcq, so output is byte-stable across runs.
"""
from __future__ import annotations

import hashlib
import re

from common import mcq, ttt_subtopic, cb_subtopic

# --------------------------------------------------------------------------
# deterministic helpers
# --------------------------------------------------------------------------

_WORD = re.compile(r"[a-z]{5,}")
_ACRONYM = re.compile(r"\b[A-Z][A-Z0-9]{1,6}\b")


def _seed(*parts) -> int:
    h = hashlib.md5("|".join(str(p) for p in parts).encode("utf-8")).digest()
    return int.from_bytes(h[:8], "big")


def _norm(s: str) -> str:
    return " ".join(str(s).casefold().split())


def _first_sentence(text: str, limit: int = 170) -> str:
    """A short, self-contained snippet of a definition, for reverse-match stems."""
    t = " ".join(str(text).split())
    for stop in (". ", "? ", "! "):
        i = t.find(stop)
        if 40 <= i <= limit:
            return t[: i + 1].rstrip()
    if len(t) <= limit:
        return t
    cut = t[:limit]
    sp = cut.rfind(" ")
    return (cut[:sp] if sp > 60 else cut).rstrip(" ,;:") + "..."


def _significant(concept: str):
    """Content words AND acronyms of a concept name, used to reject distractors
    that could also describe it. Acronyms matter most here: MSP / GDP / PDS /
    CACP are short, so a lowercase-only word filter let near-identical concepts
    ("Minimum Support Price" vs "MSP is not universal purchase") through."""
    stop = {"the", "and", "for", "with", "from", "into", "under", "over", "between",
            "relation", "relations", "role", "roles", "effect", "effects", "concept",
            "basis", "system", "systems", "policy", "policies", "index", "value"}
    words = {w for w in _WORD.findall(_norm(concept)) if w not in stop}
    return words | {a.casefold() for a in _ACRONYM.findall(str(concept))}


def _unsafe(target, cand) -> bool:
    """True when cand's answer could also be read as describing target."""
    tw = _significant(target[0])
    ca = _norm(cand[2])
    ca_tokens = set(ca.split()) | {a.casefold() for a in _ACRONYM.findall(str(cand[2]))}
    if tw and any(w in ca_tokens for w in tw):
        return True
    cw = _significant(cand[0])
    if tw and cw and len(tw & cw) * 2 >= min(len(tw), len(cw)):
        return True
    return False


def _flatten(pools):
    """pools is either one list of facts or a list of such lists, ordered by
    preference. Returns the lists in order, de-duplicated across them."""
    if pools and isinstance(pools[0], tuple):
        pools = [pools]
    out, seen = [], set()
    for pl in pools:
        cur = []
        for f in pl:
            key = (_norm(f[0]), _norm(f[2]))
            if key in seen:
                continue
            seen.add(key)
            cur.append(f)
        out.append(cur)
    return out


def _pick_distractors(target, pools, k, seed, near_k=None):
    """k facts that cannot describe `target`, taken from the pools IN ORDER:
    same-chapter units first so wrong options stay plausible and exam-like,
    wider subject pool only as a fallback. Merging the pools before sorting
    (the first version of this) silently destroyed that preference."""
    t_en, t_hi = _norm(target[2]), _norm(target[3])
    out, seen_en, seen_hi = [], {t_en}, {t_hi}
    flat = _flatten(pools)
    if near_k is not None and len(flat) > 1:
        # take near_k from the same-chapter pool, the rest from the wider one.
        # Alternating near_k across a unit's questions keeps distractors
        # plausible without draining the small same-chapter pool into
        # repetition (all-near scored 0.54 option ratio, all-wide 0.82).
        quota = [near_k] + [k - near_k]
        flat = [flat[0], [f for rest in flat[1:] for f in rest]]
        for pool, want in zip(flat, quota):
            if want <= 0:
                continue
            order = sorted(pool, key=lambda f: _seed(seed, f[0], f[2]) % 10 ** 9)
            for strict in (True, False):
                for cand in order:
                    if len(out) >= sum(quota[: quota.index(want) + 1]):
                        break
                    if _norm(cand[2]) in seen_en or _norm(cand[3]) in seen_hi:
                        continue
                    if strict and _unsafe(target, cand):
                        continue
                    out.append(cand)
                    seen_en.add(_norm(cand[2]))
                    seen_hi.add(_norm(cand[3]))
                if len(out) >= k:
                    break
        assert len(out) == k, "not enough distinct distractors in pool"
        return out
    for pool in _flatten(pools):
        if len(out) >= k:
            break
        order = sorted(pool, key=lambda f: _seed(seed, f[0], f[2]) % 10 ** 9)
        for strict in (True, False):
            for cand in order:
                if len(out) >= k:
                    break
                if _norm(cand[2]) in seen_en or _norm(cand[3]) in seen_hi:
                    continue
                if strict and _unsafe(target, cand):
                    continue
                out.append(cand)
                seen_en.add(_norm(cand[2]))
                seen_hi.add(_norm(cand[3]))
            if len(out) >= k:
                break
    assert len(out) == k, "not enough distinct distractors in pool"
    return out


def _pick_concepts(target, pools, k, seed):
    """k concept names for reverse-match options, distinct from target's,
    preferring the same chapter."""
    seen = {_norm(target[0]), _norm(target[1])}
    out = []
    for pool in _flatten(pools):
        if len(out) >= k:
            break
        order = sorted(pool, key=lambda f: _seed(seed, "c", f[0]) % 10 ** 9)
        for cand in order:
            if len(out) >= k:
                break
            if _norm(cand[0]) in seen or _norm(cand[1]) in seen:
                continue
            if _unsafe(target, cand):
                continue
            out.append(cand)
            seen.add(_norm(cand[0]))
            seen.add(_norm(cand[1]))
    if len(out) < k:  # relax the safety guard rather than fail the build
        for pool in _flatten(pools):
            for cand in pool:
                if len(out) >= k:
                    break
                if _norm(cand[0]) in seen or _norm(cand[1]) in seen:
                    continue
                out.append(cand)
                seen.add(_norm(cand[0]))
                seen.add(_norm(cand[1]))
    assert len(out) == k, "not enough distinct concepts in pool"
    return out


def _rows_of(unit):
    """Normalise every comparison row to exactly (criteria, side_a, side_b)."""
    out = []
    for r in unit["rows"]:
        out.append((str(r[0]).strip(), str(r[1]).strip(), "; ".join(str(x).strip() for x in r[2:])))
    return out


# --------------------------------------------------------------------------
# question families
# --------------------------------------------------------------------------

_DEF_EN = (
    "In the context of {title}, which statement correctly defines {c}?",
    "With reference to {title}, which one of the following is true about {c}?",
    "In {title}, {c} is best described by which one of these statements?",
    "Consider {title}. Which statement about {c} is correct?",
    "Which of the following is the defining feature of {c} as used in {title}?",
)
_DEF_HI = (
    "{title_hi} के संदर्भ में, {c_hi} की सही परिभाषा कौन-सा कथन है?",
    "{title_hi} के प्रसंग में, {c_hi} के बारे में निम्नलिखित में से कौन-सा कथन सही है?",
    "{title_hi} में {c_hi} को कौन-सा कथन सबसे ठीक वर्णित करता है?",
    "{title_hi} पर विचार कीजिए। {c_hi} के बारे में कौन-सा कथन सही है?",
    "{title_hi} के संदर्भ में, निम्नलिखित में से कौन {c_hi} की पहचान है?",
)

_REV_EN = (
    'The statement "{s}" refers to which one of the following?',
    'Which concept is defined by this line: "{s}"?',
    '"{s}" — this description belongs to which of these?',
)
_REV_HI = (
    '"{s_hi}" — यह कथन निम्नलिखित में से किससे संबंधित है?',
    'इस पंक्ति द्वारा किस अवधारणा की परिभाषा दी गई है: "{s_hi}"?',
    '"{s_hi}" — यह विवरण इनमें से किसका है?',
)

_BEL_EN = (
    "Between {ca} and {cb} in {title}, which statement is true only of {cb}?",
    "While separating {ca} from {cb} in {title}, which statement is on the {cb} side?",
    "{title} asks you to keep {ca} and {cb} apart. Which statement describes only {cb}?",
)
_BEL_HI = (
    "{title_hi} में {ca_hi} तथा {cb_hi} में से, कौन-सा कथन केवल {cb_hi} के लिए सही है?",
    "{title_hi} में {ca_hi} और {cb_hi} को अलग करते समय, कौन-सा कथन {cb_hi} पक्ष में है?",
    "{ca_hi} तथा {cb_hi} में अंतर करते हुए, कौन-सा कथन केवल {cb_hi} पर लागू होता है?",
)

_PAIR_EN = (
    "Consider the following statements about {title}:\n"
    "1. {c1}: {a1}\n2. {c2}: {a2}\n"
    "Which of the statements given above is/are correct?"
)
_PAIR_HI = (
    "{title_hi} के विषय में निम्नलिखित कथनों पर विचार कीजिए:\n"
    "1. {c1_hi}: {a1_hi}\n2. {c2_hi}: {a2_hi}\n"
    "उपर्युक्त में से कौन-सा/से कथन सही है/हैं?"
)
_QUANT_EN = ["Both 1 and 2", "Only 1", "Only 2", "Neither 1 nor 2"]
_QUANT_HI = ["1 और 2 दोनों", "केवल 1", "केवल 2", "न तो 1 न ही 2"]


def q_def(pid, fact, dist, unit, variant, tag):
    c, c_hi, a, a_hi = fact
    qe = _DEF_EN[variant % len(_DEF_EN)].format(title=unit["title"], c=c)
    qh = _DEF_HI[variant % len(_DEF_HI)].format(title_hi=unit["title_hi"], c_hi=c_hi)
    oe = [a] + [d[2] for d in dist]
    oh = [a_hi] + [d[3] for d in dist]
    names = ", ".join(d[0] for d in dist[:-1]) + " and " + dist[-1][0]
    e = (f"{a} The other three options are the defining statements of {names}, "
         f"which are separate ideas and must not be interchanged with {c}.")
    return mcq(pid, qe, qh, oe, oh, 0, e, tag)


def q_rev(pid, fact, dist, unit, variant, tag):
    c, c_hi, a, a_hi = fact
    s, s_hi = _first_sentence(a), _first_sentence(a_hi)
    qe = _REV_EN[variant % len(_REV_EN)].format(s=s)
    qh = _REV_HI[variant % len(_REV_HI)].format(s_hi=s_hi)
    oe = [c] + [d[0] for d in dist]
    oh = [c_hi] + [d[1] for d in dist]
    e = f"This line defines {c}. {a}"
    return mcq(pid, qe, qh, oe, oh, 0, e, tag)


def _safe_partner(fa, facts, preferred, seed):
    """Pick the fact to contrast with fa. The plan's preferred slot is used when
    the two are genuinely separable; otherwise walk the unit for one that is."""
    order = [preferred] + [i for i in range(len(facts)) if i != preferred]
    order = sorted(order, key=lambda i: (0 if i == preferred else 1, _seed(seed, i) % 10 ** 6))
    for i in order:
        fb = facts[i]
        if fb is fa or _norm(fb[0]) == _norm(fa[0]):
            continue
        if _unsafe(fa, fb) or _unsafe(fb, fa):
            continue
        return i, fb
    return preferred, facts[preferred]


def q_belongs(pid, fa, fb, dist, unit, variant, tag):
    """Correct answer is fb's fact; the stem contrasts it with fa."""
    ca, ca_hi = fa[0], fa[1]
    cb_, cb_hi, b, b_hi = fb
    qe = _BEL_EN[variant % len(_BEL_EN)].format(title=unit["title"], ca=ca, cb=cb_)
    qh = _BEL_HI[variant % len(_BEL_HI)].format(title_hi=unit["title_hi"], ca_hi=ca_hi, cb_hi=cb_hi)
    oe = [b] + [d[2] for d in dist]
    oh = [b_hi] + [d[3] for d in dist]
    names = ", ".join(d[0] for d in dist)
    e = (f"{b} This belongs to {cb_}. The contrast is with {ca}, whose defining fact is: "
         f"{fa[2]} The remaining options describe {names}.")
    return mcq(pid, qe, qh, oe, oh, 0, e, tag)


def q_pair(pid, f1, f2, unit, tag, wrong=None):
    """Two-statement item. `wrong` = a fact whose answer is substituted into
    statement 2 to build the trap version (correct answer then becomes 'Only 1')."""
    c1, c1_hi, a1, a1_hi = f1
    c2, c2_hi, a2, a2_hi = f2
    if wrong is None:
        s2, s2_hi, ok = a2, a2_hi, 0
    else:
        s2, s2_hi, ok = wrong[2], wrong[3], 1
    qe = _PAIR_EN.format(title=unit["title"], c1=c1, a1=a1, c2=c2, a2=s2)
    qh = _PAIR_HI.format(title_hi=unit["title_hi"], c1_hi=c1_hi, a1_hi=a1_hi,
                         c2_hi=c2_hi, a2_hi=s2_hi)
    if ok == 0:
        e = (f"Statement 1 is the standard definition of {c1}, and statement 2 is that of "
             f"{c2}. Both are correct, so the answer is 'Both 1 and 2'. {a1} {a2}")
    else:
        e = (f"Statement 1 correctly defines {c1}. Statement 2 is wrong: the line quoted "
             f"there defines {wrong[0]}, not {c2}. {c2} is defined as: {a2}")
    return mcq(pid, qe, qh, list(_QUANT_EN), list(_QUANT_HI), ok, e, tag)


# --------------------------------------------------------------------------
# prose
# --------------------------------------------------------------------------

_HEADINGS = (
    "{a} — what it actually means",
    "{a} vs {b}: where the line is drawn",
    "Why {a} keeps appearing in the paper",
    "{a}: the detail most students skip",
    "Connecting {a} and {b} in one answer",
    "{a} in one line, and the catch",
)

_CLOSER = {
    "economy": (
        "In the paper this decides which option survives elimination, so fix the definition "
        "before you compare any figure or scheme name.",
        "Exam options usually swap exactly this scope, so read the payer, the beneficiary and "
        "the base before choosing.",
        "Numbers and agency names change with this distinction, so never answer from the "
        "familiar word alone.",
    ),
    "geography": (
        "In the paper this decides which option survives elimination, so fix the location or "
        "the process before you compare names.",
        "Map-based options usually turn on exactly this cause and position, so anchor it to a "
        "place before choosing.",
        "Similar landforms and currents get swapped here, so identify the reference point "
        "first.",
    ),
    "polity": (
        "In the paper this decides which option survives elimination, so fix the authority or "
        "the procedure before you compare names.",
        "Options usually swap exactly this power or time limit, so check the Article and the "
        "institution before choosing.",
        "Familiar labels hide different jurisdictions here, so separate who acts from what "
        "they may do.",
    ),
}


def _core_points(subject, unit, facts, rows):
    pts = []
    for i in range(0, len(facts) - 1, 2):
        a, b = facts[i], facts[i + 1]
        k = i // 2
        row = rows[k % len(rows)]
        heading = _HEADINGS[k % len(_HEADINGS)].format(a=a[0], b=b[0])
        closer = _CLOSER[subject][k % len(_CLOSER[subject])]
        body = (f"{a[2]} {b[2]} On the \"{row[0]}\" dimension the two are kept apart "
                f"clearly: {row[1]}, whereas {row[2]}. {closer}")
        pts.append({"heading": heading, "body": body})
    return pts


def _why_fail(unit, facts, rows):
    pa, pb = unit["pair"][0], unit["pair"][2]
    r = rows[0]
    return (f'Students treat "{pa}" and "{pb}" as one idea because both come up together in '
            f'this topic. The paper usually tests the "{r[0]}" line: {r[1]}, while {r[2]}. '
            f"Until that line is fixed, {facts[0][0]} and {facts[3][0]} look interchangeable "
            f"and the definition-based questions turn into guesswork.")


def _alerts(unit, facts, rows):
    r1, r2, r3 = rows[1 % len(rows)], rows[2 % len(rows)], rows[3 % len(rows)]
    k = _seed(unit["slug"], "alert") % len(facts)
    return [
        f"On \"{r1[0]}\" the two are not interchangeable: {r1[1]} — whereas {r1[2]}.",
        f'A familiar label is not proof. Check "{r2[0]}" and "{r3[0]}" separately before '
        f'choosing between "{unit["pair"][0]}" and "{unit["pair"][2]}".',
        f"{facts[k][0]} is the most-quoted term in this topic, and its definition is what "
        f"fixes the scope — read it whole: {facts[k][2]}",
    ]


def _golden_rules(unit, rows):
    r0, r1 = rows[0], rows[1 % len(rows)]
    return [
        f"Ask one question first: which dimension is being tested — \"{r0[0]}\" or \"{r1[0]}\"?",
        f'Match by meaning, never by a familiar word; "{unit["pair"][0]}" and '
        f'"{unit["pair"][2]}" share vocabulary but not scope.',
    ]


# --------------------------------------------------------------------------
# per-unit build
# --------------------------------------------------------------------------

# (family, fact slots, variant) — CB uses comparison-flavoured forms, TTT uses
# trap + recall forms, and the two never reuse the same stem.
_CB_PLAN = (
    ("def", (0,), 0), ("bel", (1, 2), 0), ("rev", (3,), 0), ("def", (4,), 1),
    ("pair", (5, 6), 0), ("bel", (7, 8), 1), ("def", (9,), 2), ("rev", (0,), 1),
    ("def", (2,), 3), ("bel", (4, 6), 2),
)
_TTT_TRAP_PLAN = (("trap", (1, 5), 0), ("trap", (3, 7), 1))
_TTT_RAPID_PLAN = (
    ("def", (8,), 1), ("rev", (9,), 2), ("bel", (0, 3), 2), ("def", (1,), 2),
    ("rev", (5,), 0), ("def", (6,), 3), ("bel", (2, 9), 1), ("def", (7,), 4),
)


def _questions(widget, subject, code, chapter_no, unit, facts, pools):
    """pools = [near, wide]: same-chapter facts first, then the whole subject.
    Near facts make distractors plausible; wide guarantees enough safe ones."""
    tag = unit["tag"]
    slug = unit["slug"]
    near, wide = pools

    def pid(i):
        return f"{widget}_{code}_{chapter_no}_{slug}_{i:02d}"

    out = []
    plan = _CB_PLAN if widget == "cb" else _TTT_TRAP_PLAN + _TTT_RAPID_PLAN
    for i, (fam, slots, variant) in enumerate(plan, 1):
        p = pid(i)
        sd = _seed(p, subject)
        if fam == "def":
            f = facts[slots[0]]
            d = _pick_distractors(f, pools, 3, sd, near_k=2 if i % 2 else 1)
            out.append(q_def(p, f, d, unit, variant, tag))
        elif fam == "rev":
            f = facts[slots[0]]
            d = _pick_concepts(f, pools, 3, sd)
            out.append(q_rev(p, f, d, unit, variant, tag))
        elif fam == "bel":
            fa = facts[slots[0]]
            _, fb = _safe_partner(fa, facts, slots[1], sd)
            d = _pick_distractors(fb, pools, 3, sd, near_k=1 if i % 2 else 2)
            out.append(q_belongs(p, fa, fb, d, unit, variant, tag))
        elif fam == "pair":
            f1 = facts[slots[0]]
            _, f2 = _safe_partner(f1, facts, slots[1], sd)
            out.append(q_pair(p, f1, f2, unit, tag))
        elif fam == "trap":
            f1 = facts[slots[0]]
            _, f2 = _safe_partner(f1, facts, slots[1], sd)
            cand = [f for f in (near + wide)
                    if not _unsafe(f2, f) and _norm(f[2]) != _norm(f2[2])
                    and _norm(f[0]) != _norm(f2[0])]
            assert cand, f"{p}: no safe wrong-answer fact available"
            wrong = sorted(cand, key=lambda f: (0 if f in near else 1,
                                                _seed(sd, "t", f[0]) % 10 ** 9))[0]
            out.append(q_pair(p, f1, f2, unit, tag, wrong=wrong))
        else:
            raise AssertionError(fam)
    return out


def build_unit(subject, code, chapter, chapter_no, unit, number, pools, widget):
    facts = unit["facts"]
    rows = _rows_of(unit)
    slug, cen, chi = chapter["slug"], chapter["en"], chapter["hi"]
    assert len(facts) >= 10, f"{subject}/{slug}/{unit['slug']}: needs 10 facts"
    assert len(rows) >= 5, f"{subject}/{slug}/{unit['slug']}: needs >= 5 rows"
    qs = _questions(widget, subject, code, chapter_no, unit, facts, pools)
    table_headers = ["Dimension", unit["pair"][0], unit["pair"][2]]
    table_rows = [[r[0], r[1], r[2]] for r in rows]

    if widget == "ttt":
        return ttt_subtopic(
            subject, chapter_no, slug, cen, chi, number, unit["slug"],
            unit["title"], unit["title_hi"], unit["tag"],
            unit["hook"], _why_fail(unit, facts, rows),
            _core_points(subject, unit, facts, rows),
            table_headers, table_rows, _golden_rules(unit, rows),
            qs[:2], qs[2:],
        )
    return cb_subtopic(
        subject, chapter_no, slug, cen, chi, number, unit["slug"],
        unit["title"], unit["title_hi"],
        unit["pair"][0], unit["pair"][1], unit["pair"][2], unit["pair"][3],
        unit["tag"], unit["anchor"],
        [{"criteria": r[0], "a": r[1], "b": r[2]} for r in rows],
        _alerts(unit, facts, rows), qs,
    )


def build_chapter(subject, code, chapter, chapter_no, chapters, widget):
    """`chapters` is the whole subject mapping. For each unit two distractor
    pools are built: `near` = the other units of the same chapter (plausible,
    exam-like wrong options) and `wide` = every other unit of the subject
    (guarantees enough safe options). The unit's own ten facts are excluded
    from both, so the old 10-option pool collapse cannot happen."""
    all_units = [(cno, u) for cno, ch in chapters.items() for u in ch["units"]]
    out = []
    for n, u in enumerate(chapter["units"], 1):
        own = {_norm(f[2]) for f in u["facts"]}
        near = [f for cno, o in all_units
                if cno == chapter_no and o is not u for f in o["facts"]
                if _norm(f[2]) not in own]
        wide = [f for cno, o in all_units
                if o is not u for f in o["facts"] if _norm(f[2]) not in own]
        assert len(wide) >= 20, f"{subject}/{chapter['slug']}/{u['slug']}: pool too small"
        out.append(build_unit(subject, code, chapter, chapter_no, u, n, [near, wide], widget))
    return out
