"""Local, single-editor UI for the signed MagicPaper Original publishing pipeline."""
import base64
import datetime as dt
import json
import os
from pathlib import Path
import plistlib
import re
import secrets
import shutil
import subprocess
import tempfile
import unicodedata
import uuid
import webbrowser
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[2]
ORIGINALS = ROOT / "Content/Originals"
HOSTING = ROOT / "hosting"
FEED = HOSTING / "public/content/feed.json"
WEEKLY = ROOT / "Content/DailyFeed/weekly-picks.json"
SITE = "magicpaper-393a7-f2d31"
LIVE = f"https://{SITE}.web.app"
ISTANBUL = ZoneInfo("Europe/Istanbul")
TOKEN = secrets.token_urlsafe(32)
SOURCES = ("drafts", "published", "archived")
PREVIEW = None


def json_file(path):
    return json.loads(path.read_text(encoding="utf-8"))


def store(path, data):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as temp:
        temp.write(data)
    pending = Path(temp.name)
    try:
        pending.replace(path)
    finally:
        pending.unlink(missing_ok=True)


def store_json(path, value):
    store(path, (json.dumps(value, ensure_ascii=False, indent=2) + "\n").encode())


def source(kind, slug):
    if kind not in SOURCES or not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", slug):
        raise ValueError("Geçersiz masal adresi.")
    directory = ORIGINALS / kind / slug
    if directory.is_symlink() or any((directory / name).is_symlink() for name in ("tale.json", "cover.jpg")):
        raise ValueError("Sembolik bağlantı üzerinden masal düzenlenemez.")
    return directory


def inventory():
    books = []
    for kind in SOURCES:
        for file in sorted((ORIGINALS / kind).glob("*/tale.json")):
            source(kind, file.parent.name)
            book = json_file(file)
            book["kind"] = kind
            books.append(book)
    text = (ORIGINALS / "WORLD.md").read_text(encoding="utf-8")
    character_section = re.split(r"(?m)^## ", text.split("## Karakterler\n", 1)[1])[0]
    catalog = json_file(ROOT / "MagicPaper/Screens/Gunluk/Model/classics_catalog.json")
    options = {item["id"].upper(): item["title"] for item in catalog["tales"] + catalog["series"]}
    options.update({book["id"].upper(): book["title"] for book in books if book["kind"] == "published"})
    return {"books": books, "picks": [{"id": key, "title": title} for key, title in options.items()],
            "characters": re.findall(r"(?m)^### (.+)$", character_section),
            "today": dt.datetime.now(ISTANBUL).date().isoformat(),
            "weekly": json_file(WEEKLY) if WEEKLY.exists() else None}


def save(data):
    kind = data["kind"]
    if data.get("slug"):
        slug = data["slug"]
        directory = source(kind, slug)
        existing = json_file(directory / "tale.json")
    else:
        title = data["title"].lower().replace("ı", "i")
        ascii_title = unicodedata.normalize("NFKD", title).encode("ascii", "ignore").decode()
        stem = re.sub(r"[^a-z0-9]+", "-", ascii_title).strip("-")[:62].rstrip("-") or "masal"
        slug = stem
        while any(source(folder, slug).exists() for folder in SOURCES):
            slug = f"{stem}-{secrets.token_hex(3)}"
        kind = "drafts"
        directory = source(kind, slug)
        existing = {"id": str(uuid.uuid4()).upper()}

    pages = [page.strip() for page in data["pages"] if page.strip()]
    age_min, age_max = int(data["ageMin"]), int(data["ageMax"])
    if not 3 <= age_min <= age_max <= 10:
        raise ValueError("Yaş aralığı 3 ile 10 arasında olmalı.")
    date = dt.date.fromisoformat(data["publishDate"]).isoformat()
    cover = base64.b64decode(data["cover"], validate=True) if data.get("cover") else None
    if cover and (not cover.startswith(b"\xff\xd8") or len(cover) > 1_500_000):
        raise ValueError("Kapak 1,5 MB veya daha küçük bir JPEG olmalı.")
    book = {**existing, "slug": slug, "title": data["title"].strip(),
            "summary": data["summary"].strip(), "mode": data["mode"],
            "ageMin": age_min, "ageMax": age_max, "publishDate": date,
            "characters": data["characters"], "pages": pages,
            "minutes": (sum(len(page.split()) for page in pages) + 39) // 40}
    book.pop("cover", None)
    directory.mkdir(parents=True, exist_ok=True)
    if cover:
        store(directory / "cover.jpg", cover)
    store_json(directory / "tale.json", book)
    return {"kind": kind, "slug": slug, "message": "Masal kaydedildi."}


def run(*args, cwd=ROOT):
    result = subprocess.run(args, cwd=cwd, text=True, capture_output=True, timeout=300)
    if result.returncode:
        raise ValueError((result.stderr.strip() or result.stdout.strip())[-2500:])
    return result.stdout


def publisher(*args):
    return run("swift", "run", "--package-path", str(ROOT / "Scripts/ContentPublisher"),
               "content-publisher", *args)


def live_feed_version():
    try:
        with urlopen(f"{LIVE}/content/feed.json?check={secrets.token_hex(8)}", timeout=12) as response:
            return json.load(response)["feedVersion"]
    except HTTPError as error:
        if error.code == 404:
            return 0
        raise


def make_preview():
    global PREVIEW
    PREVIEW = None
    local = json_file(FEED)["feedVersion"]
    live = live_feed_version()
    if live > local:
        raise ValueError("Canlı masal akışı bu kopyadan daha yeni. Güncel yayın dosyalarını al.")
    with (ROOT / "MagicPaper/Info.plist").open("rb") as plist:
        public_key = plistlib.load(plist)["MPContentSigningKey"]
    if publisher("public-key").strip() != public_key:
        raise ValueError("Bu Mac’teki yayın anahtarı uygulamadaki anahtarla eşleşmiyor.")
    publisher("publish")
    publisher("verify", "--public-key", public_key)
    with tempfile.TemporaryDirectory(prefix="magicpaper-studio-") as temporary:
        stage = Path(temporary)
        shutil.copy2(HOSTING / "firebase.json", stage)
        shutil.copytree(HOSTING / "public", stage / "public", ignore=shutil.ignore_patterns(".*"))
        output = run("firebase", "hosting:channel:deploy", "editor-onizleme",
                     "--project", SITE, "--expires", "1d", "--json", "--non-interactive", cwd=stage)
    deploy = json.loads(output)["result"][SITE]
    version = deploy["version"]
    if not re.fullmatch(r"[0-9a-f]{16}", version):
        raise ValueError("Firebase önizleme sürümü doğrulanamadı.")
    PREVIEW = {"firebase": version, "url": deploy["url"], "live": live,
               "feed": json_file(FEED)["feedVersion"]}
    return {"url": deploy["url"] + "/masallar/", "message": "Önizleme hazır."}


def publish_live():
    global PREVIEW
    preview = PREVIEW
    live = live_feed_version()
    if not preview or live not in (preview["live"], preview["feed"]):
        raise ValueError("Canlı masal akışı değişti. Yeni önizleme oluştur.")
    if live != preview["feed"]:
        run("firebase", "hosting:clone", f"{SITE}@{preview['firebase']}", f"{SITE}:live",
            "--project", SITE, "--non-interactive", cwd=HOSTING)
    for name in ("feed.json", "feed.json.sig"):
        with urlopen(f"{LIVE}/content/{name}?check={secrets.token_hex(8)}", timeout=12) as response:
            if response.read() != (FEED.parent / name).read_bytes():
                raise ValueError("Canlı dosya önizlemeyle eşleşmedi: " + name)
    with urlopen(f"{LIVE}/content/feed.json?covers={secrets.token_hex(8)}", timeout=12) as response:
        originals = json.load(response).get("originals", [])
    covers = [item["cover"]["path"] for item in originals]
    for name in covers:
        if not re.fullmatch(r"originals/[a-z0-9]+(?:-[a-z0-9]+)*\.jpg", name):
            raise ValueError("Canlı akışta geçersiz kapak yolu.")
        with urlopen(f"{LIVE}/content/{name}?check={secrets.token_hex(8)}", timeout=12) as response:
            if response.read() != (FEED.parent / name).read_bytes():
                raise ValueError("Canlı kapak önizlemeyle eşleşmedi: " + name)
    # Sayfa resimlerinin adında özetleri var; hepsini indirmek yerine yerinde mi, boyu aynı mı bakılır.
    for name in (page["path"] for item in originals for page in item.get("art") or []):
        if not re.fullmatch(r"originals/[a-z0-9]+(?:-[a-z0-9]+)*/page-[0-9]{2}-[0-9a-f]{12}\.jpg", name):
            raise ValueError("Canlı akışta geçersiz sayfa resmi yolu.")
        with urlopen(Request(f"{LIVE}/content/{name}", method="HEAD"), timeout=12) as response:
            if int(response.headers.get("Content-Length") or -1) != (FEED.parent / name).stat().st_size:
                raise ValueError("Canlı sayfa resmi önizlemeyle eşleşmedi: " + name)
    PREVIEW = None
    return {"url": LIVE + "/masallar/", "message": "Canlı masal akışı doğrulandı."}


def action(name, data):
    global PREVIEW
    if name == "preview":
        return make_preview()
    if name == "publish":
        return publish_live()
    PREVIEW = None
    if name == "save":
        return save(data)
    if name == "weekly":
        ids = [str(uuid.UUID(item)).upper() for item in data["ids"]]
        if ids:
            starts = dt.datetime.fromisoformat(data["startsAt"]).replace(tzinfo=ISTANBUL)
            ends = dt.datetime.fromisoformat(data["endsAt"]).replace(tzinfo=ISTANBUL)
            if starts >= ends or len(ids) > 12 or len(ids) != len(set(ids)):
                raise ValueError("Geçerli tarih aralığı ve en fazla 12 benzersiz masal seç.")
            store_json(WEEKLY, {"ids": ids, "startsAt": starts.isoformat(timespec="seconds"),
                                "endsAt": ends.isoformat(timespec="seconds")})
        else:
            WEEKLY.unlink(missing_ok=True)
        return {"message": "Haftalık seçki kaydedildi."}
    slug, kind = data["slug"], data["kind"]
    directory = source(kind, slug)
    if name == "approve" and kind == "drafts":
        publisher("originals", "approve", slug)
        return {"kind": "published", "slug": slug, "message": "Masal yayın sırasına alındı."}
    target_kind = {"archive": "archived", "restore": "drafts"}.get(name)
    if target_kind and kind != target_kind:
        target = source(target_kind, slug)
        if target.exists():
            raise ValueError("Hedefte aynı masal adı var.")
        target.parent.mkdir(exist_ok=True)
        directory.rename(target)
        return {"kind": target_kind, "slug": slug, "message": "Masal taşındı."}
    raise ValueError("İşlem bulunamadı.")


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def send_data(self, code, body, mime="application/json"):
        self.send_response(code)
        self.send_header("Content-Type", mime)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header("Content-Security-Policy", "frame-ancestors 'none'")
        self.end_headers()
        self.wfile.write(body)

    def reply(self, data, code=200):
        self.send_data(code, json.dumps(data, ensure_ascii=False).encode())

    def valid_host(self):
        return self.headers.get("Host") == f"127.0.0.1:{self.server.server_port}"

    def authorized(self):
        return self.valid_host() and secrets.compare_digest(self.headers.get("X-Studio-Token", ""), TOKEN)

    def do_GET(self):
        if not self.valid_host():
            return self.reply({"error": "Erişim reddedildi."}, 403)
        if self.path == "/":
            return self.send_data(200, Path(__file__).with_name("studio.html").read_bytes(), "text/html; charset=utf-8")
        if not self.authorized():
            return self.reply({"error": "Paneli başlatıcıdan yeniden aç."}, 403)
        try:
            if self.path == "/api/books":
                return self.reply(inventory())
            if self.path.startswith("/api/cover/"):
                kind, slug = self.path.removeprefix("/api/cover/").split("/")
                cover = source(kind, slug) / "cover.jpg"
                if cover.is_file():
                    return self.send_data(200, cover.read_bytes(), "image/jpeg")
            return self.reply({"error": "Dosya bulunamadı."}, 404)
        except (OSError, ValueError) as error:
            return self.reply({"error": str(error)}, 400)

    def do_POST(self):
        if not self.authorized() or self.headers.get("Origin") != f"http://127.0.0.1:{self.server.server_port}":
            return self.reply({"error": "Erişim reddedildi."}, 403)
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if not 0 < length <= 3_000_000:
                raise ValueError("İstek boyutu geçersiz.")
            return self.reply(action(self.path.removeprefix("/api/"), json.loads(self.rfile.read(length))))
        except (KeyError, TypeError, ValueError, OSError, subprocess.TimeoutExpired) as error:
            return self.reply({"error": str(error)}, 400)


def main():
    try:
        server = HTTPServer(("127.0.0.1", 0), Handler)
    except OSError as error:
        raise SystemExit(f"Panelin yerel bağlantısı açılamadı ({error}).") from None
    with server:
        url = f"http://127.0.0.1:{server.server_port}/#{TOKEN}"
        print("Panel adresi:", url, flush=True)
        print("Tarayıcı açılmazsa yukarıdaki adresi kopyala. Panel açıkken bu pencereyi kapatma.", flush=True)
        try:
            webbrowser.open(url)
        except (OSError, webbrowser.Error):
            pass
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
