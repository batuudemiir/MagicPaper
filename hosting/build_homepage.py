"""Rebuild public/index.html as a self-contained, offline storybook."""
import base64
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent
ASSETS = ROOT / "public" / "masal-assets"


def data_url(filename):
    path = ASSETS / filename
    mime = {".woff": "font/woff", ".webp": "image/webp"}[path.suffix]
    encoded = base64.b64encode(path.read_bytes()).decode("ascii")
    return f"data:{mime};base64,{encoded}"


def build():
    html = (ROOT / "homepage.template.html").read_text(encoding="utf-8")
    css = (ASSETS / "site.css").read_text(encoding="utf-8")
    css = re.sub(r'url\(([\w.-]+)\)', lambda m: f'url("{data_url(m[1])}")', css)

    # Story pages reuse some of the pictures already displayed on the homepage.
    static_images = {}
    def embed_image(match):
        filename = match[1]
        image_id = "art-" + Path(filename).stem
        static_images[filename] = image_id
        return f'data-inline-art="{image_id}" src="{data_url(filename)}"'

    html = re.sub(r'src="masal-assets/([^"]+\.webp)"', embed_image, html)
    html = re.sub(r'href="masal-assets/([^"]+\.webp)"', lambda m: f'href="{data_url(m[1])}"', html)
    html = html.replace("<!-- INLINE_STYLES -->", "<style>\n" + css + "\n</style>")

    images = []
    for path in sorted(ASSETS.glob("*.webp")):
        if path.name in {"night.webp", "day.webp", "icon.webp", "popup-studio.webp"}:
            continue
        if path.name in static_images:
            selector = f'[data-inline-art="{static_images[path.name]}"]'
            source = f'document.querySelector({json.dumps(selector)}).src'
        else:
            source = json.dumps(data_url(path.name))
        images.append(f"  {json.dumps(path.stem)}: {source}")
    scripts = ["const storyArt = {\n" + ",\n".join(images) + "\n};"]
    for name in ("originals.js", "stories.js", "site.js"):
        scripts.append((ASSETS / name).read_text(encoding="utf-8"))
    # An HTML parser recognizes this sequence even within a JavaScript string.
    blocks = ["<script>\n" + re.sub(r"</script", r"<\\/script", js, flags=re.I) + "\n</script>" for js in scripts]
    html = html.replace("<!-- INLINE_SCRIPTS -->", "\n".join(blocks))
    target = ROOT / "public" / "index.html"
    temporary = target.with_suffix(".html.tmp")
    temporary.write_text(html, encoding="utf-8")
    temporary.replace(target)


if __name__ == "__main__":
    build()
