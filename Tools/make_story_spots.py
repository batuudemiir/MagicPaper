#!/usr/bin/env python3
"""Masalda bulunan nesnelerin resimlerini uygulamaya hazırlar (dalga 6, 26 Aralık 2026).

Kullanım: python3 Tools/make_story_spots.py <resim klasörü>

Klasördeki PNG'ler `docs/research/2026-12-26-story-art-wave6-assets.json` listesindeki
dosya adlarıyla durur. Betik her birinin görünmez lekelerini siler, 256 renge indirip
`.mpart` olarak yazar, resim listesini (dalga 6) yeniden kurar ve listenin özetini
`ReviewedDiscoveryArtPolicy.swift` içine koyar. Bir resim yeniden çizilirse aynı adla
klasöre konur ve betik bir daha çalıştırılır.

Gerekenler: pip install pillow numpy imagequant
"""
import hashlib
import io
import json
import re
import sys
from pathlib import Path

import imagequant
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
BRIDGE = ROOT / "MagicPaper/StoryEngineBridge"
ART = BRIDGE / "StoryArtResources"
COVERS = ROOT / "MagicPaper/Assets.xcassets/Covers"
REVIEW_ID = "manual-isolated-discoveries-wave6-2026-12-26"
COVER_SIZE = (780, 1040)


def text_digest(values):
    """StoryEngine `StableHash.fingerprint` ile aynı özet (FNV-1a, 64 bit)."""
    h = 0xCBF29CE484222325
    for value in values:
        for byte in value.encode() + b"\x1f":
            h = ((h ^ byte) * 0x100000001B3) & (2 ** 64 - 1)
    return f"{h:016x}"


def object_fingerprint(o):
    """`AuthoredSourceFingerprint.make(sources: [], discovery:)` ile aynı."""
    traits = sorted(o["traits"])
    values = ["story-authored-source-v1", "0", o["id"], o["name"], o["description"], str(len(traits))] + traits
    return text_digest(f"{len(v.encode())}:{v}" for v in values)


def spot(source):
    pixels = np.array(Image.open(source).convert("RGBA"))
    pixels[pixels[..., 3] < 16] = 0
    image = imagequant.quantize_pil_image(Image.fromarray(pixels), dithering_level=1.0, max_colors=256)
    out = io.BytesIO()
    image.save(out, "PNG", optimize=True)
    return out.getvalue()


def main(folder):
    listing = json.loads((ROOT / "docs/research/2026-12-26-story-art-wave6-assets.json").read_text())
    library = json.loads((ROOT / "StoryEngine/Sources/StoryEngine/Resources/blueprints/pilot_library_v1.json").read_text())
    objects = {o["id"]: o for o in library["objects"]}
    manifest = json.loads((ART / "reviewed-discovery-art-wave5-v2.json").read_text())
    for entry in manifest["entries"]:
        known = objects.get(entry["asset"]["subjectID"])
        if known:
            assert object_fingerprint(known) == entry["canonicalDiscoveryFingerprint"], known["id"]

    for item in listing["spots"]:
        data = spot(folder / item["source"])
        name = f"mp-story-spot-{item['slug']}-r{item['revision']}.mpart"
        (ART / name).write_bytes(data)
        manifest["entries"].append({
            "canonicalDiscoveryFingerprint": object_fingerprint(objects[item["subjectID"]]),
            "asset": {
                "assetID": f"spot.{item['slug']}", "revision": item["revision"],
                "digest": hashlib.sha256(data).hexdigest(), "styleRevision": "gouache-social-v1",
                "fileName": name, "status": "approved", "subjectID": item["subjectID"],
                "subjectState": item["state"], "altText": item["altText"],
            },
        })

    manifest["reviewID"] = REVIEW_ID
    raw = (json.dumps(manifest, ensure_ascii=False, indent=2) + "\n").encode()
    (ART / "reviewed-discovery-art-wave6-v2.json").write_bytes(raw)
    policy = BRIDGE / "ReviewedDiscoveryArtPolicy.swift"
    code, count = re.subn(r'"[a-f0-9]{64}"(:\s+Edition\(reviewID: "%s")' % REVIEW_ID,
                          lambda m: f'"{hashlib.sha256(raw).hexdigest()}"{m[1]}', policy.read_text())
    assert count == 1, "Edition satırı bulunamadı"
    policy.write_text(code)

    cover = listing["cover"]
    target = COVERS / f"{cover['name']}.imageset"
    target.mkdir(exist_ok=True)
    Image.open(folder / cover["source"]).convert("RGB").resize(COVER_SIZE, Image.LANCZOS).save(
        target / f"{cover['name']}.jpg", quality=84, optimize=True)
    contents = {"images": [{"filename": f"{cover['name']}.jpg", "idiom": "universal"}],
                "info": {"author": "xcode", "version": 1}}
    (target / "Contents.json").write_text(json.dumps(contents, indent=2))
    print(f"{len(listing['spots'])} resim, {len(manifest['entries'])} nesne")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
