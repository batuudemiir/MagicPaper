#!/bin/bash
# Görüntü testlerinin koştuğu simülatörün UDID'sini yazar (1 Aralık 2026).
#
# Referanslar GitHub Actions'ın macOS koşucusunda, en yeni iOS sürümündeki
# "iPhone 17 Pro" simülatöründe kaydedilir (snapshot-kaydet.yml). Karşılaştırma da
# aynı cihazda yapılmalı (ios-build.yml): başka cihazda yazı tipi ve kenar
# yumuşatma farkı sahte kırmızı verir. Bu cihaz yoksa ilk iPhone'a düşer.
# Kullanan: .github/workflows/ios-build.yml, .github/workflows/snapshot-kaydet.yml
set -euo pipefail
xcrun simctl list devices available -j | python3 -c '
import json, sys
d = json.load(sys.stdin)["devices"]
def ver(r):
    return [int(x) for x in r.split("iOS-")[-1].split("-") if x.isdigit()]
runtimes = sorted((r for r in d if "iOS" in r), key=ver, reverse=True)
want = "iPhone 17 Pro"
pick = next((x for r in runtimes for x in d[r] if x["name"] == want), None) \
    or next(x for r in runtimes for x in d[r] if x["name"].startswith("iPhone"))
print(pick["udid"])
print("Snapshot cihazı:", pick["name"], file=sys.stderr)
'
