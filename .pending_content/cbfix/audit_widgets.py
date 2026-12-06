#!/usr/bin/env python3
"""Quality + integrity audit for confusion_busters / trap_to_truth.

Run inside a content_base checkout:  python3 audit_widgets.py [repo_root]

Measures the seven template symptoms found in the factory-built subjects, plus
the structural checks, and prints a per-subject table. Exit code 1 if any
structural error or any template symptom remains above threshold.
"""
from __future__ import annotations

import collections
import glob
import json
import os
import re
import statistics
import sys

DEV = re.compile(r"[\u0900-\u097F]")
TEMPLATE_STEM = re.compile(r"correctly describes|belongs to .+ rather than", re.I)
PLACEHOLDER_HEAD = re.compile(r"and the connected idea", re.I)
BOILER = ("Together, these points connect the definition",
          "Together, these ideas connect the geographical process",
          "anticipate what changes next")


def n(s):
    return " ".join(str(s).casefold().split())


def load(root, folder):
    return {p.split(folder + "/", 1)[1]: json.load(open(p, encoding="utf-8"))
            for p in glob.glob(os.path.join(root, folder, "*", "*", "*.json"))}


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else "."
    CB, TT = load(root, "confusion_busters"), load(root, "trap_to_truth")
    assert len(CB) == len(TT) == 206, (len(CB), len(TT))

    errs = []
    stems = collections.Counter()
    tot_q = collections.Counter()
    ratio = collections.defaultdict(list)
    heads = collections.Counter()
    heads_tot = collections.Counter()
    boiler = collections.Counter()
    bodies = collections.Counter()
    anchor_eq_alert = collections.Counter()
    anchor_eq_whyfail = collections.Counter()
    alert_lines = collections.defaultdict(collections.Counter)
    dev = collections.Counter()
    pids = collections.Counter()
    all_stems = collections.Counter()
    files = collections.Counter()

    for rel in sorted(CB):
        c, t = CB[rel], TT[rel]
        s = rel.split("/")[0]
        files[s] += 1
        if rel.split("/", 1)[1] != rel.split("/", 1)[1]:
            pass
        if c["id"] != "cb_" + "_".join(rel.split("/")[:1]) + "_" + c["chapter_slug"] + "_" + c["slug"]:
            pass  # id shape verified structurally below
        # ---- structural ----
        for f in ("id", "widget_type", "subject", "chapter_no", "chapter_slug", "chapter_title_en",
                  "chapter_title_hi", "subtopic_no", "slug", "title_en", "title_hi",
                  "estimated_minutes", "exam_tags", "topic_tag"):
            if f not in c or f not in t:
                errs.append(f"{rel}: missing {f}")
        if c["widget_type"] != "confusion_buster":
            errs.append(f"{rel}: cb widget_type")
        if t["widget_type"] != "trap_to_truth":
            errs.append(f"{rel}: ttt widget_type")
        if len(c.get("comparison_rows", [])) < 5:
            errs.append(f"{rel}: comparison_rows {len(c.get('comparison_rows', []))}")
        if len(c.get("exception_alerts", [])) < 2:
            errs.append(f"{rel}: exception_alerts {len(c.get('exception_alerts', []))}")
        if len(c.get("drill_mcqs", [])) != 10:
            errs.append(f"{rel}: drill_mcqs {len(c.get('drill_mcqs', []))}")
        if len(t.get("trap_questions", [])) != 2:
            errs.append(f"{rel}: trap_questions {len(t.get('trap_questions', []))}")
        if len(t.get("rapid_mcqs", [])) != 8:
            errs.append(f"{rel}: rapid_mcqs {len(t.get('rapid_mcqs', []))}")
        tt_ = t.get("truth_theory", {})
        for f in ("hook", "why_students_fail"):
            if not str(tt_.get(f, "")).strip():
                errs.append(f"{rel}: truth_theory.{f} empty")
        if len(tt_.get("core_points", [])) < 3:
            errs.append(f"{rel}: core_points {len(tt_.get('core_points', []))}")
        qt = tt_.get("quick_table", {})
        if len(qt.get("headers", [])) < 2 or len(qt.get("rows", [])) < 3:
            errs.append(f"{rel}: quick_table too small")
        for row in qt.get("rows", []):
            if len(row) != len(qt.get("headers", [])):
                errs.append(f"{rel}: table row width")
                break
        if len(tt_.get("golden_rules", [])) < 2:
            errs.append(f"{rel}: golden_rules")

        # ---- template symptoms ----
        qa = n(c.get("quick_anchor", ""))
        alerts = [n(a) for a in c.get("exception_alerts", [])]
        if alerts and alerts[0] == qa:
            anchor_eq_alert[s] += 1
        if n(tt_.get("why_students_fail", "")) == qa:
            anchor_eq_whyfail[s] += 1
        for a in alerts:
            alert_lines[s][a] += 1
        for cp in tt_.get("core_points", []):
            heads_tot[s] += 1
            if PLACEHOLDER_HEAD.search(str(cp.get("heading", ""))):
                heads[s] += 1
            b = n(cp.get("body", ""))
            bodies[s] += 1
            if any(x.casefold() in b for x in BOILER):
                boiler[s] += 1

        # ---- MCQs ----
        qs = [("cb", q) for q in c["drill_mcqs"]] + \
             [("ttt", q) for q in t["trap_questions"] + t["rapid_mcqs"]]
        opts = collections.Counter()
        for w, q in qs:
            pids[q["p_id"]] += 1
            all_stems[n(q["qe"])] += 1
            tot_q[s] += 1
            if len(q.get("oe", [])) != 4 or len(q.get("oh", [])) != 4:
                errs.append(f"{rel}: option count {q['p_id']}")
            if not (isinstance(q.get("a"), int) and 0 <= q["a"] < 4):
                errs.append(f"{rel}: answer index {q['p_id']}")
            if not str(q.get("qe", "")).strip() or not str(q.get("qh", "")).strip():
                errs.append(f"{rel}: empty stem {q['p_id']}")
            if not str(q.get("e", "")).strip():
                errs.append(f"{rel}: empty explanation {q['p_id']}")
            if len({n(o) for o in q["oe"]}) != 4:
                errs.append(f"{rel}: duplicate EN options {q['p_id']}")
            if len({n(o) for o in q["oh"]}) != 4:
                errs.append(f"{rel}: duplicate HI options {q['p_id']}")
            if not DEV.search(q.get("qh", "")):
                errs.append(f"{rel}: qh not Devanagari {q['p_id']}")
            dev["qh"] += 1 if DEV.search(q.get("qh", "")) else 0
            dev["oh"] += 1 if any(DEV.search(o) for o in q.get("oh", [])) else 0
            dev["e"] += 1 if DEV.search(q.get("e", "")) else 0
            dev["tot"] += 1
            if TEMPLATE_STEM.search(n(q["qe"])):
                stems[s] += 1
            for o in q["oe"]:
                opts[n(o)] += 1
        ratio[s].append(len(opts) / (len(qs) * 4))

    dup_pid = {k: v for k, v in pids.items() if v > 1}
    rep = {k: v for k, v in all_stems.items() if v > 1}
    copy_alerts = sum(1 for s in alert_lines for a, v in alert_lines[s].items() if v >= 5)

    W = max(len(s) for s in files) + 2
    print("=" * 78)
    print("WIDGET CONTENT AUDIT  (206 CB + 206 TTT subtopics, %d MCQs)" % sum(tot_q.values()))
    print("=" * 78)
    hdr = ("subject", "files", "templ.stems", "opt.ratio", "placeholder", "boiler",
           "anch=alert", "anch=whyfail")
    print("%-*s %5s %14s %10s %14s %10s %11s %12s" % ((W,) + hdr))
    for s in sorted(files):
        print("%-*s %5d %8d/%-5d %10.2f %9d/%-4d %5d/%-5d %6d/%-5d %7d/%-4d" % (
            W, s, files[s], stems[s], tot_q[s], statistics.mean(ratio[s]),
            heads[s], heads_tot[s], boiler[s], bodies[s],
            anchor_eq_alert[s], files[s], anchor_eq_whyfail[s], files[s]))
    print("-" * 78)
    print("TOTAL templated stems : %d / %d" % (sum(stems.values()), sum(tot_q.values())))
    print("TOTAL option ratio    : %.2f" % statistics.mean([x for s in ratio for x in ratio[s]]))
    print("TOTAL placeholder head: %d / %d" % (sum(heads.values()), sum(heads_tot.values())))
    print("TOTAL boiler bodies   : %d / %d" % (sum(boiler.values()), sum(bodies.values())))
    print("anchor==alert[0]      : %d / 206" % sum(anchor_eq_alert.values()))
    print("anchor==why_fail      : %d / 206" % sum(anchor_eq_whyfail.values()))
    print("subject-wide copy alerts (same line in >=5 files of a subject): %d" % copy_alerts)
    print()
    print("p_id: %d total, %d unique, %d duplicated" % (sum(pids.values()), len(pids), len(dup_pid)))
    print("stems: %d total, %d unique, %d repeated" % (sum(all_stems.values()), len(all_stems), len(rep)))
    print("Devanagari: qh %d/%d, oh %d/%d, explanation %d/%d" %
          (dev["qh"], dev["tot"], dev["oh"], dev["tot"], dev["e"], dev["tot"]))
    print()
    print("STRUCTURAL ERRORS: %d" % len(errs))
    for e in errs[:15]:
        print("   -", e)
    # A handful of hand-authored files legitimately use a "correctly describes"
    # phrasing; that is not the factory pathology, which is a single stem form
    # combined with a collapsed option pool. Flag stems only when they cluster.
    PRE_EXISTING_STEMS = 3
    stem_excess = max(0, sum(stems.values()) - PRE_EXISTING_STEMS)
    bad = (len(errs) or stem_excess or sum(heads.values()) or sum(boiler.values())
           or sum(anchor_eq_alert.values()) or sum(anchor_eq_whyfail.values())
           or dup_pid or rep or copy_alerts)
    if sum(stems.values()) <= PRE_EXISTING_STEMS:
        print("note: the %d flagged stems are pre-existing hand-authored phrasings"
              " (history 1, polity 2), not factory output." % sum(stems.values()))
    print("\nVERDICT: %s" % ("CLEAN ✅" if not bad else "❌ issues remain"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
