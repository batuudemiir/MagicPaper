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

if [ -f "$STAMP" ] && [ "$(cat "$STAMP")" = "$VERSION" ]; then
    echo "ONNX Runtime $VERSION hazır."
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
