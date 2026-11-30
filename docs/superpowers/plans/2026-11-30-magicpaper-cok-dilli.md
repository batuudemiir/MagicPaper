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

## Tam entegrasyon için kodlama sırası

Başlangıç dalı `codex/design-system-catalog@db082e4c`. Açılış çözümleyicisi, profil ve seri dil alanları ile yazma öncesi dil kontrolü bu dalda mevcut. İngilizce yayın listesinde kapalı. Yazma yolu yalnızca Türkçe metin üretiyor. Her iş ayrı bir commit ve kabul kanıtıyla kapanır. İngilizce pilot yalnızca geliştirme veya TestFlight yapılandırmasında açılır.

| Sıra | Teslimat | Bağımlılık |
|---|---|---|
| 1 | Türkçe referans verisi ve dil sözleşmesi | Mevcut altyapı |
| 2 | İngilizce arayüz ve profil seçimi | 1 |
| 3 | Çevrimdışı İngilizce pilot ve yayın kapsamı | 1 |
| 4 | İngilizce seri ve kayıt uyumluluğu | 3 |
| 5 | İngilizce hazır içerik ve yayın paneli | 1, katalog sözleşmesi için 3 |
| 6 | Okuyucu ve sistem yüzeyleri | 2, 3 |
| 7 | Uçtan uca kabul, yayın ve geri alma | 1–6 |

### 1. Mevcut kayıtlarla geçişi doğrula

Eski istemci profil dilini göndermezse yeni istemci cihazdaki bilinen tercihi korur. Tercihi hiç görmemiş cihaz ve eski istemcinin sunucuya tam kayıt yazması hâlâ birlikte doğrulanmalı. Bu kontrol genel yayından önce tamamlanır.

- [ ] `StoryContextBuilder.swift`, `OfflineStoryService.swift`, `OfflineStoryMapper.swift` ve `Account/FamilyLocalStore.swift` için eski profil, kitap, açık seri, ilerleme ve ses kaydı örnekleri hazırla. Var olan dil alanlarını kullan. Dil alanı bulunmayan Türkçe kayıtları mevcut kimlikleriyle aç.
- [ ] Bir eski istemci ile bir yeni istemcinin profil yazmasını dene. Dil tercihi kaybolursa İngilizce profil seçimini yayına almadan önce yazma sözleşmesini düzelt. Öncelik, çevrimdışı iki cihazın yaptığı değişiklikler çakıştığında da sınanır.
- [ ] Kabul. Aynı seed ile Türkçe referans çıktısı değişmez. Desteklenmeyen açık dil isteğinde kitaplık yazımı ve hak tüketimi gerçekleşmez. Türkçe sürümden yükseltmede son sayfa korunur.

### 2. İngilizce arayüzü bağla

İlk katalog Türkçe kaynak diliyle eklendi. Uyku modu metinleri İngilizceye taşındı ve katalog derlendi. İlk masal ve masal yazma hata ekranları aynı kataloğu kullanır. Debug çalıştırmasına `-MP_EnglishInterface` ekleyerek çevrilen ekranları İngilizce aç. Bu ayar kayıtlı cihaz tercihini değiştirmez. Diğer ekranlar, uzantılar ve cihazdaki görünüm doğrulaması bu işin kalan kapsamı.

- [ ] `MagicPaper.xcodeproj/project.pbxproj`, `MagicPaper/MagicPaperApp.swift` ve `MagicPaper/Helpers/MPAppLanguage.swift` ile uygulama ve uzantı hedeflerine uygun String Catalog kaynaklarını ekle. Türkçeyi kaynak ve geri dönüş dili olarak doğrula. Arayüz dili ile tarih, saat ve para birimi biçimini ayrı çöz.
- [ ] İlk açılış, ana sayfa, profil, Masallar, Kitaplık, yazma, hesap, ebeveyn kapısı, abonelik, sistem izinleri ve VoiceOver metinlerini taşı. Zorunlu anahtar, çoğul ve yer tutucu denetimlerini CI’a ekle. Ebeveyn ayarından cihaz diline dönülebilsin. Çocuk profili seçimi yeni masallara uygulanır.
- [ ] Kabul. İngilizce yayımlandığında İngilizce cihazda yeni kurulum ve yükseltme otomatik İngilizce açılır. Türkçe cihaz Türkçe açılır. Destek dışı cihaz dili Türkçeye döner. Açıkça kaydedilmiş uygulama tercihi cihaz ayarından önce gelir.

### 3. İngilizce masalı uçak modunda yaz

İlk taslak: *A Light for the Path*. Debug çalıştırmasına `-MP_EnglishStoryPilot` ekleyip 5–6 yaş, Macera ve Tarçın ile masal iste. Konu, özel gün ve aile karakteri seçilmez. Pilot paketi ve Türkçe dilbilgisi kontrolleri geçti. Uygulamada yazma, kapak, kayıt, yeniden açma ve ses henüz cihazda doğrulanacak.

- [ ] `StoryEngine/Sources/StoryEngine/Offline/OfflineStoryComposer.swift`, `Content/ContentCatalogLoader.swift` ve paket kaynaklarında ortak seçim ve anlatı planıyla dile özgü metin işlemenin sınırını belirle. Önerilen pilot 5–6 yaş, tek mod, tek arkadaş. Pilot için başlık, sayfa, ad kullanımı ve tekrar cümleleri İngilizce yazılır.
- [ ] Pilot isteğini `StoryGenerationManager.createStory` üzerinden normal yazma akışına bağla. Motorun kullandığı dili mevcut `Story.language` alanına kaydet. Sadece pilot kapsamındaki kombinasyonları sun. Diğer İngilizce istekleri kullanıcıya açıklayıp kitap kaydetmeden durdur.
- [ ] Pilot sesli editör incelemesinden sonra İngilizce katalog kapsamını yaş, mod, beş arkadaş ve sunulan konu seçenekleriyle genişlet. Açık yer tutucu, eksik içerik, yanlış görsel veya dil karışması yayın hatasıdır.
- [ ] Kabul. İngilizce masal uçak modunda yazılır, kaydedilir ve yeniden açılır. Ürün ekranında sunulan bütün İngilizce seçimler karşılanır. Türkçe referans çıktıları geçer.

### 4. Seri dilini ilk masala bağla

- [ ] `StoryEngineBridge/SeriesManager.swift` ve `StorySeries.swift` içinde seri oluşturma, açma, yeniden oluşturma ve aile karakteri silme yollarının serinin kayıt dilini kullanmasını sağla. İngilizce seri seçeneğini bütün bu yollar hazır olduğunda aç.
- [ ] Kabul. Profil dili değişse de açık seri aynı dilde, doğru sayfa ve sırada sürer. Eski seri Türkçe açılır. İngilizce bölüm başka dilde yeniden yazılmaz.

### 5. İngilizce içerik akışı ve panel

- [ ] `StoryEngineBridge/RemoteContent/`, `Scripts/ContentPublisher/` ve `hosting/` altındaki içerik panelinden İngilizce bir taslağın nasıl yayımlanacağını tanımla. İngilizce Günün Masalı, haftalık seçki, Originals ve Klasikler için açılış seçkisini, kapakları, görsel yazılarını ve yerleşik yedeği hazırla.
- [ ] Öneri, mevcut Türkçe v1 uç noktasını koruyup yeni istemcide dil başına imzalı akış kullanmak. Panelde dil, önizleme ve yayın durumu görünür. Türkçe ve İngilizce yayımları ayrı düzenle. Önbellek ve ilerleme, içerik varyantı ve sürümle eşleşir.
- [ ] Kabul. İngilizce içerik uygulama güncellemeden eklenir ve düzenlenir. Türkçe istemci yayını sürdürür. Bozuk veya yanlış dilli paket son doğrulanmış içeriği ezmez. Geçmiş kitap açılır. Bir önceki seçki daha yüksek sürümle geri yayımlanabilir.

### 6. Okuyucu, ses, PDF ve mağaza

Okuyucu ve Uyku modu ses isteğinde kayıtlı kitap dilini kullanıyor. Ses bulunamadığında durum gösteriliyor. PDF kapağı, ithaf ve künye Türkçe veya İngilizceyi kitap dilinden seçiyor. Diğer sistem yüzeyleri ve gerçek cihazda PDF ile ses doğrulaması sırada.

- [ ] `StoryReaderView.swift`, `MPSpeech.swift` ve `MPSleepPlayback.swift` içinde sayfa, sözlük ve uyku sesi için kitabın dilini kullan. Aile kaydına öncelik ver. Uygun ses bulunmadığında kullanıcıya okumaya devam edebileceği bir durum göster. Arama, kelime sınırı ve tahmini okuma süresini kitap diline göre doğrula.
- [ ] `MPStoryPDF.swift`, `MPReminder.swift`, widget hedefi ve App Store metinlerini gözden geçir. Paylaşılan belge kitabın dilini, bildirim ve widget arayüz metinlerini uygulama dilini kullanır. Satın alma ve geri yüklemede mağazanın fiyatı, para birimi ve deneme koşulları korunur.
- [ ] Kabul. Türkçe arayüz İngilizce kitabı İngilizce, İngilizce arayüz Türkçe kitabı Türkçe seslendirir. PDF ve bildirim doğru başlığı taşır. Paywall, sistem izinleri ve VoiceOver metinleri iki dilde okunabilir.

### 7. Yayın kararı

Güncel doğrulama engeli: iOS derlemesi, yerel paket önbelleğiyle yeniden denendiğinde de swift-protobuf alt modüllerini GitHub’dan alamadı. CoreSimulator bağlantısı da reddedildi. StoryEngine ve String Catalog ayrı doğrulandı.

- [ ] SwiftPM, Xcode, Firebase kuralları ve yayımlayıcı testlerini koş. TestFlight’ta temiz TR/EN kurulum, Türkçe sürümden yükseltme, destek dışı cihaz dili, iki çocuk, açık seri, iki cihaz, uçak modu, bozuk yayın, satın alma ve geri yüklemeyi doğrula. Küçük ve büyük ekran, büyük metin ve gerçek cihazda ses kontrolü yap.
- [ ] Sonuçları yayın kaydına ekle. İngilizce editör onayı, eksiksiz zorunlu çeviriler ve geçiş senaryoları tamamlanınca `MPAppLanguage.releasedLanguages` içinde İngilizceyi aç. İçerik ve uygulama sürümünü eşleştir. Sorunda yeni İngilizce edinimini durdurma ve mevcut kitapları erişilebilir tutma yöntemini TestFlight’ta prova et. Uygulama kaynaklarındaki bir hata için düzeltme derlemesi, içerik hatası için imzalı geri alma yayını gerekir.

İlk uygulama paketi, Türkçe referans kayıtlarıyla geçişi doğrulamak ve ardından editör onaylı tek bir İngilizce masalı yazma, kaydetme ve okuma yolundan geçirmek. İngilizce varyantı ve açılış seçkisi, toplu çeviri başlamadan belirlenir.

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
