#!/usr/bin/env python3
"""five-friends-56-runtime-v5: v4 kitaplarının yayın sürümü.

v4 baytlarından türetilir:
  - "packageVersion" -> "five-friends-56-runtime-v5", "productionEnabled" -> true
  - text-corrections.json'daki onaylı sayfa düzeltmeleri (çocuk güvenliği
    okuması, 1 Aralık 2026). Her düzeltme sayfa metninin geçtiği her yerde
    (kaynak, şablon, kanıt alıntıları, yazarlı kitap, güvenlik incelemesi)
    aynı anda uygulanır; bağlı SHA'lar yeniden hesaplanır.
Başka hiçbir alan değişmez. artApproved false kalır; çizimi yalnız
P56StoryArtPolicy yetkilendirir (düzeltilen kitaplarda v4 çizimi bağlanmaz).

Kullanım: python3 -I Content/Pilots/five-friends-56-runtime-v5/build_release_package.py [--check]
"""
import hashlib, json, re, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
BASE = HERE.parent / 'five-friends-56-runtime-v4'
BASE_SHA = 'c06a5dfc3f586eae5d837926cab915be6b22480c20e11e02c9ea7fd5894990d6'
NESTED = ('authoredBookJSON', 'sourcesJSON', 'causalEvidenceJSON')


def sha(v): return hashlib.sha256(v.encode() if isinstance(v, str) else v).hexdigest()
def dump(v): return json.dumps(v, ensure_ascii=False, indent=2) + '\n'


def template(text):  # v4 build_runtime_package.py ile aynı
    result = re.sub(r"(?<![\w])Deniz(?:[’'](in|e|i|de|den))?(?![\w’'])",
                    lambda m: '{{child.name}}' + ("'" + m[1] if m[1] else ''), text)
    if 'Deniz' in result: raise ValueError('Unmapped child name: ' + text)
    return result


def walk(value, fn):
    if isinstance(value, dict): return {k: walk(fn(k, v), fn) for k, v in value.items()}
    if isinstance(value, list): return [walk(fn(None, v), fn) for v in value]
    return value


def derive(base_bytes: bytes, corrections):
    assert sha(base_bytes) == BASE_SHA, 'v4 baytları değişmiş'
    base = json.loads(base_bytes)
    assert dump(base).encode() == base_bytes, 'v4 serileştirmesi bayt bayt dönmüyor'
    for key in ('sourcesJSON', 'causalEvidenceJSON'):
        assert dump(json.loads(base['corpora'][0][key])) == base['corpora'][0][key]
    assert all(dump(json.loads(b['authoredBookJSON'])) == b['authoredBookJSON'] for b in base['books'])

    texts, digests, sentences = {}, {}, {}
    for c in corrections:
        book = next(b for b in base['books'] if b['id'] == c['bookID'])
        page = book['pages'][c['page'] - 1]
        assert page['number'] == c['page'] and page['parentText'] == c['before'], c['bookID']
        assert c['before'] != c['after']
        texts[c['before']] = c['after']
        digests[sha(c['before'])] = sha(c['after'])
        old_t, new_t = template(c['before']), template(c['after'])
        assert page['templateText'] == old_t
        texts[old_t] = new_t
        digests[sha(old_t)] = sha(new_t)
        # Cümle düzeyindeki kanıt listeleri (propMentions, poseAndActionEvidence).
        for pair in c.get('sentences', []):
            assert pair['before'] in c['before'] and pair['after'] in c['after']
            assert base_bytes.decode().count(json.dumps(pair['before'], ensure_ascii=False)[1:-1]) >= 1
            sentences[pair['before']] = pair['after']
    assert base_bytes.decode().count('"packageVersion"') == 1

    def fix(_key, v):
        if isinstance(v, str):
            if v in digests: return digests[v]
            if v in sentences: return sentences[v]
            for old, new in texts.items():
                if old in v: v = v.replace(old, new)
        return v

    # İç içe JSON metinlerini çöz, düzelt, aynı biçimle yeniden yaz; SHA'ları eşle.
    def fix_nested(key, v):
        if key in NESTED and isinstance(v, str):
            new = dump(walk(json.loads(v), fix))
            if new != v: digests[sha(v)] = sha(new)
            return new
        return v

    out = walk(base, fix_nested)   # önce iç içe metinler (yeni SHA'lar eşlemeye girer)
    out = walk(out, fix)           # sonra düz alanlar ve tüm SHA'lar
    reattribute(out, corrections)
    out['packageVersion'] = HERE.name
    out['productionEnabled'] = True
    return dump(out).encode(), out


def reattribute(obj, corrections):
    """Düzeltilen sayfa adı (ör. "Deniz") artık taşımıyorsa, kanıtın atfı adın
    geçtiği en yakın önceki sayfaya taşınır (v4 builder'daki attributionPageNumber
    ile aynı kural). Sayfa kaydı ve korpus kaydı birlikte güncellenir."""
    corpus = obj['corpora'][0]
    doc = json.loads(corpus['causalEvidenceJSON'])
    for c in corrections:
        book = next(b for b in obj['books'] if b['id'] == c['bookID'])
        page = book['pages'][c['page'] - 1]
        ev = page['causalEvidence']
        source = next(p for p in book['pages'] if p['parentSourceID'] == ev['attributionSourceID'])
        if ev['attributionQuote'] in source['parentText']: continue
        earlier = [p for p in book['pages'][:c['page'] - 1] if ev['attributionQuote'] in p['parentText']]
        assert earlier, f"{c['bookID']} s{c['page']}: atıf için önceki sayfa yok"
        new_id = earlier[-1]['parentSourceID']
        record = next(r for r in doc['records'] if r == ev)
        ev['attributionSourceID'] = record['attributionSourceID'] = new_id
    corpus['causalEvidenceJSON'] = dump(doc)
    corpus['causalEvidenceSHA256'] = sha(corpus['causalEvidenceJSON'])


def validate(obj, corrections):
    """Swift yükleyicisinin baktığı bağların Python karşılığı (hızlı ön denetim)."""
    corpus = obj['corpora'][0]
    assert sha(corpus['sourcesJSON']) == corpus['sourcesSHA256']
    assert sha(corpus['causalEvidenceJSON']) == corpus['causalEvidenceSHA256']
    sources = {s['id']: s for s in json.loads(corpus['sourcesJSON'])['sources']}
    assert all(sha(s['text']) == s['sha256UTF8'] for s in sources.values())
    records = json.loads(corpus['causalEvidenceJSON'])['records']
    reviews = {r['bookID']: r for r in obj['safetyReview']['books']}
    for book in obj['books']:
        assert sha(book['authoredBookJSON']) == book['authoredBookSHA256']
        assert reviews[book['id']]['bookSHA256FileBytes'] == book['authoredBookSHA256']
        authored = json.loads(book['authoredBookJSON'])
        for page, ap, rp in zip(book['pages'], authored['pages'], reviews[book['id']]['pages']):
            src = sources[page['parentSourceID']]
            assert src['text'] == page['parentText'] == ap['text'] and src['sha256UTF8'] == page['parentSHA256']
            assert ap['provenance']['parts'][0]['sourceTextDigest'] == page['parentSHA256']
            assert template(page['parentText']) == page['templateText'] and sha(page['templateText']) == page['templateSHA256']
            ce = page['causalEvidence']
            assert ce['quote'] in page['parentText'] and sha(ce['quote']) == ce['quoteSHA256']
            attribution = next(p for p in book['pages'] if p['parentSourceID'] == ce['attributionSourceID'])
            assert ce['attributionQuote'] in attribution['parentText'], (book['id'], page['number'])
            assert [r for r in records if r['bookID'] == book['id'] and r['pageNumber'] == page['number']] == [ce]
            assert rp['sourceSHA'] == page['parentSHA256'] == rp['sourceSHA256UTF8']
            for ev in rp['evidence']:
                assert ev['quote'] in book['pages'][ev['pageNumber'] - 1]['parentText']
    for c in corrections:
        book = next(b for b in obj['books'] if b['id'] == c['bookID'])
        page = book['pages'][c['page'] - 1]
        assert page['parentText'] == c['after']
        stale = json.dumps([page['semantics'], page['artHandoff']], ensure_ascii=False)
        for pair in c.get('sentences', []):
            assert json.dumps(pair['before'], ensure_ascii=False)[1:-1] not in stale, (c['bookID'], pair['before'])


def main():
    corrections = json.loads((HERE / 'text-corrections.json').read_text())['corrections']
    base = (BASE / 'payload.json').read_bytes()
    release, obj = derive(base, corrections)
    validate(obj, corrections)
    assert obj['productionEnabled'] is True and obj['artApproved'] is False and obj['packageVersion'] == HERE.name
    changed = sorted({(c['bookID'], c['page']) for c in corrections})
    manifest = dict(schemaVersion=2, packageVersion=HERE.name, engineBehaviorID=obj['engineBehaviorID'],
                    payloadSHA256=sha(release), productionEnabled=True, artApproved=False,
                    contentBase=dict(packageVersion=BASE.name, payloadSHA256=BASE_SHA),
                    textCorrections=[f'{b}#p{p}' for b, p in changed],
                    releaseChannel='testflight', activationStatus='testflight-only')
    manifest_bytes = dump(manifest).encode()
    if '--check' in sys.argv:
        ok = (HERE / 'payload.json').read_bytes() == release and (HERE / 'manifest.json').read_bytes() == manifest_bytes
        print('ok' if ok else 'v5 dosyaları güncel değil'); sys.exit(0 if ok else 1)
    (HERE / 'payload.json').write_bytes(release)
    (HERE / 'manifest.json').write_bytes(manifest_bytes)
    print(json.dumps(dict(sha256=sha(release), bytes=len(release), corrections=len(changed))))


if __name__ == '__main__':
    main()
