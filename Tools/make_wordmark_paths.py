#!/usr/bin/env python3
"""Logodaki "MagicPaper" yazısını vektöre çevirir (açılış perdesinin el yazısı).

Kaynak: design-handoff/assets/brand/_source-brand-kit.png, en üstteki büyük logo
(yalnızca harfler: koyu mürekkep "Magic", mercan "Paper"; yıldızlar, Ragi ve alt
yazı renkten ve kırpmadan elenir). Çıktı: MagicPaper/Screens/Intro/WordmarkPaths.swift
- `fills`: harflerin dış ve iç çizgileri (even-odd dolgu), "Magic" ve "Paper" ayrı,
- `strokes`: harflerin orta çizgisi, soldan sağa yazılış sırasıyla; kalem bu
  çizgiyi izler ve dolguyu açar (maske),
- `penWidth`: maskenin kalınlığı (en kalın harf çizgisini örter).
Koordinatlar 0...1 genişliğe göre; `aspect` = yükseklik / genişlik.

    pip install opencv-python-headless scikit-image
    python3 Tools/make_wordmark_paths.py
"""
from pathlib import Path
import numpy as np
import cv2
from PIL import Image
from skimage.morphology import skeletonize

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "design-handoff/assets/brand/_source-brand-kit.png"
OUT = ROOT / "MagicPaper/Screens/Intro/WordmarkPaths.swift"
UP = 4
CROP = (100, 140, 745, 300)    # logonun harf satırı (kaynak piksel)
INK_UNTIL = 380                # mürekkep yalnızca "Magic"te; sağdaki koyu mor Ragi'dir


def letters_mask():
    """Harf maskesi ve "Paper" maskesi (mercan)."""
    rgb = np.array(Image.open(SRC).convert("RGB").crop(CROP)).astype(np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    ink = np.clip((200 - lum) / 80, 0, 1) * (r < 160)          # koyu mor mürekkep
    ink[:, INK_UNTIL:] = 0
    coral = np.clip((r - g - 60) / 50, 0, 1) * (b < 170) * (g < 170)  # mercan (sarı yıldız değil: b düşük ama g yüksek)
    both = np.maximum(ink, coral) * 255

    def up(img):
        big = cv2.resize(img, None, fx=UP, fy=UP, interpolation=cv2.INTER_CUBIC)
        return cv2.GaussianBlur(big, (0, 0), UP * 0.6)

    mask = (up(both) > 128).astype(np.uint8)
    paper = (up(coral * 255) > 100).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(mask)
    keep = np.zeros_like(mask)
    for i in range(1, n):
        if st[i, cv2.CC_STAT_AREA] > 60 * UP * UP:
            keep[lab == i] = 1
    return keep, paper


def neighbors(sk, y, x):
    out = []
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if (dy or dx) and 0 <= y + dy < sk.shape[0] and 0 <= x + dx < sk.shape[1] and sk[y + dy, x + dx]:
                out.append((y + dy, x + dx))
    return out


def trace_segments(sk):
    """İskeleti düğümler (uç/kavşak) arası parçalara böler."""
    pts = set(zip(*np.nonzero(sk)))
    deg = {p: len(neighbors(sk, *p)) for p in pts}
    nodes = {p for p in pts if deg[p] != 2}
    used = set()
    segs = []

    def walk(start, nxt):
        path = [start, nxt]
        used.add(frozenset((start, nxt)))
        prev, cur = start, nxt
        while cur not in nodes:
            cand = [q for q in neighbors(sk, *cur) if q != prev and frozenset((cur, q)) not in used]
            if not cand:
                break
            q = cand[0]
            used.add(frozenset((cur, q)))
            path.append(q)
            prev, cur = cur, q
        return path

    for n in nodes:
        for q in neighbors(sk, *n):
            if frozenset((n, q)) not in used:
                segs.append(walk(n, q))
    # düğümsüz kapalı halkalar (o, e gibi)
    for p in pts:
        for q in neighbors(sk, *p):
            if frozenset((p, q)) not in used:
                segs.append(walk(p, q))
    return [s for s in segs if len(s) > UP * 2]


def order_segments(segs):
    """Kalem soldan başlar, hep en yakın parçaya geçer (yazılış sırası)."""
    left = sorted(segs, key=lambda s: min(p[1] for p in s))
    out = []
    pen = None
    remaining = left[:]
    while remaining:
        if pen is None:
            s = remaining.pop(0)
            s = s if s[0][1] <= s[-1][1] else s[::-1]
        else:
            best = None
            for i, s in enumerate(remaining):
                for rev in (False, True):
                    head = s[-1] if rev else s[0]
                    d = (head[0] - pen[0]) ** 2 + (head[1] - pen[1]) ** 2
                    # sağa doğru ilerleme tercih edilir: geride kalan parça önce biter
                    d += max(0, head[1] - pen[1] - 40 * UP) ** 2 * 4
                    if best is None or d < best[0]:
                        best = (d, i, rev)
            _, i, rev = best
            s = remaining.pop(i)
            s = s[::-1] if rev else s
        out.append(s)
        pen = s[-1]
    return out


def simplify(points, eps):
    arr = np.array([[p[1], p[0]] for p in points], dtype=np.float32).reshape(-1, 1, 2)
    return cv2.approxPolyDP(arr, eps, False).reshape(-1, 2)


def fmt(pts, w):
    return "[" + ", ".join(f"{x / w:.4f}, {y / w:.4f}" for x, y in pts) + "]"


def main():
    mask, paper = letters_mask()
    ys, xs = np.nonzero(mask)
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    mask = mask[y0:y1 + 1, x0:x1 + 1]
    paper = paper[y0:y1 + 1, x0:x1 + 1]
    h, w = mask.shape

    contours, hier = cv2.findContours(mask, cv2.RETR_LIST, cv2.CHAIN_APPROX_NONE)
    fills = {"magic": [], "paper": []}
    for c in contours:
        if cv2.contourArea(c) < UP * UP * 2:
            continue
        # çizginin kendisi harfin kenar pikselleri: iç boşluk (a'nın gözü) da
        # çevresindeki harfin rengini alır
        edge = c[:, 0, :]
        is_paper = paper[edge[:, 1], edge[:, 0]].mean() > 0.5
        poly = cv2.approxPolyDP(c, UP * 0.25, True).reshape(-1, 2)
        fills["paper" if is_paper else "magic"].append(poly)

    # i'nin noktası: logoda yıldızın altında kalan küçük nokta. Dolgudan çıkarılır,
    # yerine perdede sarı yıldız konar.
    small = min(fills["magic"], key=lambda poly: cv2.contourArea(poly.reshape(-1, 1, 2).astype(np.float32)))
    fills["magic"] = [poly for poly in fills["magic"] if poly is not small]
    dot_x = small[:, 0].mean() / w
    dot_y = small[:, 1].mean() / w
    dot_size = 0.07

    sk = skeletonize(mask.astype(bool)).astype(np.uint8)
    dist = cv2.distanceTransform(mask, cv2.DIST_L2, 5)
    pen = float(np.percentile(dist[sk > 0], 98)) * 2.5
    segs = order_segments(trace_segments(sk))
    strokes = [simplify(s, UP * 0.35) for s in segs]

    lines = [
        "import CoreGraphics",
        "",
        "// Üretilmiş dosya: Tools/make_wordmark_paths.py. Elle düzenleme.",
        "// Logodaki \"MagicPaper\" yazısı; 0...1 genişliğe göre.",
        "enum WordmarkPaths {",
        f"    static let aspect: CGFloat = {h / w:.4f}",
        f"    static let penWidth: CGFloat = {pen / w:.4f}",
        f"    /// i'nin noktası: sarı yıldız (merkez ve genişlik).",
        f"    static let dot = CGPoint(x: {dot_x:.4f}, y: {dot_y:.4f})",
        f"    static let dotSize: CGFloat = {dot_size:.4f}",
        "    static let magic: [[CGPoint]] = points(magicXY)",
        "    static let paper: [[CGPoint]] = points(paperXY)",
        "    /// Kalemin izlediği orta çizgiler, yazılış sırasıyla.",
        "    static let strokes: [[CGPoint]] = points(strokesXY)",
        "",
        "    private static func points(_ lists: [[CGFloat]]) -> [[CGPoint]] {",
        "        lists.map { xy in stride(from: 0, to: xy.count - 1, by: 2).map { CGPoint(x: xy[$0], y: xy[$0 + 1]) } }",
        "    }",
        "",
        "    // x, y, x, y, ...",
        "    private static let magicXY: [[CGFloat]] = [",
        *[f"        {fmt(p, w)}," for p in fills["magic"]],
        "    ]",
        "    private static let paperXY: [[CGFloat]] = [",
        *[f"        {fmt(p, w)}," for p in fills["paper"]],
        "    ]",
        "    private static let strokesXY: [[CGFloat]] = [",
        *[f"        {fmt(s, w)}," for s in strokes],
        "    ]",
        "}",
        "",
    ]
    OUT.write_text("\n".join(lines))
    print(f"{w}x{h} fills magic={len(fills['magic'])} paper={len(fills['paper'])} strokes={len(strokes)} pen={pen / w:.4f}")


if __name__ == "__main__":
    main()
