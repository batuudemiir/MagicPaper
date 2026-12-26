"""Weekly measure, 2026-12-21 (question from `ba gaps`: quest 0/2 and lost-and-found 1/2 in 5-6).

Question: in search stories (the hero looks for a lost or sought thing), does the
hero go through at least TWO failed tries or stations before the find? If so,
should the 8-page search blueprints (pilot_library_v1.json, families `absence`
and `threshold`; BeatSequenceValidator.swift puts the resolution on the
penultimate page and the obstacle deadline two pages before it) leave room for
two failed tries instead of one?

Rule (one number per book): failed tries before the find = pages/stations where
the hero looks, asks or tries and does NOT yet get the sought thing, counted
before the page where it is found. A book passes at >= 2.

(a) Books. Beat labels alone cannot answer this: Searching for the Spirit of
    Spring labels its three stations FIRST_ATTEMPT/ESCALATION although each one
    succeeds. So the count is an analyst judgment read from each complete
    analysis's beat functions (data/analyses/*.json), written once in SEARCH_BOOKS
    below with the pages. Only books whose plot is a search for a sought thing
    are counted (quest / lost-and-found / "whose is it" mysteries); journeys
    with no sought object are left out. The script checks that every work id
    exists and has a complete analysis.
(b) Engine, read-only from a main worktree (default /tmp/main):
    - every blueprint in StoryEngine/Sources/StoryEngine/Resources/blueprints/
      pilot_library_v1.json of family `absence` or `threshold`; failed tries =
      pages between `commit`/`hesitate` and the resolution whose beat is one of
      first_attempt, small_step, obstacle_raises, belief_fails, persist,
      patient_wait (the engine_mapping.json targets of FIRST_ATTEMPT,
      COMPLICATION, ESCALATION). The turn beats (retrace, ask_for_help, insight,
      find_own_courage, cooperative_effort) are the way to the find, not a
      failure. Caveat (checked 2026-12-22 in StoryBeat.swift): `persist` and
      `patient_wait` produce `solutionKnown`, so the engine treats them as the
      turn too; `persist` text sums up several unseen tries on one page. Counted
      strictly (one concrete failed place per page), no 5-6 blueprint has two.
      The validator's liveness rule (each page must produce state read later)
      and the obstacle deadline leave room for exactly one failed-try page in 8.
    - P56 v5 adventure structures (Content/Pilots/five-friends-56-runtime-v5):
      only a3 (retrace, lost handkerchief) is a search; its page moves are read
      and moves named first_* or *_trial counted as failed tries.

Prints numbers and work ids only, never book text.
Usage: python3 sandbox/measures/2026-12-21.py [--main /tmp/main]
"""
from __future__ import annotations

import argparse
import collections
import json
from pathlib import Path

HERE = Path(__file__).resolve().parents[2]  # Research/BookIntelligence
DATA = HERE / "data"

# work id -> (failed tries before the find, pages of the failed tries, find page)
SEARCH_BOOKS = {
    # this run (2026-12-21)
    "w_tortoise_finds_his_home_fowler": (4, "2,3-4,5-6,7-8", 11),
    "w_lost_laugh_preen": (3, "2,3,4", 9),
    "w_pako_the_pigeon_disappears_kasongo": (2, "5,6", 9),
    "w_searching_for_the_spirit_of_spring_mahlaba": (0, "stations 5-6,7-9,10-11 all succeed", 12),
    # earlier runs, re-read from their beat functions
    "w_the_lost_ball_mustafa": (3, "5-6 bed,7-8 desk,9-12 clothes", 17),
    "w_house_for_mouse_fry": (3, "3-4,5-6,7-8", 11),
    "w_fifi_and_teddy_letsapa": (2, "6,7", 10),
    "w_catch_that_cat_pirie": (4, "3,4,5-7", 10),
    "w_who_ate_my_hat_shea": (3, "3,4-5,6", 7),
    "w_egg_lawrence": (4, "2-3,4-9", 10),
    "w_can_we_eat_a_rainbow_drew": (7, "2,3-9 one wrong find per colour", 10),
    "w_bohlales_adventure_ambrosano": (2, "7-9 river,10-11 cave", 13),
    "w_clever_pig_koenig": (1, "2", 3),
}

FAIL_BEATS = {"first_attempt", "small_step", "obstacle_raises", "belief_fails", "persist", "patient_wait"}
START_BEATS = {"commit", "hesitate"}
FIND_BEATS = {"succeed", "restore"}


def band_of(work_id: str) -> str:
    w = json.loads((DATA / "works" / f"{work_id}.json").read_text())
    return (w.get("classification") or {}).get("age_band") or "?"


def measure_books():
    rows = []
    for wid, (n, pages, find) in SEARCH_BOOKS.items():
        analyses = sorted((DATA / "analyses").glob(f"{wid}.v*.json"))
        if not analyses or json.loads(analyses[-1].read_text()).get("status") != "complete":
            raise SystemExit(f"{wid}: no complete analysis")
        rows.append((band_of(wid), wid, n, pages, find))
    return rows


def measure_blueprints(main: Path):
    lib = json.loads((main / "StoryEngine/Sources/StoryEngine/Resources/blueprints/pilot_library_v1.json").read_text())
    rows = []
    for b in lib["blueprints"]:
        if b.get("family") not in ("absence", "threshold"):
            continue
        beats = [(p["pageNumber"], {p.get("beat"), p.get("supportingBeat")} - {None}) for p in b["pages"]]
        start = next((pg for pg, bs in beats if bs & START_BEATS), 0)
        find = next((pg for pg, bs in beats if bs & FIND_BEATS), None)
        fails = [pg for pg, bs in beats if start < pg < (find or 99) and bs & FAIL_BEATS]
        rows.append((b.get("ageRange"), b["family"], b["id"], len(fails), fails, find, b.get("pageCount")))
    return rows


def measure_p56(main: Path):
    p = json.loads((main / "Content/Pilots/five-friends-56-runtime-v5/payload.json").read_text())
    s = next(x for x in p["structures"] if x["blueprintID"] == "pilot56_blueprint_a3_v1")
    moves = s["pageMoves"]
    fails = [i + 1 for i, m in enumerate(moves) if m.startswith("first_") or m.endswith("_trial")]
    find = next(i + 1 for i, m in enumerate(moves) if m.endswith("_recovered"))
    books = sum(1 for b in p["books"] if b["structureID"] == "A3")  # books name the structure by plan label
    return len(fails), find, books


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--main", default="/tmp/main")
    a = ap.parse_args()

    rows = measure_books()
    by_band = collections.defaultdict(lambda: [0, 0])
    for band, wid, n, pages, find in rows:
        by_band[band][1] += 1
        by_band[band][0] += n >= 2
    passed = sum(1 for r in rows if r[2] >= 2)
    print(f"(a) books: {passed}/{len(rows)} search books have >= 2 failed tries before the find")
    for band in sorted(by_band):
        print(f"    {band}: {by_band[band][0]}/{by_band[band][1]}")
    for band, wid, n, pages, find in sorted(rows):
        print(f"      {band} {wid}: {n} failed ({pages}), find p{find}")

    main_dir = Path(a.main)
    if not main_dir.exists():
        print(f"(b) engine: {main_dir} missing; run `git worktree add /tmp/main origin/main`")
        return
    bp = measure_blueprints(main_dir)
    print(f"(b) engine blueprints (absence + threshold): {sum(r[3] >= 2 for r in bp)}/{len(bp)} have >= 2 failed tries")
    for band in ("3-4", "5-6", "7-8", "9-10"):
        sel = [r for r in bp if r[0] == band]
        print(f"    {band}: {sum(r[3] >= 2 for r in sel)}/{len(sel)}")
    for r in sorted(bp):
        print(f"      {r[0]} {r[1]:9} {r[2]}: {r[3]} failed {r[4]}, find p{r[5]} of {r[6]}")
    n, find, books = measure_p56(main_dir)
    print(f"(b) P56 v5 a3 retrace (the only search structure): {n} failed tries, find p{find} of 8; {books} books -> "
          f"{books if n >= 2 else 0}/{books} pass")


if __name__ == "__main__":
    main()
