#!/bin/bash
# ONNX Runtime iOS xcframework'ünü indirir (EMA Lightning anlatıcısı için, 17 Aralık 2026).
# Kaynak: Microsoft'un imzalı NuGet paketi Microsoft.ML.OnnxRuntime; sha256 doğrulanır.
# Hedef: Packages/OnnxRuntime/onnxruntime.xcframework (git'te yok, ~150 MB).
# Bir kez çalıştırmak yeter; varsa hiçbir şey yapmaz.
set -euo pipefail

VERSION="1.32.0"
SHA256="a9150bc2992cbbb6722070da9910e1ffa989a8bfc67bdd5bb8e745ca755641db"
URL="https://api.nuget.org/v3-flatcontainer/microsoft.ml.onnxruntime/${VERSION}/microsoft.ml.onnxruntime.${VERSION}.nupkg"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/Packages/OnnxRuntime/onnxruntime.xcframework"
STAMP="$DEST/.version"

# App Store Connect 90208 (25 Aralık 2026): Microsoft'un kütüphanesi statiktir; Xcode
# uygulamaya onun yerine kendi hedef sürümümüzle bağlanmış bir çerçeve koyar ama
# Info.plist'i (15.1) olduğu gibi kopyalar. İki sürüm tutmayınca yükleme reddedilir.
# Bu yüzden plist, uygulamanın hedef sürümüne çekilir. Kütüphane önceden inmişse de çalışır.
align_min_os() {
    local target plist
    target="$(sed -n 's/.*IPHONEOS_DEPLOYMENT_TARGET = \([0-9.]*\);.*/\1/p' \
        "$ROOT/MagicPaper.xcodeproj/project.pbxproj" | sort -t. -k1,1n -k2,2n | tail -1)"
    [ -n "$target" ] || { echo "Uygulamanın hedef iOS sürümü okunamadı" >&2; exit 1; }
    for plist in "$DEST"/ios-arm64/onnxruntime.framework/Info.plist \
                 "$DEST"/ios-arm64_x86_64-simulator/onnxruntime.framework/Info.plist; do
        TARGET="$target" perl -0pi -e \
            's{(<key>MinimumOSVersion</key>\s*<string>)[^<]*}{$1$ENV{TARGET}}' "$plist"
        grep -A1 "<key>MinimumOSVersion</key>" "$plist" | grep -q "<string>$target</string>" \
            || { echo "MinimumOSVersion yazılamadı: $plist" >&2; exit 1; }
    done
    echo "ONNX Runtime en düşük iOS: $target"
}

if [ -f "$STAMP" ] && [ "$(cat "$STAMP")" = "$VERSION" ]; then
    echo "ONNX Runtime $VERSION hazır."
    align_min_os
    exit 0
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "ONNX Runtime $VERSION indiriliyor..."
curl -fsSL --retry 3 -o "$TMP/ort.nupkg" "$URL"
ACTUAL="$(shasum -a 256 "$TMP/ort.nupkg" 2>/dev/null | cut -d' ' -f1 || sha256sum "$TMP/ort.nupkg" | cut -d' ' -f1)"
if [ "$ACTUAL" != "$SHA256" ]; then
    echo "Sağlama tutmadı: $ACTUAL" >&2
    exit 1
fi

unzip -q "$TMP/ort.nupkg" "runtimes/ios/native/onnxruntime.xcframework.zip" -d "$TMP"
unzip -q "$TMP/runtimes/ios/native/onnxruntime.xcframework.zip" -d "$TMP/x"

rm -rf "$DEST"
mv "$TMP/x/onnxruntime.xcframework" "$DEST"
echo "$VERSION" > "$STAMP"
echo "ONNX Runtime $VERSION: $DEST"
align_min_os
