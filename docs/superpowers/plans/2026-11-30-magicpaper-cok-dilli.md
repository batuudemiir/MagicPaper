# MagicPaper İngilizceye geçiş planı

MagicPaper’ın ilk yayını Türkçe olacak. Uygulama açılışta cihazın desteklenen dilini otomatik kullanır. İlk sürümde yalnızca Türkçe bulunduğu için diğer cihaz dillerinde Türkçe açılır. İngilizce yayımlandığında İngilizce ayarlı cihazlarda otomatik İngilizce açılır.

| Yayın | Kabul ölçütü |
|---|---|
| Türkçe ilk sürüm | Türkçe onboarding, ilk masal, okuyucu, ses ve satın alma Türkçe ve İngilizce ayarlı cihazlarda çalışır. |
| İngilizce TestFlight | İngilizce arayüz, ardından tek bir İngilizce masalın yazılması, çevrimdışı okunması ve seslendirilmesi doğrulanır. |
| İngilizce yayın | İngilizce ilk seçki, sistem yüzeyleri ve mağaza metinleri hazırdır. Türkçe sürümden yükselten aile eski kitap ve serilerine kaldığı yerden devam eder. |

İlk yayından önce mevcut Türkçe profil, masal, seri ve ilerleme kayıtlarından yükseltme testi için örnek al. İngilizce çeviri, içerik ve Firebase akışı Türkçe yayından sonraki çalışmaya aittir.

Bu çalışma haftalar ölçeğinde (L). İngilizce içerik envanteri, çeviri ve editörlük süresini belirler. Sonraki diller aynı veri modeliyle eklenebilir.

## İngilizce açıldığında aile uygulamayı nasıl kullanır?

İngilizce sürüm hem yeni kurulumda hem yükseltmede cihaz dilini otomatik uygular. Ebeveyn ayarlarından açıkça bir dil seçilmişse bu tercih önceliklidir. Çocuk profilini ayarlarken de yeni masalların hangi dilde yazılacağını belirler. İki kardeş aynı cihazda farklı dillerde okuyabilir. Örneğin ebeveyn İngilizce arayüzü seçtiğinde Kitaplık’taki Türkçe masal Türkçe seslendirilir. Açık bir serinin sonraki bölümü de serinin dilinde yazılır.

| Yüzey | Önerilen metin | İngilizce karşılığı |
|---|---|---|
| Uygulama ayarı | Uygulama dili | App language |
| Çocuk profili | Yeni masalların dili | Language for new stories |
| Seçilen dilde masal yazılamadığında | Bu masalı İngilizce yazamıyoruz. Türkçe yazalım mı? | This story isn’t available in English yet. Write it in Turkish? |
| Okuyucuda uygun ses bulunamadığında | Bu masal için Türkçe ses bulunamadı. Okumaya devam edebilirsin. | A Turkish voice isn’t available for this story. You can keep reading. |

Bunlar taslak metinler. Ebeveyn ayarlarında seçimin neyi değiştirdiğini söyle. Çocuğun ekranında ne yapabileceğini göster. Masalın başlığını, diyaloglarını ve tekrar eden cümlelerini o dilde sesli oku. Ad eklerini, ritmi ve uyku masalının sonunu dil başına editörle kontrol et. Aynı kelimeleri okuyucuda, bildirimde, PDF’de ve widget’ta tutarlı kullan.

## Kaynak tabanı

`main@e42d4cc4` uygulamanın kökünde `tr_TR` kullanıyor. `StoryContext` dil taşımıyor, `OfflineStoryComposer` Türkçe metin işleyicisini çağırıyor. `ContentFeed` şema 1, tek katalog referansı taşıyor. `MPSpeech` ve uyku modu Türkçe ses varsayıyor. Bu commit’te String Catalog veya lproj kaynağı bulunmuyor. Dalga 1 adayının yayın kapsamına alınması ayrı bir ürün kararı.

## Dil tercihleri ve kitap kayıtları

- Kitap ve seri kaydı metnin yazıldığı dili taşır. Tarih, saat, para birimi ve takvim bölgeye göre biçimlenir.
- Önerilen sözleşme: StoryLanguageTag (BCP 47), AppLanguagePreference (Sistem, Türkçe, İngilizce), LocalizationContext, StoryContext.storyLanguage, Story.languageTag, StorySeries.languageTag ve profil için preferredStoryLanguageTag.
- Arayüzde varsayılan tercih Sistem’dir. Desteklenen cihaz dili otomatik uygulanır. Diğer cihaz dillerinde Türkçeye dönülür. Dil alanı bulunmayan doğrulanmış eski Türkçe kitaplar Türkçe kalır. Profil dili yeni kitapları etkiler. Açık kitap ve seri kayıt dilinde sürer.
- Yayınlanmış kitabın mantıksal kimliği ile dil varyantı ve sürümü ayrı tutulur. Tarihsel Türkçe kimlik ve ilerleme eşleşmeleri korunur. Desteklenmeyen yazma yolunda farklı dil açık seçimle kullanılır. Bir dilde eksik kitap o dilin rafından çıkar.
- Çocuk adı, aile kayıtları ve masal metni tanılama verisine girmez. İleri sürümden gelen bilinmeyen dil etiketi senkron turunda korunur.

## İngilizceye geçiş adımları

### 1. Dil modeli ve eski veri geçişi · M

İlgili dosyalar

MagicPaper/MagicPaperApp.swift, MagicPaper/Models/Story.swift, MagicPaper/Services/ProfileManager.swift, MagicPaper/StoryEngineBridge/{StoryContextBuilder.swift,StorySeries.swift,Account/SyncModel.swift,Account/FamilySyncService.swift}, firebase/firestore.rules. Yeni kaynak önerileri MagicPaper/Localization/LocalizationContext.swift ve StoryEngine/Sources/StoryEngine/Domain/StoryLanguageTag.swift.

- [ ] Eski yerel profil ve masal, eski ve yeni Firestore belgesi, bilinmeyen etiket ve iki dilli iki çocuk için fixture hazırla.
- [ ] Dil çözümünü yazma isteğine ve saklanan masala bağla. Eski istemcinin Firestore yazımlarını kontrol et, yeni alanların silinmesini önle.
- [ ] Kabul ölçütü. İki cihaz eşitlenir. Eski masal aynı sayfada ve dilde açılır. Profil tercihi kardeşe sıçramaz. Dil değişikliğinde açık seri aynı dilden sürer.

### 2. Arayüz yerelleştirmesi · L

İlgili dosyalar

MagicPaper.xcodeproj/project.pbxproj, MagicPaper/MagicPaperApp.swift, MagicPaper/{Screens,Views,DesignSystem}/, MagicPaper/Info.plist. Yeni kaynaklar Localizable.xcstrings ve InfoPlist.xcstrings.

- [ ] Türkçe kaynak metinlerin envanterini çıkar. Onboarding, Ana Sayfa, Masallar, Kitaplık, yazma, okuyucu, ebeveyn ve hesap akışlarını String Catalog’a taşı. Hata, boş durum, izin açıklaması, VoiceOver, çoğul ve interpolasyonları dahil et.
- [ ] İlk açılışta cihaz dilini otomatik uygula. Ebeveyn ayarlarında Sistem, Türkçe ve İngilizce seçeneklerini göster. Yeni masalların dili çocuk profilinde seçilsin. Çevirmene metni kimin okuyacağını, hangi ekranda göreceğini ve hangi eylemi başlattığını yaz. Bölgeye bağlı biçimlendirmeyi sabit Türkçe ayarlardan ayır.
- [ ] Kabul ölçütü. İlk açılıştan masalın sonuna ve hesap silmeye kadar iki dilde akış tamamlanır. Zorunlu anahtarlarda eksik çeviri ve yer tutucu uyuşmazlığı sıfırdır.

### 3. Çevrimdışı masal motoru · L

İlgili dosyalar

MagicPaper/Services/StoryGenerationManager.swift, MagicPaper/StoryEngineBridge/{OfflineStoryService.swift,OfflineStoryMapper.swift,SeriesManager.swift}, StoryEngine/Sources/StoryEngine/{Offline,Content,Resources,Services/TurkishGrammar.swift}, StoryEngine/Tests/StoryEngineTests/.

- [ ] Türkçe referans çıktıları ve dil başına kapsam fixture’ları hazırla. Ortak seçimi ve anlatı planını koru. Başlık, hitap, çekim, hatırlatma, ithaf, sözlük, tekrar dizisi ve sakin kapanışı dile özgü sağlayıcılara bağla.
- [ ] İngilizce yerleşik katalog için yaş bantları, modlar ve beş arkadaş matrisi oluştur. Önce tek bir masalı bir yaş bandında editörle test et, ardından İngilizce yayın kapsamını genişlet. Eksik içerik ve çözümlenmemiş yer tutucuyu yayın hatası yap.
- [ ] Kabul ölçütü. Yayınlanan kombinasyonlar uçak modunda doğru dilde masal yazıyor. Türkçe çekimler, görsel eşlemesi ve seri regresyonları geçiyor. Editör, yaşa uygunluğu ve uyku masallarının sonunu onaylar. İngilizce örneklerde adların cümleye oturduğunu, tekrarların sesli okumada aksatmadığını ve diyalogların doğal duyulduğunu kontrol eder.

### 4. Masallar içeriği ve Firebase · L

İlgili dosyalar

MagicPaper/StoryEngineBridge/{RemoteContent,CatalogHistory}/, MagicPaper/Screens/Gunluk/Model/, Scripts/{ContentPublisher,ClassicsCatalog}/, hosting/public/content/, docs/REMOTE_CONTENT.md.

- [ ] Eski Türkçe v1 akışını mevcut adreste koru. Yeni istemci için dil başına imzalı v2 akışı tasarla. Paket, akış ve önbellek dil ve sürüm anahtarını taşır. Dil değişimi sırasında önceki isteğin geç tamamlanması yeni rafı ezemez.
- [ ] Günün masalı, haftalık seçki, Originals ve Klasikler için ilk İngilizce seçkiyi belirle. Kapakları, görsel üzeri yazıları ve yerleşik yedekleri bu seçkiyle hazırla. Türkçe arşivin çeviri takvimini ayrı planla. Yayın aracı dil kapsamı, imza, kitap referansı, görsel ve lisans bilgisi kontrol etsin. Tarihsel kitap yeniden açılabilsin.
- [ ] Kabul ölçütü. Eski istemci v1’i okuyor. Yeni haftalık seçki uygulama güncellemeden değişiyor. Yanlış dil, bozuk imza veya kesilen indirme son geçerli paketi ezmiyor. Geri alma daha yüksek sürümlü imzalı yayınla doğrulanıyor.

### 5. Okuyucu, erişilebilirlik ve sistem yüzeyleri · L

İlgili dosyalar

MagicPaper/Screens/{MPSpeech.swift,MPStoryPDF.swift,MPVocabulary.swift,MPReminder.swift,MPYearbook.swift,StoryReader,SleepMode,Library}/, MagicPaper/StoryEngineBridge/Surfaces/MPSurfaceSync.swift, MagicPaperWidgets/, MagicPaper/Products.storekit, MagicPaper/Services/RevenueCatManager.swift.

- [ ] TTS, kelime vurgusu, Unicode sınırları, arama ve okuma süresini kitap diline bağla. Aile kaydı sayfa varyantıyla çözülür. Ses bulunamazsa aynı dildeki mevcut seçenekleri dene ve durumu göster.
- [ ] PDF, künye, widget, bildirim ve paylaşımı yerelleştir. Dil değişiminde widget zaman çizelgesini yenile, bildirimleri güncelle. Mağaza açıklamalarını, ekran görüntülerini ve abonelik metinlerini o dili kullanan ebeveyne göre yaz. Ürün adı, deneme süresi ve ücret ekran ile mağazada birbiriyle uyuşsun.
- [ ] Kabul ölçütü. İngilizce arayüzde Türkçe kitap Türkçe okunur ve PDF doğru çıkar. Bildirim ve widget doğru kitabı açar. Satın alma ve geri yükleme her iki dilde tamamlanır, fiyat mağazadan gelir.

### 6. Yayın kabulü · M

İlgili dosyalar

MagicPaperTests/, StoryEngine/Tests/StoryEngineTests/, firebase/tests/rules.test.mjs, .github/workflows/{ios-build.yml,ekran-goruntuleri.yml}, docs/REMOTE_CONTENT.md.

- [ ] Uygulama planı tamamlandığında SwiftPM, Xcode, Firebase ve yayımlayıcı testlerini çalıştır. CI’da katalog kapsamı, yer tutucu, hedef üyeliği ve paket imzasını denetle. iPhone SE ve Pro Max, açık/koyu, en büyük Dynamic Type, VoiceOver, uzun metin ve gelecekteki RTL desteği için sahte yerelleştirme kontrolü yap.
- [ ] TestFlight’ta İngilizce cihazda ilk Türkçe sürümün Türkçeye dönmesini, İngilizce yayımlandığında aynı cihazda otomatik İngilizce açılışı, Türkçe cihazda Türkçe açılışı, açık dil tercihinin önceliğini ve eski kayıtlarla yükseltmeyi, iki çocuk, seri ortasında dil değişimi, uçak modu, bozuk akış, eski/yeni cihaz ve aboneliği doğrula.
- [ ] Kabul ölçütü. Zorunlu akışların tamamı iki dilde geçer. Editör, ilk açılıştan masalın sonuna kadar örnek bir oturumu ekranda ve sesli okuyarak inceler. Okuma dilinin ne zaman değiştiği, ses bulunamadığında ne yapılacağı ve abonelik koşulları metinden anlaşılır. Kademeli yayında dil bazında eksik metin, masal yazma hatası, içerik geri dönüşü ve çökme izleniyor. Sorunda yeni dilin edinimi durdurulurken mevcut kitaplar açık kalıyor.

## Kodlama sırası ve ilk İngilizce masal

Açılış dili çözümleyicisi `6ca3965d` ile eklendi. `23e4a9bf` profilin dil etiketini masal isteğine taşıdı ve serinin dilini saklamaya başladı. Aşağıdaki sıra bu iki değişikliği kullanır. İngilizce pilot, TestFlight veya geliştirme yapılandırmasında denenecek. İlk Türkçe yayın için dil listesi Türkçe kalır.

### İş 1. Masal yazma isteğinin dilini doğrula

- [ ] `MagicPaper/Services/StoryGenerationManager.swift` ve `MagicPaper/StoryEngineBridge/OfflineStoryService.swift` içinde profil etiketini mevcut `StoryLanguage` ile çöz. Eksik etiket Türkçe anlamına gelir. Henüz desteklenmeyen açık tercih için yazmaya başlamadan hata döndür. Otomatik Türkçe masal kaydetme.
- [ ] Yazma işlemi boyunca isteğin dilini sabit tut. Motor çıktısının gerçek dilini `OfflineStoryMapper.appStory` üzerinden mevcut `Story.language` alanına geçir. Başarısız istekte kitaplığa eksik kayıt ya da kullanım tüketimi düşmediğini kontrol et.
- [ ] `MagicPaperTests/StoryContextBuilderTests.swift` ve `MagicPaperTests/OfflineStoryMappingTests.swift` ile eski profil, destek dışı dil ve kayıt dilini doğrula. `MagicPaper/StoryEngineBridge/Account/FamilyLocalStore.swift` profil payload’ını eski ve yeni istemciyle dene. Eski bir istemcinin yazımı dil tercihini siliyorsa profil dilini genel yayına açmadan önce yazma sözleşmesini düzelt.

### İş 2. Yerleşik İngilizce pilot masalı yaz

- [ ] `StoryEngine/Sources/StoryEngine/Offline/OfflineStoryComposer.swift` içindeki planlama ve metin kurma adımlarını belirle. Pilot için öneri 5–6 yaş, tek mod, tek arkadaş ve tek editör onaylı masal. Aynı seed ile Türkçe referans çıktılarının değişmediğini test et.
- [ ] Pilot içeriğini `StoryEngine/Sources/StoryEngine/Resources/` altında dil etiketiyle paketle. Katalog yapısı, yaş sınırı, seçim kimlikleri ve kullanılan yer tutucuları `ContentCatalogLoader.swift` ve paket testleriyle doğrula. İngilizce ad ve hitap biçimini İngilizce metin sağlayıcısında işle.
- [ ] `OfflineStoryService` üzerinden pilot isteğini normal yazma yoluna bağla. Uçak modunda doğru başlık, sayfalar, görseller ve kayıt diliyle kitap açılmalı. Pilot dışında kalan İngilizce kombinasyonlar ilk işteki destek dışı akışı kullanır. İngilizce seri yazımı, bölüm oluşturma ve yeniden yazma aynı dilde çalışana kadar kapalı kalır.

### İş 3. İngilizce kitabı oku, dinle ve paylaş

- [ ] `MagicPaper/Screens/StoryReader/StoryReaderView.swift` içindeki sayfa, kelime ve oynat/durdur çağrılarına kitap dilini geçir. `MPSpeech.swift` içinde ses seçimini kitap diline bağla. Uygun ses bulunamazsa okuyucuya durumu göster ve metin okumaya devam etsin.
- [ ] `MagicPaper/Screens/SleepMode/MPSleepPlayback.swift` ile `MagicPaper/Screens/MPStoryPDF.swift` üzerinden aynı kitabın uyku sesi ve PDF dilini doğrula. Aile kaydı varsa kayıt önceliğini koru.
- [ ] Kabul için iki çapraz senaryoyu dene. Türkçe arayüz İngilizce kitabı İngilizce okur. İngilizce arayüz Türkçe kitabı Türkçe okur. İkisinde de kapatıp açınca son sayfa korunur.

### İş 4. İngilizce sürümü dağıtıma hazırla

- [ ] İlk açılış, profil, Masallar, Kitaplık, yazma, okuyucu ve ebeveyn akışlarını String Catalog’a al. Her metni görüldüğü ekranda incele. İncelemeye VoiceOver, çoğullar, yer tutucular ve uzun düğme metinleri girer.
- [ ] Pilot kabulünden sonra İngilizce içerik kapsamını genişlet. İmzalı İngilizce Firebase akışını, yerleşik yedeği ve eski Türkçe akışla birlikte çalışmayı doğrula. Widget, bildirim, abonelik ve App Store metinlerini tamamla.
- [ ] İngilizceyi yayın listesine almadan önce Türkçe ve İngilizce cihazda temiz kurulum, eski Türkçe cihazdan yükseltme, açık seri, çevrimdışı okuma ve satın alma senaryolarını çalıştır. Eksik çeviri, yanlış kitap dili veya ilerleme kaybı varsa yayımlama.

## Riskler ve bağımlılıklar

| Risk | Önlem |
|---|---|
| Karışık dil, yanlış çekim | Arayüz katalog denetimi, motor fixture’ı ve editör onayı |
| İlerleme, kayıt veya seri kaybı | Varyant, sürüm ve geçmiş katalog kimlikleri, eski istemciyle yükseltme testi |
| İçerik yayını çevrimdışı okumayı keser | Aynı dilde yerleşik ve son doğrulanmış yedek, imzalı geri alma provası |
| Tarih veya fiyat yanlış bölgeden gelir | İngilizce arayüz, Türkçe kitap ve Türkiye bölgesi bileşimini test et |
| İngilizce içerik hacmi yayın tarihini etkiler | Faz 3 başında yaş, mod ve karakter kapsamasını say ve editör kapasitesini planla |

Faz 1 diğer fazların ortak sözleşmesidir. Arayüz ve motor bu adımdan sonra bağımsız ilerleyebilir. Firebase yayını motorla paket sözleşmesini paylaşır. Okuyucu arayüz ve kitap dili çözümüne, dağıtım tüm fazların kabulüne bağlıdır. iOS, StoryEngine, içerik editörü, Firebase ve App Store Connect sahipleri devreye girer.

Faz 1’e eski profil, kitap ve seri kayıtlarından alınan test örnekleriyle başla. İngilizce varyantını ve açılış seçkisini çeviriye başlamadan karara bağla.
