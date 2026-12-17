#!/usr/bin/env python3
"""Lansman ekranının hilali (Assets.xcassets/LaunchMoon).

`LaunchSplashView`'deki hilalle birebir aynı olmalı: `IntroCrescent` geometrisi
(disk d, ısırık 0.84 d, merkezi +0.3 d / -0.2 d), renk `MP.C.introMoon`
(hardal200 #F2D183), -12° eğik (SwiftUI'de saat yönünün tersine).
Boyut `LaunchSplashView.moon` (150 pt). Değişirse ikisi birlikte değişir.

    python3 Tools/make_launch_moon.py
"""
from pathlib import Path
from PIL import Image, ImageDraw

POINTS = 150
TILT = 12  # PIL'de pozitif açı saat yönünün tersine döner
COLOR = (0xF2, 0xD1, 0x83, 255)
OUT = Path(__file__).resolve().parent.parent / "MagicPaper/Assets.xcassets/LaunchMoon.imageset"
SS = 4  # kenar yumuşatma için büyük çizip küçültülür


def crescent(px: int) -> Image.Image:
    big = px * SS
    d = big
    img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    disc = Image.new("L", (big, big), 0)
    ImageDraw.Draw(disc).ellipse((0, 0, d - 1, d - 1), fill=255)
    bite = d * 0.84
    cx, cy = d / 2 + d * 0.3, d / 2 - d * 0.2
    ImageDraw.Draw(disc).ellipse((cx - bite / 2, cy - bite / 2, cx + bite / 2, cy + bite / 2), fill=0)
    img.paste(Image.new("RGBA", (big, big), COLOR), (0, 0), disc)
    img = img.rotate(TILT, resample=Image.BICUBIC, center=(big / 2, big / 2))
    return img.resize((px, px), Image.LANCZOS)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    images = []
    for scale in (1, 2, 3):
        name = f"launchMoon@{scale}x.png" if scale > 1 else "launchMoon.png"
        crescent(POINTS * scale).save(OUT / name, optimize=True)
        images.append(f'    {{ "idiom" : "universal", "filename" : "{name}", "scale" : "{scale}x" }}')
    (OUT / "Contents.json").write_text(
        '{\n  "images" : [\n' + ",\n".join(images) + '\n  ],\n'
        '  "info" : { "author" : "xcode", "version" : 1 }\n}\n'
    )


if __name__ == "__main__":
    main()
