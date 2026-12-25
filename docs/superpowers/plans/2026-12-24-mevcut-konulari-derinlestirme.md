# Mevcut Konuları Derinleştirme Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bugünkü 11 konuyu, hep aynı konuyu seçen çocuk 20 masal okuduğunda satırların çoğu yeni kalacak ve konu sayfalarda gerçekten hissedilecek kadar derinleştirmek.

**Architecture:** İçerik JSON'da kalır (`StoryEngine/Sources/StoryEngine/Resources`); yeni kayıt türü ve ekran yok. Motorda tek davranış değişikliği var: okunmuş dünya satırı artık öncelik almaz. Konu başına tekrarı ölçen bir rapor eklenir; bütün içerik işleri ona karşı kabul edilir.

**Tech Stack:** Swift 5.9 paketi (`StoryEngine`), XCTest, JSON içerik, Docker `swift:6.1-noble` (yerel Linux koşusu), GitHub Actions `motor-denetimi.yml` (macOS).

**Spec:** `docs/superpowers/specs/2026-12-24-masal-havuzu-design.md`

## Global Constraints

- Mevcut kayıtların kimliği ve metni değişmez, silinmez; yeni kayıtlar dizilerin SONUNA eklenir. Tek istisna: Task 5'teki `sports` etiketi ve Task 7'deki `habitat` ekleri.
- Çalışma anında LLM yok; seçim deterministik kalır (aynı niyet ve aynı geçmiş, aynı masal).
- Bütün çocuklar `.mostProtective`. Her ölçüm ve kabul bu ayarla yapılır.
- Bütün Türkçe metin `anthropic-skills:magicpaper-humanize` ile yazılır ve Batuhan okuyup onaylamadan main'e girmez.
- Korku, kayıp, yarış, puan yok. "hemen", "anında", "hızlı" övgü olarak kullanılmaz. Uyku satırında "yalnız" ve "yalnızca" yok.
- `{{slot}} de/da` ve `{{child.name}}'di` yazılmaz; ekler `{{setting.name}}'da` biçiminde.
- Gerçek ülke, şehir, marka adı yok. Olgu ancak kaynaklı ve onaylıysa girer.
- Yeni görsel gerekirse yalnızca ChatGPT istem paketi yazılır; görseli Batuhan üretir.
- Beat × uzunluk hücresinde taban 12 genel satır; dünya satırı uzunluk sınıfı başına 3.
- Yazım partileri en çok 150 satır; parti başına bir PR ve PR gövdesinde satır listesi.
- Birleştirme yalnızca Batuhan'ın sözüyle.

## Review Focus

1. Çocuk aynı dünyayı dördüncü kez seçince motor eski dünya satırını tekrar edebilir. Beklenen: okunmamış dünya satırı yoksa genel satır (Task 3).
2. Genel satır havuzu boş, yalnızca okunmuş dünya satırı kalmış. Beklenen: masal yine kurulur, hata yok (Task 3).
3. Dünya satırı başka dünyanın mekânında çıkar ("Yıldızlar ayağının altındaydı", ormanda). Beklenen: asla (Task 5).
4. Uzun ve kısa çocuk adlarında, ünlüyle biten mekân adlarında ek bozulur. Beklenen: bütün yeni satırlar `isClean` (Task 4 ve 5).
5. Arkadaş kendi yaşamadığı dünyaya giderken satır onu oralı gibi anlatır ("Bu taraflarda Kestane büyümüştü", Ay Kıyısı'nda). Beklenen: konuk arkadaş yerli satırı almaz (Task 7).

## Dosya haritası

| Dosya | Sorumluluk |
|---|---|
| `StoryEngine/Sources/StoryEngine/Offline/ReadingSequenceReport.swift` | Tekrar ölçümü; konu, arkadaş ve güvenlik parametresi alır |
| `StoryEngine/Sources/StoryEngine/Offline/TopicDepthReport.swift` (yeni) | Konu × yaş tablosu |
| `StoryEngine/Sources/StoryEngine/Offline/OfflineStoryComposer.swift` | `chooseVariant` dünya önceliği |
| `StoryEngine/Tests/StoryEngineTests/TopicDepthTests.swift` (yeni) | Konu tabanları |
| `StoryEngine/Tests/StoryEngineTests/BeatDepthTests.swift` (yeni) | Beat × uzunluk tabanı |
| `Resources/templates/v3-age3`, `v3`, `v3-age7`, `v3-age9` | Satırlar (3-4, 5-6, 7-8, 9-10) |
| `Resources/blueprints/pilot_library_v1.json` | Mekân, nesne, blueprint, etiket |

Test komutu (aşağıda `ENGINE_TEST <regex>`):

```bash
docker run --rm -v "$PWD:$PWD" -w "$PWD/StoryEngine" swift:6.1-noble \
  swift test --filter '<regex>'
```

---

### Task 1: Motor testleri Linux'ta koşsun

Neden önce: bugün tam test macOS sırasında yaklaşık 50 dakika. Deneme kopyasında 66 konu testi Linux'ta 90 saniyede, sıfır hatayla geçti. PR 64 `autoreleasepool` ve URL düzeltmelerini zaten taşıyor; bu iş PR 64 main'e girdikten sonra başlar. Batuhan PR 64'ün 18 satırını onayladı, birleştirme sözü bekleniyor.

**Files:**
- Modify: `StoryEngine/Sources/StoryEngine/Offline/OfflineStoryComposer.swift` (`fingerprint` ifadesi, ~l.478)
- Create: `.github/workflows/motor-linux.yml`

**Interfaces:**
- Produces: `ENGINE_TEST` komutunun main'de değişiklik gerektirmeden çalışması.

- [ ] **Step 1: Hatayı gör.** `docker run --rm -v "$PWD:$PWD" -w "$PWD/StoryEngine" swift:6.1-noble swift build --build-tests`. Beklenen: `unable to type-check this expression in reasonable time`.
- [ ] **Step 2: İfadeyi böl.** `StableHash.fingerprint(...)` argümanı `var parts: [String]` üstünde aynı sırayla toplanır: blueprint, mekân, arkadaş, keşif, `childName`, `seed`, `familyKey`, `episodeKey`, `occasionKey`, sayfa satır kimlikleri. Parmak izi değişmemeli.
- [ ] **Step 3:** `ENGINE_TEST 'OfflineDeterminismTests|UsageLearningTests|WorldLineTests|StoryTopicTests'`. Beklenen: 0 hata. Sabit parmak izleri aynı kalmalı.
- [ ] **Step 4: Bütün paketi bir kez koş** (`swift test --parallel`). Yalnızca Linux'ta kırmızı olan testleri PR gövdesine yaz; testi atlama ya da kapatma yok.
- [ ] **Step 5: `motor-linux.yml` ekle.** `ubuntu-latest`, `container: swift:6.1-noble`, tetik: `pull_request` ve `paths: ['StoryEngine/**']`, komut `swift test --parallel`. macOS gece turu olduğu gibi kalır.
- [ ] **Step 6: Commit** `Motor testleri Linux'ta da koşar`.

### Task 2: Konu derinliği raporu ve taban

**Files:**
- Modify: `StoryEngine/Sources/StoryEngine/Offline/ReadingSequenceReport.swift:38`
- Create: `StoryEngine/Sources/StoryEngine/Offline/TopicDepthReport.swift`
- Test: `StoryEngine/Tests/StoryEngineTests/TopicDepthTests.swift`

**Interfaces:**
- Produces: `ReadingSequenceReport.measure(..., topic: ContentID? = nil, companion: ContentID? = nil, safety: ContentSafety? = nil)`; varsayılanlarla bugünkü sonuç aynen döner.
- Produces: `struct TopicDepthReport { struct Cell { let topic: ContentID; let band: AgeBand; let isOffered: Bool; let mechanisms: Int; let firstHalfFamiliar: Int; let lateFamiliar: Double; let worldPages: Double }; let cells: [Cell]; var table: String; static func measure(catalog: ContentCatalog, children: Int = 2, stories: Int = 30) -> TopicDepthReport }`. `lateFamiliar` = `familiar(9..<20)`. `worldPages` = geçmişsiz 20 masalda, `settingTags` ya da `occupationRequire` taşıyan satır içeren sayfaların masal başına ortalaması.

- [ ] **Step 1: Testleri yaz.**

```swift
func testTheDefaultsStillMeasureTheOldWay() throws {
    let catalog = try ContentCatalogLoader().load().catalog
    let band = AgeBand(lowerBound: 5, upperBound: 6)
    XCTAssertEqual(
        ReadingSequenceReport.measure(catalog: catalog, band: band, children: 1, stories: 20),
        ReadingSequenceReport.measure(catalog: catalog, band: band, children: 1, stories: 20,
                                      topic: nil, companion: nil, safety: nil))
}

func testEveryTopicAndBandHasACell() throws {
    let report = TopicDepthReport.measure(catalog: try ContentCatalogLoader().load().catalog)
    XCTAssertEqual(report.cells.count, 11 * 4)
    print(report.table)
}

func testNoTopicRepeatsMoreThanItsCeiling() throws {
    let report = TopicDepthReport.measure(catalog: try ContentCatalogLoader().load().catalog)
    for cell in report.cells where cell.isOffered {
        let key = "\(cell.band) \(cell.topic.rawValue)"
        XCTAssertLessThanOrEqual(cell.lateFamiliar, try XCTUnwrap(Self.ceilings[key], key), key)
    }
}
```

- [ ] **Step 2:** `ENGINE_TEST TopicDepthTests`. Beklenen: derleme hatası, `TopicDepthReport` yok.
- [ ] **Step 3: Parametreleri ve raporu yaz.** Konu verilince `modes` konunun modu olur; niyet `subOption`, `companionID` ve `safety` ile kurulur.
- [ ] **Step 4: `ceilings` sözlüğünü doldur.** İlk koşunun basılan değeri + 0,05 (hücre başına bir satır). Kapalı konular sözlükte yer almaz. Specteki tabloyla 10 puandan fazla ayrışan hücre varsa dur ve nedenini bul.
- [ ] **Step 5:** `ENGINE_TEST 'TopicDepthTests|ReadingSequenceTests'`. Beklenen: 0 hata.
- [ ] **Step 6: Commit** `Konu başına tekrar ölçülür`.

### Task 3: Okunmuş dünya satırı öncelik almaz

**Files:**
- Modify: `StoryEngine/Sources/StoryEngine/Offline/OfflineStoryComposer.swift:705`
- Test: `StoryEngine/Tests/StoryEngineTests/WorldLineTests.swift`

**Interfaces:**
- Consumes: `chooseVariant(..., recentVariants: [Set<ContentID>])` (var olan parametre).
- Produces: aynı imza. Geçmiş boşken çıktı bit bit aynı.

- [ ] **Step 1: Testleri yaz** (`line`, `content` yardımcıları dosyada var).

```swift
func testAReadWorldLineGivesWayToAnUnreadPlainLine() throws {
    let square = try content(settingID: "setting_clock_square_001", try catalog())
    let lines = [try line("plain_a"), try line("city", world: "city")]
    let chosen = try OfflineStoryComposer.chooseVariant(
        from: lines, realizing: .noticeAnomaly, wanting: .solo, after: nil,
        onPage: 1, content: square, register: nil,
        recentVariants: [["city"]], seed: "a", salt: "t")
    XCTAssertEqual(chosen.id.rawValue, "plain_a")
}

func testAnUnreadWorldLineStillComesFirst() throws {
    let square = try content(settingID: "setting_clock_square_001", try catalog())
    let lines = [try line("plain_a"), try line("city_1", world: "city"), try line("city_2", world: "city")]
    let chosen = try OfflineStoryComposer.chooseVariant(
        from: lines, realizing: .noticeAnomaly, wanting: .solo, after: nil,
        onPage: 1, content: square, register: nil,
        recentVariants: [["city_1"]], seed: "a", salt: "t")
    XCTAssertEqual(chosen.id.rawValue, "city_2")
}

func testAReadWorldLineIsStillUsedWhenNothingElseExists() throws {
    let square = try content(settingID: "setting_clock_square_001", try catalog())
    let chosen = try OfflineStoryComposer.chooseVariant(
        from: [try line("city", world: "city")], realizing: .noticeAnomaly, wanting: .solo, after: nil,
        onPage: 1, content: square, register: nil,
        recentVariants: [["city"]], seed: "a", salt: "t")
    XCTAssertEqual(chosen.id.rawValue, "city")
}
```

- [ ] **Step 2:** `ENGINE_TEST WorldLineTests`. Beklenen: ilk test kırmızı (`city` döner).
- [ ] **Step 3: Uygula.** `world`, `recentVariants` içindeki herhangi bir kümede geçen satırları dışarıda bırakır; boş kalırsa `choices = pool` olur. Soğuma ağırlığı (`SelectionScoring.variantWeight`) aynen çalışır.
- [ ] **Step 4:** `ENGINE_TEST 'WorldLineTests|OfflineDeterminismTests|TopicDepthTests|ReadingSequenceTests'`. Beklenen: 0 hata; Tarih, Ülke ve Şehir hücreleri aynı kalır ya da düşer.
- [ ] **Step 5: Commit** `Okunmuş dünya satırı yerini yeni satıra bırakır`.

### Task 4: İnce beat'leri 12 satıra çıkar (608 satır, altı parti)

En büyük kazanç burada: denemede 10-20. masallardaki tekrar 3-4'te 13-23, 9-10'da 12-18, 7-8'de 3-17, 5-6'da 1-9 puan düştü. Sıra: 3-4 (173 satır), 9-10 (219), 7-8 (109), 5-6 (107). Her yaş çifti ikişer parti; hiçbir parti 150 satırı geçmez.

**Files:**
- Modify: `Resources/templates/{v3-age3,v3-age7,v3-age9,v3}/beat_*.json` (yeni varyantlar `variants` dizisinin sonuna)
- Test: `StoryEngine/Tests/StoryEngineTests/BeatDepthTests.swift` (yeni), `CatalogLoadingTests.swift:238` (varyant sayısı)

**Interfaces:**
- Produces: satır kimliği `<yaş>_<beat kısaltması>_d<iki haneli sıra>`, `move` alanı dosyada benzersiz.

- [ ] **Step 1: Taban testini yaz.** Standart yay şablonlarında (`arc` boş, `occasion` ve seri değil) her yaş × beat × `lengthClass` hücresi için `settingTags` ve `occupationRequire` taşımayan satırları sayar.

```swift
/// Yaş partisi yazıldıkça yaş buraya eklenir.
private static let finishedBands: Set<String> = ["3-4"]

func testEveryAuthoredLengthOfABeatHasTwelvePlainLines() throws {
    for cell in try cells() where Self.finishedBands.contains(cell.band) {
        XCTAssertGreaterThanOrEqual(cell.plainLines, 12, "\(cell.band) \(cell.beat) \(cell.length)")
    }
}
```

`cells()` yalnızca bugün satırı olan hücreleri döndürür; hiç yazılmamış uzunluk sınıfı eksik sayılmaz.

- [ ] **Step 2:** `ENGINE_TEST BeatDepthTests`. Beklenen: 3-4'te 27 kırmızı hücre; ilki `obstacle_raises paired` 4 satır.
- [ ] **Step 3: 3-4 partisini yaz.** Hücredeki mevcut satırların uzunluğunu, zorunlu yuvalarını ve ürettiği durumu koru; her satır ayrı bir hareket anlatır, eski satırın eş anlamlısı olmaz. `visual` ve `visualReview` alanları komşu satırlardaki biçimde doldurulur.
- [ ] **Step 4:** `ENGINE_TEST 'BeatDepthTests|BeatCorpusRenderTests|CatalogLoadingTests|OfflineCompositionTests|TopicDepthTests|VisualMeaningTests'`. Beklenen: varyant sayısı ve sabit tohum testleri dışında 0 hata; onları yeni değerle güncelle.
- [ ] **Step 5: Ek denetimi.** `BeatDepthTests`'e `testNewLinesAreCleanForHardNames`: `Işıl`, `Ege`, `Su`, `Abdülkerim`, `Zoë` adlarıyla yaş başına 40 masal, hepsi `isClean`.
- [ ] **Step 6: PR aç,** satırları beat beat gövdeye koy, Batuhan'ın okumasını bekle, düzeltmeleri işle.
- [ ] **Step 7:** `TopicDepthTests.ceilings` değerlerini yeni ölçüm + 0,05'e indir. Commit `3-4 yaş: ince sayfalar 12 satıra çıktı`.
- [ ] **Step 8-10:** Step 3-7'yi 9-10, 7-8 ve 5-6 için tekrarla; her partide yaşı `finishedBands`'e ekle. k01 metni değişirse uygulamadaki `FrozenLegacyBooksTests` metnini ve `sourceTextDigest` değerini güncelle.

### Task 5: Dünya satırları orta sayfalara (yaklaşık 800 satır)

**Files:**
- Modify: `Resources/templates/{v3-age3,v3,v3-age7,v3-age9}/beat_{notice_anomaly,meet_companion,obstacle_raises,commit,first_attempt,succeed,warm_close}.json`
- Modify: `Resources/blueprints/pilot_library_v1.json` (`setting_village_green_001.tags` sonuna `sports`)
- Test: `WorldLineTests.swift`, `TopicDepthTests.swift`

**Interfaces:**
- Consumes: Task 3'ün önceliği, Task 2'nin `worldPages` alanı.
- Produces: dünya etiketleri. Gökyüzü `["space","sky"]`; deniz `["sea","water"]`; spor `["sports"]`; vahşi doğa `["forest","garden","mountain","meadow","nature"]`; şehir `["city"]`; ülke `["country"]`; tarih `["history"]`.

Sıra: Gökyüzü, Deniz, Spor, Vahşi doğa (yedi beat, dünya başına yaklaşık 130 satır), sonra Şehir, Ülke, Tarih (orta beş beat, yaklaşık 95 satır). `water` etiketi sahil, nehir ve adayı da kapsar: deniz satırı su altında olduğunu söylemez, "su" ve "kıyı" ile yetinir. Vahşi doğa satırı belirli bir bitki ya da yer adı vermez.

- [ ] **Step 1: Testi genişlet.** `testEveryNewWorldHasItsOwnOpeningAndClosingInEveryBand` yanına:

```swift
private static let finishedWorlds: [String] = ["space"]
private static let middle: [StoryBeat] = [.meetCompanion, .obstacleRaises, .commit, .firstAttempt, .succeed]

func testEveryFinishedWorldSpeaksOnTheMiddlePages() throws {
    let catalog = try catalog()
    for world in Self.finishedWorlds {
        for band in ["3-4", "5-6", "7-8", "9-10"] {
            for beat in Self.middle {
                let count = catalog.templates
                    .filter { $0.realizesBeat == beat && $0.ageBand.map { "\($0.lowerBound)-\($0.upperBound)" } == band }
                    .flatMap(\.variants)
                    .filter { $0.settingTags.contains(ContentTag(world)) }.count
                XCTAssertGreaterThanOrEqual(count, 3, "\(world) \(band) \(beat.rawValue)")
            }
        }
    }
}
```

- [ ] **Step 2:** `ENGINE_TEST WorldLineTests`. Beklenen: kırmızı, `space 3-4 meet_companion` 0.
- [ ] **Step 3: Gökyüzü satırlarını yaz.** Hücrede bugün bulunan her uzunluk sınıfına 3 satır. Satır dünyayı duyuyla verir (ses, ışık, zemin), mekân adını tekrar etmez.
- [ ] **Step 4:** `TopicDepthTests`'e `testAFinishedWorldFillsFivePages`: biten dünyanın konusunda dört yaşta da `worldPages >= 5.0`. `ENGINE_TEST 'WorldLineTests|TopicDepthTests|SkyWorldTests|BeatCorpusRenderTests|CatalogLoadingTests'`. Beklenen: sayım pinleri dışında 0 hata.
- [ ] **Step 5: PR, okuma, düzeltme, tavanları indirme, commit** (Task 4 Step 6-7 gibi). Dünya başına bir PR.
- [ ] **Step 6-11:** Step 3-5'i kalan altı dünya için yukarıdaki sırayla tekrarla. Şehir, Ülke ve Tarih'te açılış ve kapanış satırları zaten var, yazılmaz.

### Task 6: Zayıf konuların içeriği

Denemede Sporlar'a 6 nesne ve 2 mekân eklemek tekrarı 3-4'te %88'den %73'e, 7-8'de %70'ten %54'e indirdi. Bilim'e 3 keşif eklemek 7-8'de %66'dan %53'e indirdi.

**Files:**
- Modify: `Resources/blueprints/pilot_library_v1.json`
- Test: `StoryTopicTests.swift:215-300`, `TopicMechanismTests.swift` (`testAThinTopicIsDefinedButNotOffered`), `JobsTopicTests.swift`, `CoverageReportTests.swift`, `CatalogLoadingTests.swift`

**Interfaces:**
- Produces: üç 3-4 blueprint: `bp_jobs_askingwhoknows_age3_001`, `bp_jobs_craftspatience_age3_001`, `bp_jobs_helpingatwork_age3_001` (7-8'deki eşlerinin 3-4 uyarlaması, `editorialName` sonu `(3-4)`).
- Produces: Sporlar için 2 mekân ve 6 nesne (`habitat: ["village"]`, `interests: ["sports"]`), Bilim için 3 nesne (`habitat` boş, `interests: ["science"]`).

- [ ] **Step 1: Beklentiyi değiştir.** `testWhichTopicsAreLiveToday` 3-4 öğrenme listesi:

```swift
XCTAssertEqual(live(.learning, band: b34),
               ["topic_learning_animals", "topic_learning_history", "topic_learning_jobs",
                "topic_learning_science", "topic_learning_sports"])
```

- [ ] **Step 2:** `ENGINE_TEST StoryTopicTests`. Beklenen: kırmızı, jobs ve science eksik.
- [ ] **Step 3: Nesne ve mekânları ekle.** Özellikler gök paketindeki üç nesnenin aynısı: (1) `impliesPresence, isFragmentary, isBeautiful, isVisible`; (2) `emitsSignal, isBeautiful, isUnexplained, isVisible`; (3) `impliesPresence, isFragmentary, isUnexplained, isVisible`. Spor nesneleri bu üçlüden ikişer tane. Yeni spor mekânları `setting_village_green_001` ile aynı `traits`, `thresholdKinds` ve `habitat`; etiketleri `["village","sports"]`. Her nesnede `titleName` ve `keepsakeName` dolu.
- [ ] **Step 4: Üç 3-4 blueprint'i yaz.** Yedi-sekiz yaş eşinin sayfa planını al, 3-4'te satırı olmayan beat'i 3-4'teki karşılığıyla değiştir; başlık soruyla biter, 4-6 başlık kalıbı, engel en geç 5. sayfada, çözüm 7. sayfada. Meslek satırları (`occupationRequire`): 3-4'e meslek başına 4 yeni satır; 7-8 ve 9-10'da meslek başına 4'ten 8'e.
- [ ] **Step 5: İnce konu testini taşı.** `testAThinTopicIsDefinedButNotOffered` artık 3-4 Meslekler'i örnek alamaz; bellekte kurulan, `companion: ["kesinlikle_yok"]` isteyen bir konu kullan.
- [ ] **Step 6:** `CoverageReportTests`: `lockedTopics["3-4 learning"]` beş konunun beşi; `mostProtective` tabanları bugünkü gerçek değerlere çıkar (3-4: öğrenme 11, macera 5, uyku 8; 5-6: 16, 6, 8; 7-8: 10, 7, 8; 9-10: 13, 6, 8 blueprint).
- [ ] **Step 7:** `ENGINE_TEST 'StoryTopicTests|TopicMechanismTests|JobsTopicTests|CoverageReportTests|CatalogLoadingTests|TopicDepthTests|OfflineCompositionTests'`. Beklenen: 0 hata.
- [ ] **Step 8: PR, okuma, düzeltme, commit** `Meslekler ve Bilim 3-4 yaşta açıldı, Sporlar genişledi`.

### Task 7: Beş arkadaş dünyalara konuk gider

Batuhan'ın onayı gerekir (spec, "Üç neden" 3. madde). Deniz bu işte yok: ayı ve baykuşun su altında olması ayrı bir karar ve ayrı çizim ister.

**Files:**
- Modify: `StoryEngine/Sources/StoryEngine/Content/CatalogRecords.swift` (`CatalogCompanion`)
- Modify: `StoryEngine/Sources/StoryEngine/Offline/OfflineSelection.swift:388-396`
- Modify: `StoryEngine/Sources/StoryEngine/Content/CatalogTemplate.swift`, `OfflineStoryComposer.swift` (havuz süzgeci)
- Modify: `pilot_library_v1.json` (Tarçın, Kestane, Yıldız, Simit), `shared_content_library_v2.json` motor ve uygulama kopyaları (Böğürtlen)
- Test: `StoryEngine/Tests/StoryEngineTests/VisitingFriendTests.swift` (yeni)

**Interfaces:**
- Produces: `CatalogCompanion.visits: Set<Habitat>` (yoksa boş) ve `func isVisiting(_ setting: CatalogSetting) -> Bool` (`habitat` paylaşmıyor, `visits` paylaşıyor).
- Produces: `CatalogVariant.localCompanionOnly: Bool` (yoksa `false`). `true` olan satır konuk arkadaşa verilmez; bu kural esnemez.

- [ ] **Step 1: Testleri yaz.**

```swift
private static let friends = ["companion_bear_001", "companion_fox_pilot_001", "companion_hedgehog_pilot_001",
                              "companion_owl_pilot_001", "companion_city_cat_001"]
private static let worlds = ["topic_adventure_city", "topic_adventure_country", "topic_adventure_sky", "topic_learning_history"]

func testThreeFriendsCanVisitEveryWorld() throws {
    for topic in Self.worlds {
        for band in AgeBandResolver.bands {
            let able = Self.friends.filter { mechanisms(topic: topic, band: band, companion: $0).count >= 2 }
            XCTAssertGreaterThanOrEqual(able.count, 3, "\(topic) \(band): \(able)")
        }
    }
}

func testAVisitorNeverSpeaksAsALocal() throws {
    let local = Set(catalog.templates.flatMap(\.variants).filter(\.localCompanionOnly).map(\.id))
    XCTAssertFalse(local.isEmpty)
    for story in try visitorStories(seedsPerCell: 5) {
        XCTAssertTrue(story.isClean, story.title)
        XCTAssertTrue(local.isDisjoint(with: story.pages.flatMap { $0.variantIDs }), story.title)
    }
}

func testAVisitorComesOnlyWhenAskedFor() throws {
    for story in try worldStories(companion: nil, seedsPerCell: 10) {
        XCTAssertFalse(story.content.companion.isVisiting(story.content.setting), story.title)
    }
}
```

`mechanisms(topic:band:companion:)`, `TopicMechanismTests.mechanisms(of:_:_:)` ile aynı döngüdür; niyete `companionID` ve `.mostProtective` ekler. `worldStories(companion:seedsPerCell:)` dört dünya × dört yaş için masal kurar; `visitorStories` onu beş arkadaşın her biriyle, mekanizması olan hücrelerde çağırır.

- [ ] **Step 2:** `ENGINE_TEST VisitingFriendTests`. Beklenen: kırmızı.
- [ ] **Step 3: Uygula.** Arkadaş süzgeci `sharesHabitat || (intent.companionID == companion.id && companion.isVisiting(setting))` olur. Beş arkadaşa `visits: ["town","faraway","oldstone","sky"]`.
- [ ] **Step 4: Yerli satırları işaretle.** `meet_companion` ve `companion_offers` dosyalarında arkadaşın orada yaşadığını ya da orayı sık gördüğünü söyleyen her satıra `localCompanionOnly: true`. Her hücrede konuğa kalan en az 6 satır olmalı; eksikse yaz.
- [ ] **Step 5:** `ENGINE_TEST 'VisitingFriendTests|OfflineDeterminismTests|CastingTests|CorpusKeyCoverageTests|P56RuntimeTests'`. Beklenen: 0 hata, sabit parmak izleri aynı.
- [ ] **Step 6: Commit** `Beş arkadaş dünyalara konuk gider`.

### Task 8: Kapanış ölçümü ve uygulama

**Files:**
- Modify: `TopicDepthTests.swift`, `docs/HAVUZ_RAPORU.md`, `design-handoff/reference/DEMO_CHANGELOG.md`
- Test: `MagicPaperTests/InterestProfileTests.swift`, `MagicPaperTests/FrozenLegacyBooksTests.swift`

- [ ] **Step 1: Tavanları hedefe çek.** 3-4 için 0,60, öbür yaşlar için 0,55. Hedefi tutmayan hücreyi gevşetme; konuyu ve sayıyı rapora yaz, Batuhan'a sor.
- [ ] **Step 2: Bütün paket** `swift test --parallel` (Linux) ve commit mesajında `motor-denetimi` ile bir kez macOS. Günlükte `=== OZET exit=0`.
- [ ] **Step 3: Katalog yükleme süresi.** iPhone 16'da ilk masal ekranı önceki sürümden en çok 100 ms geç açılır. Satır sayısı 3.158'den yaklaşık 4.600'e çıkıyor.
- [ ] **Step 4: Uygulama testleri** Mac'te bir kez, planın sonunda. Simülatörde ve iPhone'da her yeni açılan konudan birer masal.
- [ ] **Step 5: Raporu ve günlüğü yaz, commit** `Mevcut konular derinleşti: kapanış ölçümü`.
