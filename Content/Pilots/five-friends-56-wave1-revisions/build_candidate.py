"""Build a deterministic, unbundled P56 Wave 1 text candidate on stdout."""

from hashlib import sha256
import json
from pathlib import Path
import sys


HERE = Path(__file__).resolve().parent
SOURCE = HERE.parent / "five-friends-56-wave1-v1"
CHILD_PAGES = {"L4": (2, 6), **{key: (4, 6) for key in
    ("U4", "U5", "U6", "L5", "L6", "A4", "A5", "A6")}}
REVIEW = HERE.parents[2] / "docs/research/five-friends-p56-runtime/v4/current-waves/wave1/content-safety-annotations.json"


def digest(data):
    return sha256(data).hexdigest()


def read(path):
    return json.loads(path.read_bytes())


def build():
    revisions = []
    for filename in ("l5-continuity.json", "a6-name-budget.json", "remaining-continuity.json"):
        revisions.extend(read(HERE / filename)["books"])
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
    structures = read(SOURCE / "iskeletler.json")["structures"]
    by_structure = {structure["planLabel"]: structure for structure in structures}
    if len(by_structure) != 9 or len(structures) != 9:
        raise ValueError("Invalid structure coverage")
    causal_records = read(SOURCE / "causal-evidence.json")["records"]
    causal = {(entry["bookID"], entry["pageNumber"]): entry for entry in causal_records}
    if len(causal) != 720 or len(causal_records) != 720:
        raise ValueError("Invalid authored evidence coverage")
    path_reviews = read(HERE / "a4-path-evidence.json")
    experiment_reviews = read(HERE / "l4-experiment-evidence.json")
    books = []
    for entry in read(SOURCE / "manifest.json")["books"]:
        data = (SOURCE / entry["file"]).read_bytes()
        if digest(data) != entry["sha256FileBytes"]:
            raise ValueError(f"Invalid source digest for {entry['id']}")
        book = json.loads(data)
        context = book["context"]
        structure = by_structure[context["structure"]]
        if (context["mode"] != structure["mode"] or context["mechanism"] != structure["mechanismKey"]
                or context["companionID"] not in structure["allowedCompanionIDs"]
                or [page["rawPageMove"] for page in book["pages"]] != structure["pageMoves"]):
            raise ValueError(f"Authored moves do not match {book['id']}")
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
        path_review = path_reviews.pop(book["id"]) if context["structure"] == "A4" else {}
        experiment = experiment_reviews.pop(revision["candidateBookID"] if revision else book["id"]) if context["structure"] == "L4" else {}
        pages = []
        for page in book["pages"]:
            number = page["pageNumber"]
            text, source_id, source_hash = page["text"], page["sourceID"], page["sourceSHA256UTF8"]
            evidence = causal.pop((book["id"], number))
            if (evidence["parentSourceID"] != source_id or evidence["rawPageMove"] != page["rawPageMove"]
                    or not evidence["quote"] or evidence["quote"] not in text
                    or digest(evidence["quote"].encode()) != evidence["quoteSHA256"]):
                raise ValueError(f"Authored evidence mismatch for {entry['id']} p{number}")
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
            child_proof = None
            if number in CHILD_PAGES[context["structure"]]:
                if evidence["actorID"] != "child":
                    raise ValueError(f"Decision is not attributed to the child in {entry['id']} p{number}")
                child_proof = dict(sourceID=source_id, quote=safety["evidence"] if change else evidence["quote"])
            path_proof = path_review.pop(str(number), None)
            if path_proof and (path_proof["sourceID"] != source_id or not path_proof["quote"]
                               or path_proof["quote"] not in text):
                raise ValueError(f"A4 event evidence mismatch for {book['id']} p{number}")
            experiment_proof = experiment.pop(str(number), None)
            if experiment_proof and (experiment_proof["sourceID"] != source_id or not experiment_proof["quote"]
                                     or experiment_proof["quote"] not in text):
                raise ValueError(f"L4 evidence mismatch for {book['id']} p{number}")
            pages.append(dict(number=number, text=text, sourceID=source_id, sha256UTF8=source_hash,
                              topics=safety["topics"], emotion=safety["emotion"], move=page["rawPageMove"],
                              childProof=child_proof, a4Evidence=path_proof, l4Evidence=experiment_proof))
        if experiment:
            raise ValueError(f"Unused L4 evidence for {book['id']}")
        if path_review:
            raise ValueError(f"Unused A4 evidence for {book['id']}")
        if changes:
            raise ValueError(f"Revision references missing pages in {entry['id']}")
        books.append(dict(id=revision["candidateBookID"] if revision else book["id"],
                          title=book["title"], titleTopics=title_review["topics"], mode=context["mode"], companionID=context["companionID"],
                          structure=context["structure"], mechanism=context["mechanism"], pages=pages))
    if by_book:
        raise ValueError(f"Unknown revision books: {sorted(by_book)}")
    if reviewed or review_changes or causal or path_reviews or experiment_reviews:
        raise ValueError("Unused safety reviews")
    return dict(version="p56-wave1-text-candidate-v1", books=books,
                structures=[dict(id=record["planLabel"], mode=record["mode"], mechanism=record["mechanismKey"],
                                 companions=record["allowedCompanionIDs"], moves=record["pageMoves"])
                            for record in structures])


if __name__ == "__main__":
    sys.stdout.buffer.write((json.dumps(build(), ensure_ascii=False, sort_keys=True, separators=(",", ":")) + "\n").encode())
