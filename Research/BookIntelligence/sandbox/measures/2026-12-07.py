"""Weekly measure, 2026-12-07 (question from story-engine, q_uyku_oncesi_kitaplarda_son_sayfanin_acil).

Rule (one number per book): does the TEXT of the last story page name a place or
object that the TEXT of the first story page named? Counted as: the two pages share at
least one content word (>= 4 letters, not a stopword, not a character name), compared on
a 5-letter stem so Turkish suffixes and English plurals still match. Picture-only
returns do not count; this is a text-only product (m005).

(a) analysed books in data/: bedtime books = story_types contains 'bedtime' or the
    craft ending is 'settling_to_sleep'; only complete analyses.
(b) today's engine, read-only from a main worktree (default /tmp/main):
    - P56 runtime v4 (the pinned package): 30 bedtime books, parentText.
    - optional: the 3 Dec engine audit dump (800 generated bedtime stories from main
      82f61e9), path given with --audit.

Prints X/Y per side and the shared words, never book text beyond single words.
Usage: python3 sandbox/measures/2026-12-07.py [--main /tmp/main] [--audit dump.json.gz]
"""
from __future__ import annotations

import argparse
import gzip
import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parents[2]  # Research/BookIntelligence
DATA = HERE / "data"

STOP = set("""
this that with they them then there their what when where your have will from into just
like said says some come came going goes very more over here look looks down back again
time ever every were been only also each much than onto upon little tiny night good
bir için gibi sonra çok daha her şey kadar yine biraz ama ile değil diye dedi şimdi önce
artık hiç bile bütün tüm sadece usulca yavaşça yavaş sessizce kendi onun ona onu sonra
""".split())
TOKEN = re.compile(r"[^\W\d_]+", re.UNICODE)


def stems(text: str, names: set[str]) -> set[str]:
    out = set()
    for raw in TOKEN.findall(text or ""):
        w = raw.lower().replace("’", "'")
        if len(w) < 4 or w in STOP or w in names:
            continue
        out.add(w[:5])
    return out


def name_words(chars) -> set[str]:
    words = set()
    for c in chars or []:
        for t in TOKEN.findall(str(c)):
            if t[:1].isupper():
                words.add(t.lower())
    return words


def books() -> list[tuple[str, bool, list[str]]]:
    rows = []
    for wf in sorted((DATA / "works").glob("*.json")):
        work = json.loads(wf.read_text())
        wid = work["work_id"]
        af, pf = DATA / "analyses" / f"{wid}.v1.json", DATA / "pages" / f"{wid}.v1.json"
        if not af.exists() or not pf.exists():
            continue
        an = json.loads(af.read_text())
        if an.get("status") != "complete":
            continue
        types = json.dumps((work.get("classification") or {}).get("story_types") or [])
        ending = ((an.get("craft") or {}).get("ending") or {}).get("type")
        if "bedtime" not in types and ending != "settling_to_sleep":
            continue
        pages = json.loads(pf.read_text())["pages"]
        names = set()
        for p in pages:
            names |= name_words(p.get("characters"))
        for c in an.get("characters") or []:
            names |= name_words([c.get("name") if isinstance(c, dict) else c])
        text = [p.get("text") or "" for p in pages if (p.get("metrics") or {}).get("words", len((p.get("text") or "").split()))]
        if len(text) < 2:
            continue
        shared = sorted(stems(text[0], names) & stems(text[-1], names))
        rows.append((wid, bool(shared), shared))
    return rows


def p56(main: Path) -> list[tuple[str, bool, list[str]]]:
    payload = json.loads((main / "Content/Pilots/five-friends-56-runtime-v4/payload.json").read_text())
    names = {c["name"].lower() for c in payload["companions"]} | {"deniz"}
    rows = []
    for b in payload["books"]:
        if b["mode"] != "bedtime":
            continue
        first, last = b["pages"][0]["parentText"], b["pages"][-1]["parentText"]
        shared = sorted(stems(first, names) & stems(last, names))
        rows.append((b["id"], bool(shared), shared))
    return rows


def audit(path: Path) -> list[tuple[str, bool, list[str]]]:
    d = json.load(gzip.open(path))
    names = {n["name"].lower() for n in d.get("names", [])} | {"yeliz", "tarçın", "kestane", "yıldız",
                                                                 "simit", "böğürtlen"}
    rows = []
    for s in d["corpus"]:
        if s["mode"] != "bedtime":
            continue
        first, last = s["pages"][0]["text"], s["pages"][-1]["text"]
        shared = sorted(stems(first, names) & stems(last, names))
        rows.append((f"{s['blueprint']}#{s['fingerprint']}", bool(shared), shared))
    return rows


def show(label: str, rows, detail: bool) -> None:
    x = sum(ok for _, ok, _ in rows)
    print(f"{label}: {x}/{len(rows)}")
    if detail:
        for wid, ok, shared in rows:
            print(f"  {'✓' if ok else '✗'} {wid}  {', '.join(shared) if shared else '—'}")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--main", default="/tmp/main")
    ap.add_argument("--audit")
    a = ap.parse_args()
    show("(a) kitaplar: son metin sayfası ilk metin sayfasındaki yeri/nesneyi adlandırıyor", books(), True)
    main_dir = Path(a.main)
    if (main_dir / "Content").exists():
        show("(b1) P56 v4 uyku kitapları", p56(main_dir), True)
    if a.audit:
        rows = audit(Path(a.audit))
        show("(b2) motor denetimi 3 Aralık, üretilmiş uyku masalları", rows, False)
        bps = {}
        for wid, ok, _ in rows:
            bp = wid.split("#")[0]
            bps.setdefault(bp, []).append(ok)
        print(f"     blueprint bazında (hepsi geçen): {sum(all(v) for v in bps.values())}/{len(bps)}")
        for bp, v in sorted(bps.items()):
            print(f"     {bp}: {sum(v)}/{len(v)}")


if __name__ == "__main__":
    main()
