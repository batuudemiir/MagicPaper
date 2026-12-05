#!/usr/bin/env python3
"""P56StoryArtBinder.planned seçimini Python'da aynen yeniden yürütür ve kapsamayı ölçer.

Swift ile aynı sıra: öncelik azalan, sonra sayfa, sonra assetID; pencereler
[1-2], [3-6], [7-8]; kitap başına en çok 3; aynı dosya SHA'sı bir kez.
"""
import collections, json, pathlib, sys
ROOT = pathlib.Path(__file__).resolve().parents[4]
policy = json.loads((ROOT / "MagicPaper/StoryEngineBridge/StoryArtResources/p56-story-art-v4.json").read_text())
assets = {a["assetID"]: a for a in policy["assets"]}
books = {b["bookID"]: b for b in policy["books"]}
# P56StoryArtPolicy.isValid kural kısmı
keys = [(r["bookID"], r["pageNumber"], r["assetID"]) for r in policy["rules"]]
assert len(set(keys)) == len(keys)
assert all(r["assetID"] in assets and 1 <= r["pageNumber"] <= 8 and r["priority"] >= 0 and r["bookID"] in books for r in policy["rules"])
result = {}
for bid in books:
    cands = sorted((r for r in policy["rules"] if r["bookID"] == bid),
                   key=lambda r: (-r["priority"], r["pageNumber"], r["assetID"]))
    chosen, used = {}, set()
    for window in ([1, 2], [3, 4, 5, 6], [7, 8]):
        if len(chosen) >= 3: break
        for r in cands:
            d = assets[r["assetID"]]["digest"]
            if r["pageNumber"] in window and r["pageNumber"] not in chosen and d not in used:
                chosen[r["pageNumber"]] = r["assetID"]; used.add(d); break
    result[bid] = chosen
dist = collections.Counter(len(v) for v in result.values())
used_assets = {a for v in result.values() for a in v.values()}
summary = {
    "books": len(books), "booksWithArt": sum(1 for v in result.values() if v),
    "pagesWithArt": sum(len(v) for v in result.values()),
    "imagesPerBook": {str(k): dist[k] for k in sorted(dist)},
    "distinctAssetsShown": len(used_assets),
    "identityPages": sum(1 for v in result.values() for a in v.values() if a.endswith("_identity_r1")),
    "booksWithoutArt": sorted(b for b, v in result.items() if not v),
    "perMode": {m: {"books": sum(1 for b in books.values() if b["mode"] == m),
                    "withArt": sum(1 for b in books.values() if b["mode"] == m and result[b["bookID"]]),
                    "pages": sum(len(result[b["bookID"]]) for b in books.values() if b["mode"] == m)}
                for m in ("bedtime", "learning", "adventure")},
    "selection": {b: {str(p): a for p, a in sorted(v.items())} for b, v in sorted(result.items())},
}
out = pathlib.Path(__file__).resolve().parent / "coverage.json"
out.write_text(json.dumps(summary, indent=2, ensure_ascii=False) + "\n")
print(json.dumps({k: v for k, v in summary.items() if k != "selection"}, indent=1, ensure_ascii=False))
