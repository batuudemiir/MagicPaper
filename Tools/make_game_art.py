"""Yol işareti oyununun parçaları (25 Aralık 2026).

Var olan iki çizimden keser: `v4_marker_parts_separate_reversed_r1` (tahtalar ayrı) ve
`v4_marker_parts_completed_arrow_r1` (işaret tamam). Kaynak dosyalara dokunmaz. Yeni çizim yok.
Çalıştır: python3 Tools/make_game_art.py  (Pillow ve numpy ister)
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parent.parent / "MagicPaper/StoryEngineBridge/StoryArtResources"
SIZE = (1774, 887)
STUMP_BOX = (40, 20, 1734, 867)


def load(name):
    return Image.open(ART / f"{name}.mpart").convert("RGBA")


def empty_stump(apart, done):
    """Üstte boş yuvalar, altta tahtasız kütük: tamam çizimin ahşabı aşağı doğru uzatılır."""
    s, c = np.array(apart).astype(float), np.array(done).astype(float)
    out = c.copy()
    out[270:440] = s[270:440]
    xs = np.arange(SIZE[0])
    side = (np.clip((xs - 350) / 30, 0, 1) * np.clip((1425 - xs) / 30, 0, 1))[:, None]
    for y in range(425, 640):
        at = 475 + (y - 425) * (640 - 475) / (640 - 425)
        i, f = int(at), at - int(at)
        row = c[i] * (1 - f) + c[i + 1] * f
        blend = min(1, (y - 425) / 14)
        base = s[y] if y < 440 else c[y]
        wood = s[y] * (1 - blend) + row * blend if y < 440 else row
        out[y] = base * (1 - side) + wood * side
    return Image.fromarray(out.clip(0, 255).astype("uint8"))


def plank(apart, box, corners):
    mask = Image.new("L", (SIZE[0] * 2, SIZE[1] * 2), 0)
    ImageDraw.Draw(mask).polygon([(x * 2, y * 2) for x, y in corners], fill=255)
    # Köşeler yuvarlanır: bulanıklaştır, eşikle, kenarı yumuşat.
    mask = mask.filter(ImageFilter.GaussianBlur(14)).point(lambda v: 255 if v > 127 else 0)
    mask = mask.filter(ImageFilter.GaussianBlur(1.5)).resize(SIZE)
    alpha = np.minimum(np.array(apart.getchannel("A")), np.array(mask))
    cut = apart.copy()
    cut.putalpha(Image.fromarray(alpha))
    return cut.crop(box)


def save(name, image, widest):
    image = image.copy()
    image.thumbnail((widest, widest), Image.LANCZOS)
    path = ART / f"{name}.mpart"
    image.save(path, "PNG")
    print(path.name, image.size, path.stat().st_size // 1024, "KB")


apart, done = load("v4_marker_parts_separate_reversed_r1"), load("v4_marker_parts_completed_arrow_r1")
save("game_stump_r1", empty_stump(apart, done).crop(STUMP_BOX), 1000)
save("game_stump_done_r1", done.crop(STUMP_BOX), 1000)
save("game_plank_line_r1", plank(apart, (405, 440, 865, 635), [(429, 447), (855, 447), (857, 628), (410, 628)]), 460)
save("game_plank_arrow_r1", plank(apart, (912, 440, 1372, 635), [(921, 447), (1355, 447), (1370, 628), (920, 628)]), 460)
