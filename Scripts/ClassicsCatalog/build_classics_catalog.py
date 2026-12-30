#!/usr/bin/env python3
"""Günlük kataloğunu (FAZ 20) kaynak dosyalardan kurar.

Girdi:  Content/Classics/tales/*.json, Content/Classics/series/*.json,
        Content/Classics/art/<slug>/ (isteğe bağlı sayfa resimleri),
        Content/Classics/covers.json
Çıktı:  MagicPaper/Models/Classics/classics_catalog.json (pakete girer)

Id'ler slug'dan türetilir (uuid5), her çalıştırmada aynıdır: çocukların
okuma defteri id ile tutulduğu için slug değiştirmek ilerlemeyi sıfırlar.

Kullanım: python3 Scripts/ClassicsCatalog/build_classics_catalog.py
"""
import glob, json, os, sys, uuid
from original_illustrations import build_page_illustrations

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "Content", "Classics")
OUT = os.path.join(ROOT, "MagicPaper", "Screens", "Gunluk", "Model", "classics_catalog.json")
CLASSIC_ASSETS = os.path.join(ROOT, "MagicPaper", "Assets.xcassets", "Classics")
NS = uuid.UUID("6d1f0c5e-6a47-4b8a-9f2e-0d4a6a47b820")

def uid(slug): return str(uuid.uuid5(NS, "classic:" + slug)).upper()
def load(p): return json.load(open(p, encoding="utf-8"))

covers = load(os.path.join(SRC, "covers.json"))
# Yayından çekilenler (withheld.json): kaynak dosyası durur, kataloğa girmez.
# Bir seri slug'ı bütün bölümlerini çeker.
WITHHELD_PATH = os.path.join(SRC, "withheld.json")
withheld = set(load(WITHHELD_PATH)["withheld"]) if os.path.exists(WITHHELD_PATH) else set()
pending = set(covers["pending"]) - withheld
credit_pending = covers["pendingCredit"]

def cover_fields(slug):
    meta = covers["covers"].get(slug)
    if meta is None and slug not in pending:
        sys.exit(f"kapak bilgisi yok: {slug} (covers.json'a ekle ya da pending'e koy)")
    focus = (meta or {}).get("focus", [0.5, 0.4])
    return {"cover": "classic-" + slug, "coverFocus": {"x": focus[0], "y": focus[1]},
            "coverCredit": (meta or {}).get("credit", credit_pending)}

series_list, series_ids = [], {}
for p in sorted(glob.glob(os.path.join(SRC, "series", "*.json"))):
    s = load(p)
    if s["slug"] in withheld: continue
    series_ids[s["slug"]] = uid(s["slug"])
    series_list.append({"id": series_ids[s["slug"]], "slug": s["slug"], "title": s["title"],
                        "byline": s["byline"], "ageMin": s["ageMin"], "ageMax": s["ageMax"],
                        "summary": s["summary"], "shelves": s["shelves"], **cover_fields(s["slug"]),
                        "attribution": s["attribution"], "bookTitle": s["bookTitle"], "unitName": s["unitName"]})

def order(path):
    t = load(path)
    return (t.get("series") or "", t.get("episode") or 0, os.path.basename(path))

tales = []
for p in sorted(glob.glob(os.path.join(SRC, "tales", "*.json")), key=order):
    t = load(p)
    sid = t.get("series")
    if t["slug"] in withheld or sid in withheld: continue
    if sid and sid not in series_ids: sys.exit(f"{p}: seri yok: {sid}")
    cov = cover_fields(sid or t["slug"])
    art = os.path.join(SRC, "art", t["slug"])
    if os.path.isdir(art):
        try:
            t["soft"]["illustrations"] = build_page_illustrations(art, t["slug"], len(t["soft"]["pages"]),
                                                                  CLASSIC_ASSETS, prefix="classic")
        except (ValueError, OSError) as error:
            sys.exit(str(error))
    tales.append({"id": uid(t["slug"]), "slug": t["slug"], "title": t["title"], "origin": t["origin"],
                  "byline": t["byline"], "ageMin": t["ageMin"], "ageMax": t["ageMax"], "minutes": t["minutes"],
                  "summary": t["summary"], "shelves": t.get("shelves") or [], **cov,
                  "attribution": t["attribution"], "soft": t["soft"], "classic": t.get("classic"),
                  "seriesID": series_ids.get(sid), "episode": t.get("episode")}
                 | ({"partnerLogo": t["partnerLogo"]} if t.get("partnerLogo") else {}))

# Bölümü çekilen serilerde numaralar 1'den ardışık kalsın (id değişmez, okuma defteri korunur).
for sid in series_ids.values():
    episodes = sorted((t for t in tales if t["seriesID"] == sid), key=lambda t: t["episode"] or 0)
    for number, t in enumerate(episodes, 1):
        t["episode"] = number

# Önce tek masallar, sonra seri bölümleri (katalog sırası raflarda görünen sıradır).
tales.sort(key=lambda t: (t["seriesID"] is not None, t["seriesID"] or "", t["episode"] or 0))
standalone_order = ["rapunzel", "kirmizi-baslikli-kiz", "pamuk-prenses", "kulkedisi", "hansel-ile-gretel",
                    "kurbaga-prens", "uyuyan-guzel", "alti-kugu", "pamuk-ile-gul", "rumpelstiltskin",
                    "kaz-cobani-kiz", "ormandaki-ev", "ayakkabici-ile-cuceler", "bremen-mizikacilari",
                    "cirkin-ordek-yavrusu", "tavsan-ile-kaplumbaga", "kadife-tavsan",
                    "uc-turunclar", "billur-kosk", "zumruduanka"]
rank = {s: i for i, s in enumerate(standalone_order)}
tales.sort(key=lambda t: (t["seriesID"] is not None, rank.get(t["slug"], 999), t["seriesID"] or "", t["episode"] or 0))
series_order = ["keloglan", "nasreddin-hoca", "dede-korkut-bamsi-beyrek", "karagoz-ile-hacivat", "kelile-ve-dimne"]
series_list.sort(key=lambda s: series_order.index(s["slug"]) if s["slug"] in series_order else 999)

# MagicPaper Original (karar: 13 Kasım 2026, Batuhan: şimdilik uzaktan akış yok, masallar uygulamayla
# gelir). Onaylanmış masallar Content/Originals/published/<slug>/ altında: tale.json + cover.jpg.
# Id masalın kendi id'si (okuma defteri onunla tutulur); kapak asset kataloğuna kopyalanır.
ORIGINALS = os.path.join(ROOT, "Content", "Originals", "published")
ASSETS = os.path.join(ROOT, "MagicPaper", "Assets.xcassets", "Originals")
# Stüdyo seslendirmesi (20 Kasım 2026): published/<slug>/narration/page-NN.m4a uygulamaya
# narration-<ID>-NN.m4a olarak kopyalanır (paket kökü düz, ad çakışmasın diye id'li).
# Uygulama `MPStudioNarration` ile bulur; klasör her çalışmada baştan yazılır.
NARRATION = os.path.join(ROOT, "MagicPaper", "Screens", "Gunluk", "Narration")
for old in glob.glob(os.path.join(NARRATION, "narration-*.m4a")):
    os.remove(old)
narrated_count = 0
original_count = 0
downloaded_count = 0
for folder in sorted(glob.glob(os.path.join(ORIGINALS, "*", "tale.json"))):
    o = load(folder)
    slug = o["slug"]
    if o.get("delivery") == "download":  # Uygulamaya girmez; content-publisher akışa koyar.
        downloaded_count += 1
        continue
    if "delivery" in o: sys.exit(f"{slug}: bilinmeyen delivery: {o['delivery']}")
    voice = sorted(glob.glob(os.path.join(os.path.dirname(folder), "narration", "page-*.m4a")))
    if voice:
        if len(voice) != len(o["pages"]):
            sys.exit(f"{slug}: seslendirme {len(voice)} dosya, masal {len(o['pages'])} sayfa")
        os.makedirs(NARRATION, exist_ok=True)
        for number, path in enumerate(voice, 1):
            if os.path.basename(path) != f"page-{number:02d}.m4a":
                sys.exit(f"{slug}: seslendirme dosyası sırası bozuk: {os.path.basename(path)}")
            with open(path, "rb") as src, open(os.path.join(NARRATION, f"narration-{o['id'].upper()}-{number:02d}.m4a"), "wb") as dst:
                dst.write(src.read())
        narrated_count += 1
    cover_src = os.path.join(os.path.dirname(folder), "cover.jpg")
    if not os.path.exists(cover_src): sys.exit(f"{folder}: cover.jpg yok")
    asset = "original-" + slug
    imageset = os.path.join(ASSETS, asset + ".imageset")
    os.makedirs(imageset, exist_ok=True)
    with open(cover_src, "rb") as src, open(os.path.join(imageset, asset + ".jpg"), "wb") as dst:
        dst.write(src.read())
    json.dump({"images": [{"filename": asset + ".jpg", "idiom": "universal"}],
               "info": {"author": "xcode", "version": 1}},
              open(os.path.join(imageset, "Contents.json"), "w"), indent=2)
    soft = {"pages": o["pages"]}
    try:
        illustrations = build_page_illustrations(os.path.dirname(folder), slug, len(o["pages"]), ASSETS)
    except (ValueError, OSError) as error:
        sys.exit(str(error))
    if illustrations is not None:
        soft["illustrations"] = illustrations
    focus = o.get("coverFocus", [0.5, 0.5])
    tales.append({"id": o["id"].upper(), "slug": slug, "title": o["title"], "origin": "orijinal",
                  "byline": "Original", "ageMin": o["ageMin"], "ageMax": o["ageMax"], "minutes": o["minutes"],
                  "summary": o["summary"], "shelves": ["uyku"] if o["mode"] == "bedtime" else [],
                  "cover": asset, "coverFocus": {"x": focus[0], "y": focus[1]},
                  "coverCredit": "Kapak: MagicPaper.", "attribution": "MagicPaper Original.",
                  "soft": soft, "classic": None, "seriesID": None, "episode": None})
    original_count += 1
if original_count:
    folder_meta = os.path.join(ASSETS, "Contents.json")
    if not os.path.exists(folder_meta):
        json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}},
                  open(folder_meta, "w"), indent=2)

known = {t["slug"]: t["id"] for t in tales} | series_ids
unknown_withheld = withheld - {os.path.splitext(os.path.basename(p))[0]
                               for p in glob.glob(os.path.join(SRC, "tales", "*.json")) + glob.glob(os.path.join(SRC, "series", "*.json"))}
if unknown_withheld: sys.exit(f"withheld.json'da olmayan slug: {', '.join(sorted(unknown_withheld))}")
picks = [known[s] for s in covers["weeklyPicks"]["slugs"] if s in known]

originals = [{"feedID": o["feedID"], **cover_fields(o["slug"]), "shelves": o["shelves"]} for o in covers["originals"]]

catalog = {"version": 1, "tales": tales, "series": series_list,
           "weeklyPicks": {"weekOf": covers["weeklyPicks"]["weekOf"], "ids": picks},
           "originals": originals,
           "pendingCovers": sorted("classic-" + s for s in pending)}
if covers.get("featured") in withheld: sys.exit(f"öne çıkan masal yayından çekilmiş: {covers['featured']}")
if covers.get("featured"):
    catalog["featuredID"] = known[covers["featured"]]
json.dump(catalog, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(f"{len(tales)} masal ({sum(1 for t in tales if not t['seriesID'])} tek), {len(series_list)} seri, "
      f"{len(picks)} seçki, {len(originals)} orijinal kapak, {original_count} MagicPaper Original"
      f" ({narrated_count} seslendirilmiş)"
      f" -> {os.path.relpath(OUT, ROOT)}")
if withheld: print(f"yayından çekilen: {', '.join(sorted(withheld))}")
missing = [s for s in covers["weeklyPicks"]["slugs"] if s not in known and s not in withheld]
if missing: print("UYARI: seçkide henüz yazılmamış:", ", ".join(missing))
