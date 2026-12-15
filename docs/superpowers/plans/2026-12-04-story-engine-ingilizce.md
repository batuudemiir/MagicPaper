# Story Engine İngilizce uyarlama planı

**Hedef.** Çocuk profilinin tercih ettiği dilde, yaşına ve seçtiği konuya uygun İngilizce masallar yazmak, kaydetmek ve çevrimdışı yeniden açmak.

**Gerekçe.** İngilizce arayüz açıldığında aileler aynı akıştan İngilizce masal isteyebilmeli. Aynı cihazdaki kardeşler farklı diller seçebilmeli ve daha önce kaydedilmiş Türkçe kitaplar kendi dilinde okunabilmeli.

**Dayanak.** [MagicPaper İngilizceye geçiş planı](2026-11-30-magicpaper-cok-dilli.md), özellikle çevrimdışı pilot, seri ve yayın adımları. Bu belge motor işini ayrıntılandırır.

**Mimari.** Profil tercihinden çözülen masal dili, seçenekler gösterilmeden belirlenir. Yazma rotası, yerleşik içerik paketi ve metin doğrulaması aynı dili kullanır. Kaydedilen dili mevcut `Story.language` taşır. SwiftPM motoru ve iOS köprüsü üzerinden çevrimdışı çalışır.

## Main’deki başlangıç noktası

- `EnglishStoryPilot`, *A Light for the Path* adlı tek yazılmış masalı kişiselleştiriyor. `OfflineStoryService.compose` pilotu DEBUG argümanı, 5–6 yaş, Macera ve Tarçın ile açıyor. Konu, hazır fikir, özel gün ve aile karakteri bu pilotun dışına çıkıyor. Normal üretimde açıkça Türkçe dışında bir dil istenirse servis hata veriyor.
- `StoryGenerationManager.createStory`, bu dil kontrolünden önce P56’yı deneyebiliyor. `StoryRuntimeRequest` burada dil taşımıyor ve `P56StoryMapper` yeni kitabı ve snapshot’tan açılan kitabı Türkçe işaretliyor. İngilizce seçenekleri açmadan önce bu geçişi düzeltmek gerekir.
- Pilot Türkçe katalogdan dünya, arkadaş ve nesne kimliklerini alıyor. Metin dosyasının yapısını ve yer tutucuları kontrol ediyor. Yayın için İngilizce içerik kaynağı, metin kalitesi ve güvenlik doğrulaması ayrıca gerekli.

## Faz 1 · İngilizce isteği normal yazma akışına al

- [ ] `MagicPaper/StoryEngineBridge/StoryContextBuilder.swift`, `MagicPaper/Services/StoryGenerationManager.swift` ve `MagicPaper/StoryEngineBridge/OfflineStoryService.swift` içinde dili rota seçiminden önce çöz. Profildeki açık tercih öncelikli olsun. İngilizce yayına açılana kadar tercihsiz profiller mevcut Türkçe varsayılanıyla çalışsın. `en-US` ve `en-GB` aynı İngilizce metin setine yönlensin. Türkçe P56 rotası yalnız Türkçe isteği kabul etsin.
- [ ] `MagicPaper/StoryEngineBridge/StoryChoiceSource.swift` üzerinden TestFlight pilotunda yalnız 5–6 yaş, Macera ve Tarçın kombinasyonunu sun. Doğrudan API çağrısı da aynı kapsamı doğrulasın. Eksik kombinasyonda kitap kaydetme. Aile Türkçe sürümü açıkça seçerse yeni bir Türkçe istek başlat.
- [ ] `MagicPaperTests/P56CompositionPathTests.swift`, `MagicPaperTests/OfflineStoryMappingTests.swift` ve `MagicPaperTests/StoryLanguagePersistenceTests.swift` ile kabulü tanımla. P56 uygun bir Türkçe paket bulsa bile İngilizce istek ondan kitap alamaz. Pilot kitap uçak modunda yazılır ve uygulama yeniden açıldığında başlığı, sayfaları, kayıt dili ve kapak eşleşmesi korunur. Kapsam dışı istek kitaplıkta kayıt oluşturmaz.

## Faz 2 · İngilizce içerik paketini ve kalite kontrollerini kur

- [ ] `StoryEngine/Sources/StoryEngine/Offline/EnglishStoryPilot.swift` ve `StoryEngine/Sources/StoryEngine/Resources/` altında pilot metnini ayrı kimliği ve sürümü olan İngilizce yerleşik paketin ilk kitabı yap. Dil ve kaynak kimliğini `StoryEngine/Sources/StoryEngine/Content/ContentSourceMetadata.swift` ile kayıt boyunca taşı. Dünya, karakter ve görsel bağlarında mevcut kimlikleri kullan. Türkçe kaynakların tarihsel kimliklerini koru.
- [ ] `StoryEngine/Sources/StoryEngine/Offline/OfflineStoryComposer.swift` ve `StoryEngine/Sources/StoryEngine/Offline/StoryDraftQuality.swift` üzerinden ortak sayfa yapısı ve seçim kurallarını belirle. İngilizce metin işlemesini ayrı tut. Adı doğal cümleye yerleştir, kesme işareti ve Unicode adları sınayıp Türkçe ek mantığını Türkçe üretimde tut. Başlık, hitap ve sayfa metnini İngilizce yaz. Paket yüklerken farklı dil, eksik sayfa ve çözümsüz yer tutucuyu reddet. Kişiselleştirmeden sonra metni güvenlik ve kalite kontrolünden geçir.
- [ ] `StoryEngine/Tests/StoryEngineTests/EnglishStoryPilotTests.swift`, `StoryEngine/Tests/StoryEngineTests/StoryDraftQualityTests.swift` ve `StoryEngine/Tests/StoryEngineTests/ContentSafetyTests.swift` içinde kabulü sabitle. Aynı paket, seed ve istek aynı kitabı verir. Bozuk paket, kaçak yer tutucu ve güvenlik ihlali çocuk akışına kitap vermez. Türkçe referanslarda sabit isteklerin metni ve kimlikleri korunur.

## Faz 3 · Yayın kapsamını editörle genişlet

- [ ] `StoryEngine/Sources/StoryEngine/Resources/` ve `MagicPaper/StoryEngineBridge/StoryChoiceSource.swift` için yaş bandı × mod × arkadaş kapsam tablosu çıkar. Dört yaş bandı, üç mod ve ilk beş arkadaş üzerinden 60 temel kombinasyonu değerlendir. Konu, aile karakteri, özel gün ve Sürpriz desteğini ayrıca işaretle. Her ekranda yalnız doğrulanmış seçenekler görünsün. Sürpriz havuzu dil ve yaş filtresinden geçsin.
- [ ] İlk seçkiyi İngilizce editörüne yaş bandı ve mod bazında sesli okut. Başlık, ad kullanımı, diyalog, kelime zorluğu, öğrenme bilgisinin doğruluğu ve uyku masalının kapanışı için kabul kaydı al. Görselleri sayfa referanslarıyla karşılaştır. `MagicPaperTests/OfflineStoryMappingTests.swift` ile sunulan seçeneklerin İngilizce, çevrimdışı kitap çıkardığını doğrula.
- [ ] Mevcut Türkçe P56 paketini referans alarak İngilizce editoryal seçkinin boyutunu belirle. İngilizce P56 ileride seçilirse ayrı dil ve paket kimliğiyle modelle. `P56StoryMapper.swift`, `P56SnapshotStore.swift` ve `P56PinnedSource.swift` için yeni yazma, snapshot açma ve eski kaynak uyumluluğunu birlikte ele al. İlk İngilizce yayın için önerilen rota, Faz 2’deki yerleşik paket.

## Faz 4 · Kayıt uyumluluğu, seri ve yayın kararı

- [ ] `MagicPaper/Models/Story.swift`, `MagicPaper/StoryEngineBridge/SeriesManager.swift`, `StoryEngine/Sources/StoryEngine/Offline/Series/SeriesPlan.swift` ve `OfflineStoryService.swift` üzerinden yeni kitapta profil dilini, devam bölümünde serinin kayıtlı dili ve tarihsel kaynağını kullan. İngilizce seriyi, bölüm oluşturma ve aile karakteri kaldırıldıktan sonra yeniden oluşturma yolları aynı dilde çalışınca sun.
- [ ] `MagicPaperTests/StoryLanguagePersistenceTests.swift` ve `MagicPaperTests/SeriesSourcePreservationTests.swift` ile dil alanı olmayan doğrulanmış eski Türkçe kitapları, iki kardeşin farklı tercihlerini ve seri ortasında profil dili değişikliğini kapsa. Okuyucu, ses ve PDF kabulünde kitabın kayıt dili kullanılsın. Günün Masalı, Originals ve Klasikler için dil kapsamı ana geçiş planındaki hazır içerik fazını izler.
- [ ] Uygulama planı tamamlandığında bir kez `swift test --package-path StoryEngine` ve ilgili Xcode testlerini çalıştır. TestFlight’ta uçak modu, Türkçe sürümden yükseltme ve gerçek cihazda İngilizce sesli okuma doğrulansın. İngilizce editör onayı ve gösterilen seçeneklerin tamamı karşılanmadan `MagicPaper/Helpers/MPAppLanguage.swift` içindeki yayın kararını etkinleştirme. Geri alma provasında yeni İngilizce yazımı kapat, kayıtlı kitapları kitaplıktan aç.

## Riskler ve bağımlılıklar

| Risk | Planlanan karşılık |
| --- | --- |
| İngilizce isteğe Türkçe P56 kitabı yazılması | Rota seçiminden önce dil kontrolü ve P56 açıkken entegrasyon testi |
| Seçim ekranının karşılanamayacak bir seçenek göstermesi | Yazma ve seçenek listesinin aynı kapsam bilgisini kullanması |
| Türkçe kalıpların veya güvenlik varsayımlarının İngilizceye taşınması | Dile özgü metin işlemesi, güvenlik örnekleri ve sesli editör incelemesi |
| Eski kitap veya serinin yanlış kaynakla açılması | Kayıt dili ve tarihsel kaynak kimliği üzerinden yeniden açma testi |
| İçerik hacminin yayın tarihini kaydırması | İlk seçkiyi kapsam tablosundan belirleme ve hazır hücrelerle ilerleme |

Bağımlılıklar profil ve bağlam oluşturucu, runtime yönlendiricisi, yerleşik katalog ve güvenlik kontrolleri, kitaplık kaydı, seri, okuyucu ve ses. İlk cihaz doğrulaması M (günler), editör onaylı yayın kapsamı L (haftalar). İlk seçkinin büyüklüğü ve İngilizce yazım standardı editörlük başlamadan belirlenir.
