# MagicPaper çok dilli uygulama planı

**Hedef.** Ebeveynin arayüz ve çocuk başına okuma dilini seçebildiği, masal yazma, yayın, okuma, ses ve paylaşım akışlarının uçtan uca çalıştığı çok dilli bir MagicPaper sürümü çıkar.

**Gerekçe.** Ebeveyn uygulamayı kendi dilinde kullanırken çocuk başka bir dilde okuyabilmeli. Dil değişiminde aile kitaplığı, okuma ilerlemesi ve seri devamlılığı korunmalı.

**Kapsam.** L, haftalar. İlk yayın için Türkçe ve İngilizce öneriliyor. Çeviri ve editör süresi içerik envanteriyle tahmin edilir. Daha fazla dil aynı sözleşmeyle eklenebilir.

**Kaynak tabanı.** main@e42d4cc4. Uygulama kökünde tr_TR sabit. StoryContext dil taşımıyor, OfflineStoryComposer Türkçe metin işleyicisini kullanıyor. ContentFeed şema 1 tek katalog referansı taşıyor. MPSpeech ile uyku modu Türkçe ses varsayıyor. main ağacında String Catalog veya lproj yok. Dalga 1 adayı yayın kapsamı olarak varsayılmadı.

## Mimari kararlar

- Arayüz dili cihaz tercihi, okuma dili çocuk profili tercihi, kullanılan masal dili kitap ve seri kaydının özelliğidir. Tarih, saat, para birimi ve takvim kendi bölge bağlamlarını kullanır.
- Önerilen sözleşme: StoryLanguageTag (BCP 47), AppLanguagePreference (Sistem, Türkçe, İngilizce), LocalizationContext, StoryContext.storyLanguage, Story.languageTag, StorySeries.languageTag ve profil için preferredStoryLanguageTag.
- Mevcut kurulum ve dil alanı bulunmayan doğrulanmış eski Türkçe kitap ilk geçişte Türkçe kalır. Yeni kurulum sistemin desteklenen dilini kullanır, diğer durumda Türkçeye döner. Profil dili yeni kitapları etkiler. Açık kitap ve seri kayıt dilinde sürer.
- Yayınlanmış kitabın mantıksal kimliği ile dil varyantı ve sürümü ayrı tutulur. Tarihsel Türkçe kimlik ve ilerleme eşleşmeleri korunur. Desteklenmeyen yazma yolunda farklı dil açık seçimle kullanılır. Bir dilde eksik kitap o dilin rafından çıkar.
- Çocuk adı, aile kayıtları ve masal metni tanılama verisine girmez. İleri sürümden gelen bilinmeyen dil etiketi senkron turunda korunur.

## Adımlar

### 1. Dil modeli ve eski veri geçişi · M

Dosyalar: MagicPaper/MagicPaperApp.swift, MagicPaper/Models/Story.swift, MagicPaper/Services/ProfileManager.swift, MagicPaper/StoryEngineBridge/{StoryContextBuilder.swift,StorySeries.swift,Account/SyncModel.swift,Account/FamilySyncService.swift}, firebase/firestore.rules. Yeni kaynak önerileri MagicPaper/Localization/LocalizationContext.swift ve StoryEngine/Sources/StoryEngine/Domain/StoryLanguageTag.swift.

- [ ] Eski yerel profil ve masal, eski ve yeni Firestore belgesi, bilinmeyen etiket ve iki dilli iki çocuk için fixture hazırla.
- [ ] Dil çözümünü yazma isteğine ve saklanan masala bağla. Eski istemcinin Firestore yazımlarını kontrol et, yeni alanların silinmesini önle.
- [ ] Kabul: İki cihaz eşitlenir. Eski masal aynı sayfada ve dilde açılır. Profil tercihi kardeşe sıçramaz. Dil değişikliğinde açık seri aynı dilden sürer.

### 2. Arayüz yerelleştirmesi · L

Dosyalar: MagicPaper.xcodeproj/project.pbxproj, MagicPaper/MagicPaperApp.swift, MagicPaper/{Screens,Views,DesignSystem}/, MagicPaper/Info.plist. Yeni kaynaklar Localizable.xcstrings ve InfoPlist.xcstrings.

- [ ] Metin envanteri çıkar. Onboarding, Ana Sayfa, Masallar, Kitaplık, yazma, okuyucu, ebeveyn ve hesap akışlarını String Catalog’a taşı. Hata, boş durum, izin açıklaması, VoiceOver, çoğul ve interpolasyonları dahil et.
- [ ] Arayüz tercihini onboarding ve ebeveyn ayarlarına bağla. Türkçe ve İngilizce çocuk dili için çevirmen bağlamı ekle. Bölgeye bağlı biçimlendirmeyi sabit Türkçe ayarlardan ayır.
- [ ] Kabul: İlk açılıştan masalın sonuna ve hesap silmeye kadar iki dilde akış tamamlanır. Zorunlu anahtarlarda eksik çeviri ve yer tutucu uyuşmazlığı sıfırdır.

### 3. Çevrimdışı masal motoru · L

Dosyalar: MagicPaper/Services/StoryGenerationManager.swift, MagicPaper/StoryEngineBridge/{OfflineStoryService.swift,OfflineStoryMapper.swift,SeriesManager.swift}, StoryEngine/Sources/StoryEngine/{Offline,Content,Resources,Services/TurkishGrammar.swift}, StoryEngine/Tests/StoryEngineTests/.

- [ ] Türkçe referans çıktıları ve dil başına kapsam fixture’ları hazırla. Ortak seçimi ve anlatı planını koru. Başlık, hitap, çekim, hatırlatma, ithaf, sözlük, tekrar dizisi ve sakin kapanışı dile özgü sağlayıcılara bağla.
- [ ] İngilizce yerleşik katalog için yaş bantları, modlar ve beş arkadaş matrisi oluştur. Eksik içerik ve çözümlenmemiş yer tutucuyu yayın hatası yap.
- [ ] Kabul: Yayınlanan kombinasyonlar uçak modunda doğru dilde masal yazıyor. Türkçe çekimler, görsel eşlemesi ve seri regresyonları geçiyor. İngilizce kitaplar yaşa uygunluk ve uyku kapanışı dahil editör onaylı.

### 4. Masallar içeriği ve Firebase · L

Dosyalar: MagicPaper/StoryEngineBridge/{RemoteContent,CatalogHistory}/, MagicPaper/Screens/Gunluk/Model/, Scripts/{ContentPublisher,ClassicsCatalog}/, hosting/public/content/, docs/REMOTE_CONTENT.md.

- [ ] Eski Türkçe v1 akışını mevcut adreste koru. Yeni istemci için dil başına imzalı v2 akışı tasarla. Paket, akış ve önbellek dil ve sürüm anahtarını taşır. Dil değişimi sırasında önceki isteğin geç tamamlanması yeni rafı ezemez.
- [ ] Günün masalı, haftalık seçki, Originals, Klasikler, kapaklar, görsel üzeri yazılar ve yerleşik yedekleri kapsa. Yayın aracı dil kapsamı, imza, kitap referansı, görsel ve lisans bilgisi kontrol etsin. Tarihsel kitap yeniden açılabilsin.
- [ ] Kabul: Eski istemci v1’i okuyor. Yeni haftalık seçki uygulama güncellemeden değişiyor. Yanlış dil, bozuk imza veya kesilen indirme son geçerli paketi ezmiyor. Geri alma daha yüksek sürümlü imzalı yayınla doğrulanıyor.

### 5. Okuyucu, erişilebilirlik ve sistem yüzeyleri · L

Dosyalar: MagicPaper/Screens/{MPSpeech.swift,MPStoryPDF.swift,MPVocabulary.swift,MPReminder.swift,MPYearbook.swift,StoryReader,SleepMode,Library}/, MagicPaper/StoryEngineBridge/Surfaces/MPSurfaceSync.swift, MagicPaperWidgets/, MagicPaper/Products.storekit, MagicPaper/Services/RevenueCatManager.swift.

- [ ] TTS, kelime vurgusu, Unicode sınırları, arama ve okuma süresini kitap diline bağla. Aile kaydı sayfa varyantıyla çözülür. Ses bulunamazsa aynı dildeki mevcut seçenekleri dene ve durumu göster.
- [ ] PDF, künye, widget, bildirim ve paylaşımı yerelleştir. Dil değişiminde widget zaman çizelgesini yenile, bildirimleri güncelle. Mağaza açıklamaları, ekran görüntüleri, ürün adları, deneme ve abonelik metinlerini iki dilde hazırla.
- [ ] Kabul: İngilizce arayüzde Türkçe kitap Türkçe okunur ve PDF doğru çıkar. Bildirim ve widget doğru kitabı açar. Satın alma ve geri yükleme her iki dilde tamamlanır, fiyat mağazadan gelir.

### 6. Yayın kabulü · M

Dosyalar: MagicPaperTests/, StoryEngine/Tests/StoryEngineTests/, firebase/tests/rules.test.mjs, .github/workflows/{ios-build.yml,ekran-goruntuleri.yml}, docs/REMOTE_CONTENT.md.

- [ ] Uygulama planı tamamlandığında SwiftPM, Xcode, Firebase ve yayımlayıcı testlerini çalıştır. CI’da katalog kapsamı, yer tutucu, hedef üyeliği ve paket imzasını denetle. iPhone SE ve Pro Max, açık/koyu, en büyük Dynamic Type, VoiceOver, uzun metin ve gelecekteki RTL desteği için sahte yerelleştirme kontrolü yap.
- [ ] TestFlight’ta sıfırdan TR/EN kurulum, Türkçe geçmişten yükseltme, iki çocuk, seri ortasında dil değişimi, uçak modu, bozuk akış, eski/yeni cihaz ve aboneliği doğrula.
- [ ] Kabul: Zorunlu akışların tamamı iki dilde geçiyor ve editör içeriği onaylıyor. Kademeli yayında dil bazında eksik metin, masal yazma hatası, içerik geri dönüşü ve çökme izleniyor. Sorunda yeni dilin edinimi durdurulurken mevcut kitaplar açık kalıyor.

## Riskler ve bağımlılıklar

| Risk | Önlem |
|---|---|
| Karışık dil, yanlış çekim | Arayüz katalog denetimi, motor fixture’ı ve editör onayı |
| İlerleme, kayıt veya seri kaybı | Varyant, sürüm ve geçmiş katalog kimlikleri, eski istemciyle yükseltme testi |
| İçerik yayını çevrimdışı okumayı keser | Aynı dilde yerleşik ve son doğrulanmış yedek, imzalı geri alma provası |
| Tarih veya fiyat yanlış bölgeden gelir | İngilizce arayüz, Türkçe kitap ve Türkiye bölgesi bileşimini test et |
| İngilizce içerik hacmi yayın tarihini etkiler | Faz 3 başında yaş, mod ve karakter kapsamasını say ve editör kapasitesini planla |

Faz 1 diğer fazların ortak sözleşmesidir. Arayüz ve motor bu adımdan sonra bağımsız ilerleyebilir. Firebase yayını motorla paket sözleşmesini paylaşır. Okuyucu arayüz ve kitap dili çözümüne, dağıtım tüm fazların kabulüne bağlıdır. iOS, StoryEngine, içerik editörü, Firebase ve App Store Connect sahipleri devreye girer.

İlk uygulama paketi dil sözleşmesi ve eski veri fixture’larıdır. İlk yayın dilleri ve İngilizce editoryal varyantı Faz 1 başında ürün kararı olarak kaydedilir.
