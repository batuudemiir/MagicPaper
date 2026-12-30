import XCTest
@testable import StoryEngine

/// Proves the shipped catalog is discoverable and decodable from the package
/// bundle — the check that was missing when "no blueprints" could not be explained.
final class CatalogBundleTests: XCTestCase {

    func testTheShippedCatalogIsFoundInThePackageBundle() throws {
        var searched: [String] = []
        let url = ContentCatalogLoader.locate(searched: &searched)
        XCTAssertNotNil(url, "Catalog not found. Searched: \(searched)")
        XCTAssertEqual(searched.first, "Bundle.module", "The package's own bundle must be tried first")
    }

    func testTheShippedCatalogLoadsAndIsUsable() throws {
        let result = try ContentCatalogLoader().load()

        XCTAssertTrue(result.report.source.isFound)
        XCTAssertTrue(result.report.decoded)
        XCTAssertNil(result.report.decodeError)
        XCTAssertFalse(result.catalog.isEmpty)
        XCTAssertEqual(result.catalog.version, "2.1.0")
    }

    func testLoadingReportsThePackageBundleAsItsSource() throws {
        let result = try ContentCatalogLoader().load()
        guard case .packageBundle = result.report.source else {
            return XCTFail("Expected the package bundle, got \(result.report.source)")
        }
    }

    /// The shipped catalog is now two documents merged (D8). Both halves are
    /// pinned: the V1 contribution, so a merge cannot quietly drop it, and the
    /// total, so a new document cannot appear unnoticed.
    func testTheShippedCatalogHasTheExpectedRecordCounts() throws {
        let catalog = try ContentCatalogLoader().load().catalog

        // D3: the 12 V1 blueprints were retired to
        // docs/retired/retired_blueprints_2026-09-18.json. All twelve declared
        // the same arc and none declared beats, so `isBeatAuthored` was false
        // and the selector could never reach them. Schema 2 is now the single
        // canonical blueprint format, so no unauthored blueprint should remain.
        // V1'in diğer kayıtları 21 Ekim 2026'ya kadar "özelliği olmayan" olarak
        // ayırt edilebiliyordu; o gün 49'u etiketlenip havuza katıldı, çünkü
        // etiketsiz oldukları için hiçbir masala giremiyorlardı (17
        // blueprint'in 17'si kadro, 16'sı mekân özelliği şart koşuyor).
        // Geriye bilerek etiketlenmeyenler kaldı: uzay istasyonu ile Ay (bu
        // dünyada orada yaşayan bir yol arkadaşı yok) ve pilot türleriyle
        // çakışan beş arkadaş.
        XCTAssertEqual(catalog.blueprints.filter { !$0.isBeatAuthored }.count, 0)
        XCTAssertEqual(catalog.settings.filter(\.traits.isEmpty).count, 2)
        // Beş arkadaş da bilerek etiketsiz: pilot kütüphanesinde aynı türden
        // (tilki, tavşan, baykuş, kirpi, yunus) bir arkadaş zaten var.
        XCTAssertEqual(catalog.companions.filter(\.traits.isEmpty).count, 5)
        XCTAssertEqual(catalog.objects.filter(\.traits.isEmpty).count, 0)
        XCTAssertEqual(catalog.events.count, 20)
        XCTAssertEqual(catalog.challenges.count, 15)
        XCTAssertEqual(catalog.endings.count, 10)

        // Merged totals.
        // 15 = the Schema 2 library alone, V1's 12 having been retired (D3).
        // 17 with the two bedtime-arc blueprints (uyku arkı, 21 Ekim 2026).
        // 18 with 3-4'ün ikinci mekanizması (`lettingGo`, 23 Ekim 2026): o bant
        // tek şekle kilitliydi ve tekrar oranı %83'tü.
        // 21 ile üç meslek blueprint'i (30 Ekim 2026): "Meslekler" konusu
        // artık olay örgüsünü de şart koşuyor (`Slots.plot`), ve bir şekil o
        // sözcüğü ancak PROZASI o işi anlatıyorsa bildirebilir. Üçü üç ayrı
        // mekanizma: seekingKnowledge, patientObservation, perspectiveShift.
        // 24 ile uyku arkının iki yeni mekanizması 5-6'da ve biri 3-4'te
        // (Faz 10, 11 Kasım 2026: gece yürüyüşü, iyi geceler).
        // 30 ile 7-8 bandı: üç modda ikişer blueprint (Faz 10).
        // 36 ile 9-10 bandı (13 Kasım 2026): dört standart, iki uyku; onar sayfa.
        // 46 ile sakin macera (H1, 17 Kasım 2026): 3-4'e dört, öbür bantlara
        // ikişer; gergin sayfası yok, en korumacı ayarda da kurulur.
        // 53 ile öğrenme (H2, 18 Kasım 2026): 3-4'e üç (unexplained,
        // misreading, appeal), 7-8 ve 9-10'a ikişer (appeal, charge).
        // 60 ile uyku çeşitliliği (H3, 18 Kasım 2026): 3-4'e iki, 5-6'ya bir,
        // 7-8 ve 9-10'a ikişer uyku blueprint'i (sesleri dinlemek, günü geri
        // saymak, aya konuşmak).
        // 66 ile Meslekler 7-10 (H2b, 19 Kasım 2026): 7-8 ve 9-10'a üçer.
        // 78 ile Sporlar (19 Kasım 2026): dört bantta üçer spor şekli.
        // 79 ile 3-4 yaş Ay Işığında Şekiller uyku örgüsü.
        // 81 ile 5-6'ya günü geri saymak, 7-8'e aya konuşmak (uyku örgüleri,
        // 9 Aralık 2026). Dizinin sonuna eklendi.
        // 84 ile 9-10'un kendi üç örgüsü (9 Aralık 2026): advocacy,
        // givingSomethingUp, perspectiveShift. 7-8'de yoklar.
        // 86 ile 3-4 ve 9-10'a uyku örgüsü "sharingWarmth" (9 Aralık 2026).
        // 89 ile 5-6 uykuya üç örgü: moonTalk, sharingWarmth, moonShapes
        // (15 Aralık 2026).
        // 92 ile 7-8 uykuya üç örgü: sharingWarmth, gece yürüyüşü, moonShapes.
        // 95 ile 9-10 uykuya üç örgü: sesleri dinlemek, gece yürüyüşü, moonShapes.
        // 97 ile 3-4 uykuya iki örgü: gece yürüyüşü ve moonTalk. Artık her
        // bantta sekiz uyku örgüsü var.
        // 103 (16 Aralık 2026): maceraya altı örgü. 7-8: tek tek cesaret,
        // oyuna katılmak, sora sora bulmak; 9-10: tek tek cesaret, sora sora
        // bulmak; 3-4: tek tek cesaret.
        // 106 (25 Aralık 2026): 3-4 yaşa üç meslek örgüsü.
        // 124 (30 Aralık 2026): sahibini beklemek ve önce alıştırma (dört bant),
        // yarım kalanı tamamlamak (dört bant), iki bakış, 7-8 hayvan arkadaşa iki örgü.
        // 132 (30 Aralık 2026): görmeyene anlatmak ve küçük sergi (dört bant).
        XCTAssertEqual(catalog.blueprints.count, 132)
        // 22 with Şenlik Çayırı, the library's only *occupied* place and so the
        // only one that can afford a threshold you join rather than cross.
        // 24 with the two bedrooms the bedtime arc opens and closes in.
        // 25 ile Pazar Yeri: "Meslekler ve günlük yaşam" konusunun zemini,
        // kütüphanenin ikinci *yerleşik* yeri (habitat yalnızca `village`).
        // 28 ile Gökyüzü ve uzay (E5, 16 Kasım 2026): Ay Kıyısı, Gümüş Kubbe,
        // Bulut Limanı. Dizinin sonuna eklendi; önceki 25 kaydın yeri aynı.
        // 29 ile Köy Çayırı (Sporlar, 19 Kasım 2026).
        // 36 ile yeni dünyalar (19 Kasım 2026): iki şehir, iki uzak ülke, üç tarih
        // mekânı; yol arkadaşı 34, nesne 43. Hepsi dizinin sonunda.
        // 40 ile uyku odaları (Faz 1, 8 Aralık 2026): Yıldız Tavanlı, Çatı
        // Katındaki, Ranzalı ve Sarı Lambalı Oda. Dizinin sonunda.
        // 42 ile iki spor alanı (25 Aralık 2026). Dizinin sonunda.
        // 54 ile dört yeni konu (26 Aralık 2026): dinozor, korsan, araba ve
        // saray dünyalarına üçer mekân; yol arkadaşı 42, nesne 70.
        XCTAssertEqual(catalog.settings.count, 54)
        // 23 ile fırıncı, postacı ve öğretmen — kütüphanenin ilk insan yol
        // arkadaşları (29 Ekim 2026). `CompanionNature` ekseni bu yüzden var:
        // insan bir masala hayvanın girdiği her yerden giremez.
        // 24 ile Cıvıl (serçe, 12 Kasım 2026): `bp_appeal_reunion_001`
        // bahçede bakım isteyen küçük bir yol arkadaşı bulamadığı için hiç
        // seçilemiyordu.
        // 26 ile Vida (robot) ve Ayçörek (kedi), yalnızca gökyüzü yerlerinde (E5).
        // 28 ile Beden Öğretmeni Defne ve keçi Zıpzıp (Sporlar).
        XCTAssertEqual(catalog.companions.count, 42)
        // 28 with the nest, the seedling and the mitten — the three records
        // that made Family VI selectable at all. Two of them are deliberately
        // not animals: Family VI's companion is already the small creature
        // being tended, so a second creature as the discovery would give the
        // book two things to care for and split the charge in half.
        // 30 ile müzik kutusu ve kâğıt fener (12 Kasım 2026): iki blueprint
        // (`bp_unexplained_signal_001`, `bp_threshold_joining_002`) eşleşecek
        // bir keşif bulamadığı için hiç seçilemiyordu.
        // 33 ile yıldız tozu izi, küçük kuyruklu yıldız ve yıldız haritası (E5).
        // 36 ile top, atlama ipi ve uçurtma (Sporlar).
        // 49 ile altı uyku sesi (Faz 1, 8 Aralık 2026): hıçkırık, esneme, iç
        // çekiş, mırıltı, tıkırtı, mızıldanma. Dizinin sonunda.
        // 58 ile altı spor, üç bilim keşfi (25 Aralık 2026). Dizinin sonunda.
        XCTAssertEqual(catalog.objects.count, 70)
        // 85 with the corpus complete at 33 beat files, each replacing the
        // library's thinner scaffolding for the beat it covers.
        //
        // These two numbers are pinned on purpose, and they have now earned it
        // twice. A count that does not move when content is added is the only
        // cheap signal that the test bundle's nested resource bundle went stale
        // and the suite is being run against yesterday's corpus — a green run
        // proves nothing about content the tests never loaded. When they fail
        // after an authoring change, read the new number and move the pin.
        // 93 → 109 (21 Ekim 2026): 16 bedtime-arc beat files, 8 per band.
        // 109 → 110 (23 Ekim 2026): 3-4 için `let_go`, bandın ikinci çözüm
        // hamlesi. Bandın tüzüğü engeli ve çıkarımı yasakladığı için
        // `solutionKnown` üreten yalnızca iki beat kalıyor; biri `patient_wait`,
        // bu öbürü.
        // 110 → 113 (Faz 10): uyku arkına `approach`, `let_go` ve 3-4 `let_go`.
        // 113 → 141 (Faz 10): 7-8 bandı, 19 standart + 9 uyku beat dosyası.
        // 141 → 173 (13 Kasım 2026): 9-10 bandı, 21 standart + 11 uyku beat dosyası.
        // 173 → 182 (H1, 17 Kasım 2026): 3-4 için yedi macera beat dosyası
        // (obstacle_raises, first_attempt, persist, retrace,
        // cooperative_effort, ask_for_help, succeed), 7-8 ve 9-10 için
        // `cooperative_effort`.
        // 182 → 192 (H2, 18 Kasım 2026): 3-4 için `form_belief`,
        // `belief_fails`, `reveal_truth`, `insight`; 7-8 ve 9-10 için
        // `take_charge`, `tend`, `patient_wait`.
        // 192 → 199 (H3, 18 Kasım 2026): yedi uyku beat dosyası (`examine`
        // 3-4, 5-6, 7-8; `companion_offers` 3-4, 7-8; `approach` ve
        // `self_recognize` 9-10).
        // 199 → 201 (H2b): 7-8 ve 9-10 için `ask_for_help`.
        // 201 → 202: 3-4 yaş uyku arkının approach dosyası.
        // 202 → 204 (9 Aralık 2026): 5-6 uyku `companion_offers` ve 7-8 uyku
        // `approach` (aya konuşmak).
        // 204 → 206: 9-10 `speak_for` ve `give_up_something`.
        // 206 → 210: 3-4 ve 9-10 uyku `obstacle_raises` ve `give_up_something`.
        // 210 → 212 (15 Aralık 2026): 5-6 uyku `obstacle_raises` ve `give_up_something`.
        // 212 → 214: 7-8 uyku `obstacle_raises` ve `give_up_something`.
        // 214 → 225 (16 Aralık 2026): macera cesaret beat'leri. 7-8 ve 9-10
        // `hesitate`, `small_step`, `find_own_courage`, `prepare`; 3-4
        // `hesitate`, `small_step`, `find_own_courage`.
        // 225 → 283 (30 Aralık 2026): yeni örgülerin kendi dosyaları (`plots`).
        // 283 → 323 (30 Aralık 2026): iki öğrenme örgüsünün dosyaları.
        XCTAssertEqual(catalog.templates.count, 323)
        // 547 → 583 (FAZ 11): 36 Masal ailem lines on the opening and closing beats.
        // 583 → 695 (21 Ekim 2026): 112 bedtime-arc lines, 48 of them family lines.
        // 695 → 705 (23 Ekim 2026): 5 `let_go` satırı + `restore`'a bırakmadan
        // sonrası için 5 satır. Mevcut restore satırları iyileşme için
        // yazılmıştı; ayrım `afterBeat` ile yapıldı.
        // 705 → 721 (29 Ekim 2026): `meet_companion` için 16 insan satırı.
        // Mevcut 35 satır hayvan/fantastik olana kapatıldı (satır sayısı
        // değişmedi, kapıları değişti); insana giden satırlarda çocuk ona
        // gidiyor, o çocuğa yaklaşmıyor.
        // 721 → 759 (30 Ekim 2026): 36 zanaat satırı (üç beat × üç meslek ×
        // dört satır) + `succeed`'in `exchange_views` grubuna iki satır.
        // 759 → 779 (Faz 10): uyku arkının iki yeni mekanizmasının satırları.
        // 779 → 999 (Faz 10): 7-8 bandının 220 satırı.
        // 999 → 1045 (12 Kasım 2026): 3-4 ve 7-8 havuzları büyüdü (vuruş başına
        // en az 8 ve 7). Seri satırları bu sayıya girmiyor.
        // 1045 → 1367 (13 Kasım 2026): 9-10 bandının 322 satırı (210 standart,
        // 112 uyku; 44'ü Masal ailem satırı).
        // 1367 → 1451 (14 Kasım 2026): 5-6 havuzunun 21 ince vuruşuna 84 satır.
        // 1451 → 1522 (15 Kasım 2026): 7-8 havuzunun 16 ince vuruşuna 71 satır.
        // 1522 → 1586 (H1, 17 Kasım 2026): sakin maceranın 64 satırı (3-4'te
        // 45, 5-6'da 7, 7-8 ve 9-10'da altışar). Var olan satırlara dokunulmadı.
        // 1586 → 1676 (H2, 18 Kasım 2026): öğrenmenin 90 satırı (3-4'te 43,
        // 7-8'de 24, 9-10'da 23). Var olan satırlara dokunulmadı.
        // 1676 → 1719 (H3, 18 Kasım 2026): uykunun 43 satırı (3-4'te 14,
        // 5-6'da 7, 7-8'de 13, 9-10'da 9). Var olan satırlara dokunulmadı.
        // 1719 → 1786 (H2b, 19 Kasım 2026): Meslekler 7-10'un 67 satırı.
        // 1786 → 1869 (Sporlar, 19 Kasım 2026): 83 satır.
        // 1869 → 2091 (H5, 19 Kasım 2026): 3 satırın altındaki havuzlar 4'e
        // çıktı, 222 satır (196'sı Masal ailem satırı). Seri katmanına giden
        // 72 satır bu sayıya girmiyor. Var olan satırlara dokunulmadı.
        // 2091 → 2097 (testler, 19 Kasım 2026): 9-10 inanç sayfasına dört
        // `solo` + `certain` satır (yanılgı masalı kararsız satıra düşüyordu) ve
        // 3-4 tanışma sayfasına iki `solo` satır (rehber ve çekingen havuzu 3'tü).
        // 2097 → 2146 (ince sayfalar, 19 Kasım 2026): bağlanabilen bir hücrede
        // 3 satırda kalan 65 sayfa (49 havuz) en az 4'e çıktı, havuz başına bir
        // satır; her yeni satır, havuzdaki bir komşusunun kapılarını taşıyor.
        // Var olan satırlara dokunulmadı.
        // 2146 → 2227 (yeni dünyalar, 19 Kasım 2026): üç dünyanın dört bantta
        // ilk sayfa ve kapanış satırları, 81 satır.
        // 2227 → 2235: ay ışığı ve bakım satırları.
        // 2235 → 2299 (uyku odaları, Faz 1, 8 Aralık 2026): dört yeni odanın
        // dört bantta ikişer açılış ve kapanış satırı, 64 satır.
        // 2299 → 2383 (uyku orta sayfaları, Faz 1): 3-4, 5-6 ve 7-8
        // bantlarında yedi beat'e dörder yeni satır (4 → 8), 84 satır.
        // 2383 → 2399 (yeni uyku örgüleri): 5-6 arkadaşın önerisi (6), 7-8 aya
        // yaklaşma (6) ve öneriden sonra gelen dört eşli bakım satırı.
        // 2399 → 2419 (9-10'un kendi örgüleri): sekizer `speak_for` ve
        // `give_up_something`, dört `exchange_views`.
        // 2419 → 2429: 9-10 `restore`, `speak_for` ve `give_up_something`
        // sonrasına beşer satır (BoundPool: önceki satırların hepsi başka bir
        // beat'ten sonra gelmeyi istiyordu; hücre başına en az 4 seçenek).
        // 2429 → 2445: sharingWarmth, dört dosyada dörder satır.
        // 2445 → 2450 (15 Aralık 2026): 3-4 paylaşma masalında sayfa 4'ün
        // "ilgilenme" yarısı take_charge'tan sonra gelebilsin diye beş kısa satır.
        // 2450 → 2474 (15 Aralık 2026): 5-6 uyku, üç örgü: aya konuşmak (6),
        // ay şekilleri (6), serinlik (6) ve paylaşmak (6).
        // 2474 → 2503: 7-8 uyku, üç örgü: gece yürüyüşü (6), ay şekilleri (6),
        // serinlik (6), paylaşmak (6) ve nöbetten sonraki eşli bakım (5).
        // 2503 → 2521: 9-10 uyku, üç örgü: gece yürüyüşü (6), ay şekilleri (6),
        // sesleri dinlemek (6).
        // 2521 → 2536: 3-4 uyku, iki örgü: pencereye yürümek (5), aya
        // konuşmak (5) ve tanışmayla paylaşılan kısa sahiplenme (5).
        // 2654 → 2664 (16 Aralık 2026): 9-10 V-2 için kısa approach ve
        // belief_fails satırları (paylaşılan sayfa).
        // 2536 → 2654 (16 Aralık 2026): macera, altı örgü. 7-8: 56 satır,
        // 9-10: 43 satır, 3-4: 19 satır.
        // 2664 → 2837 → 3272 (24-25 Aralık 2026): zayıf anlar hücre başına en az
        // 12 satıra çıktı; 3-4 173, 9-10 219, 7-8 109, 5-6 107 satır.
        // 3272 → 3341: konuk arkadaşın söyleyebileceği tanışma satırları (69).
        // 3341 → 3517: 3-4'ün meslek satırları (144), 7-8 ve 9-10'da meslek
        // başına dört yeni soru satırı (32).
        // 3517 → 4398: yedi dünyanın kendi satırları (795) ve suyun altı (86).
        // 4398 → 4492: 7-8 ve 9-10 yaşta iş yeri satırları.
        // 4492 → 4500: başka ülkede konuk arkadaşın da söyleyebileceği
        // tanışmalar (5) ve tarihte üç satır.
        // 4500 → 5016 (26 Aralık 2026): dört yeni dünyanın kendi satırları.
        // 5016 → 5504 (30 Aralık 2026): yeni örgülerin 460, ortak dosyaların 28 satırı.
        // 5504 → 5792 (30 Aralık 2026): iki öğrenme örgüsünün 288 satırı.
        XCTAssertEqual(catalog.recordCounts["variants"], 5792)
    }

    /// Aynı kimliği iki kez yazmak sessiz geçmesin: pilot kütüphanesine
    /// eklenen bir nesne v2 kütüphanesindekiyle aynı adı aldığında yalnız
    /// ikisinden biri seçiliyor, öbürü hiçbir masala giremiyordu.
    func testTheShippedCatalogRepeatsNoID() throws {
        let report = try XCTUnwrap(ContentCatalogLoader().load().report.integrity)
        let repeated = report.issues(withCode: "duplicate_id").compactMap(\.recordID)
        XCTAssertTrue(repeated.isEmpty, "\(repeated)")
    }

    /// Yay sekiz sayfa DEĞİL, bandının sayfa sayısı kadar.
    ///
    /// Bu test "her blueprint sekiz sayfa" diyordu ve 3-4 bandı gelene kadar
    /// doğruydu. Sekiz, 5-6 bandının sayfa sayısı — evrensel bir sabit değil.
    /// Üç yaşındaki bir çocuğun masalı altı sayfa ve bu bir eksiklik değil.
    func testEveryShippedBlueprintDeclaresItsBandsArc() throws {
        let catalog = try ContentCatalogLoader().load().catalog
        for blueprint in catalog.blueprints where blueprint.isBeatAuthored {
            XCTAssertEqual(blueprint.pagePlan.count, blueprint.ageRange.pageCount,
                           "\(blueprint.id.rawValue) (\(blueprint.ageRange))")
        }
    }

    /// Sekiz sayfalık yay, sekiz sayfalık BANT için.
    ///
    /// `PageRole.mvpArc` sekiz rollük bir dizi ve o dizi 5-6 bandının yayı —
    /// bütün masalların yayı değil. Altı sayfalık bir masalda `discovery` ve
    /// `challenge` yok, çünkü o bantta inceleme ve engel yok.
    func testTheEightPageBandKeepsTheEightBeatArc() throws {
        let catalog = try ContentCatalogLoader().load().catalog
        let eightPage = catalog.blueprints.filter { $0.ageRange.pageCount == 8 }
        XCTAssertFalse(eightPage.isEmpty, "Sekiz sayfalık bant yok; test hiçbir şey ölçmüyor.")
        for blueprint in eightPage {
            XCTAssertEqual(blueprint.pageCount, 8, "\(blueprint.id)")
            XCTAssertEqual(blueprint.roleSequence, PageRole.mvpArc, "\(blueprint.id) has the wrong arc")
        }
    }

    func testTheCatalogFingerprintIsStable() throws {
        let a = try ContentCatalogLoader().load().catalog.fingerprint
        let b = try ContentCatalogLoader().load().catalog.fingerprint
        XCTAssertEqual(a, b)
        XCTAssertEqual(a.count, 16)
    }

    func testMissingResourceIsReportedWithEverywhereItLooked() {
        // Decoding from data that is not a catalog still succeeds structurally
        // (every field is optional), so the fatal check is what catches it.
        XCTAssertThrowsError(try ContentCatalogLoader().load(data: Data("{}".utf8))) { error in
            guard case CatalogLoadError.unusable(let report) = error else {
                return XCTFail("Expected .unusable, got \(error)")
            }
            XCTAssertTrue(report.fatals.contains { $0.code == "no_blueprints" })
        }
    }

    func testMalformedJSONIsReportedAsUndecodable() {
        XCTAssertThrowsError(try ContentCatalogLoader().load(data: Data("not json".utf8))) { error in
            guard case CatalogLoadError.undecodable = error else {
                return XCTFail("Expected .undecodable, got \(error)")
            }
        }
    }

    func testTheRepositoryCachesAndKeepsItsReport() throws {
        let repository = BundledContentCatalogRepository()
        let first = try repository.catalog()
        let second = try repository.catalog()

        XCTAssertEqual(first.fingerprint, second.fingerprint)
        XCTAssertNotNil(repository.loadReport())
        XCTAssertTrue(repository.loadReport()?.summary.contains("blueprints") == true)
    }
}

/// The integrity checker is the thing that turns silent content faults into
/// something a person can act on. These tests pin what it says about the
/// catalog we actually ship.
final class CatalogIntegrityTests: XCTestCase {

    private func shippedReport() throws -> CatalogIntegrityReport {
        let catalog = try ContentCatalogLoader().load().catalog
        return CatalogIntegrityChecker().check(catalog)
    }

    func testTheShippedCatalogIsUsableDespiteItsFaults() throws {
        let report = try shippedReport()
        XCTAssertTrue(report.isUsable, "Fatals: \(report.fatals.map(\.message))")
        XCTAssertTrue(report.fatals.isEmpty)
    }

    func testEveryRoleBlueprintsNeedHasTemplates() throws {
        // This one is fatal if it ever breaks: a blueprint asking for a role
        // nothing can write cannot produce a book.
        let report = try shippedReport()
        XCTAssertTrue(report.issues(withCode: "role_without_templates").isEmpty)
    }

    func testOrphanSettingTagsAreReported() throws {
        // Known fault: companions want setting tags such as `ocean` that no
        // setting declares. Selection would silently substitute something else.
        let report = try shippedReport()
        let orphans = report.issues(withCode: "orphan_setting_tag")
        XCTAssertFalse(orphans.isEmpty, "The known orphan-tag fault should be surfaced")
        XCTAssertTrue(orphans.allSatisfy { $0.severity == .error })
    }

    func testThemesWithoutTemplatesAreReported() throws {
        let report = try shippedReport()
        XCTAssertFalse(report.issues(withCode: "theme_without_templates").isEmpty,
                       "Themes used by content but unwritable should be surfaced")
    }

    func testUnreachableTemplatesAreReportedAsWarnings() throws {
        // `celebration` and `bedtime_transition` templates exist but no
        // blueprint asks for those roles.
        let report = try shippedReport()
        let stranded = report.issues(withCode: "unreachable_template")
        XCTAssertFalse(stranded.isEmpty)
        XCTAssertTrue(stranded.allSatisfy { $0.severity == .warning })
    }

    func testEmptyCollectionsAreReported() throws {
        // `resolutions` is empty in the shipped catalog.
        let report = try shippedReport()
        XCTAssertFalse(report.issues(withCode: "empty_collection").isEmpty)
    }

    func testAnEmptyCatalogIsFatal() {
        let report = CatalogIntegrityChecker().check(ContentCatalog(version: "0.0.0"))
        XCTAssertFalse(report.isUsable)
        XCTAssertTrue(report.fatals.contains { $0.code == "no_blueprints" })
        XCTAssertTrue(report.fatals.contains { $0.code == "no_templates" })
    }

    func testDuplicateIDsAreReported() throws {
        let json = """
        {"version":"1.0.0",
         "settings":[{"id":"s1","name":"A"},{"id":"s1","name":"B"}],
         "templates":[{"id":"t1","role":"hook","variants":[{"id":"v1","text":"x"}]}],
         "blueprints":[{"id":"b1","genre":"g","theme":"t","ageRange":"5-6","pageCount":1,
                        "pageRoles":[{"pageNumber":1,"role":"hook"}]}]}
        """
        let catalog = try JSONDecoder().decode(ContentCatalog.self, from: Data(json.utf8))
        let report = CatalogIntegrityChecker().check(catalog)
        XCTAssertTrue(report.issues(withCode: "duplicate_id").contains { $0.recordID == "s1" })
    }

    func testPageCountMismatchIsReported() throws {
        let json = """
        {"version":"1.0.0",
         "templates":[{"id":"t1","role":"hook","variants":[{"id":"v1","text":"x"}]}],
         "blueprints":[{"id":"b1","genre":"g","theme":"t","ageRange":"5-6","pageCount":8,
                        "pageRoles":[{"pageNumber":1,"role":"hook"}]}]}
        """
        let catalog = try JSONDecoder().decode(ContentCatalog.self, from: Data(json.utf8))
        let report = CatalogIntegrityChecker().check(catalog)
        XCTAssertTrue(report.issues(withCode: "page_count_mismatch").contains { $0.recordID == "b1" })
    }

    func testTemplateWithoutVariantsIsAnError() throws {
        let json = """
        {"version":"1.0.0",
         "templates":[{"id":"t1","role":"hook","variants":[]}],
         "blueprints":[{"id":"b1","genre":"g","theme":"t","ageRange":"5-6","pageCount":1,
                        "pageRoles":[{"pageNumber":1,"role":"hook"}]}]}
        """
        let catalog = try JSONDecoder().decode(ContentCatalog.self, from: Data(json.utf8))
        let report = CatalogIntegrityChecker().check(catalog)
        XCTAssertTrue(report.issues(withCode: "template_without_variants").contains { $0.recordID == "t1" })
    }

    func testUndeclaredSlotIsReported() throws {
        let json = """
        {"version":"1.0.0",
         "templates":[{"id":"t1","role":"hook","variants":[
            {"id":"v1","text":"Merhaba {{child.name}}, {{setting.name}} güzel.","requiredSlots":["child.name"]}]}],
         "blueprints":[{"id":"b1","genre":"g","theme":"t","ageRange":"5-6","pageCount":1,
                        "pageRoles":[{"pageNumber":1,"role":"hook"}]}]}
        """
        let catalog = try JSONDecoder().decode(ContentCatalog.self, from: Data(json.utf8))
        let report = CatalogIntegrityChecker().check(catalog)
        let issue = report.issues(withCode: "undeclared_slot").first
        XCTAssertNotNil(issue)
        XCTAssertTrue(issue?.message.contains("setting.name") == true)
    }
}

/// The bridge between the pre-beat catalog we ship today and the beat-driven
/// model authored content will use.
final class CatalogBeatMigrationTests: XCTestCase {

    private func shippedReport() throws -> CatalogIntegrityReport {
        CatalogIntegrityChecker().check(try ContentCatalogLoader().load().catalog)
    }

    func testTheShippedCatalogStillLoadsDespiteHavingNoBeats() throws {
        // Deliberate: the pre-beat content stays usable until authored
        // replacements exist, or the offline path has nothing at all.
        let report = try shippedReport()
        XCTAssertTrue(report.isUsable)
        XCTAssertTrue(report.fatals.isEmpty)
    }

    func testTheBeatGapIsReportedRatherThanHidden() throws {
        let report = try shippedReport()
        // D3 closed the blueprint half of this gap: every shipped blueprint is
        // now Schema 2 and beat-authored, so the loader reports none without
        // beats and none without a family. The template gap is still open and
        // must stay reported rather than hidden.
        XCTAssertTrue(report.issues(withCode: "blueprint_without_beats").isEmpty)
        XCTAssertFalse(report.issues(withCode: "template_without_beat").isEmpty)
        XCTAssertEqual(report.issues(withCode: "blueprint_without_family").count, 0)
    }

    /// This test used to assert the opposite — that nothing shipped was
    /// selectable — which was true and was the problem. D8 makes the loader read
    /// the pilot library too, so the inversion is the point rather than a
    /// regression. What still holds is that no *V1* blueprint became selectable
    /// by accident: the migration is additive, not a rewrite of V1 content.
    func testTheShippedCatalogIsNowSelectableWithoutChangingV1() throws {
        let catalog = try ContentCatalogLoader().load().catalog

        let selectable = catalog.blueprints.filter(\.isBeatAuthored)
        XCTAssertFalse(selectable.isEmpty, "D8 did not load the beat-authored library.")
        XCTAssertFalse(catalog.templates.filter(\.isSelectable).isEmpty)

        // Every selectable blueprint came from the pilot library; not one V1
        // blueprint acquired beats.
        XCTAssertTrue(
            selectable.allSatisfy { $0.family != nil },
            "A V1 blueprint appears to have become beat-authored."
        )
        XCTAssertEqual(catalog.blueprints.filter { !$0.isBeatAuthored }.count, 0)
    }

    func testABeatAuthoredBlueprintValidatesEndToEnd() throws {
        // The shape Phase 3 pilots will ship in.
        let json = """
        {"version":"3.0.0",
         "templates":[
           {"id":"t_notice","role":"hook","realizesBeat":"notice_anomaly","variants":[{"id":"v1","text":"{{child.name}} bir ışık gördü."}]},
           {"id":"t_examine","role":"discovery","realizesBeat":"examine","variants":[{"id":"v2","text":"{{child.name}} yaklaştı."}]},
           {"id":"t_meet","role":"companion","realizesBeat":"meet_companion","variants":[{"id":"v3","text":"{{companion.name}} geldi."}]},
           {"id":"t_belief","role":"problem","realizesBeat":"form_belief","variants":[{"id":"v4","text":"Belki de..."}]},
           {"id":"t_commit","role":"problem","realizesBeat":"commit","variants":[{"id":"v5","text":"Gitmeye karar verdi."}]},
           {"id":"t_attempt","role":"attempt","realizesBeat":"first_attempt","variants":[{"id":"v6","text":"Denedi."}]},
           {"id":"t_obstacle","role":"attempt","realizesBeat":"obstacle_raises","variants":[{"id":"v7","text":"Zor oldu."}]},
           {"id":"t_insight","role":"challenge","realizesBeat":"insight","variants":[{"id":"v8","text":"Birden anladı."}]},
           {"id":"t_succeed","role":"resolution","realizesBeat":"succeed","variants":[{"id":"v9","text":"Başardı."}]},
           {"id":"t_warm","role":"emotional_ending","realizesBeat":"warm_close","variants":[{"id":"v10","text":"Eve döndü."}]}
         ],
         "blueprints":[{"id":"bp_pilot","genre":"adventure","theme":"courage","ageRange":"5-6",
           "pageCount":8,"family":"unexplained","titlePatterns":["{{child.name}} ve Işık"],
           "pages":[
             {"pageNumber":1,"role":"hook","beat":"notice_anomaly","emotion":"ease"},
             {"pageNumber":2,"role":"discovery","beat":"examine","emotion":"curiosity"},
             {"pageNumber":3,"role":"companion","beat":"meet_companion","emotion":"wonder"},
             {"pageNumber":4,"role":"problem","beat":"form_belief","supportingBeat":"commit","emotion":"puzzlement"},
             {"pageNumber":5,"role":"attempt","beat":"first_attempt","supportingBeat":"obstacle_raises","emotion":"determination"},
             {"pageNumber":6,"role":"challenge","beat":"insight","emotion":"insight"},
             {"pageNumber":7,"role":"resolution","beat":"succeed","emotion":"satisfaction"},
             {"pageNumber":8,"role":"emotional_ending","beat":"warm_close","emotion":"warmth"}]}]}
        """
        let result = try ContentCatalogLoader().load(data: Data(json.utf8))
        let blueprint = try XCTUnwrap(result.catalog.blueprints.first)

        XCTAssertTrue(blueprint.isBeatAuthored)
        XCTAssertEqual(blueprint.family, .unexplained)
        XCTAssertTrue(result.catalog.templates.allSatisfy(\.isSelectable))

        let report = try XCTUnwrap(result.report.integrity)
        XCTAssertTrue(report.isUsable)
        XCTAssertTrue(report.issues(withCode: "blueprint_without_beats").isEmpty)
        XCTAssertTrue(report.issues(withCode: "beat_without_templates").isEmpty)
        // Structurally sound: no precondition, pacing or safety violation.
        let fatalBeatIssues = report.issues.filter {
            $0.code.hasPrefix("beat_sequence_") && $0.severity == .fatal
        }
        XCTAssertTrue(fatalBeatIssues.isEmpty,
                      "Pilot arc should satisfy the state rule: \(fatalBeatIssues.map(\.message))")

        // But not beyond criticism. The liveness rule (D9) flags the companion
        // page: this arc still resolves with page 3 deleted, so whatever the
        // companion is doing there, it is not structural. Reported, not fatal —
        // the fix belongs in the beat vocabulary, not in this blueprint.
        let inert = report.issues(withCode: "beat_sequence_inert_page")
        XCTAssertEqual(inert.count, 1, "Expected exactly one inert page: \(report.issues.map(\.code))")
        XCTAssertEqual(inert.first?.severity, .warning)
        XCTAssertTrue(report.isUsable, "A weak page must not stop the catalog loading.")
    }

    func testAnIncoherentBeatAuthoredBlueprintIsFatal() {
        // Page 6 resolves by insight, but no beat ever named an obstacle.
        let json = """
        {"version":"3.0.0",
         "templates":[
           {"id":"t_notice","role":"hook","realizesBeat":"notice_anomaly","variants":[{"id":"v1","text":"x"}]},
           {"id":"t_insight","role":"challenge","realizesBeat":"insight","variants":[{"id":"v2","text":"y"}]},
           {"id":"t_succeed","role":"resolution","realizesBeat":"succeed","variants":[{"id":"v3","text":"z"}]},
           {"id":"t_warm","role":"emotional_ending","realizesBeat":"warm_close","variants":[{"id":"v4","text":"w"}]}
         ],
         "blueprints":[{"id":"bp_broken","genre":"adventure","theme":"courage","ageRange":"5-6",
           "pageCount":4,"family":"unexplained",
           "pages":[
             {"pageNumber":1,"role":"hook","beat":"notice_anomaly","emotion":"ease"},
             {"pageNumber":2,"role":"challenge","beat":"insight","emotion":"insight"},
             {"pageNumber":3,"role":"resolution","beat":"succeed","emotion":"satisfaction"},
             {"pageNumber":4,"role":"emotional_ending","beat":"warm_close","emotion":"warmth"}]}]}
        """
        XCTAssertThrowsError(try ContentCatalogLoader().load(data: Data(json.utf8))) { error in
            guard case CatalogLoadError.unusable(let report) = error else {
                return XCTFail("Expected .unusable, got \(error)")
            }
            XCTAssertTrue(report.fatals.contains { $0.code == "beat_sequence_unmet_precondition" },
                          "An unearned resolution must be a load failure")
        }
    }

    func testABeatWithNoTemplateIsFatal() {
        let json = """
        {"version":"3.0.0",
         "templates":[{"id":"t_notice","role":"hook","realizesBeat":"notice_anomaly","variants":[{"id":"v1","text":"x"}]}],
         "blueprints":[{"id":"bp","genre":"adventure","theme":"courage","ageRange":"5-6",
           "pageCount":2,"family":"threshold",
           "pages":[
             {"pageNumber":1,"role":"hook","beat":"notice_anomaly","emotion":"ease"},
             {"pageNumber":2,"role":"companion","beat":"meet_companion","emotion":"warmth"}]}]}
        """
        XCTAssertThrowsError(try ContentCatalogLoader().load(data: Data(json.utf8))) { error in
            guard case CatalogLoadError.unusable(let report) = error else {
                return XCTFail("Expected .unusable, got \(error)")
            }
            // A slot with no realizing template is a named error, never a
            // silent fallback to "all templates".
            XCTAssertTrue(report.fatals.contains {
                $0.code == "beat_without_templates" && $0.message.contains("meet_companion")
            })
        }
    }
}
