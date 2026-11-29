"""Build a deterministic, unbundled P56 Wave 1 text candidate on stdout."""

from hashlib import sha256
import json
from pathlib import Path
import sys


HERE = Path(__file__).resolve().parent
SOURCE = HERE.parent / "five-friends-56-wave1-v1"
REVIEW = HERE.parents[2] / "docs/research/five-friends-p56-runtime/v4/current-waves/wave1/content-safety-annotations.json"


def digest(data):
    return sha256(data).hexdigest()


def read(path):
    return json.loads(path.read_bytes())


def build():
    revisions = read(HERE / "l5-continuity.json")["books"] + read(HERE / "a6-name-budget.json")["books"]
    for filename in ("simitin-supurgesi.json", "kestane-ve-son-damla.json"):
        revision = read(HERE / filename)
        revisions.append({**revision, "pages": [revision]})
    by_book = {revision["baseBookID"]: revision for revision in revisions}
    if len(by_book) != len(revisions):
        raise ValueError("Duplicate revision book")
    reviewed = {book["bookID"]: book for book in read(REVIEW)["books"]}
    revised_pages = read(HERE / "safety-revisions.json")["pages"]
    review_changes = {page["sourceID"]: page for page in revised_pages}
    if len(review_changes) != len(revised_pages):
        raise ValueError("Duplicate revised safety source")
    books = []
    for entry in read(SOURCE / "manifest.json")["books"]:
        data = (SOURCE / entry["file"]).read_bytes()
        if digest(data) != entry["sha256FileBytes"]:
            raise ValueError(f"Invalid source digest for {entry['id']}")
        book = json.loads(data)
        context = book["context"]
        review = reviewed.pop(book["id"])
        title_review = review["title"]
        if review["bookSHA256FileBytes"] != entry["sha256FileBytes"] or title_review["sourceText"] != book["title"]:
            raise ValueError(f"Safety review does not match {book['id']}")
        revision = by_book.pop(book["id"], None)
        changes = {}
        if revision:
            if revision["baseBookSHA256"] != entry["sha256FileBytes"]:
                raise ValueError(f"Invalid revision base for {entry['id']}")
            changes = {page["pageNumber"]: page for page in revision["pages"]}
            if len(changes) != len(revision["pages"]):
                raise ValueError(f"Duplicate revision page for {entry['id']}")
        pages = []
        for page in book["pages"]:
            number = page["pageNumber"]
            text, source_id, source_hash = page["text"], page["sourceID"], page["sourceSHA256UTF8"]
            change = changes.pop(number, None)
            if change:
                source = change["pageSource"]
                if source["supersedes"] != {"id": source_id, "sha256UTF8": source_hash}:
                    raise ValueError(f"Invalid previous source for {entry['id']} p{number}")
                text, source_id, source_hash = change["replacementText"], source["id"], source["sha256UTF8"]
            if digest(text.encode()) != source_hash:
                raise ValueError(f"Invalid page digest for {entry['id']} p{number}")
            if change:
                safety = review_changes.pop(source_id)
                if safety["sha256UTF8"] != source_hash or not safety["evidence"] or safety["evidence"] not in text:
                    raise ValueError(f"Revised safety binding mismatch for {entry['id']} p{number}")
            else:
                safety = review["pages"][number - 1]
                if safety["sourceID"] != source_id or safety["sourceSHA256UTF8"] != source_hash:
                    raise ValueError(f"Safety source mismatch for {entry['id']} p{number}")
            pages.append(dict(number=number, text=text, sourceID=source_id, sha256UTF8=source_hash,
                              topics=safety["topics"], emotion=safety["emotion"]))
        if changes:
            raise ValueError(f"Revision references missing pages in {entry['id']}")
        books.append(dict(id=revision["candidateBookID"] if revision else book["id"],
                          title=book["title"], titleTopics=title_review["topics"], mode=context["mode"], companionID=context["companionID"],
                          structure=context["structure"], mechanism=context["mechanism"], pages=pages))
    if by_book:
        raise ValueError(f"Unknown revision books: {sorted(by_book)}")
    if reviewed or review_changes:
        raise ValueError("Unused safety reviews")
    return dict(version="p56-wave1-text-candidate-v1", books=books)


if __name__ == "__main__":
    sys.stdout.buffer.write((json.dumps(build(), ensure_ascii=False, sort_keys=True, separators=(",", ":")) + "\n").encode())
