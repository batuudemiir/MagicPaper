"""Weekly measure, 2026-12-15 (question from story-engine, q_7_8_yas_kitaplarinda_detective_jj_bohlal).

Question: should the 7-8 sentence ceiling (14 words, ContentPrimitives.swift
AgeBand.maxSentenceWords, checked in DeterministicValidators.swift) open only on
certain page roles (climax, explanation, final)?

Rule (one number per book): the share of TEXT pages whose longest sentence is over
14 words (stored page metric `longest_sentence`, computed by the CLI's splitter).
A book "breaks 14" when that share is > 0. For every long page the beat is recorded,
so the second number is where the long sentences sit:
  role group "open"  = SETUP, HOOK (world-building, "long ago")
  role group "peak"  = CLIMAX, TURN, ESCALATION, COMPLICATION, PROBLEM, FIRST_ATTEMPT
  role group "close" = SOLUTION, EMOTIONAL_PAYOFF, ENDING (explanation, final)
  other              = DISCOVERY, DESIRE, None

(a) analysed books in data/ (complete analyses only, published 2000 or later), split by analyst age band.
(b) today's engine, read-only from a main worktree (default /tmp/main): every 7-8
    beat variant (templates/**/beat_*age7*.json, ageBand "7-8"), sentence lengths
    split the same simple way (. ! ? …), {{slots}} counted as one word.
    Turkish is agglutinative, so 14 Turkish words carry more than 14 English words;
    the engine number is a floor check, not a like-for-like comparison.

Prints X/Y and beat counts only, never book text.
Usage: python3 sandbox/measures/2026-12-15.py [--main /tmp/main]
"""
from __future__ import annotations

import argparse
import collections
import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parents[2]  # Research/BookIntelligence
DATA = HERE / "data"
CEILING = 14

GROUP = {
    "SETUP": "open", "HOOK": "open",
    "CLIMAX": "peak", "TURN": "peak", "ESCALATION": "peak", "COMPLICATION": "peak",
    "PROBLEM": "peak", "FIRST_ATTEMPT": "peak",
    "SOLUTION": "close", "EMOTIONAL_PAYOFF": "close", "ENDING": "close",
}


def books():
    for pf in sorted((DATA / "pages").glob("*.json")):
        pages = json.loads(pf.read_text())
        work_id = pages["work_id"]
        af = DATA / "analyses" / pf.name
        if not af.exists() or json.loads(af.read_text()).get("status") != "complete":
            continue
        work = json.loads((DATA / "works" / f"{work_id}.json").read_text())
        if (work.get("first_publication_year") or 9999) < 2000:
            continue  # older public-domain books are a separate population (SOURCES.md)
        band = (work.get("classification") or {}).get("age_band") or "?"
        yield work_id, band, pages["pages"]


def measure_books():
    per_band = collections.defaultdict(lambda: [0, 0])  # band -> [books breaking, books]
    pages_band = collections.defaultdict(lambda: [0, 0])  # band -> [long pages, text pages]
    groups = collections.defaultdict(collections.Counter)
    beats = collections.defaultdict(collections.Counter)
    detail = []
    for work_id, band, pages in books():
        text_pages = [p for p in pages if (p.get("metrics") or {}).get("words", 0) > 0]
        if not text_pages:
            continue
        long_pages = [p for p in text_pages if p["metrics"].get("longest_sentence", 0) > CEILING]
        per_band[band][1] += 1
        per_band[band][0] += bool(long_pages)
        pages_band[band][0] += len(long_pages)
        pages_band[band][1] += len(text_pages)
        for p in long_pages:
            groups[band][GROUP.get(p.get("beat"), "other")] += 1
            beats[band][p.get("beat") or "None"] += 1
        if long_pages:
            detail.append((band, work_id, len(long_pages), len(text_pages),
                           [f"p{p['page']}:{p.get('beat')}:{p['metrics']['longest_sentence']}" for p in long_pages]))
    return per_band, pages_band, groups, beats, detail


SPLIT = re.compile(r"(?<=[.!?…])\s+")
SLOT = re.compile(r"\{\{[^}]+\}\}")


def sentence_lengths(text: str) -> list[int]:
    text = SLOT.sub("X", text)
    return [len(s.split()) for s in SPLIT.split(text.strip()) if s.strip()]


def measure_engine(main: Path):
    root = main / "StoryEngine/Sources/StoryEngine/Resources/templates"
    variants = long_variants = sentences = long_sentences = 0
    by_beat = collections.Counter()
    longest = 0
    for f in sorted(root.rglob("*.json")):
        try:
            d = json.loads(f.read_text())
        except (ValueError, UnicodeDecodeError):
            continue
        if not isinstance(d, dict) or d.get("ageBand") != "7-8":
            continue
        for v in d.get("variants", []):
            lens = sentence_lengths(v.get("text", ""))
            if not lens:
                continue
            variants += 1
            sentences += len(lens)
            over = [n for n in lens if n > CEILING]
            long_sentences += len(over)
            longest = max(longest, max(lens))
            if over:
                long_variants += 1
                by_beat[d.get("beat", "?")] += 1
    return variants, long_variants, sentences, long_sentences, longest, by_beat


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--main", default="/tmp/main")
    a = ap.parse_args()

    per_band, pages_band, groups, beats, detail = measure_books()
    total = [sum(v[0] for v in per_band.values()), sum(v[1] for v in per_band.values())]
    print(f"(a) books: {total[0]}/{total[1]} books have at least one text page with a sentence over {CEILING} words")
    for band in sorted(per_band):
        b, p = per_band[band], pages_band[band]
        print(f"    {band}: books {b[0]}/{b[1]}, long pages {p[0]}/{p[1]}, "
              f"roles {dict(groups[band])}, beats {dict(beats[band])}")
    all_groups = collections.Counter()
    for g in groups.values():
        all_groups.update(g)
    print(f"    long pages by role, all bands: {dict(all_groups)}")
    for row in detail:
        print("     ", *row)

    main_dir = Path(a.main)
    if not main_dir.exists():
        print(f"(b) engine: {main_dir} missing; run `git worktree add /tmp/main origin/main`")
        return
    v, lv, s, ls, longest, by_beat = measure_engine(main_dir)
    print(f"(b) engine 7-8 beat variants: {lv}/{v} variants have a sentence over {CEILING} words "
          f"({ls}/{s} sentences); longest {longest}; by beat {dict(by_beat)}")


if __name__ == "__main__":
    main()
