#!/usr/bin/env python3
"""Deterministic static coverage audit of the active P56 pin and reviewed art.
This is not an editorial or visual inspection, nor a runtime composer test.
"""
import collections
import hashlib
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[1]
pin = (ROOT / "StoryEngine/Sources/StoryEngine/Pilots/P56/P56PinnedSource.swift").read_text()
version = re.search(r'static let packageVersion = "([^"]+)"', pin).group(1)
payload = ROOT / "Content/Pilots" / version / "payload.json"
data = payload.read_bytes()
assert hashlib.sha256(data).hexdigest() == re.search(r'static let sha256 = "([a-f0-9]+)"', pin).group(1)
package = json.loads(data)
artdir = ROOT / "MagicPaper/StoryEngineBridge/StoryArtResources"
policy = json.loads((artdir / "p56-story-art-v4.json").read_bytes())
books = package["books"]
cells = collections.Counter((b["mode"], b["companionID"]) for b in books)
assert len(cells) == 15 and min(cells.values()) >= 6
assert len({b["id"] for b in books}) == len(books)
assert {b["bookID"] for b in package["safetyReview"]["books"]} == {b["id"] for b in books}
pages = [p for b in books for p in b["pages"]]
assert all([p["number"] for p in b["pages"]] == list(range(1, 9)) for b in books)
for p in pages:
    assert hashlib.sha256(p["templateText"].encode()).hexdigest() == p["templateSHA256"]
    assert hashlib.sha256(p["parentText"].encode()).hexdigest() == p["parentSHA256"]
    assert not re.search(r"\{\{(?!child\.name\}\})", p["templateText"])
reviewed = {b["bookID"]: b for b in policy["books"]}
assets = {a["assetID"]: a for a in policy["assets"]}
rules = collections.defaultdict(list)
for asset in assets.values():
    assert hashlib.sha256((artdir / asset["fileName"]).read_bytes()).hexdigest() == asset["digest"]
for rule in policy["rules"]:
    assert rule["bookID"] in reviewed and rule["assetID"] in assets
    assert 1 <= rule["pageNumber"] <= 8
    rules[rule["bookID"]].append(rule)
coverage = collections.Counter()
blocked = []
fields = ("number", "beat", "settingID", "templateID", "templateSHA256", "parentSourceID", "parentSHA256", "parentPointer")
for book in books:
    old = reviewed.get(book["id"])
    if not old or len(old["pages"]) != len(book["pages"]) or any(
        any(a[k] != b[k] for k in fields) for a, b in zip(book["pages"], old["pages"])
    ):
        blocked.append(book["id"])
        coverage[0] += 1
        continue
    used = set()
    for window in ((1, 2), (3, 4, 5, 6), (7, 8)):
        choices = sorted((r for r in rules[book["id"]] if r["pageNumber"] in window
                          and assets[r["assetID"]]["digest"] not in used),
                         key=lambda r: (-r["priority"], r["pageNumber"], r["assetID"]))
        if choices:
            used.add(assets[choices[0]["assetID"]]["digest"])
    coverage[len(used)] += 1
print(json.dumps({
    "package": version, "books": len(books), "pages": len(pages),
    "cells": len(cells), "min_books_per_cell": min(cells.values()),
    "structures": len({b["structureID"] for b in books}),
    "exact_duplicate_titles": len(books)-len({b["titleTemplate"] for b in books}),
    "exact_duplicate_template_occurrences": len(pages)-len({p["templateText"] for p in pages}),
    "reviewed_assets": len(assets), "reviewed_rules": len(policy["rules"]),
    "predicted_illustrations_per_book": dict(sorted(coverage.items())),
    "blocked_by_source_change": blocked,
}, ensure_ascii=False, indent=2))
