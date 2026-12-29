"""What the story engine should know from the books: docs/research/STORY_ENGINE_BRIEF.md.

Rebuilt every cycle (and by `book-agent engine brief --write`) from records the research already keeps,
so the story-engine agent reads one page before it writes blueprints, beat sequences or narrative rules:

    1. how the books are written, per age band   text metrics of complete analyses (pages, words, sentences)
    2. how stories are built, per MagicPaper mode   craft blocks: endings, who drives the resolution, writer notes
    3. findings and where each stands             claims with computed confidence and the owner's verdict
    4. how to read the evidence                    the research's own method rules (scales, bands, bedtime)
    5. questions between story-engine and research

Nothing here changes the engine. A finding reaches the engine only through an approved proposal
(EXCHANGE_PROTOCOL.md) or when the product owner asks story-engine to use it. Counts are corpus
observations about published books, never what children prefer.
"""

from __future__ import annotations

from datetime import datetime, timedelta, timezone
from statistics import median

from . import craft, exchange, learning, report
from .store import Store

BANDS = ["3-4", "5-6", "7-8", "9-10"]
VERDICT_NAMES = {"approved": "onaylandı", "rejected": "reddedildi", "parked": "bekletildi"}
STATUS_NAMES = {"open": "tartışılıyor", "ready_for_decision": "karar bekliyor", "decided": "karar verildi"}


def _metrics_by_band(rows) -> dict:
    by: dict[str, list[dict]] = {}
    for work, analysis in rows:
        band = (work.get("classification") or {}).get("age_band")
        m = analysis.get("metrics") or {}
        if band and m.get("total_words"):
            by.setdefault(band, []).append(m)
    out = {}
    for band, ms in by.items():
        out[band] = {
            "n": len(ms),
            "pages": median(m["pages"] for m in ms),
            "words": median(m["total_words"] for m in ms),
            "words_range": (min(m["total_words"] for m in ms), max(m["total_words"] for m in ms)),
            "words_per_page": median((m.get("words_per_page") or {}).get("median", 0) for m in ms),
            "mean_sentence": round(median(m["mean_sentence_words"] for m in ms), 1),
            "longest": median(m["longest_sentence"] for m in ms),
            "with_refrain": sum(1 for m in ms if ((m.get("repetition") or {}).get("refrains"))),
        }
    return out


def _claims(store: Store) -> list[dict]:
    rows = []
    for claim in sorted(store.all("claim"), key=lambda c: c["claim_id"]):
        if claim.get("status") == "rejected":
            continue
        computed = claim.get("computed") or {}
        mp = claim.get("magicpaper") or {}
        pid = exchange.proposal_id(claim["claim_id"])
        state = "öneri yok"
        if mp:
            try:
                rec = exchange.load(store, pid)
                decision = rec.get("decision")
                state = (f"{VERDICT_NAMES.get(decision['verdict'], decision['verdict'])}: {decision.get('note', '')}"
                         if decision else STATUS_NAMES.get(rec["thread"]["status"], rec["thread"]["status"]))
            except exchange.ExchangeError:
                state = "öneri açılmadı"
        rows.append({"id": claim["claim_id"], "statement": claim["statement"],
                     "confidence": computed.get("confidence") or "—",
                     "support": computed.get("support"), "n": computed.get("n_examined"),
                     "target": mp.get("target"), "suggested": mp.get("suggested"), "state": state,
                     "judgment_fields": claim.get("judgment_fields") or []})
    return rows


def _num(x):
    return int(x) if isinstance(x, float) and x.is_integer() else x


def _recent(rows, days: int = 7) -> list[dict]:
    cutoff = (datetime.now(timezone.utc) - timedelta(days=days)).strftime("%Y-%m-%dT%H:%M:%SZ")
    out = [{"title": w["title"], "year": w.get("first_publication_year"),
            "age_band": (w.get("classification") or {}).get("age_band"),
            "note": (a.get("craft") or {}).get("writer_note")}
           for w, a in rows if (a.get("analyzed_at") or "") >= cutoff]
    return sorted(out, key=lambda r: r["title"])


def brief(store: Store) -> dict:
    rows = craft._complete(store)
    with_craft = [(w, a) for w, a in rows if a.get("craft")]
    notes: dict[str, list[dict]] = {}
    for w, a in sorted(with_craft, key=lambda r: -(r[0].get("first_publication_year") or 0)):
        for mode in craft.modes(w):
            notes.setdefault(mode, []).append({"title": w["title"],
                                               "age_band": (w.get("classification") or {}).get("age_band"),
                                               "ending": a["craft"]["ending"]["type"],
                                               "last_driver": a["craft"]["causal_chain"][-1]["driver"],
                                               "note": a["craft"]["writer_note"]})
    dialogue = [r for r in learning.all_requests(store)
                if "story-engine" in {r["from"], learning.addressee(r)}]
    return {"n_complete": len(rows), "n_craft": len(with_craft), "recent": _recent(rows),
            "bands": _metrics_by_band(rows), "modes": craft.brief(store)["groups"], "notes": notes,
            "claims": _claims(store), "rules": [r for r in learning.method(store).get("rules", []) if r.get("active")],
            "unreliable": sorted(learning.unreliable_fields(store)), "dialogue": dialogue}


def markdown(b: dict, per_mode: int = 6) -> str:
    out = [f"{b['n_complete']} tam analizli kitaptan, her haftalık döngüde yeniden yazılır. Kanıt kitaplar hakkında: "
           "çocukların neyi sevdiğini söylemez. Güven düzeyini CLI hesaplar (HYPOTHESIS < LOW < MEDIUM < HIGH). "
           "Motora bir şey ancak onaylanmış bir öneriyle ya da ürün sahibi isteyince girer.", ""]
    out += ["## Son 7 günde okunan kitaplar", ""]
    out += [f"- *{report._cell(r['title'])}* ({r['year'] or 'yıl bilinmiyor'}, {r['age_band'] or '—'})"
            + (f": {r['note']}" if r["note"] else "") for r in b["recent"]] or ["- Yok."]
    out += [""]
    out += ["## 1. Kitaplar nasıl yazılmış: yaş bandına göre", "",
            "| Bant | Kitap | Sayfa | Toplam kelime (aralık) | Sayfa başına kelime | Ortalama cümle | En uzun cümle | Nakaratlı |",
            "|---|---|---|---|---|---|---|---|"]
    for band in BANDS:
        s = b["bands"].get(band)
        if not s:
            out.append(f"| {band} | 0 | — | — | — | — | — | — |")
            continue
        out.append(f"| {band} | {s['n']} | {_num(s['pages'])} | {_num(s['words'])} ({s['words_range'][0]}-{s['words_range'][1]}) "
                   f"| {_num(s['words_per_page'])} | {s['mean_sentence']} | {_num(s['longest'])} | {s['with_refrain']}/{s['n']} |")
    out += ["", "Ortanca değerler. Motorun sayfa sayısı bant başına ayrıdır (m002); 5'ten az kitaplı bant yalnızca ipucudur.", ""]
    out += ["## 2. Hikâye nasıl kurulmuş: moda göre", "",
            f"{b['n_craft']} kitapta neden-sonuç zinciri ve final notu var.", ""]
    for mode, g in b["modes"].items():
        n = g["n"]
        out += [f"### {craft.MODE_NAMES.get(mode, mode)} ({n} kitap)", "",
                f"- Final: {craft._counts(g['endings'], craft.ENDING_NAMES, n)}",
                f"- Çözümü yürüten: {craft._counts(g['last_driver'], craft.DRIVER_NAMES, n)}",
                f"- Zincir ortanca {_num(g['chain_median'])} halka; final açılışa döner {g['returns']}/{n}; "
                f"çözümden sonra ortanca {_num(g['after_median'])} sayfa", "",
                "Yazım notları (en yeni kitaplardan):", ""]
        for note in b["notes"].get(mode, [])[:per_mode]:
            out.append(f"- *{report._cell(note['title'])}* ({note['age_band'] or '—'}; "
                       f"{craft.ENDING_NAMES.get(note['ending'], note['ending'])}, çözüm: "
                       f"{craft.DRIVER_NAMES.get(note['last_driver'], note['last_driver'])}): {note['note']}")
        out.append("")
    out += ["## 3. Bulgular ve durumları", "",
            "| İddia | Güven | Destek | Motor hedefi ve önerisi | Durum |", "|---|---|---|---|---|"]
    for c in b["claims"]:
        target = f"`{c['target']}`: {c['suggested']}" if c["target"] else "—"
        weak = (" (yargı alanı güvenilmez: " + ", ".join(sorted(set(c["judgment_fields"]) & set(b["unreliable"]))) + ")"
                if set(c["judgment_fields"]) & set(b["unreliable"]) else "")
        support = f"{c['support']}/{c['n']}" if c["n"] else "—"
        out.append(f"| {report._cell(c['statement'])} | {c['confidence']}{weak} | {support} "
                   f"| {report._cell(target)} | {report._cell(c['state'])} |")
    out += ["", "## 4. Kanıtı okurken", ""]
    out += [f"- {r['rule_id']}: {r['text']}" for r in b["rules"]]
    out += ["", "## 5. story-engine ↔ araştırma soruları", ""]
    if not b["dialogue"]:
        out.append("- Henüz soru yok. Sormak için: `request ask --agent story-engine --question … --why …`.")
    for r in b["dialogue"]:
        line = f"- `{r['request_id']}` {r['from']} → {learning.addressee(r)} ({r['status']}): {r['question']}"
        if r.get("answer"):
            line += f"\n  - Cevap: {r['answer']['text']}"
        out.append(line)
    return "\n".join(out)


INTRO = ("Kitap araştırmasından Story Engine'e. story-engine ajanı blueprint, beat dizisi, anlatı kuralı ya da "
         "bant ayarı yazmadan önce bunu okur. Aşağıdaki blok her haftalık döngüde yeniden yazılır; "
         "bloğun dışına yazılan yorum korunur.")


def write(store: Store) -> str:
    path = store.ws.docs / "STORY_ENGINE_BRIEF.md"
    report.write_generated(path, "Story Engine için araştırma notu", markdown(brief(store)), intro=INTRO)
    return str(path)
