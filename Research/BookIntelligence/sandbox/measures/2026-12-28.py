"""Weekly measure, 2026-12-28 (monthly "thought-provoking books" focus, WEEKLY_LOOP.md).

Question: may a non-bedtime story close by turning to the listener with an open
question or invitation (beat_warm_close.json, beat_carry_forward.json,
beat_self_recognize.json; CalmEnding.swift forbids it in series episodes only)?

Rule, on the LAST PAGE WITH WORDS of each non-bedtime book:
  turn = the narrator, outside dialogue, asks the listener or invites them with
         "you" / an inviting "we" (strict). An inclusive "we/us" statement that
         invites nothing is reported apart (soft).
  open = a question is left unanswered there, whoever asks it.
(a) Books: regexes cannot tell narrator from character reliably (unmarked speech,
    generic "you"), so the positives below are analyst judgments from reading the
    last text of every book. All other books with text count as "no".
    Bedtime = classification story_types contains "bedtime".
(b) Engine, read-only main worktree: every closing variant outside templates/bedtime
    and templates/series, P56 v5 last pages (adventure + learning), and published
    Originals. turn = "?" or a second-person pronoun outside quotes; open = any "?".
    Second-person verb endings were also searched by hand on 2026-12-29: none.
    A share of LINES in the corpus, not of stories generated.
Prints numbers and ids only, never book text.
Usage: python3 sandbox/measures/2026-12-28.py [--main /tmp/main]
"""
from __future__ import annotations

import argparse
import collections
import json
import re
from pathlib import Path

DATA = Path(__file__).resolve().parents[2] / "data"
TURN = {"w_can_we_eat_a_rainbow_drew", "w_lets_go_looking_ngaba", "w_tiny_seed_rijsdijk"}
SOFT = {"w_dancers_tale_klerk", "w_look_up_thorpe"}
OPEN = {"w_lets_go_looking_ngaba", "w_oyisa_and_the_giant_tree_madanda", "w_khumos_big_trip_sedibe",
        "w_trip_to_the_tap_mandoyi", "w_going_places_reeves"}
SKIP = {"w_millions_of_cats_gag"}  # last page text is OCR noise
THIS_RUN = {"w_one_in_the_middle_paxton", "w_how_to_tame_a_monster_beckbessinger", "w_look_up_thorpe",
            "w_my_dream_in_the_drawer_strydom", "w_what_if_zinn"}
# feeling/wonder/no-plot books (an analyst list, drawn up after the endings were known: illustration, not a test)
REFLECTIVE = THIS_RUN | {"w_my_inside_weather_thorpe", "w_lets_go_looking_ngaba", "w_grumpy_cloud_ditlhareng",
                         "w_imagine_martins", "w_memory_tree_goldridge"}
YOU = re.compile(r"\b(sen|sence|senin|sana|seni|sende|senden|siz|sizce|sizin|size)\b", re.I)


def books():
    rows, textless = [], []
    for f in sorted((DATA / "analyses").glob("*.json")):
        a = json.loads(f.read_text())
        wid = a["work_id"]
        if a.get("status") != "complete" or wid in SKIP:
            continue
        cls = json.loads((DATA / "works" / f"{wid}.json").read_text())["classification"]
        if "bedtime" in cls["story_types"]:
            continue
        pages = json.loads((DATA / "pages" / f.name).read_text())["pages"]
        if any(p.get("text") for p in pages):
            rows.append((cls["age_band"], wid))
        else:
            textless.append(wid)
    ids = {w for _, w in rows}
    missing = (TURN | SOFT | OPEN) - ids
    if missing:
        raise SystemExit(f"coded books not among non-bedtime text books: {missing}")
    return rows, textless


def flags(text: str):
    narr = re.sub(r'["“][^"”]*["”]', "", text)
    return bool("?" in narr or YOU.search(narr)), "?" in text


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--main", default="/tmp/main")
    root = Path(ap.parse_args().main)

    rows, textless = books()
    n = len(rows)
    ids = {w for _, w in rows}
    print(f"(a) non-bedtime books with text: {n} ({len(textless)} wordless left out)")
    print(f"    turn to listener, strict {len(TURN)}/{n}; with inclusive 'we' {len(TURN | SOFT)}/{n}")
    print(f"    open question left {len(OPEN)}/{n}; turn, soft or open {len(TURN | SOFT | OPEN)}/{n}")
    for band in sorted({b for b, _ in rows}):
        s = {w for b, w in rows if b == band}
        print(f"    {band}: strict {len(s & TURN)}/{len(s)}, open {len(s & OPEN)}/{len(s)}")
    r = REFLECTIVE & ids
    print(f"    reflective kind: strict {len(r & TURN)}/{len(r)}; this run {len(THIS_RUN & TURN)}/{len(THIS_RUN)}")

    tpl = root / "StoryEngine/Sources/StoryEngine/Resources/templates"
    tot = collections.Counter()
    for f in sorted(tpl.rglob("*.json")):
        if {"bedtime", "series"} & set(f.parts) or not re.search("warm_close|carry_forward|self_recognize", f.name):
            continue
        vs = [flags(v["text"]) for v in json.loads(f.read_text())["variants"]]
        tot.update(n=len(vs), turn=sum(t for t, _ in vs), open=sum(o for _, o in vs))
    print(f"(b) engine closing lines: turn {tot['turn']}/{tot['n']}; any question (all in dialogue) {tot['open']}/{tot['n']}")
    p56 = json.loads((root / "Content/Pilots/five-friends-56-runtime-v5/payload.json").read_text())["books"]
    ends = [flags(json.loads(b["authoredBookJSON"])["pages"][-1]["text"]) for b in p56 if b["mode"] != "bedtime"]
    print(f"    P56 v5: turn {sum(t for t, _ in ends)}/{len(ends)}; any question {sum(o for _, o in ends)}/{len(ends)}")
    for f in sorted((root / "Content/Originals/published").glob("*/tale.json")):
        t = json.loads(f.read_text())
        if t["mode"] != "bedtime":
            print(f"    Original {t['slug']}: turn {flags(t['pages'][-1])[0]}")


if __name__ == "__main__":
    main()
