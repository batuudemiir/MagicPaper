#!/usr/bin/env python3
"""Beşli (P56) Release kapısı denetimi, 1 Aralık 2026.

Linux'ta saniyeler sürer (CI: .github/workflows/design-law.yml). Denetler:
  1. Uygulama paketinde tek bir çalışma zamanı yükü var ve o da etkin pin
     (P56PinnedSource) ile bayt bayt aynı; Content/Pilots kopyası da aynı.
  2. v5, v4'ün iki satırlık yayın türevi (build_release_package.py --check).
  3. Release yapılandırması yalnızca wave1 adayını dışlıyor; etkin yük
     Release'e giriyor, Debug önizleme yükü girmiyor.
  4. Boyut bütçesi: Release'e eklenen P56 yükü ham en fazla RAW_BUDGET,
     sıkıştırılmış (IPA zip'i gibi) en fazla ZIP_BUDGET. Yayın kapısındaki
     "+20 MB indirme" sınırının metin payı.
  5. StoryRuntimeFlags.releaseStage App Store'a açık değil (.everyone yok).
Çizim dosyaları (v4_*.mpart) zaten bugün Release'e giriyor; boyutları
bilgi olarak yazılır, bu PR'ın artışı sayılmaz.

Kullanım: python3 -I Scripts/p56_release_check.py
"""
import gzip, hashlib, re, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MB = 1024 * 1024
RAW_BUDGET = 16 * MB
ZIP_BUDGET = 2 * MB
P56_DIR = ROOT / 'MagicPaper/StoryEngineBridge/Pilots/P56'
WAVE1 = 'p56-wave1-text-candidate-v1.p56payload.json'
WAVE2 = 'p56-wave2-text-candidate-v1.p56payload.json'
# Debug-only expansion previews; Release leaves them out of the bundle.
CANDIDATES = [WAVE1, WAVE2]

errors = []
def fail(msg): errors.append(msg)

pin = (ROOT / 'StoryEngine/Sources/StoryEngine/Pilots/P56/P56PinnedSource.swift').read_text()
version = re.search(r'static let packageVersion = "([^"]+)"', pin).group(1)
digest = re.search(r'static let sha256 = "([0-9a-f]{64})"', pin).group(1)

payloads = sorted(p.name for p in P56_DIR.glob('*.p56payload.json'))
runtime = [n for n in payloads if n not in CANDIDATES]
active = f'{version}.p56payload.json'
if runtime != [active]:
    fail(f'paketteki çalışma zamanı yükleri {runtime}, beklenen yalnız [{active}]')

data = (P56_DIR / active).read_bytes() if (P56_DIR / active).exists() else b''
if hashlib.sha256(data).hexdigest() != digest:
    fail(f'{active} P56PinnedSource.sha256 ile eşleşmiyor')
content = ROOT / 'Content/Pilots' / version / 'payload.json'
if not content.exists() or content.read_bytes() != data:
    fail(f'Content/Pilots/{version}/payload.json uygulamadaki yükle aynı değil')

builder = ROOT / 'Content/Pilots' / version / 'build_release_package.py'
if builder.exists():
    r = subprocess.run([sys.executable, '-I', str(builder), '--check'], capture_output=True, text=True)
    if r.returncode != 0:
        fail(f'{builder.name} --check: {r.stdout.strip()} {r.stderr.strip()}')
else:
    fail(f'{builder} yok')

pbx = (ROOT / 'MagicPaper.xcodeproj/project.pbxproj').read_text()
excluded = re.findall(r'EXCLUDED_SOURCE_FILE_NAMES = "?([^";]+)"?;', pbx)
if [e.split() for e in excluded] != [CANDIDATES]:
    fail(f'EXCLUDED_SOURCE_FILE_NAMES {excluded}; beklenen yalnız Release için {CANDIDATES}')

flags = (ROOT / 'MagicPaper/StoryEngineBridge/StoryRuntimeRouter.swift').read_text()
stage = re.search(r'static let releaseStage: ReleaseStage = \.(\w+)', flags)
if not stage or stage.group(1) not in ('off', 'testFlightOnly'):
    fail(f'releaseStage {stage.group(1) if stage else "?"}: genel yayın ayrı PR ve altı maddenin kapanmasını ister')

raw, packed = len(data), len(gzip.compress(data, 9))
if raw > RAW_BUDGET: fail(f'P56 yükü ham {raw/MB:.1f} MB > {RAW_BUDGET/MB:.0f} MB')
if packed > ZIP_BUDGET: fail(f'P56 yükü sıkıştırılmış {packed/MB:.2f} MB > {ZIP_BUDGET/MB:.0f} MB')

art = list((ROOT / 'MagicPaper/StoryEngineBridge/StoryArtResources').glob('v4_*.mpart'))
art_bytes = sum(p.stat().st_size for p in art)
print(f'P56 Release yükü: {active}, ham {raw/MB:.1f} MB, sıkıştırılmış {packed/MB:.2f} MB '
      f'(bütçe {RAW_BUDGET/MB:.0f} / {ZIP_BUDGET/MB:.0f} MB)')
print(f'Bilgi: v4 çizimleri {len(art)} dosya, {art_bytes/MB:.1f} MB (bu PR öncesinde de Release\'de)')
print(f'releaseStage: {stage.group(1) if stage else "?"}')

if errors:
    for e in errors: print('::error::' + e)
    sys.exit(1)
print('P56 Release kapısı: tamam')
