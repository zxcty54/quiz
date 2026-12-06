#!/usr/bin/env python3
"""Emit validated sprint-builder output to nested widget JSON and manifests."""
from __future__ import annotations
import importlib.util
import json
import re
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BUILD_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(BUILD_DIR))
TAGS = set(json.loads((ROOT / "revision/topic_tags.json").read_text(encoding="utf-8"))["tags"])
SUBJECT_TITLES = {
    "physics": ("Physics", "भौतिक विज्ञान"),
    "chemistry": ("Chemistry", "रसायन विज्ञान"),
    "biology": ("Biology", "जीव विज्ञान"),
    "history": ("History", "इतिहास"),
    "polity": ("Indian Polity", "भारतीय राजव्यवस्था"),
    "geography": ("Geography", "भूगोल"),
    "economy": ("Indian Economy", "भारतीय अर्थव्यवस्था"),
}


def load_builders(widget: str):
    result = []
    for path in sorted(BUILD_DIR.glob(f"build_*_{widget}_*.py")):
        spec = importlib.util.spec_from_file_location(path.stem, path)
        module = importlib.util.module_from_spec(spec)
        assert spec and spec.loader
        spec.loader.exec_module(module)
        funcs = [getattr(module, name) for name in dir(module)
                 if name.startswith("build_") and callable(getattr(module, name))]
        if len(funcs) != 1:
            raise ValueError(f"Expected one builder in {path.name}, found {len(funcs)}")
        result.extend(funcs[0]())
    return result


def validate(widget: str, records: list[dict]):
    seen_ids, seen_en, seen_hi = set(), set(), set()
    for record in records:
        assert record["widget_type"] == ("trap_to_truth" if widget == "ttt" else "confusion_buster")
        assert record["subject"] in SUBJECT_TITLES
        assert record["topic_tag"] in TAGS, (record["id"], record["topic_tag"])
        if widget == "ttt":
            points = record["truth_theory"]["core_points"]
            assert len(points) >= 3, (record["id"], "needs connected core points")
            assert all(isinstance(point, dict) and point.get("heading", "").strip() and len(point.get("body", "").strip()) >= 60 for point in points), (record["id"], "core points need clear headings and explanatory story text")
        else:
            assert len(record["comparison_rows"]) >= 5 and len(record["exception_alerts"]) >= 2
            assert all(set(row) >= {"criteria", "a", "b"} and all(str(row[key]).strip() for key in ("criteria", "a", "b")) for row in record["comparison_rows"]), (record["id"], "comparison rows need criteria/a/b")
            assert len(record["quick_anchor"].strip()) >= 100
        assert re.fullmatch(r"[a-z0-9_]+", record["chapter_slug"])
        assert re.fullmatch(r"[a-z0-9_]+", record["slug"])
        qs = record["trap_questions"] + record["rapid_mcqs"] if widget == "ttt" else record["drill_mcqs"]
        assert len(qs) == (10 if widget == "ttt" else 10), record["id"]
        for q in qs:
            assert len(q["oe"]) == len(q["oh"]) == 4
            assert 0 <= q["a"] <= 3
            assert q["topic_tag"] in TAGS
            assert q["p_id"] not in seen_ids, ("duplicate p_id", q["p_id"])
            assert q["qe"].casefold() not in seen_en, ("duplicate qe", q["qe"])
            assert q["qh"].casefold() not in seen_hi, ("duplicate qh", q["qh"])
            seen_ids.add(q["p_id"]); seen_en.add(q["qe"].casefold()); seen_hi.add(q["qh"].casefold())
    return len(seen_ids)


def write_widget(widget: str, records: list[dict]):
    root = ROOT / ("trap_to_truth" if widget == "ttt" else "confusion_busters")
    grouped = defaultdict(lambda: defaultdict(list))
    for record in records:
        grouped[record["subject"]][record["chapter_slug"]].append(record)
    manifest_subjects = {}
    for subject, chapters in sorted(grouped.items()):
        title_en, title_hi = SUBJECT_TITLES[subject]
        chapter_map = {}
        for chapter_slug, subtopics in sorted(chapters.items(), key=lambda kv: min(x["chapter_no"] for x in kv[1])):
            subtopics.sort(key=lambda x: x["subtopic_no"])
            first = subtopics[0]
            subtopic_map = {}
            for record in subtopics:
                path = root / subject / chapter_slug / f"{record['slug']}.json"
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(json.dumps(record, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
                subtopic_map[record["slug"]] = {
                    "title_en": record["title_en"], "title_hi": record["title_hi"],
                    "topic_tag": record["topic_tag"], "file": str(path.relative_to(ROOT)),
                    "id": record["id"],
                }
            chapter_map[chapter_slug] = {
                "chapter_no": first["chapter_no"],
                "title_en": first["chapter_title_en"], "title_hi": first["chapter_title_hi"],
                "subtopics": subtopic_map,
            }
        manifest_subjects[subject] = {
            "title_en": title_en, "title_hi": title_hi, "chapters": chapter_map,
        }
    manifest = {
        "widget_type": "trap_to_truth" if widget == "ttt" else "confusion_buster",
        "version": 1,
        "subjects": manifest_subjects,
    }
    (root / "subjects.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def validate_cross_widget_uniqueness(ttt_records: list[dict], cb_records: list[dict]):
    def normalize(text: str) -> str:
        return " ".join(text.casefold().split())

    def questions(records: list[dict]):
        for record in records:
            yield from (record["trap_questions"] + record["rapid_mcqs"]
                        if record["widget_type"] == "trap_to_truth"
                        else record["drill_mcqs"])

    ttt = list(questions(ttt_records))
    cb = list(questions(cb_records))
    english_ttt = {normalize(q["qe"]) for q in ttt}
    hindi_ttt = {normalize(q["qh"]) for q in ttt}
    duplicate_en = english_ttt & {normalize(q["qe"]) for q in cb}
    duplicate_hi = hindi_ttt & {normalize(q["qh"]) for q in cb}
    assert not duplicate_en, ("TTT/CB duplicate English stems", sorted(duplicate_en)[:10])
    assert not duplicate_hi, ("TTT/CB duplicate Hindi stems", sorted(duplicate_hi)[:10])


def main():
    ttt_records = load_builders("ttt")
    cb_records = load_builders("cb")
    ttt_count = validate("ttt", ttt_records)
    cb_count = validate("cb", cb_records)
    validate_cross_widget_uniqueness(ttt_records, cb_records)
    write_widget("ttt", ttt_records)
    write_widget("cb", cb_records)
    print(f"ttt: emitted {len(ttt_records)} subtopics / {ttt_count} unique MCQs")
    print(f"cb: emitted {len(cb_records)} subtopics / {cb_count} unique MCQs")

if __name__ == "__main__":
    main()
