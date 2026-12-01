"""Weekly measure, 2026-12-01.

Question (story-engine, q_uyku_oncesi_kitaplarda_son_sayfanin_acil): does the last page of a
bedtime story return to the opening IN THE TEXT?

Rule (one number per book): R = the number of content-word stems that the first story-text page
and the last story-text page share, leaving out function words and the proper names of the
characters (the hero's name alone is not a return). A book "returns in text" when R >= 1.
A stem is the first 5 letters of a word of 4+ letters (crude, but it lets Turkish suffixes such as
Oda / Oda'da and English plurals match). Shared stems are printed so a reader can check them.

(a) every analysed book in data/ with stored text; bedtime set = story_types has bedtime/sleep or
    craft.ending.type == settling_to_sleep.
(b) today's engine: the P56 runtime package on main (Content/Pilots/five-friends-56-runtime-v4),
    bedtime books, page templateText; also the page settingID of first vs last page.

Run: python3 Research/BookIntelligence/sandbox/measures/2026-12-01.py [/tmp/main]
"""
import glob
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parents[2]  # Research/BookIntelligence
MAIN = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/main")

STOP = set("""
a an the and but or so if then than that this these those there here their they them he she it his her its
we our you your i me my mine was were is are be been being am do does did have has had not no yes all
with from into onto upon over under about after before again very just only also too some any every each
what when where which who whom why how one two three said says say like little big time now still soon
will would could should can may might must shall out off down back away came come comes going goes went
get got make made look looked see saw know knew want wanted good night goodnight
bir ve ile da de ki bu şu o çok daha gibi için ama sonra şimdi her hiç bile kadar diye dedi oldu olan
""".split())

WORD = re.compile(r"[^\W\d_]+", re.UNICODE)


def stems(text, names):
    out = set()
    for w in WORD.findall(text.replace("{{child.name}}", " ")):
        lw = w.lower().replace("'", "")
        if len(lw) < 4 or lw in STOP or lw in names:
            continue
        out.add(lw[:5])
    return out


def trigrams(text):
    ws = [w.lower() for w in WORD.findall(text.replace("{{child.name}}", "CHILD"))]
    return {" ".join(ws[i:i + 3]) for i in range(len(ws) - 2)}


# Hand check of the bedtime set (first vs last story-text page, read by the analyst on 2026-12-01).
# marker: place_name | object | opening_line (exact or varied repeat of an opening line) |
#         picture_only (text names only the hero; place returns in the picture) | none
MANUAL_BEDTIME = {
    "w_baby_babble_graham": "none",                 # 2019, new this run: opens on shoes, ends on sleep; nothing from p1 returns
    "w_bathtub_safari_chemaly": "opening_line",     # Mom's opening instruction comes back as her closing words
    "w_beautiful_day_bregin": "picture_only",       # opens waking in bed, ends asleep in bed on a wordless page
    "w_clever_pig_koenig": "picture_only",          # last text names only the pigs; sty/carrot return on p11 and in the picture
    "w_good_night_monu_karthik": "opening_line",    # the opening page's closing good-night line is the last page
    "w_goodnight_tinku_nambiar": "object",          # the bright moon of the first page shines on the last
    "w_house_for_mouse_fry": "picture_only",        # text names only Mouse; the closing picture repeats the night hills
    "w_i_can_do_it_mathe": "object",                # the wheelchair of the first page; place changes (garden -> bed)
    "w_kottavi_raja_and_his_sleepy_kingdom_sampathkumar": "none",  # court -> the whole city; no anchor repeated
    "w_nana_and_i_nilekani": "opening_line",        # the opening pair and its can/can't pattern, varied
    "w_sweet_dreams_amaya": "object",               # the sweets of the opening dream world
}


def name_set(chars):
    names = set()
    for c in chars or []:
        n = (c.get("name") or "")
        if n[:1].isupper():
            for part in WORD.findall(n):
                if part[:1].isupper():
                    names.add(part.lower())
    return names


def books():
    rows = []
    for f in sorted((HERE / "data/pages").glob("*.json")):
        d = json.loads(f.read_text())
        wid = d["work_id"]
        af = HERE / "data/analyses" / f.name
        wf = HERE / "data/works" / f"{wid}.json"
        if not af.exists() or not wf.exists():
            continue
        a = json.loads(af.read_text())
        if a.get("status") != "complete":
            continue
        w = json.loads(wf.read_text())
        cls = w.get("classification") or {}
        ending = ((a.get("craft") or {}).get("ending") or {}).get("type")
        bedtime = bool({"bedtime", "sleep"} & set(cls.get("story_types") or [])) or ending == "settling_to_sleep"
        text_pages = [p for p in d["pages"] if (p.get("text") or "").strip()]
        if len(text_pages) < 2:
            rows.append((wid, bedtime, None, [], None, w.get("first_publication_year")))
            continue
        names = name_set(a.get("characters"))
        first, last = text_pages[0], text_pages[-1]
        shared = sorted(stems(first["text"], names) & stems(last["text"], names))
        shared += sorted("'" + t + "'" for t in trigrams(first["text"]) & trigrams(last["text"]))
        final = d["pages"][-1]
        wordless_end = not (final.get("text") or "").strip()
        rows.append((wid, bedtime, len(shared), shared, wordless_end, w.get("first_publication_year")))
    return rows


def engine():
    payload = json.loads((MAIN / "Content/Pilots/five-friends-56-runtime-v4/payload.json").read_text())
    comp = {c["id"]: c["name"] for c in payload["companions"]}
    places = {x["id"]: x.get("displayName") for x in payload["settings"]}
    rows = []
    for b in payload["books"]:
        pages = sorted(b["pages"], key=lambda p: p["number"])
        names = {comp.get(b.get("companionID"), "").lower()}
        f, l = pages[0], pages[-1]
        props = lambda p: {m["label"] for m in (p.get("semantics") or {}).get("propMentions", [])}
        anchors = [f"object:{x}" for x in sorted(props(f) & props(l))]
        place = places.get(f.get("settingID"))
        if place and place.lower() in f["templateText"].lower() and place.lower() in l["templateText"].lower():
            anchors.append(f"place:{place}")
        anchors += [f"line:'{t}'" for t in sorted(trigrams(f["templateText"]) & trigrams(l["templateText"]))]
        loose = sorted(stems(f["templateText"], names) & stems(l["templateText"], names))
        rows.append((b["id"], b["mode"], len(anchors), anchors, f.get("settingID") == l.get("settingID"),
                     l.get("intensity"), loose))
    return rows


def main():
    rows = books()
    measured = [r for r in rows if r[2] is not None]
    print("(a) analysed books")
    for wid, bed, n, shared, wordless, year in rows:
        tag = "bedtime" if bed else "other"
        if n is None:
            print(f"  {wid:58s} {tag:8s} no stored text: not measured")
        else:
            print(f"  {wid:58s} {tag:8s} R={n} {'PASS' if n else 'fail'} {shared}{' (final page wordless)' if wordless else ''}")
    for label, sel in (("bedtime", True), ("other", False)):
        grp = [r for r in measured if r[1] == sel]
        print(f"  {label}: {sum(1 for r in grp if r[2] >= 1)}/{len(grp)} return to the opening in text (R>=1)")
    print(f"  all: {sum(1 for r in measured if r[2] >= 1)}/{len(measured)}")
    print("  hand check, bedtime set (marker per book):")
    for wid, m in MANUAL_BEDTIME.items():
        print(f"    {wid:58s} {m}")
    inText = sum(1 for m in MANUAL_BEDTIME.values() if m in ("place_name", "object", "opening_line"))
    print(f"  bedtime, hand check: {inText}/{len(MANUAL_BEDTIME)} return in text; "
          f"{sum(1 for m in MANUAL_BEDTIME.values() if m == 'place_name')}/{len(MANUAL_BEDTIME)} by naming the place; "
          f"{sum(1 for m in MANUAL_BEDTIME.values() if m == 'picture_only')} picture only; "
          f"{sum(1 for m in MANUAL_BEDTIME.values() if m == 'none')} none")
    print("(b) today's engine: P56 runtime-v4")
    eng = engine()
    for bid, mode, n, shared, same_setting, inten, loose in eng:
        if mode == "bedtime":
            print(f"  {bid:36s} R={n} {'PASS' if n else 'fail'} same_setting={same_setting} "
                  f"last_intensity={inten} {shared} loose={loose}")
    for mode in ("bedtime", "learning", "adventure"):
        grp = [r for r in eng if r[1] == mode]
        print(f"  {mode}: {sum(1 for r in grp if r[2] >= 1)}/{len(grp)} return in text (place, object or line); "
              f"{sum(1 for r in grp if any(a.startswith('place:') for a in r[3]))}/{len(grp)} name the place; "
              f"{sum(1 for r in grp if r[6])}/{len(grp)} share any content stem; "
              f"{sum(1 for r in grp if r[4])}/{len(grp)} same setting first/last")


if __name__ == "__main__":
    main()
