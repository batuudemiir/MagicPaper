#!/usr/bin/env python3
"""Motor denetimi özeti (3 Aralık 2026).

    motor_denetimi_ozet.py testlog <swift-test.log>   # sayılar, kırmızılar, en yavaş 25
    motor_denetimi_ozet.py audit <denetim.json>       # deney dökümünün kısa özeti

Bağımlılık yok; CI günlüğünde okunmak için düz metin basar.
"""
import collections
import json
import re
import sys


def testlog(path):
    text = open(path, encoding="utf-8", errors="replace").read()
    cases = re.findall(r"Test Case '-\[(\S+) (\S+)\]' (passed|failed|skipped) \(([\d.]+) seconds\)", text)
    by = collections.Counter(s for _, _, s, _ in cases)
    print(f"vaka: {len(cases)}  geçti: {by['passed']}  kırmızı: {by['failed']}  atlandı: {by['skipped']}")
    for line in re.findall(r"Executed \d+ tests?, with \d+ failures?.*", text)[-3:]:
        print("  ", line)
    failed = sorted({f"{c}.{t}" for c, t, s, _ in cases if s == "failed"})
    print(f"\nKIRMIZI VAKALAR ({len(failed)}):")
    for name in failed:
        print("  -", name)
    print("\nHATA SATIRLARI (ilk 120):")
    for line in [l for l in text.splitlines() if ": error: " in l][:120]:
        print("  ", line.split("/StoryEngine/", 1)[-1][:600])
    print("\nEN YAVAŞ 25:")
    for c, t, s, d in sorted(cases, key=lambda x: -float(x[3]))[:25]:
        print(f"  {float(d):8.2f}s {s:7} {c}.{t}")
    per = collections.Counter(c for c, _, _, _ in cases)
    total = collections.defaultdict(float)
    for c, _, _, d in cases:
        total[c] += float(d)
    print("\nSINIF BAŞINA (vaka, toplam sn):")
    for c, n in sorted(per.items(), key=lambda x: -total[x[0]]):
        print(f"  {n:4} {total[c]:8.2f}s {c}")
    if "error:" in text and not cases:
        print("\nDERLEME HATASI olabilir; son satırlar yukarıda.")


def xunit(path, logpath=None):
    import xml.etree.ElementTree as ET
    try:
        root = ET.parse(path).getroot()
    except Exception as e:  # noqa: BLE001
        print("xunit okunamadı:", e)
        if logpath:
            text = open(logpath, encoding="utf-8", errors="replace").read()
            for line in [l for l in text.splitlines() if "error" in l][:80]:
                print("  ", line[:400])
        return
    cases = []
    for tc in root.iter("testcase"):
        failure = tc.find("failure")
        skipped = tc.find("skipped")
        state = "failed" if failure is not None else ("skipped" if skipped is not None else "passed")
        msg = (failure.get("message") if failure is not None else "") or ""
        cases.append((tc.get("classname"), tc.get("name"), state, float(tc.get("time") or 0), msg))
    by = collections.Counter(c[2] for c in cases)
    print(f"vaka: {len(cases)}  geçti: {by['passed']}  kırmızı: {by['failed']}  atlandı: {by['skipped']}")
    print("\nKIRMIZI VAKALAR:")
    for c, t, s, d, m in cases:
        if s == "failed":
            print(f"  - {c}.{t}: {m[:700]}")
    print("\nEN YAVAŞ 25:")
    for c, t, s, d, m in sorted(cases, key=lambda x: -x[3])[:25]:
        print(f"  {d:8.2f}s {s:7} {c}.{t}")
    total = collections.defaultdict(float)
    per = collections.Counter()
    for c, _, _, d, _ in cases:
        total[c] += d
        per[c] += 1
    print("\nSINIF BAŞINA (vaka, toplam sn):")
    for c in sorted(total, key=lambda k: -total[k]):
        print(f"  {per[c]:4} {total[c]:8.2f}s {c}")


def audit(path):
    d = json.load(open(path, encoding="utf-8"))
    print("katalog sürümü:", d["inventory"]["version"], " yükleme ms:", [round(x) for x in d["catalogLoadMillis"]])
    corpus = d["corpus"]
    cells = collections.defaultdict(list)
    for r in corpus:
        cells[(r["band"], r["mode"], r["safety"])].append(r)
    print("\nbant  mod        ayar            kuruldu temiz  blueprint mekanizma  ms(med)")
    for (band, mode, safety), rows in sorted(cells.items()):
        ok = [r for r in rows if r["ok"]]
        clean = [r for r in ok if r.get("isClean")]
        ms = sorted(r["millis"] for r in rows)
        print(f"{band:5} {mode:10} {safety:15} {len(ok):3}/{len(rows):<3} {len(clean):5} "
              f"{len({r['blueprint'] for r in ok}):9} {len({r['mechanism'] for r in ok}):9} {ms[len(ms)//2]:8.1f}")
    print("\nokuma dizileri:", len(d["sequences"]), " ad denemesi:", len(d["names"]))


if __name__ == "__main__":
    {"testlog": testlog, "audit": audit, "xunit": xunit}[sys.argv[1]](*sys.argv[2:])
