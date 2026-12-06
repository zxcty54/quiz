# -*- coding: utf-8 -*-
"""Builders for Geography chapters 1-8.

Chapter 1 lives in its own module, so make_ttt()/make_cb() keep their
no-argument signature; chapters 2-8 go through make_chapter_*().
"""
from geography_ch1_data import CHAPTER as CHAPTER_1
from geography_ch2_4_data import CHAPTERS as CHAPTERS_2_4
from geography_ch5_8_data import CHAPTERS as CHAPTERS_5_8
from rich_factory import build_chapter

CHAPTERS = {1: CHAPTER_1, **CHAPTERS_2_4, **CHAPTERS_5_8}


def _get_chapter(n):
    return CHAPTERS[n]


def make_ttt():
    return build_chapter("geography", "geo", CHAPTER_1, 1, CHAPTERS, "ttt")


def make_cb():
    return build_chapter("geography", "geo", CHAPTER_1, 1, CHAPTERS, "cb")


def make_chapter_ttt(n):
    return build_chapter("geography", "geo", _get_chapter(n), n, CHAPTERS, "ttt")


def make_chapter_cb(n):
    return build_chapter("geography", "geo", _get_chapter(n), n, CHAPTERS, "cb")
