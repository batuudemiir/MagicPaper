# MagicPaper: mevcut üründen monetizasyon tasarımı

17 Kasım 2026 · Araştırma ve karar önerisi; yürürlüğe girmiş ürün kararı değildir.

Batuhan'ın yönlendirmesi: eski paywall ve metrikler önceki ürün düşüncesine ait; bugünkü uygulama için monetizasyon henüz tasarlanmadı. Bu çalışma LANSMAN_KALITE_PLANI L0'ın ilk dilimidir. Eski fiyat, kota ve sayaçları gereksinim kabul etmez. Kod ve belgeler okundu; canlı RevenueCat/App Store Connect, satın alma, simülatör ve sunucu faturaları incelenmedi. Uygulama kodu değişmedi.

## 1. Yönetici kararı önerisi

**Tek ücretli üyelik, aylık ve yıllık dönem; öncesinde kart istemeyen küçük bir kişisel masal deneyimi.** Ücretli değer: daha çok kişisel masal, erişilebilir içerik seçenekleri ve devam eden masal dünyası. Mevcut kitap, çocuğun kimliği, kazanılmış hatıralar ve temel okuma erişimi korunur.

Üyeliği “görsel API kontörü” üzerinden kurmak bugünkü ürünle örtüşmüyor. Cihazdaki metnin marjinal sunucu üretim maliyeti düşük olabilir; editörlük, çizim, geliştirme, senkron ve destek yine maliyettir. Aboneliğin gerekçesi bunların sürdürdüğü güncel içerik ve okuma deneyimi olmalı. Düzenli değer ailelerde görülmezse tek seferlik içerik paketi daha uygun olabilir.

Önerilen ilk deney: aynı cihazdaki tüm çocuk profilleri için ortak, toplam **3 başarılı kişisel masal**. Bu bir başlangıç hipotezidir; eski freeTrialCount=3 kaydının devamı sayılmaz. Hata, iptal, yeniden okuma ve aynı kitabı yeniden açma hak harcamaz. Mevcut kullanıcıların hakları ve kitapları korunarak ayrı göç kararı gerekir. Hesaplar/cihazlar arasında tutarlı ortak hak için yeni güvenilir kayıt gerekir; bugünkü yerel sayacın bunu sağladığı iddia edilmez.

İlk sürümde yeni bulut hak defteri kurmak zorunlu değil: deneme hakkı cihaz bazlı tutulabilir ve yeniden kurmayla aşılması başlangıçta kabul edilen ticari sınırlama olarak belgelenir. Bu durumda “aile başına yalnız üç” denmez. Ücretli üyelik bir cihazdaki tüm profilleri kapsar; farklı Apple hesaplarındaki yetişkinlere otomatik aile paylaşımı vaat edilmez.

## 2. Gerçek ürün ve satışa hazır olma matrisi

| Alan | Kodda bulunan davranış | Release / doğrulama sınırı | Üyelik önerisi |
|---|---|---|---|
| Kişisel metin masalı | StoryCreationFlow.begin → createStory → OfflineStoryService.compose | Bu ana yolda yetki veya eski ücretsiz hak tüketimi görülmedi | Deneme sonrası yeni masal yazma ücretli |
| Kitaplık ve yeniden okuma | Saklanan metin ve okuma ilerlemesi | Cihaz/göç senaryoları L3'te doğrulanacak | Önceden edinilen kişisel kitaplar hep okunabilir |
| Mod, konu ve yol arkadaşı | Yaşa ve içerik uygunluğuna göre seçim | Her bantta her mod/konu mevcut değil | Deneme boyunca mevcut uygun seçenekler açık; üyelikte keyfî yaş/uzunluk kilidi yok |
| Hafıza ve harita | Bitmiş masallardan türetilir | Yeni masal sayısıyla anlam kazanır | Birikmiş hafıza kilitlenmez; yeni hikâyede devamı üyelik değeri |
| Seri | SeriesManager ve günlük bölüm kuralı | Politika/abonelik kontrolü görülmedi | Üyelikle yeni seri başlatma; başlamış seri kalan bölümleriyle tamamlanabilir, hak başlangıçta kaydedilmeli |
| Klasikler ve Original | Katalog/uygulamayla gelen içerik | Original için uzaktan düzenli yayın bugün vaat edilemez | Ücretsiz küçük seçki, üyelikte geniş katalog; hangi başlıkların kaldığı editör listesiyle sabitlenir |
| Özel günler | E6'nın yapılandırılmış içerikleri | Küçük seçim akışında yok; bazı bantlar eksik; metinler taslak | Lansmanda ancak kapsam/editör kapısı geçerse; ana satış maddesi yapılmaz |
| PDF ve yıllık | BookExportView / MPStoryPDF | Ekranda abonelik kapısı görülmedi; baskı kalitesi ayrıca sınanacak | İlk sürümde mevcut kişisel kitapları dışa aktarmak ücretsiz kalsın; ayrıca paket karmaşası yaratma |
| Kahraman, yıldız, rozet | Kimlik, okuma koleksiyonu | heroes/starWallets senkronu E4 ile kodda; kural deploy'u ayrı | Parayla satılmaz; üyelik bitince kaybolmaz |
| Aile sesi, davet, paylaşım, haftalık e-posta | FamilyFeatureAccess altında | Release'te dört özellik de sabit false | Lansman teklifinden çıkar |
| Hazır sahneli kişisel kitap (B2) | IllustratedBookBinder / IllustratedBookAccess | AvatarStore.swift: Debug varsayılan açık; Release false | Lansmanda “her sayfada çocuğun resmi” satma |
| Bulut illüstrasyon/fotoğraf | CloudIllustrationPipeline | CloudIllustrationAccess Release false | Görselli kota ve fotoğraftan kitap satma |

Tablo statik incelemedir. Bir ekranda kapı görülmemesi, canlı ödeme ve bütün olası yolların test edildiği anlamına gelmez. Özellik bayrağı, uygun içerik ve abonelik yetkisi üç ayrı karar olarak kalmalıdır; üyelik satın almak kapalı özelliği kendiliğinden açmamalıdır.

## 3. Teknik borç: yeni modeli uygulamadan önce

1. **Politika var, ana tüketiciler bağlı görünmüyor.** EntitlementPolicy servislerce çağrılıyor; fakat StoryCreationFlow ve createStory yolunda evaluate/consume yok. Eski canCreateStory/useStory kontrolleri güncel metin akışında tüketilmiyor. Sonuç: “3 deneme, sonra 12 saat” kodunun varlığı gerçek ürün kuralı kanıtı değil.
2. **Ürün kimlikleri ayrışıyor.** Products.storekit: com.magicpaper.basic.monthly vb.; RevenueCatManager.productIdentifier: magicpaper_basic_monthly vb. Canlı panel bilinmiyor. Hangi sistem kanonikse diğerleri ona göre hizalanmalı; ürün kimlikleri körlemesine değiştirilmemeli.
3. **Yıllık plan kademe eşlemesi eksik.** updateSubscriptionManager ve activeSubscriptionTier yalnız monthly kimliklerini tanıyor; premium entitlement aktif ama tanınmayan ürün basic'e düşüyor. Tek üyelikte entitlement erişim kaynağı olur, dönem ayrı metadata olur.
4. **Doğrulama kota sıfırlayabilir.** updateSubscriptionManager her etkin CustomerInfo'da purchaseSubscription çağırıyor; bu metot remainingImageStories'i baştan atıyor. Yeni kota modeli kurulacaksa “bilgi yenileme” tüketim bakiyesini yenilememeli. Görsel kota lansmandan çıkacağı için eski sayacı geliştirmeye yatırım yapma.
5. **Fiyat bulunamazsa sabit fiyat gösteriliyor.** Paywall yerel fiyatlara ve yıllık referans değerlere düşüyor. Gerçek ürün yokken satın alma zaten engelleniyor; yine de yeni tasarımda “fiyat yüklenemedi / yeniden dene” durumu kullanılmalı. Fiyat, dönem ve deneme uygunluğu mağaza ürününden gelmeli.
6. **Veri ailesi ile satın alma ailesi aynı değil.** Firebase familyID üzerinden içerik paylaşımı var; RevenueCat anonim yapılandırılıyor, Products.storekit familyShareable=false. Bu yerel test ayarıdır, canlı paylaşım durumunu kanıtlamaz. İkinci yetişkin/farklı Apple hesabı senaryosu ayrıca tasarlanmalı. Mevcut anonim kimlik politikasını yeni araştırma kendiliğinden değiştirmez; çocuk adı/e-posta RevenueCat'e gönderilmez.
7. **Geçişte mevcut aboneler bilinmiyor.** Eski basic/premium/ultimate ürünlerini silmeden önce aktif aboneler ve teklif ayarları okunmalı. Varsa eski haklar korunur; yeni satın alımlar için tek üyelik ayrı offering olarak tasarlanır. Yeni ürüne kendiliğinden fiyat/plan geçişi yapılmaz.

## 4. Pazar araştırması: fiyat etiketi ile aktif teklif ayrımı

17 Kasım 2026'da erişilen sayfalar. App Store IAP listesi eski/özel/promosyon ürünlerini birlikte gösterebilir; listeden hangi iki fiyatın aynı anda seçildiği, deneme uygunluğu veya aktif paywall anlaşılamaz. Aşağıdaki rakamlar MagicPaper için fiyat önerisi değildir.

| Ürün / bölge | Gözlenen kayıt | Öğrenilen / sınırlama |
|---|---|---|
| Kidly / Türkiye App Store | 1 ay ₺219,99; 12 ay ₺899,99; ayrıca daha düşük başka kayıtlar | Türkçe içerik aboneliği için yerel karşılaştırma. Bunları eşleşmiş güncel aylık/yıllık teklif sayıp indirim hesaplama. |
| Moshi / Türkiye App Store | “1 month recurring - standard” ₺299,99; diğer aylık kayıtlar ₺199,99/₺499,99; dönemi açık olmayan Premium kayıtları | Tam içeriğe aylık/yıllık erişim yaklaşımı. “Premium” fiyatlarının süresi bu listeden kesinleşmez. |
| Readmio / ABD App Store | Aylık $5.99 ve $12.99; yıllık $39.99 ve $49.99; lifetime $159 | Örnek fiyatlar ve model çeşitliliği. Türkiye fiyatı doğrulanamadı; USD→TRY çevrimi fiyatlandırma yöntemi değil. |

Moshi'nin resmi yardım sayfası aylık ve yıllık seçeneklerin aynı içerik kapsamını açtığını, aktif fiyatın bölgeye ve teklife bağlı olduğunu belirtiyor. Readmio'nun geliştirici açıklaması ücretsiz başlangıç seçkisi/günün masalı ile abonelik kütüphanesini ayırıyor. MagicPaper için çıkarım: birden çok yapay kademe yerine aynı üyeliğin iki ödeme dönemi anlaşılır olabilir.

RevenueCat 2026 raporu 115.000'den fazla uygulamadan veri kullanıyor; metodolojide ana zaman çerçevesi 2025. D35 indirme→ücretli medyanı hard paywall için %10,7, freemium için %2,1 raporlanıyor. Bu gözlemsel kıyas; kategori, fiyat, edinim kaynağı ve kullanıcı seçimi farklı. “MagicPaper hard paywall koyarsa beş kat kazanır” sonucu çıkarılamaz. Lansman kararı kullanıcı güveni ve tekrar okuma kanıtıyla birlikte verilir.

Kaynaklar:
- [Kidly Türkiye](https://apps.apple.com/tr/app/kidly-bedtime-stories-for-kids/id1576064715)
- [Moshi Türkiye](https://apps.apple.com/tr/app/moshi-kids-sleep-relax-play/id1306719339)
- [Moshi resmi abonelik açıklaması](https://www.moshikids.com/knowledge-base/how-much-is-a-moshi-subscription/)
- [Readmio ABD](https://apps.apple.com/us/app/readmio-kids-books-read-aloud/id1473021827)
- [Readmio ücretsiz içerik hakkında geliştirici yanıtı](https://apps.apple.com/ca/app/readmio-read-aloud-books/id1473021827)
- [RevenueCat raporu ve metodoloji](https://www.revenuecat.com/state-of-subscription-apps)

## 5. Üç modelin karşılaştırması

| Model | Ücretsiz değer | Ücretli değer | Risk / değerlendirme |
|---|---|---|---|
| A: Küçük deneme + üyelik — öneri | Başlangıçta 3 kişisel masal; kalıcı yeniden okuma; ücretsiz editör seçkisi | Yeni kişisel masallar, geniş katalog, yeni seriler | Değeri deneyimletir; hak bittiğinde yetişkine sakin geçiş gerekir. 3 sayısı test edilir. |
| B: Sürekli ücretsiz ritüel + üyelik | Her gün 1 kişisel masal | Günlük ek masal, geniş katalog ve yeni seri | Aile için cömert; tek akşam masalı yeterliyse üyeliğin farkı zayıflayabilir. İleride alternatif deney. |
| C: Tek seferlik içerik paketi | Örnek kitap | Belirli dünya/seçki kalıcı satın alınır | Abonelik itirazını azaltabilir; mağaza ve içerik sahipliği yükü artar. Sürekli değer kanıtlanmazsa değerlendir. |

Klasik/Original başlıklar için abonelik kataloğu ile kalıcı edinilmiş kitap aynı sayılmaz. Öneri: kişisel yazılmış kitaplar ve başlamış seriler kalıcıdır; ücretsiz seçki hep açık, diğer katalog üyelik ister. Üyelik dışında bir başlığı “kalıcı kitabım” diye kaydetme davranışı varsa göçte açıkça korunmalıdır.

İlk lansmanda otomatik yenilenen ücretsiz trial eklemek yerine kart gerektirmeyen içerik denemesi tercih edilir. Sonradan StoreKit trial denenirse ayrı uygunluk, yenileme fiyatı ve ölçüm gerekir. İki farklı “deneme” aynı terim altında birleştirilmez.

## 6. Paywall davranışı önerisi

- İlk açılışta, ilk masalın ortasında ve gece kapanışında teklif gösterme.
- Yeni masal hakkı bittiyse çocuk ekranında satış fiyatı gösterme; yeniden okunacak mevcut kitap ve ebeveyn alanına erişim sun. Satış yalnız ebeveyn kapısından sonra.
- Ebeveyn üyeliği istediği zaman Büyükler için'den açabilir. Kapanışta zorunlu otomatik satış yerine, bağlamı olan isteğe bağlı giriş.
- Tek üyelik, aylık/yıllık iki seçenek. Gerçek toplam tahsilat, dönem, yenileme ve varsa deneme sonrası fiyat görünür. Yıllık fiyatın yanında aylık eşdeğer yalnız yardımcı açıklama olur.
- “En popüler” gibi veri gerektiren etiketler, sahte indirim ve zaman baskısı yok. Çocuk yıldızı/rozeti üyelik aldırma aracı olmaz.
- Başarısız satın alma, kullanıcı iptali, bekleyen işlem ve geri yüklemede aktif hak bulunamaması ayrı durumlardır. Restore çağrısının teknik başarısı “üyeliğin geri geldi” sayılmaz.
- Üyelik iptal edilince mağazanın ücretli dönem sonuna kadar erişim korunur. Süre dolunca yeni ücretli iş durur; kitap/kimlik/hatıra silinmez. Refund/revocation, ödeme sorunu ve offline toleransı ayrı durumlar olarak sınanır.

## 7. Maliyet: ölçülecek girdiler ve karar formülü

Lansmanda sayfa başına LLM/görsel API maliyeti ücretlendirme gerekçesi değil. Esas giderler: editör ve çizim üretimi; uygulama bakımı; Firebase Auth/Firestore/Storage/indirme; destek; Apple/RevenueCat ve vergi etkisi. Mevcut kullanım/fatura olmadan “maliyet sıfır” veya kârlılık rakamı verilemez.

- Apple Small Business Program'a kabul edilmiş uygun hesaplarda komisyon %15; MagicPaper'ın programa dahil olduğu doğrulanmadı. Gerçek mutabakat/proceeds kayıtları esas alınmalı: https://developer.apple.com/app-store/small-business-program/
- RevenueCat genel fiyatlaması aylık izlenen gelir $2.500'e kadar ücretsiz, eşik geçilince izlenen gelirin %1'i. Mevcut hesabın planı ayrıca doğrulanmalı: https://www.revenuecat.com/pricing ve https://www.revenuecat.com/docs/test-and-launch/launch-checklist
- Vergi ve komisyonu brüt TRY fiyatına körlemesine uygulama. App Store proceeds, iadeler ve tahakkuk dönemi muhasebe girdisidir.

Aylık katkı = net mağaza geliri − RevenueCat tahsisli gideri − değişken senkron/depolama/indirme − değişken destek. İçerik/ekip gibi sabit giderler ayrı düşülür. Başabaş ücretli aile sayısı = aylık sabit gider / ücretli aile başına pozitif aylık katkı. Ücretsiz ailelerin servis gideri de toplamda dahil edilir. Yıllık peşin tahsilat 12 ayın tamamının bir ayda kazanıldığı anlamına gelmez.

Duyarlılık tablosu fiyat varsayımıyla değil kullanım girdileriyle kurulmalı: 100/1.000/10.000 aktif kurulum; ücretsizden ücretliye geçiş %1/%3/%5 yalnız senaryo; aile başına okuma/senkron sayısı pilot ölçümü. İlk yenileme görülmeden LTV=ARPU/churn hesabı çıkarma. Reklam bütçesi kararı için gerçek katkı ve edinim maliyeti gerekir.

Aile sesi bugün kapalı; açılırsa ayrı maliyet turu gerekir. Kayıt ayarı 48.000 bit/sn, sayfa sınırı 180 sn: 48.000 × 180 / 8 ≈ 1,08 MB/sayfa (dosya ek yükü hariç). Çoklu indirme/depolama belirleyicidir; sesin bulutta tutulmasını “sınırsız ve masrafsız” sayma.

## 8. Yeni ölçüm tasarımı: eski huniye ek yapmakla yetinme

Amaçlar ayrı tutulur: ürün okuma değerini ölçer, ödeme sistemi hak ve geliri ölçer. Çocuk kimliği satış analizine taşınmaz.

| Soru | Tanım / kaynak | Yorum sınırı |
|---|---|---|
| Aile ilk değeri aldı mı? | Pilot: ilk masal bitişi / davet edilen tüm aileler | Giriş ve daveti kabul etmeme ayrıca sayılır |
| Yeniden okumak istiyor mu? | 7 günde 3 farklı gün bitiren / pilotun tamamı; kendiliğinden tekrar isteği ayrı gözlem | Yalnız geri dönenleri payda yapma |
| Teklif anlaşılıyor mu? | 5 ebeveyne kapsam, şimdi tahsilat, yenileme ve bitişte kalan kitapları anlattır | Satın alırım demek ödeme kanıtı değil |
| Ödeme yolu çalışıyor mu? | Sandbox işlem/hak/restore matrisi | Sandbox ticari dönüşüm verisi değildir |
| Ödeme isteği var mı? | Ürün deneyimi sonrası yetişkin fiyat araştırması; sonra gerçek ücretli pilot | Küçük görüşme yüzdelerini pazar tahmini sayma |
| Üyelik kalıyor mu? | Dönem bazında ilk yenileme, refund ve erişim durumu; RevenueCat | Aylık/yıllık ve edinim kaynağını karıştırma |

MPFunnel ilk açılış, ilk masal vb. kimliksiz olaylar tutuyor. Gönderim onay/giriş/paylaşım ve bayrağa bağlı; firstWeek ancak 7. günden sonra yeniden açılınca kaydediliyor. Bu yüzden tam kohort retention veya teklif→satın alma oranı mevcut olaylardan güvenilir biçimde kurulamaz. Ham olaylar yeni çocuk/kurulum kimliği eklenerek birleştirilmez.

İlk pilotta yeni analitik SDK'sı gerekmez: araştırmaya onay veren yetişkinlere rastgele pilot koduyla, çocuk adı içermeyen ayrı gözlem notu. Erişim yetkisi ve silme süresi protokolde belirlenir. Finansal işlemler RevenueCat/mağaza tarafında; aile notlarıyla otomatik eşleştirme yok. Üretim analitiğine yeni veri gerekiyorsa sözleşme/izin tasarımı ayrı iş.

## 9. Uygulama öncesi karar ve iş sırası

1. **Teklif kararı:** A/B/C, ücretsiz hak kapsamı, kalıcı kitap ve katalog ayrımı, serinin bitiş hakkı. Bu belge A'yı önerir; fiyatı belirlemez.
2. **Fiyat araştırması:** Deneyimi yaşamış 8–12 ebeveyn; şu anki harcama ve alternatifler; tek paket için ödeme isteği. Yönlendirici “uygun değil mi?” soruları yok. Sayısal aralıklar kurucu tarafından onaylanan adaylarla çalışılır; eski fiyatlar çıpa yapılmaz. Az örnekte A/B testi veya kesin optimum fiyat iddiası yok.
3. **Canlı envanter:** Mevcut aboneler, App Store ürünleri, RevenueCat entitlement/offering/package, restore davranışı, program/komisyon ve fatura. Salt okunur inceleme; ürün yayımlama veya fiyat değişikliği yapılmaz.
4. **Tasarım:** Ebeveyn teklif akışı ve hata durumları; yeni erişim tablosu. Ardından dosya bazlı uygulama planı.
5. **Mühendislik:** Mevcut EntitlementService korunur; ana oluşturma yolunda karar, başarısız işte tüketmeme, seri başlangıç hakkı, tek ürün eşlemesi, eski kullanıcı göçü. Devasa manager yeniden yazımı yok.
6. **Plan sonunda tek doğrulama turu:** uygulama/motor/kurallar + StoreKit sandbox: yeni satın alma, iptal, pending, restore, aktif hak yok, dönem sonu, refund, offline, yeniden kurma/ikinci cihaz, eski ürün. Uygun kaynak/cihaz erişimi yoksa eksik kanıt açık kaydedilir.

Bir sonraki uygulama tasarımının kabul koşulları: mevcut kitap kapanmaz; yıldız/rozet satın alıma bağlanmaz; kapalı özellik satılmaz; deneme sadece başarılı kayıtta düşer ve çift işlemde tek düşer; doğrulama hak çoğaltmaz; mağaza ürünü yoksa referans fiyatla satış yapılmaz; eski aboneler kayıp yaşamaz.

## 10. Açık kalan gerçekler

Bugünkü aktif abone sayısı, hedef fiyat seviyesi, içerik/çizim bütçesi, canlı ürün kimlikleri, RevenueCat restore ayarı ve Firebase gerçek kullanım faturası bilinmiyor. Bunlar önerinin uygulanma ve fiyat kararını etkiler; araştırma/kod incelemesini durdurmaz. Bu çalışma onaylı tasarım veya ödeme entegrasyonu teslimi değildir. Eski monetizasyon belgesi tarihsel mimari referansı olarak kalır.
