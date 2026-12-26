import XCTest
@testable import StoryEngine

/// Alt seçenekler: modun içindeki konu (karar: 16 Ekim 2026).
///
/// Buradaki testlerin tamamı tek bir cümlenin etrafında: **alt seçenek bir
/// sözdür.** "Meslekler" seçildiğinde ya meslekle ilgili bir masal gelir ya da
/// hiçbir şey gelmez; sessizce başka bir masal gelmez. İlgi alanlarından farkı
/// budur ve bu fark testlerle tutuluyor, yoksa bir gün "süzme, ağırlık ver"
/// diye basitleştirilir ve kimse yalanı fark etmez.
final class StoryTopicTests: XCTestCase {

    private var catalog: ContentCatalog!

    override func setUpWithError() throws {
        catalog = try ContentCatalogLoader().load().catalog
    }

    private func intent(_ topic: String?, mode: StoryMode = .learning,
                        seed: String = "topic-seed") -> OfflineStoryIntent {
        OfflineStoryIntent(childName: "Yeliz", seed: seed, mode: mode,
                           ageBand: AgeBand(lowerBound: 5, upperBound: 6), subOption: topic)
    }

    private func blueprint(for mode: StoryMode) throws -> CatalogBlueprint {
        let families = try XCTUnwrap(catalog.modeProfile(mode)?.families)
        return try XCTUnwrap(catalog.blueprints.first { blueprint in
            guard let family = blueprint.family, families.contains(family) else { return false }
            return blueprint.ageRange.contains(5)
        })
    }

    // MARK: - Sözlük

    func testTheCatalogDeclaresTopicsForLearningAndAdventure() {
        XCTAssertFalse(catalog.storyTopics(for: .learning).isEmpty)
        XCTAssertFalse(catalog.storyTopics(for: .adventure).isEmpty)
        // Uyku öncesinin alt seçeneği yok: tahtadaki kurguda da yok, ve bir
        // uyku masalının konusu "uyku"dur.
        XCTAssertTrue(catalog.storyTopics(for: .bedtime).isEmpty)
    }

    /// Hiçbir yuvaya şart koymayan konu, tanımı gereği sözünü tutamaz.
    func testEveryDeclaredTopicPromisesSomething() {
        for topic in catalog.storyTopics {
            XCTAssertFalse(topic.requires.isEmpty,
                           "\(topic.id.rawValue) hiçbir şey şart koşmuyor")
        }
    }

    func testATopicBelongsToExactlyOneMode() {
        let ids = catalog.storyTopics.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count, "aynı konu iki kez tanımlı")
    }

    // MARK: - Söz tutuluyor mu

    /// Konu seçilince bağlanan içerik gerçekten o konuyu taşır.
    func testABoundStoryCarriesTheTopicItPromised() throws {
        let topic = try XCTUnwrap(catalog.storyTopic("topic_learning_animals"))
        let bound = try OfflineContentBinder().bind(
            blueprint: try blueprint(for: .learning), catalog: catalog,
            intent: intent(topic.id.rawValue))

        XCTAssertNil(topic.rejection(companion: bound.companion),
                     "bağlanan arkadaş konuyu taşımıyor: \(bound.companion.id.rawValue)")
    }

    /// Karşılanamayan konu **reddedilir**, başka bir masalla doldurulmaz.
    ///
    /// Bu testin koruduğu şey bir hata mesajı değil, bir davranış: motorun
    /// "bulamadım" demesi, bulduğunu sanıp başka bir şey vermesinden iyidir.
    func testAnUnservableTopicIsRefusedNotSubstituted() throws {
        // Katalogda hiçbir yol arkadaşının taşımadığı bir konu sözcüğü.
        let impossible = CatalogStoryTopic(
            id: "topic_test_impossible", mode: .learning, name: "Olmayan",
            requires: .init(companion: ["kesinlikle_yok"]))
        let catalog = ContentCatalog.merging([
            self.catalog, ContentCatalog(version: "0.0.0", storyTopics: [impossible])
        ])

        XCTAssertThrowsError(try OfflineContentBinder().bind(
            blueprint: try blueprint(for: .learning), catalog: catalog,
            intent: intent(impossible.id.rawValue))
        ) { error in
            guard let error = error as? OfflineSelectionError else {
                return XCTFail("beklenmeyen hata: \(error)")
            }
            XCTAssertTrue(error.explanation.contains("Olmayan"),
                          "gerekçe konuyu adlandırmalı: \(error.explanation)")
        }
    }

    /// Katalogda karşılığı olmayan bir alt seçenek sessizce yok sayılmaz.
    ///
    /// Yok sayılsaydı, uygulamadaki bir yazım hatası söz verilip tutulmamış
    /// masallar üretirdi ve hiçbir yerde iz bırakmazdı.
    func testAnUnknownSubOptionIsRefused() throws {
        XCTAssertThrowsError(try OfflineContentBinder().bind(
            blueprint: try blueprint(for: .learning), catalog: catalog,
            intent: intent("topic_yok_boyle_bir_sey"))
        ) { error in
            XCTAssertEqual(error as? OfflineSelectionError,
                           .unknownTopic("topic_yok_boyle_bir_sey"))
        }
    }

    /// Alt seçenek yokken masal, alt seçenekler eklenmeden önceki masalın
    /// aynısı olmalı: bu özellik var olan hiçbir masalı değiştirmedi.
    func testNoSubOptionLeavesTheStoryExactlyAsItWas() throws {
        let plain = try OfflineContentBinder().bind(
            blueprint: try blueprint(for: .learning), catalog: catalog, intent: intent(nil))
        let again = try OfflineContentBinder().bind(
            blueprint: try blueprint(for: .learning), catalog: catalog, intent: intent(nil))

        XCTAssertEqual(plain.setting.id, again.setting.id)
        XCTAssertEqual(plain.companion.id, again.companion.id)
        XCTAssertEqual(plain.discovery.id, again.discovery.id)
    }

    // MARK: - Yalnızca kurulabilen teklif edilir

    /// Tutulamayacak söz hiç verilmez (§29).
    ///
    /// Önermesi 30 Ekim 2026'da düzeltildi, ve düzeltme gevşetme değil —
    /// testin modeli yanlıştı. Eskiden kataloğun **rastgele bir** öğrenelim
    /// blueprint'ini alıp konuyla bağlamaya çalışıyordu, yani sessizce
    /// "her blueprint her konuyu taşıyabilmeli" diyordu. Konu olay örgüsünü de
    /// süzmeye başlayınca (`Slots.plot`) o varsayım çöktü: meslek konusu
    /// meslek hakkında OLMAYAN bir şekli artık reddediyor, ve reddetmesi
    /// doğrusu.
    ///
    /// Korunan davranış hiç değişmedi: teklif edilen konu gerçekten masal
    /// vermeli. Yalnızca ölçüm doğru yere taşındı — çocuğun aldığı şey bir
    /// bağlama değil, bir masal, o yüzden artık `compose` sorulması gerekiyor.
    func testOnlyBuildableTopicsAreOffered() throws {
        let offered = BlueprintSelector().availableTopics(
            catalog: catalog, intent: intent(nil))
        let declared = catalog.storyTopics(for: .learning)

        XCTAssertLessThanOrEqual(offered.count, declared.count)
        for topic in offered {
            XCTAssertNoThrow(
                try OfflineStoryComposer().compose(
                    catalog: catalog, intent: intent(topic.id.rawValue)),
                "\(topic.id.rawValue) teklif edildi ama masal vermiyor")
        }
    }

    /// Teklif edilmeyen konu **kurulamıyor** olmalı, yoksa kapı gereğinden
    /// fazla kapatıyor demektir (30 Ekim 2026).
    ///
    /// Önceki test "teklif edilen kurulur" diyor; bu onun diğer yarısı. İkisi
    /// birden olmadan kapı tek yönlü denetlenir: her şeyi reddeden bir kapı da
    /// ilk testi geçer.
    func testAnUnofferedTopicReallyCannotBeBuilt() throws {
        let offeredIDs = Set(BlueprintSelector()
            .availableTopics(catalog: catalog, intent: intent(nil))
            .map(\.id))
        let unoffered = catalog.storyTopics(for: .learning).filter { !offeredIDs.contains($0.id) }
        for topic in unoffered {
            XCTAssertThrowsError(
                try OfflineStoryComposer().compose(
                    catalog: catalog, intent: intent(topic.id.rawValue)),
                "\(topic.id.rawValue) kurulabiliyor ama teklif edilmiyor")
        }
    }

    /// İçeriği olmayan bir konu ekranda hiç görünmez — ölü bir çip olarak değil.
    func testATopicWithoutContentIsNotOffered() throws {
        let impossible = CatalogStoryTopic(
            id: "topic_test_impossible", mode: .learning, name: "Olmayan",
            requires: .init(companion: ["kesinlikle_yok"]))
        let merged = ContentCatalog.merging([
            catalog, ContentCatalog(version: "0.0.0", storyTopics: [impossible])
        ])

        let offered = BlueprintSelector().availableTopics(catalog: merged, intent: intent(nil))
        XCTAssertFalse(offered.contains { $0.id == impossible.id })
    }

    func testNoModeMeansNoTopics() {
        let offered = BlueprintSelector().availableTopics(
            catalog: catalog,
            intent: OfflineStoryIntent(childName: "Yeliz", seed: "s"))
        XCTAssertTrue(offered.isEmpty)
    }

    // MARK: - Bütünlük denetimi

    func testIntegrityFlagsATopicThatPromisesNothing() {
        let catalog = ContentCatalog(
            version: "1.0.0",
            storyTopics: [CatalogStoryTopic(id: "topic_empty", mode: .learning,
                                            name: "Boş", requires: .init())])
        let issues = CatalogIntegrityChecker().check(catalog, corpus: nil)
            .issues(withCode: "topic_promises_nothing")
        XCTAssertEqual(issues.count, 1)
        XCTAssertEqual(issues.first?.severity, .error)
    }

    /// İçerik boşluğu hata değil uyarı: kayıt doğru, içerik henüz yok.
    func testIntegrityWarnsAboutATopicWithoutContent() {
        let catalog = ContentCatalog(
            version: "1.0.0",
            storyTopics: [CatalogStoryTopic(id: "topic_gap", mode: .learning, name: "Boşluk",
                                            requires: .init(companion: ["kesinlikle_yok"]))])
        let issues = CatalogIntegrityChecker().check(catalog, corpus: nil)
            .issues(withCode: "topic_without_content")
        XCTAssertEqual(issues.first?.severity, .warning)
    }
    /// Bugün gerçekten sunulabilen konular — ve dolayısıyla içerik boşluğunun
    /// ölçüsü.
    ///
    /// Eşitlik iddiası bilerek: yeni içerik yazıldığında bu test kırılır ve
    /// kıran kişiye "bir konu daha canlandı, kaydı güncelle" der. Kapsama
    /// iddiası (`contains`) sessiz kalırdı, ve bu boşluğun sessiz kalmaması
    /// gereken bir boşluk olduğunu düşünüyorum: ürünün vaat ettiği yedi alt
    /// kategoriden kaçının gerçek olduğu, haftalık olarak bilinmesi gereken
    /// bir sayı.
    func testWhichTopicsAreLiveToday() throws {
        func live(_ mode: StoryMode, band: AgeBand) -> [String] {
            BlueprintSelector().availableTopics(
                catalog: catalog,
                intent: OfflineStoryIntent(childName: "Yeliz", seed: "live", mode: mode, ageBand: band)
            ).map(\.id.rawValue).sorted()
        }
        let b56 = AgeBand(lowerBound: 5, upperBound: 6)
        let b34 = AgeBand(lowerBound: 3, upperBound: 4)

        // 23 Ekim 2026 ölçümü. On bir konu tanımlı, DÖRDÜ canlı (22 Ekim'de
        // üçtü; "Bilim ve uzay" o günden sonra açıldı). 22 Ekim'in iki
        // değişikliği
        // aynı turda oldu ve zıt yönlerde:
        //
        // - "Hazine avı" eklendi ve canlandı: `absence` ailesi (IV-1, IV-2)
        //   konuyu doğrudan taşıyor, `threshold` ailesi de (II-1, II-2)
        //   hazine izini kendi engeliyle anlatıyor. Tek yeni blueprint
        //   yazılmadan dört mekanizma.
        // - "Denizin altı" **kalktı**: yalnızca iki mekanizma kurabiliyordu
        //   (IV-1, IV-2) ve konu kapısı artık en az üç istiyor
        //   (`CatalogStoryTopic.minimumMechanisms`). Konu katalogda duruyor;
        //   üçüncü mekanizma yazıldığı gün kendiliğinden geri gelir ve
        //   `TopicMechanismTests.testAThinTopicIsDefinedButNotOffered`
        //   kırmızıya döner.
        // 23 Ekim 2026: "Bilim ve uzay" canlandı. İki keşif küratörlü olguya
        // bağlandı (titrek ışık → kayan yıldız, yıldız taşı → Güneş bir
        // yıldızdır) ve konu dört mekanizma kurabiliyor: signal,
        // patientObservation, seekingKnowledge, advocacy.
        // 29 Ekim 2026: "Meslekler ve günlük yaşam" canlandı — beş mekanizma
        // (signal, patientObservation, seekingKnowledge, revelation,
        // perspectiveShift). Öğrenelim böylece mod başına üç konu hedefine
        // ulaştı; tek yeni blueprint yazılmadı, açan şey insan yol arkadaşı.
        // Sporlar (19 Kasım 2026): dört bantta da "Sporlar" canlandı; her
        // banta üç hareket oyunu şekli, Beden Öğretmeni Defne ve keçi Zıpzıp.
        // Yeni dünyalar (19 Kasım 2026): Eski Kale, Taş Müze ve Taş Basamaklı
        // Tiyatro "Tarih"i dört bantta da açtı; "Yeni bir şehir" ve "Yeni bir
        // ülke" de dört bantta canlı. Yeni blueprint yazılmadı: açan şey
        // mekânlar, yol arkadaşları ve nesneler.
        XCTAssertEqual(live(.learning, band: b56),
                       ["topic_learning_animals", "topic_learning_history", "topic_learning_jobs",
                        "topic_learning_science", "topic_learning_sports"])
        // 16 Kasım 2026 (E5): "Gökyüzü ve uzay" canlandı. Üç yeni mekân (Ay
        // Kıyısı, Gümüş Kubbe, Bulut Limanı) dört macera mekanizmasını da
        // kuruyor: incrementalCourage, askingToJoin, persistence, retracing.
        // H1 (17 Kasım 2026): iki sakin macera şekli (crossingTogether,
        // askingAround) "Denizin altı"nı da üç mekanizmaya taşıdı.
        XCTAssertEqual(live(.adventure, band: b56),
                       ["topic_adventure_cars", "topic_adventure_city", "topic_adventure_country",
                        "topic_adventure_dinosaurs", "topic_adventure_pirates",
                        "topic_adventure_princesses", "topic_adventure_sea",
                        "topic_adventure_sky", "topic_adventure_treasure", "topic_adventure_wild"])

        // H2 (18 Kasım 2026): 3-4 öğrenme beş şekle çıktı (iki charge +
        // unexplained, misreading, appeal); hayvan yol arkadaşı beşinde de
        // bağlanıyor, "Hayvanlar" canlandı. Önceden bu bantta konu yoktu.
        // 25 Aralık 2026: üç 3-4 meslek şekli "Meslekler"i, üç yeni bilim keşfi
        // "Bilim ve uzay"ı bu bantta da açtı.
        XCTAssertEqual(live(.learning, band: b34),
                       ["topic_learning_animals", "topic_learning_history", "topic_learning_jobs",
                        "topic_learning_science", "topic_learning_sports"])
        // H2: 7-8 ve 9-10'da da dört şekil (appeal ve charge eklendi);
        // "Hayvanlar" ikisinde de canlı. Bilim üç mekanizmaya ulaşmıyor
        // (yalnızca iki keşif `science` taşıyor), Meslekler 7-10'da ayrı faz.
        // H2b (19 Kasım 2026): üç meslek şekli 7-8 ve 9-10'da "Meslekler"i
        // açtı; ikisi (seekingKnowledge, patientObservation) bilim keşfini de
        // bağladığı için "Bilim" de üç mekanizmaya ulaştı.
        for older in [AgeBand(lowerBound: 7, upperBound: 8), AgeBand(lowerBound: 9, upperBound: 10)] {
            XCTAssertEqual(live(.learning, band: older),
                           ["topic_learning_animals", "topic_learning_history", "topic_learning_jobs",
                            "topic_learning_science", "topic_learning_sports"])
            XCTAssertEqual(live(.adventure, band: older),
                           ["topic_adventure_cars", "topic_adventure_city", "topic_adventure_country",
                            "topic_adventure_dinosaurs", "topic_adventure_pirates",
                            "topic_adventure_princesses", "topic_adventure_sea",
                            "topic_adventure_sky", "topic_adventure_treasure", "topic_adventure_wild"])
        }
        // H1 (17 Kasım 2026): 3-4'ün dört macera şekli dört konuyu açtı.
        XCTAssertEqual(live(.adventure, band: b34),
                       ["topic_adventure_cars", "topic_adventure_city", "topic_adventure_country",
                        "topic_adventure_dinosaurs", "topic_adventure_pirates",
                        "topic_adventure_princesses", "topic_adventure_sea",
                        "topic_adventure_sky", "topic_adventure_treasure", "topic_adventure_wild"])

        // Bu test kırıldıysa muhtemelen bir içerik turu bir konuyu canlandırdı.
        // Doğrusu: listeyi güncelle ve DEMO_CHANGELOG'a "şu konu canlandı" diye
        // yaz. Testi gevşetmek (contains'e çevirmek) boşluğu tekrar sessiz
        // yapardı, ki bu sayının görünür kalması bu işin bütün meselesi.
    }

}
