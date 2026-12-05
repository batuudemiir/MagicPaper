#!/bin/bash
# Açılış süresi: Debug ile Release'i aynı simülatörde karşılaştırır (1 Aralık 2026).
#
# Telefonda ilk açılışta uzun bir beyaz ekran görüldü. Debug derlemesi
# iyileştirilmemiş ve büyük olduğu için bunun yalnız Debug'a özgü olup
# olmadığı ölçülür. Uygulama her açılışta "MP_LAUNCH" satırı yazar
# (MagicPaper/Helpers/MPLaunchTiming.swift); bu betik o satırları toplar.
#
# Her derleme için: sil, kur, 1 soğuk açılış (kurulumdan hemen sonraki,
# TestFlight'tan indiren ailenin gördüğü), ardından 4 sıcak açılış.
#
# Kullanan: .github/workflows/acilis-suresi.yml. Yerelde de koşar ama iki tam
# derleme yapar; disk ve bellek az olan Mac'te önerilmez.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DERIVED="${DERIVED:-$ROOT/build/launch-time}"
BUNDLE="com.batu.magicpaper.v1"
WARM="${WARM:-4}"
OUT="${OUT:-$ROOT/build/launch-time/sonuc.md}"
cd "$ROOT"

BUNDLE="$BUNDLE" bash "$ROOT/Scripts/ci_placeholders.sh"

# Küçük bir iPhone: yavaş telefona en yakın simülatör.
UDID="$(python3 - <<'PY'
import json, subprocess, sys, re
def j(*a): return json.loads(subprocess.check_output(["xcrun", "simctl", "list", *a, "-j"]))
ver = lambda s: [int(x) for x in re.findall(r"\d+", s)]
runtimes = sorted((r for r in j("runtimes")["runtimes"] if r["platform"] == "iOS" and r["isAvailable"]),
                  key=lambda r: ver(r["version"]), reverse=True)
devices = j("devices", "available")["devices"]
for pat in [r"^iPhone SE", r"^iPhone 1[0-9]e$", r"^iPhone 1[0-9]$", r"^iPhone"]:
    for rt in runtimes:
        for d in devices.get(rt["identifier"], []):
            if re.search(pat, d["name"]):
                print(d["udid"]); sys.stderr.write(d["name"] + " · " + rt["name"] + "\n"); sys.exit()
sys.exit("iPhone simülatörü yok")
PY
)"
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null

mkdir -p "$(dirname "$OUT")"
{
  echo "## Açılış süresi (simülatör)"
  echo
  echo "Commit \`$(git rev-parse --short HEAD)\` · $(xcodebuild -version | head -1)"
  echo
  echo "| Derleme | Açılış | Toplam (ms) | main öncesi | didFinishLaunching | ilk kareye |"
  echo "|---|---|---:|---:|---:|---:|"
} > "$OUT"

measure() {
  local CONFIG="$1"
  local LOG="$DERIVED/derleme-$CONFIG.txt"
  mkdir -p "$DERIVED"
  echo "== $CONFIG derleniyor"
  if ! xcodebuild build \
    -project MagicPaper.xcodeproj -scheme MagicPaper -configuration "$CONFIG" \
    -destination "id=$UDID" -derivedDataPath "$DERIVED" \
    CODE_SIGNING_ALLOWED=NO > "$LOG" 2>&1; then
    grep -E "error:" "$LOG" | sed "s#$ROOT/##" | sort -u | head -20 | sed 's/^/::error::/'
    exit 65
  fi
  local APP
  APP="$(find "$DERIVED/Build/Products/$CONFIG-iphonesimulator" -maxdepth 1 -name '*.app' | head -1)"
  local SIZE_APP SIZE_BIN
  SIZE_APP="$(du -sm "$APP" | cut -f1)"
  local EXE
  EXE="$(defaults read "$APP/Info" CFBundleExecutable)"
  # Debug'da kod ayrı bir .debug.dylib'de, çalıştırılabilir dosya yalnız bir başlatıcı.
  SIZE_BIN="$( (du -smc "$APP/$EXE" "$APP/$EXE.debug.dylib" 2>/dev/null || true) | tail -1 | cut -f1)"
  echo "::notice::$CONFIG paket boyutu: ${SIZE_APP} MB (çalıştırılabilir dosya ${SIZE_BIN} MB)"
  echo "$CONFIG|$SIZE_APP|$SIZE_BIN" >> "$DERIVED/boyutlar.txt"

  xcrun simctl uninstall "$UDID" "$BUNDLE" 2>/dev/null || true
  xcrun simctl install "$UDID" "$APP"

  local i KIND LINE SUMMARY=""
  for i in $(seq 0 "$WARM"); do
    if [ "$i" = 0 ]; then KIND="soğuk (kurulumdan sonra ilk)"; else KIND="sıcak $i"; fi
    local SINCE
    SINCE="$(date '+%Y-%m-%d %H:%M:%S')"
    xcrun simctl launch "$UDID" "$BUNDLE" >/dev/null
    # Satır bir sonraki ana döngü turunda yazılır; 20 sn'ye kadar beklenir.
    LINE=""
    for _ in $(seq 1 40); do
      sleep 0.5
      LINE="$(xcrun simctl spawn "$UDID" log show --start "$SINCE" --style compact \
        --predicate 'eventMessage CONTAINS "MP_LAUNCH"' 2>/dev/null | grep -o 'MP_LAUNCH config=.*' | tail -1 || true)"
      [ -n "$LINE" ] && break
    done
    xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
    sleep 2
    if [ -z "$LINE" ]; then
      echo "::warning::$CONFIG $KIND: MP_LAUNCH satırı 20 sn içinde gelmedi"
      echo "| $CONFIG | $KIND | >20000 | | | |" >> "$OUT"; SUMMARY="$SUMMARY #$i:>20000ms"
      continue
    fi
    SUMMARY="$SUMMARY #$i:$(echo "$LINE" | sed -n 's/.*total_ms=\([-0-9]*\).*premain_ms=\([-0-9]*\).*delegate_ms=\([-0-9]*\).*first_frame_ms=\([-0-9]*\).*/\1ms(\2+\3+\4)/p')"
    val() { echo "$LINE" | sed -n "s/.*$1=\([-0-9]*\).*/\1/p"; }
    echo "| $CONFIG | $KIND | $(val total_ms) | $(val premain_ms) | $(val delegate_ms) | $(val first_frame_ms) |" >> "$OUT"
  done
  # Tek satır: GitHub iş başına 10 uyarı gösteriyor. toplam(main öncesi+açılış işi+ilk kareye)
  echo "::notice::$CONFIG açılış toplam(main öncesi+didFinishLaunching+ilk kareye), #0 soğuk:$SUMMARY"
}

rm -f "$DERIVED/boyutlar.txt"
measure Release
measure Debug

{
  echo
  echo "| Derleme | .app (MB) | Çalıştırılabilir (MB) |"
  echo "|---|---:|---:|"
  awk -F'|' '{ printf "| %s | %s | %s |\n", $1, $2, $3 }' "$DERIVED/boyutlar.txt"
} >> "$OUT"

cat "$OUT"
