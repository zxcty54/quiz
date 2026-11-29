# -*- coding: utf-8 -*-
"""Shared builder for the ten planned Indian Economy chapters.

Content comes from the chapter data modules; rendering is done by rich_factory
so that stems, options and prose are varied instead of a single template.
"""
from economy_ch1_3_data import CHAPTERS as C13
from economy_ch3_data import CHAPTER as C3
from economy_ch4_6_data import CHAPTERS as C46
from economy_ch7_10_data import CHAPTERS as C710
from rich_factory import build_chapter

CHAPTERS = {**C13, 3: C3, **C46, **C710}


def make_ttt(chapter_no):
    return build_chapter("economy", "eco", CHAPTERS[chapter_no], chapter_no, CHAPTERS, "ttt")


def make_cb(chapter_no):
    return build_chapter("economy", "eco", CHAPTERS[chapter_no], chapter_no, CHAPTERS, "cb")
