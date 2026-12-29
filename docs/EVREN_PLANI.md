# Masal evreni planı (E1-E8)

15 Kasım 2026. Kaynak: `main@e9deb03` üzerinde yapılan vizyon ve mimari denetimi (Batuhan'ın "Product Vision, Architecture & Strategic Project Audit" isteği). `docs/VIZYON_PLANI.md`'nin (Faz 7-14) yerine geçmez; onun "Masal dünyası" ayağının mühendislik sırasıdır.

## Denetimin sonucu

Vizyonun çoğu kodda var, önerilenden daha küçük ve daha uygun biçimde:

| Vizyondaki sistem | Koddaki karşılığı |
|---|---|
| Story Memory | `StoryMemory` (hatırlama cümlesi), `StoryMapView`, `MPYearbook`; hepsi biten masalların `StoryOrigin`'inden türetilir |
| Preference Memory | `UserProfile.interests`, `SelectionScoring` (ilgi ×3, 4 masallık soğuma), `UsageLearner` (0.6-1.8) |
| Karakter sürekliliği | `CatalogCompanion`, `FamilyCharacter` (Masal ailem), `SeriesAnchor` |
| Story Orchestrator | `StoryGenerationManager.createStory` |
| Print pipeline | `MPStoryPDF`, `MPPrintSpec`, `BookExportView` |
| Sync, yetki | `StoryEngineBridge/Account/*`, `Services/Entitlements/*` |

Açık olan dört dikiş ve bir içerik sorunu:

1. Kitaplığın doğruluk kaynağı hâlâ tek bir `UserDefaults["stories"]` yığını; dosya deposu gölge.
2. Masal bağlamı `createStory` içinde satır arası toplanıyor; hatırlama cümlesi motorun dışında, sayfa 1'e sonradan ekleniyor.
3. Çocuğun iki ayrı kimliği var: `HeroLook` ve `AvatarSpec`.
4. `EntitlementPolicy.decide` hiçbir yerden çağrılmıyor; paywall Release'te kapalı olan görselli masalı satıyor.
5. İçerik: 8 mekân, 8 yol arkadaşı, 8 nesne, 36 blueprint (3-4: 4, 5-6: 20, 7-8: 6, 9-10: 6).

## Kararlar

- **Hafıza türetilir, saklanmaz.** Ayrı bir hafıza deposu, olay tablosu ya da ilişki grafiği açılmaz; kaynak biten masalların `StoryOrigin`'idir. Masal silinince hafızası da gider.
- **Yeni paket yok.** Tek yeni soyutlama `StoryContextBuilder` (köprüde, saf).
- **Yeni orkestratör yok.** `createStory` orkestratördür; motordaki eski `StoryOrchestrator` (bulut işi) dokunulmadan kalır.
- **"Dünya" tek kavram olur:** bir dünya, bir konunun (`storyTopics`) içerik paketidir. Yeni kayıt türü yok (E5'te düzeltildi, 16 Kasım 2026).
- **Aile anısı serbest metin değildir.** "Özel günler": yazılmış blueprint'ler (ilk okul günü, yeni kardeş, doğum günü, düşen diş), doğrulanmış alanlarla. "Serbest metin yok" kuralı kalır.
- **Saklanan metin kayıttır.** Seed tanı içindir; ilgi ve geçmiş saklanmadığı için yeniden kurmak aynı kitabı garanti etmez.
- **Yapılmayacaklar:** Universe Engine, karakter grafiği, genel hafıza deposu, LLM ile masal, dallanan anlatı, sohbet, sayfa başına üretilen görsel, uygulama içi baskı siparişi.

## Fazlar

Her faz ayrı worktree ve dalda (`evren-N-ad`), bir `DEMO_CHANGELOG.md` kaydı ve commit ile biter. Testler plan sonunda bir kez koşulur; ara fazlarda test yazılır, koşulmaz.

| Faz | Amaç | Büyüklük | Bağımlılık |
|---|---|---|---|
| E1 | Dosya deposu doğruluk kaynağı | K-O | yok |
| E2 | `StoryContextBuilder` dikişi | K | E1 |
| E3 | Hatırlama motorun içinde, kademeli | O | E2 |
| E4 | Tek kahraman kimliği | O | yok |
| E5 | Dünyalar içerik paketi olarak | B (içerik) | E2 |
| E6 | Özel günler | O | E2, E5 |
| E7 | Yetkiler canlı, dürüst paywall | O | ödeme turu kararı |
| E8 | Yıllık ve basılı kitap pilotu | O | E3 |

E1 ve E2 ardışık. E3, E4, E5 paralel yürüyebilir (dosyaları ayrı).

### E1: Dosya deposu doğruluk kaynağı

**Bugün.** `LibraryMigration` yaz → doğrula → işaretle → beklet adımlarını yapıyor; `readPathIsAuthoritative = false`. `saveStories()` her çağrıda bütün kitaplığı kodlayıp `UserDefaults`'a yazıyor, sonra gölgeyi eşitliyor. Kapının iki önkoşulundan biri kapanmış (`LocalDataEraser` → `LibraryPersistence.eraseAll()`), biri açık (`MPFavorites` doğrudan `UserDefaults`'a yazıyor).

**Tasarım.**

- Yeni evre: `Phase.diskAuthoritative`, `State.cutoverAt`. Sıra: `pending → verified → diskAuthoritative → legacyRetired`.
- Geçiş (`verified → diskAuthoritative`), açılışta, `cutoverEnabled` iken: son bir `reconcile()` + `verify(against:)`; ikisi de geçerse işaretlenir. Geçmezse eski yol aynen sürer.
- `diskAuthoritative`'de okuma diskten: `readAllStories()`, `createdAt` azalan, eşitlikte kimlik. Yazma yalnızca diske: değişen masal yazılır, silinen silinir. Eski yığına bir daha yazılmaz; dondurulmuş yedek olarak durur.
- Emeklilik: `cutoverAt`'ten 14 gün sonra, disk hatasız okunuyorsa eski anahtarlar silinir. Bayat yığına karşı doğrulama yapılmaz (kesişimden sonra silinen masal doğrulamayı sonsuza dek düşürürdü).
- Bozuk dosya: o masal rafta görünmez, dosya karantinaya taşınır, üstüne yazılmaz, silinmez. Diğer masallar açılır.
- Depo kurulamazsa (`diskAuthoritative` iken): eski yedek varsa raf ondan gösterilir, o oturumda kayıt yapılmaz, evre değişmez.
- Favoriler: `MPFavorites` depo üstünden yazar (`FlagList.favorites`); kesişimden önce bugünkü gibi `UserDefaults`.
- Örnek masallar, sync (`applySyncedStory`, `applySyncedProgress`), `resetAfterErase` aynı API'yle çalışır.

**Kapsam dışı.** `Story` modelinde değişiklik; `user_profiles`, seri, Masal ailem, rozet depoları; performans için arka plan kuyruğu; `StoryEngineBridge/FileStores.swift`.

**Kabul.** Kesişimden sonra tek masalın ilerlemesi değişince tek dosya yazılır; `UserDefaults["stories"]` değişmez. Bozuk bir dosya rafı düşürmez ve kaybolmaz. Kesişim öncesi davranış bit bit aynı. Yeni testler: geçiş, diskten okuma sırası, bozuk dosya, emeklilik, favoriler, depo yokken açılış.

### E2: `StoryContextBuilder`

`createStory`'nin topladığı her şey (ilgiler, son 4 köken, kullanım, son 12 başlık, Masal ailem, güvenlik, bant, hatırlama adayı) tek bir saf tipe taşınır: `StoryEngineBridge/StoryContextBuilder.swift`, çıktısı `StoryContext`. `OfflineStoryService.compose` onu alır. Davranış değişmez; altın test aynı girdiye aynı masalı ister.

### E3: Hatırlama motorun içinde

Bugünkü üç sabit cümle, sekiz yol arkadaşıyla birkaç masalda her açılışa yerleşir. Hatırlama kataloğa satır havuzu olarak girer (`familyMoments` deseni): kademe (bir kez tanıştı, dost, eski dost), soğuma (`SelectionScoring.cooled`), en çok üç masalda bir. Doğrulayıcılardan ve parmak izinden geçer. `StoryMemory.remember` kalkar; eski masallar değişmez.

### E4: Tek kahraman kimliği

Tür, ten, saç ve yüz tek kayıtta; büst (`HeroAvatarView`) ve sahne figürü (`AvatarKit`) ondan çizilir. Kozmetik ayrı katman. Karar gerekiyor: hayvan kahramanın sahnede karşılığı (çizilir mi, görselli kitap çocuk türü mü ister). `HeroLook` ve yıldız cüzdanı `SyncCollection`'a girer.

### E5: Dünyalar

**Düzeltme (16 Kasım 2026):** `worlds` kaydına gerek yok. Dünya mekanizması zaten var: `storyTopics` "Masalda kimler olsun?" adımında çip olarak görünüyor (`CompanionStep.topicSection`) ve yalnızca kurulabildiği yerde teklif ediliyor (`BlueprintSelector.availableTopics`, en az üç mekanizma). Bir dünya = bir konunun içerik paketi: mekân, yol arkadaşı, nesne; yeni kayıt türü, adım ya da ekran yok. `MP.World.from(settingTags:)` `space`, `sky`, `moon`'u zaten `.uzay` kapağına çeviriyor.

**Uygulanan: ilk dünya, "Gökyüzü ve uzay"** (`topic_adventure_sky`). `pilot_library_v1.json`'un sonuna üç mekân (Ay Kıyısı, Gümüş Kubbe, Bulut Limanı), iki yol arkadaşı (Vida, Ayçörek) ve üç nesne (yıldız tozundan bir iz, küçük bir kuyruklu yıldız, yarım kalmış bir yıldız haritası). Yeni satır yazılmadı.

- 5-6'da dört macera mekanizması da kuruluyor; çip görünüyor (konu kapısı hiç güvenlik süzgeci yokken ya da "biraz heyecan" seçiliyken; en korumacı ayarda gergin sayfalı `threshold` şekilleri düştüğü için bugün hiçbir macera konusu görünmüyor, bu dünyaya özgü değil).
- 7-8 ve 9-10'da yalnızca iki macera mekanizması var (persistence, retracing); mekânlar o bantların masallarına giriyor ama çip üçüncü mekanizmayı bekliyor. 3-4'te macera blueprint'i yok.
- Uyku arkı yatak odalarında kalıyor (`isRestingPlace`). Yeni yol arkadaşları bakım isteyen (`needsCare`) değil; bahçe ve bakım masalları (`charge`, `appeal`) uzaya taşınmıyor.

**Uygulanan (19 Kasım 2026): üç dünya daha.** Hepsi uydurma yerler, gerçek ülke ya da şehir yok.

- Yeni bir şehir (`city`, habitat `town`): Saat Kuleli Meydan, Kemerli Çarşı; yol arkadaşları Simit (sokak kedisi), Pıtpıt (köpek); nesneler yarım tramvay bileti, pirinç zil.
- Yeni bir ülke (`country`, habitat `faraway`): Yel Değirmenleri Ülkesi, Kırmızı Kiremitli Kasaba; Lolo (lama), Fındık (dağ sıçanı); yabancı dilde kartpostal, dokuma kurdele.
- Tarih (`history`, habitat `oldstone`, öğrenme): Eski Kale, Taş Müze, Taş Basamaklı Tiyatro; Taşbaş (kaplumbağa), Gugu (kumru, bakım isteyen); mozaik parçası, bakır para, kale çanı.
- Üçü de dört bantta canlı (en az üç mekanizma); yeni blueprint yazılmadı.
- Dünya satırı: satır `settingTags` ile bir dünyaya (mekânın `tags` etiketi, ilgi etiketi değil) bağlanabiliyor (esnemiyor, `natureRequire` gibi); kendi dünyasında seçimde öne alınıyor, havuz sayımı değişmiyor. Üç dünyanın her bantta ilk sayfası (`notice_anomaly`) ve kapanışı (`warm_close`) kendi satırlarıyla: 81 satır. Ara sayfalar genel satırlarla.
- Olgu (`facts`) eklenmedi: kaynak ve onay ister.

Sıradaki: Denizin altı'nı genişletmek; 3-4'te Meslekler (meslek olay örgüsü yok) ve Bilim ve uzay (tek mekanizma); dünya satırını ara sayfalara (ör. `meet_companion`) yaymak. `StoryTheme.isPremium` ve `MP.World.isPremium`'un birleşmesi ödeme turuna (E7) kaldı.

### E6: Özel günler

**Uygulanan (17 Kasım 2026).** Dört özel gün: doğum günü, okulun ilk günü, yeni kardeş, ilk düşen diş.

- **Ebeveyn:** çocuk profil sayfasında Masal ailem'in altında "Özel günler" satırı → `MPParentRoute.specialDays` (`SpecialDaysView`, `MPParentHeader` alt sayfa, `MPListRow` dili, Ragi yok). Kayıt yapılandırılmış: tür, isteğe bağlı gün, "Yeni kardeş" için isteğe bağlı Masal ailem kardeşi; ad yazdırılmaz, serbest metin yok; çocuk başına tür başına bir kayıt. Ekleme odanın içinde; kaldırma onay penceresi ve `requestGate` ile (odada kapı doğrudan geçer, `MPRouter` kuralı). Yalnızca cihazda (`SpecialDayStore`, `mp_specialdays_<id>`); senkron yok. Profil silme ve "Tüm verileri sil" siler.
- **Masal yazma:** "Masalda kimler olsun?" adımında konu çiplerinin üstünde "Özel bir gün" bölümü; yalnızca etkin (tarihsiz ya da 14 gün önce ile 7 gün sonra arası) ve bu mod ile yaşta yazılabilen günler (`BlueprintSelector.availableOccasions`). Seçilen gün blueprint'i kilitler; konu ve yol arkadaşı seçimi geçerli kalır. Küçük kademede (`LittleCompanionStep`) bu turda yok.
- **Motor:** `OfflineStoryIntent.occasion` (tür + isteğe bağlı kardeş `FamilyCast`); nil iken seed ve parmak izi aynı. Ayrı katman `ContentCatalog.occasions` (`occasion_library_v1.json`, seri katmanı deseni): normal havuz bu blueprint'lere ulaşamaz; özel gün kurulamazsa `OfflineSelectionError.noOccasionStory`. Sekiz blueprint, mevcut ve kurulduğu bilinen şekillerin kopyası; ilk ve son sayfa günün kendi satırlarıyla (`occasion.sibling` slotu: kardeşin adı ya da "küçük kardeşi").
- **Mod ve bant:** 5-6'da doğum günü ve okulun ilk günü macera (`absence`, gergin sayfası olmadığı için en korumacı ayarda da görünür), yeni kardeş ve ilk diş uyku öncesi. 3-4'te macera şekli olmadığı için dördü de uyku öncesi (gün akşamı ya da bir önceki akşam). 7-8 ve 9-10 sonraki tur.
- Özel gün masalı devam ettirilmez (`origin.occasionID`), hatırlama cümlesi almaz; yıldız ve rozet her masal gibi.
- Metinler taslak, Batuhan okuyacak.

**İkinci tur (26 Aralık 2026).**

- **7-8 ve 9-10:** doğum günü ve okulun ilk günü macera, yeni kardeş uyku öncesi. İlk düşen diş yalnızca 7-8'de; 9-10'da ilk diş düşmez.
- **Takvim günleri, dört yaşta da, macerada:** Dünya Masal Günü (19-22 Mart), 23 Nisan (19-25 Nisan), yaz tatili (27 Haziran-31 Ağustos), okula dönüş (1-20 Eylül). Ebeveyn eklemez, kayıt tutulmaz, zamanı gelince görünür (`CalendarDays`). Çocuğun kendi günü önce gelir; "Okulun ilk günü" etkinse "Okula dönüş" gösterilmez. 18 Mart, 15 Temmuz ve 10 Kasım'da takvim günü yok. Geri sayım, bildirim ve tarihe bağlı rozet yok.
- **Motor:** yeni masallarda günün satırları yalnız ilk ve son sayfada değil, karar ve başarma sayfalarında da var. `settingTags` günü yerine bağlar: yaz masalı Ay Kıyısı'nda geçmez.
- 23 yeni blueprint, 258 satır. Toplam 31 blueprint, 8 gün.

### E7: Yetkiler

Masal yazma `EntitlementPolicy.decide`'dan geçer. Eski masallar, kahraman, hafıza ve harita her zaman açık. Paywall yalnızca gerçekten açık olanı satar. Ödeme turu kararına bağlı; `docs/YAYIN.md`.

**Ödeme turu kararı (19 Kasım 2026, Batuhan).**

- Ücretsiz: günde bir masal (`unlimitedTextStories`, 12 saatlik soğuma, mevcut politika). Bekleme metni geri sayımsız: "Yarın yeni bir masal yazabiliriz."
- Abonelik ("Hikaye Kahramanı"): sınırsız masal; bütün klasikler ve MagicPaper Original masalları; seri masalları; Masal ailem; kendi sesinle okuma; PDF kitap; bazı dünyalar (bu tur: "Gökyüzü ve uzay" ve "Sporlar" konuları).
- Görselli masal Release'te kapalı olduğu için satılmaz; paywall'dan kalkar.

**Uygulama planı.**

- Yetenekler (`Capability`): var olan `unlimitedTextStories`, `premiumWorlds` (yeniden tanım: kilitli konu kimlikleri); yeni `classicLibrary`, `seriesStories`, `familyCast`, `ownVoice`, `pdfBook`. Hepsi `decidePaidUnlock` (ücretli plan ya da çevrimdışı tolerans içinde önbellek). Politika saf kalır; testler önce yazılır.
- Tek kapı: `MPAppState.unlock(_:then:)`. İzin varsa iş yapılır; yoksa çocuk alanında sakin bir sheet ("Büyüklerle açılır", tek `MascotSays` Ragi'si), tek eylem "Büyüklere göster" → `closeSheet(then:)` → `requestGate` → paywall. Ebeveyn alanında (ses kaydı, PDF, Masal ailem ekleme) doğrudan paywall. Kilitte sayı, geri sayım, "N masal kaldı" yok.
- Masal yazma: `startStoryCreation` kapıdan geçer; ücretsiz kullanıcıda masal kitaplığa girince `lastFreeTextStoryDate` yazılır (sürpriz dahil). Reddedilince çocuk sheet'i: "Bugünün masalı yazıldı. Yarın yeni bir masal yazabiliriz." + "Kitaplığa bak".
- Klasik ve Original: `readClassic`, `readOriginal` kapıdan geçer; kartlarda küçük kilit glifi (`MPIcon`), metin değil.
- Seri: `startSeries` (masal sonu ve masal eylemleri) kapıdan geçer. Başlamış serinin yazılmış bölümleri okunur; abonelik bitince yeni bölüm yazılmaz.
- Masal ailem: ekleme ve masala katma kapıdan geçer; var olan karakterler ve onlarla yazılmış masallar kalır.
- Kendi sesin: kayıt ekranına giriş kapıdan geçer; kaydedilmiş ses okunmaya devam eder.
- PDF: tek masal ve kitap dışa aktarma kapıdan geçer.
- Dünyalar: kilitli konu çipi kilit glifiyle görünür, dokununca kapı.
- Paywall: tek plan, yalnızca gerçekten açılan şeyler; "görselli masal" ve "ayda N görselli" kalkar; deneme ve fiyat satırı RevenueCat ürününden.
- Yapılmayacaklar: yıldızla açma (yıldız asla plana bağlanmaz), sayaç, bildirim, masal sonunda satış.

### E8: Yayınevi

`MPYearbook` + `MPStoryPDF` ile yıllık; tek basım ortağıyla on kitap, sipariş elle.

## Riskler

| Risk | Önlem |
|---|---|
| Kesişimde veri kaybı | Dondurulmuş yedek 14 gün; bozuk dosya karantinada; depo yoksa kayıt yok |
| Paralel oturum aynı dosyaya dokunur | `StoryGenerationManager.swift` ve `Models/Story.swift` tek sahipli; her faz kendi worktree'sinde |
| Sıraya duyarlı katalog dizileri | Yalnızca sona ekleme; test |
| İçerik maliyeti | Yol haritasının sınırlayıcısı; dünya sayısı yazı hızına göre |
