# MagicPaper — lansmana hazır güçlü ürün

17 Kasım 2026 · Strateji ve araştırma taslağı · Batuhan'ın hedefi: lansmana hazır güçlü ürün.

Bu belge STARTUP_PLANI, VIZYON_PLANI ve EVREN_PLANI'nı değiştirmez. Bunların üstüne lansman için karar ve doğrulama sırası koyar. Uygulama değişikliği yapılmadı. Süreler tek geliştirici + kurucu + gerektiğinde editör/illüstratör varsayımıyla yaklaşık iş haftalarıdır; yayın tarihi taahhüdü değildir. Kullanıcı sayısı, bütçe ve cihazdaki son durum bilinmiyor.

## Araştırma güncellemesi · 17 Kasım

Batuhan eski paywall ve metriklerin önceki ürün düşüncesinden kaldığını, bugünkü sistemin monetizasyonunun henüz tasarlanmadığını belirtti. L0'ın ilk araştırması `docs/research/MONETIZASYON_ARASTIRMASI_2026-11-17.md` içinde. Eski fiyat, kota ve huni yeni ürün gereksinimi sayılmayacak. Tek üyelik + kart istemeyen küçük içerik denemesi önerisi karşılaştırıldı; henüz uygulama kararı değil.

Yeni kanıt: `FamilyFeatureAccess` aile sesi/davet/paylaşım/e-postayı, `IllustratedBookAccess` hazır sahneli kitapları Release'te kapatıyor. Bu faydalar lansman teklifine yazılamaz. Güncel `ACCOUNT_SYNC.md`, E4 ile heroes/starWallets senkronunun kodda eklendiğini gösteriyor; özel günler yerel kalıyor. Canlı Firestore kural deploy'u ayrıca doğrulanmalı.

## 1. Ana karar

MagicPaper'ın lansman vaadi: **Çocuğunun kahraman olduğu, birlikte okumayı isteyeceğiniz bir masal dünyası.** Bu bir konumlandırma önerisi; mevcut marka kuralını değiştirmez.

İlk pazarlama odağı Türkiye'de Türkçe okuyan, 4–6 yaş çocuğuyla birlikte kitap okuyan aileler olsun. Uygulamanın mevcut 3–10 yaş kapsamı korunur; her bandın sunduğu içerik ayrıca doğrulanır. İlk pazarlama odağının dar olması diğer çocukların özelliklerini kaldırmak anlamına gelmez.

İlk kullanımda fark: çocuğa ait bir masal. İkinci kullanımda fark: tanıdık karakter ve dünya. Bir hafta sonra fark: aile tarafından yeniden istenen okuma anı. Rozet sayısı ve oturum süresi ana başarı ölçütü değildir.

## 2. İncelemenin somut bulguları

| Bulgu | Kanıt | Lansman kararı |
|---|---|---|
| Paywall ayda 1/5 görselli masal satıyor; Release bulut görsel yolu sabit kapalı | MagicPaper/Screens/PaywallView.swift; StoryEngineBridge/CloudIllustrationAccess.swift | P0: kullanılamayan fayda hiçbir satış yüzeyinde bulunamaz. Görsel motoru açmak yerine mevcut faydaya göre teklif düzeltilir. |
| Yetki politikası zaten var ve servisler tarafından çağrılıyor | Services/Entitlements/LiveEntitlementService.swift ve StubEntitlementService.swift | Eski EVREN_PLANI'ndaki “hiçbir yerden çağrılmıyor” ifadesi güncel kodla örtüşmüyor. Baştan yazım yerine tüm giriş noktalarında uygulandığı doğrulanır. |
| Huni kimliksiz olaylar gönderiyor; firstWeek ancak 7. gün sonrası açılışta kaydoluyor | StoryEngineBridge/MPFunnel.swift: appOpened, flush | Tek başına D7 retention hesaplanamaz. Geri dönmeyenleri kapsayan pilot takibi gerekir. Veri gönderimi mevcut onay ve bayrak koşullarında kalır. |
| Dört yaş bandı içerik olarak var; konu erişimi daha dar | OfflineStoryService.servedBand; docs/EVREN_PLANI.md E5–E6 | “Her yaşta her mod/konu” vaadi verilmez. 3–4'te macera blueprint'i ve bazı bantlarda konu çeşitliliği ayrıca incelenir. |
| Özel gün metinleri taslak; Küçük akışta seçim yok | EVREN_PLANI E6 | Varlığını bitmiş ürün kanıtı sayma; editör onayı ve cihaz gözlemi gerekir. |
| Son fazlarda SE/Pro Max, AX5, koyu ve VoiceOver açıkları kayıtlı | PROJE_HAFIZASI: rozet, ebeveyn sadeleşmesi, iki kademe | Belgelenmiş açıklar cihazda yeniden üretilip kapanmadan kalite iddiası yapılmaz. |
| İlk masal, hesap, analitik ve ses politikası hakkında tarihsel kararlar farklı | AGENTS.md; STARTUP_PLANI; YAYIN; PROJE_HAFIZASI | Güncel kod + Release bayrakları + yayın metinleri tek tabloda eşleştirilir. Tarihsel plan davranış kanıtı değildir. |

Bu tur statik incelemedir; derleme, simülatör, ödeme ve canlı servis testi yapılmadı. Son test sayıları tarihsel kayıttır, bugün alınmış sonuç değildir.

## 3. Üç yol ve tercih

| Yol | Getiri | Maliyet / risk | Karar |
|---|---|---|---|
| A — Görsel gösteriş: her sayfaya yeni görsel, yeni dünyalar, daha fazla animasyon | Tanıtımda görünür yenilik | Tutarlılık, içerik ve operasyon yükü; çekirdek kaliteyi kanıtlamaz | Lansman öncesi seçme |
| B — Güvenilir kişisel masal kitabı: güçlü metin, sade çocuk akışı, tutarlı kimlik, sağlam kitaplık | Ana vaadi doğrudan güçlendirir | Editörlük ve aile gözlemi gerekir | Önerilen yol |
| C — Hediye ve basılı kitap merkezli yayın | Duygusal değer, sipariş geliri potansiyeli | Baskı, teslimat, destek ve marj operasyonu | Dijital pilot sonrasında küçük deney |

Rakiplerin kendi ürün sayfalarında Wonderbly kişiselleştirilmiş kitap/hediye; Readmio birlikte okuma ve ses; Storywizard aileyle hikâye ve illüstrasyon yaratma sunuyor. Bunlar ürün beyanlarıdır; kalite, gelir veya kullanıcı tutma kanıtı değildir. Çıkarım: “kişiselleştirilmiş masal” tek başına yeterli farklılaşma olmayabilir. MagicPaper'ın sınanacak üstünlüğü Türkçe anlatı kalitesi + devam eden kişisel dünya + sade birlikte okuma deneyimidir.

## 4. Ürün imzası: üç an

1. **Bu kitap benim.** İthaf, çocuğun adı ve hikâyede anlamlı rol. Sadece adı değiştirilmiş metin yeterli değil; karakterin eylemi sonucu değiştirmeli. Kimlik mevcut Character Bible/HeroLook çalışmasıyla uyumlu olmalı.
2. **Bu dünyayı tanıyorum.** Mevcut hafıza, seri ve yol arkadaşları kullanılır. Önceki masala yapılan gönderme gerçekten bitirilmiş hikâyeye dayanmalı; yanlış anı üretilmemeli. Yeni hafıza grafiği kurulmaz.
3. **Birlikte bitirdik.** Okuyucu ve kısa sohbet anı öne çıkar. Gece sakin kapanış; gündüz kutlama okumanın önüne geçmez. Mevcut Konuşalım sorularının uygunluğu incelenir; yeni bir sınav veya oyun döngüsü eklenmez.

Birlikte sohbet yaklaşımı dialogic reading kaynaklarıyla uyumludur; MagicPaper'ın eğitsel etki gösterdiği anlamına gelmez. Uyku iyileştirme veya gelişim sonucu vaat edilmez.

## 5. Sıralı çalışma planı

### L0 — Tek gerçek durum tablosu · 2–3 iş günü

- Satır başına özellik, Release'te erişim, yaş/kademe, veri ve senkron davranışı, satış vaadi, sahibi, kanıt.
- E1–E6'yı yeniden yapma; uygulanan davranışı doğrula. E4 kimlik/senkron kapsamını koddan çıkar.
- P0: veri kaybı, başka çocuğa veri karışması, çalışmayan satın alma/geri yükleme, kullanılamayan faydanın satışı, kapı dışına kaçan işlem. P1: ana görevde yardım ihtiyacı, yanlış yaş içeriği, bozuk okuma düzeni. P2: kozmetik.
- Çıkış: her açık için yeniden üretim adımı ve sorumlu; bilinen P0 için çözüm veya özelliği lansmandan çıkarma kararı.

### L1 — Altın okuma yolu · 1 hafta

Akış: ilk açılış → mevcut giriş/onay düzeni → çocuk → masal → okuma → kapanış → ertesi kullanımda kitabı bulma.

- Önce hesap/önce masal kararını mevcut bayrak ve onay koşullarına göre açıklaştır; onay gelmeden bayrak açma. Hesap zorunluyken de ilk masala erişim ölçülür.
- Küçük deneyiminde ilk masalı başlatma, kaldığı kitaba dönme ve profil değiştirme gözlemlenir. Alt çubuğu otomatik olarak yeniden tasarlama; yanlış dokunuşlar ihtiyaç gösterirse ayrı tasarım kararı çıkar.
- Küçük'te görünmeyen özel gün gibi özelliklerin tanıtımdaki vaatle uyumu sağlanır.
- Uygulama katmanlarını genişçe yeniden yazma; yalnız ana akışı bozan dikişleri düzelt.
- Çıkış: 5 gözlem oturumunun en az 4'ünde aile araştırmacı yönlendirmesi olmadan masalı açar, okur, kapatır ve yeniden bulur. Bu geçici ekip hedefidir, sektör standardı değildir.

### L2 — Masal kalitesi ve tekrar denetimi · 1–2 hafta

- Var olan motor/inceleme araçlarını envanterle; aynı işi yapan yeni araç yazma.
- 4 yaş bandı × 3 mod için mevcut/erişilemez hücreleri işaretle. Erişilebilir hücre başına sabit 10 seed ile en çok 120 masallık ilk korpus; ek risk kümesi: kardeş, Türkçe ad çekimi, özel gün, seri devamı, güvenlik süzgeci, dar havuz. Özel günlerin tüm 8 blueprint'i ayrıca okunur.
- Otomatik kontroller: slot artığı, yanlış ad/çekim, uygunsuz yaş veya mod, kopuk neden-sonuç sinyali, boş/çok uzun sayfa, önceki 7 masalla yapısal ve ifade benzerliği. Otomatik puan tek başına edebi kalite kararı vermez.
- İnsan incelemesi: tüm özel günler + her bandın/modun örnekleri + işaretlenen masallar; ilk tur en az 30 metin. 1–5: akış, çocuğun etkin rolü, doğal Türkçe, yaş uygunluğu, tatmin edici son. Editör ve kurucu puanları ayrı kaydedilir.
- Çeşitlilik: kelime sayısı yerine olayın çözümünü, engel türünü ve sonu karşılaştır. Aynı hikâyenin nesnelerini değiştirerek çeşitlilik iddia etme.
- Çıkış: risk örneklerinde kritik içerik/kimlik hatası sıfır; seçilen insan örneklerinin en az %90'ı her boyutta 4/5. Bunlar önerilen kabul eşikleridir; inceleyenler arası uyuşmazlık ayrıca kaydedilir. Başarısız hücre düzeltilir veya lansman vaadinden çıkarılır.

### L3 — Güvenilir kütüphane ve dürüst teklif · yaklaşık 1 hafta

- Kayıt → yeniden açılış → güncelleme → giriş/çıkış → ikinci cihaz → çakışma → profil silme → tüm verileri silme senaryoları. Özel günlerin yerel kaldığı, kahraman/yıldız cüzdanı senkronunun E4 ile kodda eklendiği açık yazılır; canlı kural deploy’u ve iki cihaz davranışı doğrulanmadan bulutta sorunsuz çalıştığı iddia edilmez.
- E7'nin devamı: yetki servisi/politikası tüketicilerini izleyerek oluşturma, seri, yeniden okuma, satın alma ve restore yollarını doğrula. Mevcut kitabı okumak abonelik düşüşünde korunur.
- Teklif önerisi: gerçekten açık faydalarla tek ücretli paket, aylık/yıllık seçenek. Nihai kapsam ve fiyat kurucu kararıdır; bu belge ürünü ya da fiyatı değiştirmez. Görselli kota ve okuma yıldızının aynı anlamda kullanılmasından kaçın.
- Yasal sayfalar, App Store privacy beyanı, ses kaydı ve SDK davranışı eşleşir. Kids Category kararı dışarıda yayınlamanın daha kolay olacağı varsayımına dayandırılmaz; Apple'ın güncel kuralları, gerçek hedef kitle ve metadata birlikte değerlendirilir.
- Çıkış: tanımlanan veri senaryolarında kayıp/karışma sıfır; erişilemeyen satış vaadi sıfır; satın alma ve geri yükleme sonuçları kanıtlı.

### L4 — Tek bütünleşik doğrulama ve kapalı pilot · 2 hafta

- Repo kuralına göre uygulama/motor/kurallar testleri ve simülatör matrisi planın uygulama işleri bitince tek son doğrulama turunda çalıştırılır. Ara adımlarda kod incelemesiyle ilerlenir. Son turda hata çıkarsa düzeltme ve gerekli yeniden doğrulama kayıt altına alınır; kırmızı sonuçla bitmiş sayılmaz.
- Matris: desteklenen en eski iOS + güncel sürüm; küçük ve büyük iPhone; koyu/açık, AX5, Reduce Motion; VoiceOver ile ebeveyn odası; çevrimdışı, ağ kesilmesi ve soğuk açılış. iPad dağıtımda destekleniyorsa temel görevler orada da doğrulanır.
- Önce 5 aileyle görev gözlemi; engeller kapanınca 15 aileyle 14 günlük ev pilotu. Toplam 20 aile: örneğin 4 aile 3–4, 10 aile 5–6, 3 aile 7–8, 3 aile 9–10. Bu araştırma örneklemi istatistiksel pazar kanıtı değildir.
- İlk 5 oturumda sesli düşünme; evde okuma sırasında çocuğu sürekli sorgulama yok. Çocuk videosu toplamak varsayılan yöntem olmaz. Ebeveynden kısa not: kimin önerdiği, nerede durdukları, tekrar isteyip istemediği.
- 2., 7. ve 14. gün geri dönmeyen ebeveynlere de ulaş; bu temasları Batuhan yapar. Katılmayan/yanıtsız aileleri paydadan düşürme; bilinmeyen olarak ayrı göster.
- Çıkış: aşağıdaki lansman kapısı ve kurucu yayın kararı. Harici yükleme/gönderim bu planın parçası olarak yapılmadı.

## 6. Karar panosu

| Ölçüt | Tanım | Önerilen pilot kapısı |
|---|---|---|
| İlk değer | Davet edilen tüm ailelerden ilk masalı bitirenler; erişim sorunu ayrıca raporlanır | En az 16/20 |
| Tekrar okuma | İlk 7 günde en az 3 farklı gün masal bitiren aile / 20 | En az 12/20 |
| Çocuğun isteği | Ebeveynin kaydettiği en az bir kendiliğinden tekrar talebi | En az 10/20; gözlem türü açık |
| Kullanılabilirlik | İlk 5 gözlemde yardım almadan altın yolu bitirme | En az 4/5 |
| Güven | Veri kaybı, profil karışması, kapısız kritik işlem, yanlış satış vaadi | Bilinen açık sıfır |
| İçerik | Yukarıdaki insan incelemesi | En az %90 kabul; kritik hata sıfır |

Eşikler MagicPaper için önerilmiş karar kurallarıdır; rakip kıyası veya araştırma sonucu değildir. Tek bir eşik güçlü ürün/pazar uyumunu kanıtlamaz. 20 ailede bir ailenin %5 etkisi olduğu raporda görünür tutulur.

Mevcut MPFunnel'da olaylar aileye bağlanamadığı ve gönderim paylaşım/onay/girişe bağlı olduğu için farklı olay sayılarının oranı tam kohort dönüşümü değildir. firstWeek geri dönenlerden gelir; geri dönmeyenlerin haftasını göstermez. Pilot günlükleri ve kurucunun aile takibi tamamlayıcıdır; yeni izleme SDK'sı gerekmez.

## 7. Lansman kararı ve 90 gün

- Yaklaşık hafta 1–5: L0–L3. Aynı anda en fazla bir ana uygulama işi; içerik değerlendirmesi hazırlığı bağımsız yürüyebilir.
- Yaklaşık hafta 6–7: L4 doğrulama ve pilot. Hata büyüklüğüne göre süre uzar.
- Hafta 8–9: pilotun en sık tekrar eden iki sorunu; yeni büyük özellik yok. Gerekli son doğrulamalar değişen alanlarla sınırlı.
- Hafta 10–13: kapılar geçilirse kontrollü lansman; haftalık destek/terk incelemesi. Geçilmezse gecikme nedeni ve düzeltme kapsamı açıkça kaydedilir.
- Her uygulama dilimi ayrı kısa tasarım + dosya bazlı uygulama planıyla başlar. Bu belge bütün kapsamı tek dev değişikliğe dönüştürmez.

Lansman kararı: P0 açık yok, kabul matrisi tamam, içerik kapısı geçti, pilot eşikleri değerlendirildi, metadata/ürün/ödeme aynı şeyi söylüyor. Aileler yeniden istemiyorsa daha fazla rozet veya dünya eklemek ilk yanıt olmaz; masal kalitesi ve okuma anı yeniden incelenir.

## 8. Lansman sonrasına bırakılan fikirler

- **Aileden kitap:** mevcut aile sesi + yıllık/PDF ile bir kişisel hatıra. Önce dosya ve baskı kalitesi; 10 kitaplık elle yürütülen E8 pilotu. Sipariş sistemi kurma.
- **Editör imzalı küçük seçki:** mevcut Original akışında bir güçlü dünya ve düzenli kalite; yayın sayısını büyütmek zorunluluk değil.
- **Yaşa göre gerçekten farklı anlatı:** yalnız cümle uzatmak yerine çocuğun eylemi ve çözüm biçimini farklılaştıran yeni içerik; korpus değerlendirmesi hangi bandın yatırım istediğini gösterir.
- Yeni ülke, yeni dil, canlı görsel üretim, sohbet, sosyal ağ, büyük mimari dönüşüm bu lansmanın kapsamı değil.

## 9. Kaynaklar ve sınırlar

17 Kasım 2026'da incelenen birincil ürün/kurum sayfaları:

- Wonderbly: https://www.wonderbly.com/ — kişiselleştirilmiş kitap ve yayıncı konumu.
- Readmio: https://www.readmio.com/ — okuma ve ses odaklı ürün konumu.
- Storywizard: https://www.storywizard.ai/families — aileyle hikâye/illüstrasyon yaratma konumu.
- Apple App Review Guidelines: https://developer.apple.com/app-store/review/guidelines/ — özellikle 1.3, 2.3.8 ve 5.1.4; ebeveyn kapısı veri işleme onayı yerine geçmez.
- Apple Kids: https://developer.apple.com/kids/ — yaşa uygun deneyim ve ebeveyn kapıları.
- Apple kategori seçimi: https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating — Kids seçiminin onay sonrası değiştirilememesi.
- Victoria eğitim kurumu, Reading with children: https://www.vic.gov.au/literacy-teaching-toolkit-early-childhood/teaching-practices-interacting-others/reading-children — birlikte etkileşimli okuma pedagojisi; ürün etki kanıtı değildir.

Araştırma fiyat/gelir tahmini içermez; rakipler uygulama içinde denenmedi. Canlı yayın ayarları, politikaların güncel deploy'u ve App Store Connect bu turda incelenmedi. Belgede eski kayıtlara dayanan iddialar doğrulanacak iş olarak işaretlendi. Onay bekleyen ürün önerileri mevcut kararları kendiliğinden yürürlükten kaldırmaz.
