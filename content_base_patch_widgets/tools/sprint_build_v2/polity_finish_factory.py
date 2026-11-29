# -*- coding: utf-8 -*-
"""Shared generator for the Polity chapters 5-8 sprint data.

Chapters 1-4 are hand-authored by their own builders and are untouched here.
"""
from polity_finish_data import CHAPTERS
from rich_factory import build_chapter


def make_ttt(chapter_no):
    return build_chapter("polity", "pol", CHAPTERS[chapter_no], chapter_no, CHAPTERS, "ttt")


def make_cb(chapter_no):
    return build_chapter("polity", "pol", CHAPTERS[chapter_no], chapter_no, CHAPTERS, "cb")
