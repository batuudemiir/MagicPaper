"""Check both canonical expansion waves against the pinned v4 in a Git revision."""

import argparse
from collections import Counter
from hashlib import sha256
import json
import re
import subprocess
import unicodedata


PAYLOAD = "MagicPaper/StoryEngineBridge/Pilots/P56/five-friends-56-runtime-v4.p56payload.json"
PIN = "StoryEngine/Sources/StoryEngine/Pilots/P56/P56PinnedSource.swift"


def git_file(revision, path):
    return subprocess.check_output(["git", "show", f"{revision}:{path}"])


def check(condition, message):
    if not condition:
        raise ValueError(message)


def normalized(text):
    return " ".join(unicodedata.normalize("NFC", text).casefold().split())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("revision", help="Git revision containing v4 and Wave 1")
    revision = parser.parse_args().revision
    commit = subprocess.check_output(["git", "rev-parse", "--verify", revision], text=True).strip()

    payload = git_file(commit, PAYLOAD)
    pin = re.search(rb'let sha256 = "([a-f0-9]{64})"', git_file(commit, PIN))
    check(pin and sha256(payload).hexdigest() == pin[1].decode(), "v4 payload differs from the active pin")
    base = json.loads(payload)
    base_pages = {normalized(page["parentText"]) for book in base["books"] for page in book["pages"]}
    base_ids = {book["id"] for book in base["books"]}
    base_mechanisms = {book["mechanism"] for book in base["books"]}
    base_cells = Counter((book["mode"], book["companionID"]) for book in base["books"])
    reports = [
        audit_wave(commit, f"Content/Pilots/five-friends-56-wave{number}-v1",
                   base_cells, base_ids, base_pages, base_mechanisms)
        for number in (1, 2)
    ]
    print(json.dumps({"commit": commit, "waves": reports}, ensure_ascii=False, indent=2))


def audit_wave(commit, wave, base_cells, all_ids, all_pages, all_mechanisms):
    manifest = json.loads(git_file(commit, f"{wave}/manifest.json"))
    structures = json.loads(git_file(commit, f"{wave}/iskeletler.json"))["structures"]
    by_label = {structure["planLabel"]: structure for structure in structures}
    check(len(by_label) == len(structures) == 9, "expected nine distinct wave structures")

    source_records = json.loads(git_file(commit, f"{wave}/sources.json"))["sources"]
    causal_records = json.loads(git_file(commit, f"{wave}/causal-evidence.json"))["records"]
    sources = {record["id"]: record for record in source_records}
    causal = {(record["bookID"], record["pageNumber"]): record for record in causal_records}
    check(len(sources) == len(source_records) == len(causal) == len(causal_records) == 720,
          "unique source and causal record coverage")
    seen_sources = set()
    cells, events, wave_pages = Counter(), Counter(), Counter()
    wave_ids, identical_pages = set(), []
    for entry in manifest["books"]:
        content = git_file(commit, f"{wave}/{entry['file']}")
        book_id = entry["id"]
        check(sha256(content).hexdigest() == entry["sha256FileBytes"], f"{book_id}: file digest")
        book = json.loads(content)
        context = book["context"]
        structure = by_label[entry["structure"]]
        companion = entry["companionID"]
        mode = entry["mode"]
        check(book["id"] == book_id and book_id not in wave_ids and book_id not in all_ids, f"{book_id}: identity")
        check(context["structure"] == entry["structure"] and context["companionID"] == companion
              and context["mode"] == mode and structure["mode"] == mode
              and context["mechanism"] == structure["mechanismKey"]
              and companion in structure["allowedCompanionIDs"], f"{book_id}: structure or casting")
        pages = book["pages"]
        check([page["pageNumber"] for page in pages] == list(range(1, 9))
              and [page["rawPageMove"] for page in pages] == structure["pageMoves"], f"{book_id}: page moves")
        wave_ids.add(book_id)
        cells[mode, companion] += 1
        events[entry["structure"], companion, context["event"]] += 1
        for page in pages:
            source = sources[page["sourceID"]]
            number = page["pageNumber"]
            evidence = causal[book_id, number]
            check(source["id"] not in seen_sources and source["bookID"] == book_id
                  and source["pageNumber"] == number and source["text"] == page["text"]
                  and source["sha256UTF8"] == page["sourceSHA256UTF8"] == sha256(page["text"].encode()).hexdigest(),
                  f"{book_id} p{number}: source binding")
            check(evidence["parentSourceID"] == source["id"] and evidence["rawPageMove"] == page["rawPageMove"]
                  and evidence["quote"] and evidence["quote"] in source["text"]
                  and sha256(evidence["quote"].encode()).hexdigest() == evidence["quoteSHA256"],
                  f"{book_id} p{number}: causal quote binding")
            seen_sources.add(source["id"])
            text = normalized(page["text"])
            wave_pages[text] += 1
            if text in all_pages:
                identical_pages.append({"book": book_id, "page": page["pageNumber"]})

    expected_events = {
        (structure["planLabel"], companion, event)
        for structure in structures
        for companion in structure["allowedCompanionIDs"]
        for event in ("e1", "e2", "e3")
    }
    check(len(cells) == 15 and cells == base_cells and set(cells.values()) == {6}, "character/mode coverage")
    check(len(wave_ids) == 90 and set(events) == expected_events and set(events.values()) == {1}, "event coverage")
    all_ids.update(wave_ids)
    all_pages.update(wave_pages)
    mechanism_overlap = sorted(all_mechanisms & {s["mechanismKey"] for s in structures})
    all_mechanisms.update(s["mechanismKey"] for s in structures)
    return {
        "wave": wave, "books": len(wave_ids), "pages": sum(wave_pages.values()),
        "cells": len(cells), "booksPerCell": 6, "boundSourcePages": len(seen_sources),
        "structures": {label: s["mechanismKey"] for label, s in sorted(by_label.items())},
        "sharedMechanismIDs": mechanism_overlap,
        "sharedNormalizedPages": identical_pages,
        "repeatedNormalizedPagesWithinWave": sum(count - 1 for count in wave_pages.values()),
    }


if __name__ == "__main__":
    main()
