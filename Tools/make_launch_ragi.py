#!/usr/bin/env python3
"""Lansman ekranının Ragi'si (Assets.xcassets/LaunchRagi).

`LaunchSplashView`'deki Ragi ile birebir aynı olmalı: `Brand/mascotWaving`,
genişlik `LaunchSplashView.ragiWidth` (180 pt), ekranın tam ortasında.
Değişirse ikisi birlikte değişir.

    python3 Tools/make_launch_ragi.py
"""
from pathlib import Path
from PIL import Image

POINTS = 180
ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "MagicPaper/Assets.xcassets/Brand/mascotWaving.imageset/mascotWaving.png"
OUT = ROOT / "MagicPaper/Assets.xcassets/LaunchRagi.imageset"


def main() -> None:
    src = Image.open(SRC).convert("RGBA")
    OUT.mkdir(parents=True, exist_ok=True)
    images = []
    for scale in (1, 2, 3):
        w = POINTS * scale
        h = round(src.height * w / src.width)
        name = f"launchRagi@{scale}x.png" if scale > 1 else "launchRagi.png"
        src.resize((w, h), Image.LANCZOS).save(OUT / name, optimize=True)
        images.append(f'    {{ "idiom" : "universal", "filename" : "{name}", "scale" : "{scale}x" }}')
    (OUT / "Contents.json").write_text(
        '{\n  "images" : [\n' + ",\n".join(images) + '\n  ],\n'
        '  "info" : { "author" : "xcode", "version" : 1 }\n}\n'
    )


if __name__ == "__main__":
    main()
