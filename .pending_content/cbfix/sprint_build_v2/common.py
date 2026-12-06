# -*- coding: utf-8 -*-
import hashlib


def mcq(p_id, qe, qh, oe, oh, a, e, topic_tag):
    assert isinstance(oe, list) and len(oe) == 4, f"{p_id}: oe must have 4 options"
    assert isinstance(oh, list) and len(oh) == 4, f"{p_id}: oh must have 4 options"
    assert 0 <= a <= 3, f"{p_id}: invalid answer index {a}"
    assert len(set(x.strip().lower() for x in oe)) == 4, f"{p_id}: duplicate oe {oe}"
    assert len(set(x.strip().lower() for x in oh)) == 4, f"{p_id}: duplicate oh {oh}"
    return {
        "p_id": p_id,
        "qe": qe.strip(),
        "qh": qh.strip(),
        "oe": [x.strip() for x in oe],
        "oh": [x.strip() for x in oh],
        "a": a,
        "e": e.strip(),
        "topic_tag": topic_tag.strip(),
    }


def is_order_sensitive(oe, oh):
    joined = " ".join(oe + oh).lower()
    markers = [
        "all of the above", "none of the above", "all of these", "none of these",
        "both a and b", "both (a) and (b)", "neither", "only i", "only ii",
        "both 1 and 2", "both i and ii", "neither 1 nor 2",
        "1, 2 and 3", "1, 2, and 3", "i, ii and iii",
        "उपरोक्त सभी", "इनमें से कोई नहीं", "दोनों", "केवल 1", "केवल 2",
        "केवल i", "केवल ii", "न तो",
    ]
    return any(m in joined for m in markers)


def shuffle_mcq(q):
    oe, oh, a = q["oe"], q["oh"], q["a"]
    if is_order_sensitive(oe, oh):
        return q
    h = hashlib.md5(q["p_id"].encode("utf-8")).digest()
    idx = [0, 1, 2, 3]
    for i in range(3, 0, -1):
        j = h[i] % (i + 1)
        idx[i], idx[j] = idx[j], idx[i]
    q["oe"] = [oe[k] for k in idx]
    q["oh"] = [oh[k] for k in idx]
    q["a"] = idx.index(a)
    return q


def ttt_subtopic(
    subject, chapter_no, chapter_slug, chapter_title_en, chapter_title_hi,
    subtopic_no, slug, title_en, title_hi, topic_tag,
    hook, why_fail, core_points, table_headers, table_rows, golden_rules,
    trap_questions, rapid_mcqs, exam_tags=None
):
    assert len(trap_questions) == 2, f"{subject}/{chapter_slug}/{slug}: need 2 trap questions"
    assert len(rapid_mcqs) == 8, f"{subject}/{chapter_slug}/{slug}: need 8 rapid mcqs"
    assert len(core_points) >= 3, f"{subject}/{chapter_slug}/{slug}: need >= 3 core_points"
    assert len(table_rows) >= 3, f"{subject}/{chapter_slug}/{slug}: need >= 3 table_rows"
    assert len(golden_rules) >= 2, f"{subject}/{chapter_slug}/{slug}: need >= 2 golden_rules"
    return {
        "id": f"ttt_{subject}_{chapter_slug}_{slug}",
        "widget_type": "trap_to_truth",
        "subject": subject,
        "chapter_no": chapter_no,
        "chapter_slug": chapter_slug,
        "chapter_title_en": chapter_title_en,
        "chapter_title_hi": chapter_title_hi,
        "subtopic_no": subtopic_no,
        "slug": slug,
        "title_en": title_en,
        "title_hi": title_hi,
        "estimated_minutes": 5,
        "exam_tags": exam_tags or ["SSC", "BPSC", "BSSC"],
        "topic_tag": topic_tag,
        "trap_questions": [shuffle_mcq(dict(q)) for q in trap_questions],
        "truth_theory": {
            "hook": hook.strip(),
            "why_students_fail": why_fail.strip(),
            "core_points": core_points,
            "quick_table": {
                "headers": table_headers,
                "rows": table_rows,
            },
            "golden_rules": [g.strip() for g in golden_rules],
        },
        "rapid_mcqs": [shuffle_mcq(dict(q)) for q in rapid_mcqs],
    }


def cb_subtopic(
    subject, chapter_no, chapter_slug, chapter_title_en, chapter_title_hi,
    subtopic_no, slug, title_en, title_hi,
    pair_a_en, pair_a_hi, pair_b_en, pair_b_hi, topic_tag,
    quick_anchor, comparison_rows, exception_alerts, drill_mcqs, exam_tags=None
):
    assert len(comparison_rows) >= 5, f"{subject}/{chapter_slug}/{slug}: need >= 5 comparison_rows"
    assert len(exception_alerts) >= 2, f"{subject}/{chapter_slug}/{slug}: need >= 2 exception_alerts"
    assert len(drill_mcqs) == 10, f"{subject}/{chapter_slug}/{slug}: need 10 drill_mcqs"
    return {
        "id": f"cb_{subject}_{chapter_slug}_{slug}",
        "widget_type": "confusion_buster",
        "subject": subject,
        "chapter_no": chapter_no,
        "chapter_slug": chapter_slug,
        "chapter_title_en": chapter_title_en,
        "chapter_title_hi": chapter_title_hi,
        "subtopic_no": subtopic_no,
        "slug": slug,
        "title_en": title_en,
        "title_hi": title_hi,
        "pair_a_en": pair_a_en,
        "pair_a_hi": pair_a_hi,
        "pair_b_en": pair_b_en,
        "pair_b_hi": pair_b_hi,
        "estimated_minutes": 5,
        "exam_tags": exam_tags or ["SSC", "BPSC", "BSSC"],
        "topic_tag": topic_tag,
        "quick_anchor": quick_anchor.strip(),
        "comparison_rows": comparison_rows,
        "exception_alerts": [x.strip() for x in exception_alerts],
        "drill_mcqs": [shuffle_mcq(dict(q)) for q in drill_mcqs],
    }
