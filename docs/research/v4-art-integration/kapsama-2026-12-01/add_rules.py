#!/usr/bin/env python3
"""V4 çizim kapsamasını 21 kitaptan genişleten ikinci inceleme turu (1 Aralık 2026).

Yalnız mevcut 35 onaylı çizim kullanılır; yeni görsel üretilmez. Her kural,
sayfanın tam metni okunarak yazılmış bir inceleme notu taşır. Kural eklemek
metni, seed'i, motor seçimini ya da payload pinini değiştirmez.

Kullanım (repo kökünden):
    python3 docs/research/v4-art-integration/kapsama-2026-12-01/add_rules.py
Betik idempotenttir: r1 kurallarını korur, r2 kurallarını yeniden yazar.
"""
import hashlib
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[4]
POLICY = ROOT / "MagicPaper/StoryEngineBridge/StoryArtResources/p56-story-art-v4.json"
SWIFT = ROOT / "MagicPaper/StoryEngineBridge/Pilots/P56/P56StoryArtPolicy.swift"
HERE = pathlib.Path(__file__).resolve().parent
REVIEW_ID = "v4-app-art-review-2026-12-01-r2"

# Öncelik: 150 = sayfanın keşif nesnesi/pozu, 120 = aynı penceredeki yedek,
# 100 = kimlik çizimi (yalnız arkadaş uyanık, yerde/dalda, nötr duruşta ve
# imza eşyası metinle çelişmiyorken).
OBJ, ALT, IDN = 150, 120, 100

ID = {
    "fox": "v4_tarcin_identity_r1", "hedgehog": "v4_kestane_identity_r1",
    "owl": "v4_yildiz_identity_r1", "cat": "v4_simit_identity_r1",
    "bear": "v4_bogurtlen_identity_r1",
}

R = []  # (bookSuffix, page, assetID, priority, review)


def add(book, page, asset, priority, review):
    R.append((book, page, asset, priority, review))


def ident(book, page, review):
    animal = book.split("_")[1]
    add(book, page, ID[animal], IDN, review)


# ---------------------------------------------------------------- Uyku (U)
add("u1_fox_v1", 1, "v4_fox_resting_awake_cushion_r1", OBJ, "Tarçın minderine kıvrılmış, boyunluğu parlıyor; uyanık, perdeyi dinlemeye hazır.")
add("u1_fox_v1", 5, "v4_fox_tail_sweep_cushion_r1", OBJ, "Yalnız kulaklarıyla dinler, minderinde kuyruğunu sallar.")
add("u1_fox_v1", 4, "v4_soft_pillow_r1", ALT, "Çocuk başını yastığa koyar; yalnız yastık nesnesi, çocuk çizilmez.")

ident("u2_hedgehog_v1", 1, "Kestane odada yürüyor, hardal yaprağı dikeninde; nötr kimlik duruşu.")
add("u2_hedgehog_v1", 5, "v4_low_mattress_r1", OBJ, "Kestane'nin seçtiği düz yer; boş nesne kırpımı, kabarık minder değil.")

ident("u2_cat_v1", 1, "Simit odada tur atıyor; kırmızı tasma ve zil görünür.")
add("u2_cat_v1", 5, "v4_low_mattress_r1", OBJ, "Simit'in denediği düz minder; boş nesne kırpımı, kayma anı çizilmez.")

add("u2_bear_v1", 1, "v4_resting_cushion_r1", OBJ, "Odadaki küçük minder; ayıya küçük geldiği metinde söylenir, ayı çizilmez.")
add("u2_bear_v1", 5, "v4_low_mattress_r1", OBJ, "Ayının denediği döşek; boş nesne kırpımı, dışarıda kalan ayak çizilmez.")

ident("u3_owl_v1", 1, "Yıldız tüneğinde, gözleri açık ve uyanık.")
add("u3_owl_v1", 7, "v4_soft_pillow_r1", OBJ, "Çocuk yastığına yaslanır; yalnız yastık nesnesi.")

add("u3_cat_v1", 1, "v4_resting_cushion_r1", OBJ, "Simit'in mevcut minderi; kedi pozu üretilmez.")
add("u3_cat_v1", 7, "v4_soft_pillow_r1", OBJ, "Çocuk yastığına yaslanır; yalnız yastık nesnesi.")

add("u1_fox_event03_v1", 1, "v4_fox_resting_awake_cushion_r1", OBJ, "Tarçın minderine yerleşmiş, uyanık; sabun kokusunu fark eder.")
add("u1_fox_event03_v1", 4, "v4_blanket_flat_r1", OBJ, "Örtünün kenarı dümdüz; hışırtı sonrası düz kumaş.")
add("u1_fox_event03_v1", 8, "v4_blanket_flat_r1", ALT, "Örtü düz ve sıcak; orta pencerede kullanılmadıysa kapanış.")

ident("u1_owl_event02_v1", 1, "Yıldız tüneğinde oturuyor; gece mavisi tüyler, açık gözler.")

ident("u1_owl_event03_v1", 1, "Yıldız tüneğinden aşağı bakıyor; gece uyanık.")
add("u1_owl_event03_v1", 4, "v4_blanket_flat_r1", OBJ, "Kumaşın kenarı çocuğun ellerinin altında dümdüz.")
add("u1_owl_event03_v1", 8, "v4_blanket_flat_r1", ALT, "Örtü düz ve sessiz; orta pencerede kullanılmadıysa kapanış.")

add("u1_bear_event02_v1", 1, "v4_burgundy_bag_on_hook_r1", OBJ, "Bordo çanta askıda; gövdede çanta çizilmez.")

add("u1_bear_event03_v1", 1, "v4_low_mattress_r1", OBJ, "Böğürtlen'in geniş döşeği; boş nesne kırpımı, ayı pozu üretilmez.")
add("u1_bear_event03_v1", 4, "v4_blanket_flat_r1", OBJ, "Çocuğun örtüsünün kenarı artık dümdüz.")
add("u1_bear_event03_v1", 7, "v4_burgundy_bag_on_hook_r1", OBJ, "Bordo çanta askıda hafifçe sallanır.")

ident("u2_hedgehog_event03_v1", 1, "Kestane minderle örtü arasında ayakta duruyor; hardal yaprağı dikeninde.")
add("u2_hedgehog_event03_v1", 4, "v4_resting_cushion_r1", OBJ, "Duvarın önüne çekilen minder; nesne kırpımı.")

add("u2_cat_event03_v1", 1, "v4_resting_cushion_r1", OBJ, "Simit'in kuyruğunun taştığı minder; kedi pozu üretilmez.")
add("u2_cat_event03_v1", 7, "v4_blanket_flat_r1", OBJ, "Simit'in uzandığı düz örtü; nesne kırpımı.")

add("u2_bear_event02_v1", 2, "v4_blanket_folded_edge_r1", OBJ, "Örtünün bir kenarı hâlâ katlı.")
add("u2_bear_event02_v1", 1, "v4_burgundy_bag_on_hook_r1", ALT, "Böğürtlen bordo çantasını askıya asar.")
add("u2_bear_event02_v1", 4, "v4_blanket_flat_r1", OBJ, "Katlı kenar açılmış, yüzey dümdüz; katlı p2'ye bağlanmaz.")

ident("u2_bear_event03_v1", 1, "Böğürtlen açık zeminde ayakta, bordo çanta omzunda; kimlik çizimiyle aynı.")
add("u2_bear_event03_v1", 4, "v4_resting_cushion_r1", OBJ, "Duvarın önüne çekilen minder; nesne kırpımı.")

add("u3_fox_event02_v1", 1, "v4_fox_resting_awake_cushion_r1", OBJ, "Tarçın minderinde, uyanık, odayı kokluyor.")
add("u3_fox_event02_v1", 4, "v4_fox_tail_sweep_cushion_r1", OBJ, "Yerinden kalkmadan kuyruğunu sallar (p5: ikisi de yerinden kalkmadı).")

add("u3_fox_event03_v1", 1, "v4_fox_resting_awake_cushion_r1", OBJ, "Tarçın minderine kıvrılmış; burnu gündüzü hatırlıyor, uyanık.")

add("u3_hedgehog_event02_v1", 1, "v4_resting_cushion_r1", OBJ, "Kestane'nin minderi; kirpi pozu üretilmez.")

add("u3_hedgehog_event03_v1", 1, "v4_resting_cushion_r1", OBJ, "Kestane'nin minderi; kirpi pozu üretilmez.")

ident("u3_owl_event02_v1", 1, "Yıldız tüneğinde kımıldamadan duruyor; tek ayak p3'te, burada değil.")

ident("u3_owl_event03_v1", 1, "Yıldız pencere yanındaki tüneğinde; gözleri parlıyor.")

add("u3_cat_event02_v1", 1, "v4_resting_cushion_r1", OBJ, "Simit'in minderi; kıpır kıpır kedi çizilmez.")
add("u3_cat_event02_v1", 6, "v4_soft_pillow_r1", OBJ, "Yastık yumuşacık; yalnız yastık nesnesi.")

add("u3_cat_event03_v1", 1, "v4_resting_cushion_r1", OBJ, "Simit'in yakınındaki minder; kedi pozu üretilmez.")

# ------------------------------------------------------------ Öğrenme (L)
for b in ("l1_owl_v1", "l1_cat_v1"):
    add(b, 2, "v4_bare_low_branch_r1", OBJ, "Kıpırdayan dalın ucu izlenir; her harekette ses yok.")
    add(b, 4, "v4_tree_trunk_soil_r1", OBJ, "Kuru yaprakla gövde arasındaki boşluk gözlenir; gövde kırpımı, temas iddiası yok.")
    add(b, 8, "v4_dry_leaf_r1", OBJ, "Kuru yaprak ağaçta kalır; yalnız nesne kırpımı.")

ident("l2_owl_v1", 1, "Yıldız kalın bir köke konmuş, öbür yandan bakıyor.")

for b in ("l3_hedgehog_v1", "l3_cat_v1", "l3_bear_v1"):
    add(b, 1, "v4_leaf_round_drop_r1", OBJ, "İlk küçük damla yaprak ucunda toplanıyor; henüz kopmadı.")
    add(b, 5, "v4_leaf_elongated_drop_r1", OBJ, "Damlanın altı uzar; p7 düşme anına bağlanmaz.")
    add(b, 8, "v4_green_leaf_r1", OBJ, "Damla p7'de düştü; yaprak yerinde kalır, damlasız kırpım.")
add("l3_bear_v1", 3, "v4_blackberry_fruit_r1", ALT, "Böğürtlen yere gerçek bir böğürtlen koyar.")

for b, opener in (("l1_fox_event03_v1", "Tarçın çocuğun yanında ayakta; iki yaprak dalda sallanıyor."),
                  ("l1_owl_event03_v1", "Yıldız yakındaki bir dala konmuş."),
                  ("l1_cat_event03_v1", "Simit çocuğun yanında ayakta.")):
    ident(b, 1, opener)
    add(b, 5, "v4_leaf_branch_contact_r1", OBJ, "Yakındaki yaprak dala değer, tık; uzak yaprak kırpım dışında, tek kare temas anı.")

ident("l2_hedgehog_event03_v1", 1, "Kestane çocuğun yanında, kıvrık yaprağın önünde.")
ident("l2_owl_event03_v1", 1, "Yıldız alçak bir dala konmuş.")
ident("l2_bear_event03_v1", 1, "Böğürtlen çocuğun yanında; çantası p3'te anılır.")
add("l2_bear_event03_v1", 8, "v4_blackberry_fruit_r1", OBJ, "Böğürtlen kendi çantasından gerçek bir böğürtlen çıkarır.")

add("l2_owl_event02_v1", 1, "v4_occluded_leaf_overview_r1", OBJ, "İki kuru yaprak yeşil yaprağın ortasını örter; iki yanda ayrı uçlar.")
add("l2_owl_event02_v1", 5, "v4_occluded_leaf_vein_gap_r1", OBJ, "Uç ve sap damarı aynı çizgi; örtücüler kaldırılmaz.")

for b, opener in (("l3_fox_event02_v1", None),
                  ("l3_hedgehog_event02_v1", (2, "Kestane yerinden kıpırdamadan bekliyor.")),
                  ("l3_cat_event02_v1", (1, "Simit damlalara bakıyor; patisi henüz uzanmadı.")),
                  ("l3_bear_event02_v1", (1, "Böğürtlen yaprağın yanına usulca oturmuş; çanta p3'te açılır."))):
    if opener:
        ident(b, *opener)
    add(b, 5, "v4_leaf_round_drop_r1", OBJ, "İki damla birleşmiş, uçta tek yuvarlak damla; çizgi kaybolmuş.")
    add(b, 7, "v4_green_leaf_r1", OBJ, "Damla ayrıldı; yaprak yerinde kalır. Düşüş anı çizilmez.")
add("l3_bear_event02_v1", 3, "v4_blackberry_fruit_r1", ALT, "Böğürtlen çantasından bir böğürtlen çıkarıp damlayla karşılaştırır.")

for b, opener in (("l3_fox_event03_v1", None),
                  ("l3_hedgehog_event03_v1", (2, "Kestane yaprağın dibinde bekliyor.")),
                  ("l3_cat_event03_v1", None),
                  ("l3_bear_event03_v1", (1, "Böğürtlen yaprağın yanına usulca oturmuş."))):
    if opener:
        ident(b, *opener)
    add(b, 6, "v4_leaf_round_drop_r1", OBJ, "Damla artık yaprağın ucunda; ortadaki ilk yer çizilmez.")

# ------------------------------------------------------------ Macera (A)
for b in ("a1_fox_v1", "a1_hedgehog_v1", "a1_cat_v1"):
    add(b, 1, "v4_clearing_shadow_threshold_r1", OBJ, "Patika, güneşli düz açıklık, karşıda büyük ağacın gölgesi; adım henüz yok.")
    add(b, 4, "v4_round_stopping_stone_r1", OBJ, "Çocuğun ilk hedef seçtiği taş; nesne kırpımı.")
    add(b, 7, "v4_tree_trunk_soil_r1", OBJ, "Büyük ağacın gövdesi; varılan gölge, gövde kırpımı.")

for b, opener in (("a1_fox_event03_v1", "Tarçın açıklıkta çocuğun yanında ayakta."),
                  ("a1_hedgehog_event03_v1", "Kestane açıklıkta çocuğun yanında."),
                  ("a1_cat_event03_v1", "Simit açıklıkta çocuğun yanında.")):
    ident(b, 1, opener)
    add(b, 7, "v4_tree_trunk_soil_r1", OBJ, "Varılan geniş ağacın gövdesi; iki renkli toprak sınırı çizilmez.")

add("a2_fox_v1", 1, "v4_marker_parts_separate_reversed_r1", OBJ, "Kütükte ayrı çizgi ve ok ucu; p6'da ok yarım tur çevrilir, yani ters.")
add("a2_fox_v1", 7, "v4_marker_parts_completed_arrow_r1", OBJ, "Tamamlanmış ok açıklığı gösterir.")
add("a2_owl_v1", 7, "v4_marker_parts_completed_arrow_r1", OBJ, "Tamamlanmış ok açıklığı gösterir. P1'de ters parça iddiası olmadığı için ayrı parça çizimi kullanılmaz.")
ident("a2_bear_v1", 3, "Böğürtlen kütüğün yanına oturmuş; çanta p7'de açılır.")
add("a2_bear_v1", 7, "v4_marker_parts_completed_arrow_r1", OBJ, "Tamamlanmış ok açıklığı gösterir.")

add("a2_fox_event02_v1", 1, "v4_marker_parts_separate_reversed_r1", OBJ, "Ok ucu çizgiye ters (p2); parçalar ayrı.")
add("a2_fox_event02_v1", 7, "v4_marker_parts_completed_arrow_r1", OBJ, "Ok düz açıklığı gösterir.")

ident("a2_fox_event03_v1", 1, "Tarçın kütüğün yanında ayakta. Kısa/uzun çizgili parçalar mevcut çizimlerle uyuşmadığı için tahta çizilmez.")
ident("a2_owl_event03_v1", 1, "Yıldız alçak bir dala konmuş. Kısa/uzun çizgili parçalar çizilmez.")
ident("a2_bear_event03_v1", 1, "Böğürtlen çocuğun yanında. Kısa/uzun çizgili parçalar çizilmez.")

for b, opener in (("a3_owl_v1", "Yıldız açıklıkta çocuğun yanında."),
                  ("a3_cat_v1", "Simit açıklıkta çocuğun yanında."),
                  ("a3_hedgehog_event02_v1", "Kestane açıklıkta çocuğun yanında."),
                  ("a3_owl_event02_v1", "Yıldız alçak bir dala konmuş."),
                  ("a3_cat_event02_v1", "Simit açıklıkta çocuğun yanında."),
                  ("a3_bear_event02_v1", "Böğürtlen çocuğun yanında; çanta p3'te açılır."),
                  ("a3_hedgehog_event03_v1", "Kestane açıklıkta çocuğun yanında."),
                  ("a3_owl_event03_v1", "Yıldız alçak bir dala konmuş."),
                  ("a3_cat_event03_v1", "Simit açıklıkta çocuğun yanında."),
                  ("a3_bear_event03_v1", "Böğürtlen açıklıkta çocuğun yanında.")):
    ident(b, 1, opener)
    add(b, 5, "v4_forked_root_r1", OBJ, "P2'deki hatırlama değil; p5'te yeniden bulunan çatallı kök sahnede.")
    add(b, 6, "v4_leaflike_handkerchief_r1", ALT, "Mendil kökün yanında bulunup alınır.")
    add(b, 7, "v4_leaflike_handkerchief_r1", OBJ, "Mendil katlanıp cebe konur; elde tutulan mendil nesnesi.")


def main():
    raw = POLICY.read_bytes()
    policy = json.loads(raw)
    books = {b["bookID"]: b for b in policy["books"]}
    assets = {a["assetID"] for a in policy["assets"]}
    notes_path = HERE / "reviewed-rules-r2.json"
    # r1 kuralları: r2 notlarında olmayanlar.
    r2_keys = set()
    if notes_path.exists():
        r2_keys = {(n["bookID"], n["pageNumber"], n["assetID"]) for n in json.loads(notes_path.read_text())["notes"]}
    rules = [r for r in policy["rules"] if (r["bookID"], r["pageNumber"], r["assetID"]) not in r2_keys]
    covered_r1 = {r["bookID"] for r in rules}
    notes = []
    for suffix, page, asset, priority, review in R:
        book_id = f"pilot56_book_{suffix}"
        assert book_id in books, book_id
        assert book_id not in covered_r1, f"{book_id} r1'de zaten kurallı"
        assert asset in assets, asset
        assert 1 <= page <= 8
        p = books[book_id]["pages"][page - 1]
        rules.append({"bookID": book_id, "pageNumber": page, "assetID": asset, "priority": priority})
        notes.append({"bookID": book_id, "pageNumber": page, "assetID": asset, "priority": priority,
                      "templateID": p["templateID"], "templateSHA256": p["templateSHA256"],
                      "pageText": p["templateText"], "review": review})
    keys = [(r["bookID"], r["pageNumber"], r["assetID"]) for r in rules]
    assert len(set(keys)) == len(keys), "yinelenen kural"
    policy["rules"] = rules
    policy["reviewID"] = REVIEW_ID
    out = (json.dumps(policy, indent=2, ensure_ascii=False) + "\n").encode()
    POLICY.write_bytes(out)
    sha = hashlib.sha256(out).hexdigest()
    swift = SWIFT.read_text()
    swift = re.sub(r'(static let resourceSHA256 = ")[0-9a-f]{64}(")', rf"\g<1>{sha}\g<2>", swift)
    SWIFT.write_text(swift)
    notes_path.write_text(json.dumps({"reviewID": REVIEW_ID, "policySHA256": sha, "rulesAdded": len(notes),
                                      "notes": notes}, indent=2, ensure_ascii=False) + "\n")
    print(f"{len(notes)} yeni kural, toplam {len(rules)}; policy SHA {sha}")


if __name__ == "__main__":
    main()
