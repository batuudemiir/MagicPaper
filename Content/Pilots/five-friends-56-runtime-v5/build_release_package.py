#!/usr/bin/env python3
"""five-friends-56-runtime-v5: v4'ün aynı içerikli yayın sürümü.

v4 baytlarından türetilir; yalnız iki satır değişir:
  "productionEnabled": false  -> true
  "packageVersion": "...-v4"  -> "...-v5"
Kitaplar, korpus, güvenlik incelemesi ve hash bağları v4 ile birebir aynıdır.
Betik bunu doğrular: farkı geri alınca bayt bayt v4 SHA'sı çıkmalı.
artApproved false kalır; çizimi yalnız P56StoryArtPolicy yetkilendirir.

Kullanım: python3 -I Content/Pilots/five-friends-56-runtime-v5/build_release_package.py [--check]
"""
import hashlib, json, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
BASE = HERE.parent / 'five-friends-56-runtime-v4'
BASE_SHA = 'c06a5dfc3f586eae5d837926cab915be6b22480c20e11e02c9ea7fd5894990d6'
SWAPS = [
    (b'  "productionEnabled": false,\n', b'  "productionEnabled": true,\n'),
    (b'  "packageVersion": "five-friends-56-runtime-v4",\n', b'  "packageVersion": "five-friends-56-runtime-v5",\n'),
]

def sha(b): return hashlib.sha256(b).hexdigest()

def derive(base: bytes) -> bytes:
    assert sha(base) == BASE_SHA, 'v4 baytları değişmiş'
    out = base
    for old, new in SWAPS:
        assert out.count(old) == 1, old
        out = out.replace(old, new)
    return out

def revert(release: bytes) -> bytes:
    out = release
    for old, new in SWAPS:
        assert out.count(new) == 1, new
        out = out.replace(new, old)
    return out

def main():
    base = (BASE / 'payload.json').read_bytes()
    release = derive(base)
    assert sha(revert(release)) == BASE_SHA
    obj = json.loads(release)
    assert obj['productionEnabled'] is True and obj['artApproved'] is False
    assert obj['packageVersion'] == HERE.name and obj['safetyReview']
    manifest = dict(schemaVersion=2, packageVersion=HERE.name, engineBehaviorID=obj['engineBehaviorID'],
                    payloadSHA256=sha(release), productionEnabled=True, artApproved=False,
                    contentBase=dict(packageVersion=BASE.name, payloadSHA256=BASE_SHA),
                    releaseChannel='testflight', activationStatus='testflight-only')
    manifest_bytes = (json.dumps(manifest, ensure_ascii=False, indent=2) + '\n').encode()
    if '--check' in sys.argv:
        ok = (HERE / 'payload.json').read_bytes() == release and (HERE / 'manifest.json').read_bytes() == manifest_bytes
        print('ok' if ok else 'v5 dosyaları güncel değil'); sys.exit(0 if ok else 1)
    (HERE / 'payload.json').write_bytes(release)
    (HERE / 'manifest.json').write_bytes(manifest_bytes)
    print(json.dumps(dict(sha256=sha(release), bytes=len(release))))

if __name__ == '__main__':
    main()
