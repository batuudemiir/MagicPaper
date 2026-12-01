# Ragi kıyafetleri: araştırma ve uygulama içi kullanım önerisi

19 Kasım 2026 · Durum: araştırma ve ürün önerisi; uygulama değişikliği yapılmadı.

## Karar önerisi

Kıyafet ekrandaki işi veya gerçekten sunulan masal temasını açıklasın. İlk yayında üç odak öneriyorum: Masal Anlatıcısı ile karşılama, Uyku Arkadaşı ile uykuya geçiş, Orman Kâşifi ile Masal haritam. Deniz Gezgini ve Yıldız Gözlemcisi içerikle doğrulanan ikinci aşama varyantları; Bahçe Dostu yalnızca doğa/bahçe bağlamında. Sekiz kıyafeti sekiz yeni sayfaya dönüştürmek için gerekçe yok.

Kıyafetler görsel bağlamdır; mod, yeni özellik veya satın alma kategorisi değildir. Kullanıcıya yeni bir seçim adımı eklenmez. Bunlar onay bekleyen önerilerdir; mevcut Ragi karakter kitabının varsayılan kıyafet kararı değiştirilmedi.

## Araştırmadan çıkanlar

**Khan Academy Kids:** Kodi, yönlendirme, ipucu ve teşvik için kullanılıyor. Resmî açıklama, genel övgünün yanında çocuğun yaptığı belirli eylemi söyleyen geri bildirim örnekleri veriyor. Ürün ayrıca karakter odalarında kıyafet koleksiyonları kullanıyor. Bizim için çıkarım: Ragi’nin kıyafeti ancak belirli bir işi/bağlamı destekliyorsa yararlı bir adaydır; rakipte dolap bulunması MagicPaper’a dolap eklememiz gerektiğini kanıtlamaz. [Resmî karakter açıklaması](https://khankids.zendesk.com/hc/en-us/articles/360049358751-Learn-more-about-the-characters-inside-Khan-Academy-Kids).

**Sesame Workshop:** 2012 rehberi, 50’den fazla dokunmatik ekran çalışmasından beslenen tasarım yaklaşımını anlatıyor. Tanıdık karakterleri rehber olarak kullanmayı (s.3), amaç ve etkileşimin açık olmasını, benzer işlevlerin tutarlı görünmesini (s.8) ve masal metni okunurken sayfadaki etkileşimlerin beklemesini (s.9) öneriyor. Bizim için çıkarım: tek tanıdık Ragi, tutarlı kıyafet anlamı ve okumayı bölmeyen kullanım. Rehber okul öncesi/tablet bağlamına ait; 7–10 yaş ve güncel telefon ekranları için doğrudan doğrulanmış sonuç gibi ele alınmamalı. [Birincil rapor](https://joanganzcooneycenter.org/wp-content/uploads/2020/02/SesameWorkshop-2012.pdf).

**Duolingo sanat ekibi:** küçük ekranda okunabilirlik için anlamı taşıyan en az ayrıntıyı, belirgin silueti ve negatif alanı vurguluyor. Bizim için çıkarım: Ragi’nin boyalı stilini koruyarak, küçük kullanımda kıyafeti bir şapka/siluet ve tek aksesuarla anlatmak. Duolingo’nun vektör stilini kopyalamak önerilmiyor. [Resmî sanat süreci](https://blog.duolingo.com/shape-language-duolingos-art-style/).

Bu kaynaklar ürün uygulamaları ve tasarım rehberleridir. “Ragi kostümü okuma süresini/öğrenmeyi artırır” sonucunu gösteren bir deney yapılmadı. Aşağıdaki eşleştirmeler kaynaklardan ve yerel ekran incelemesinden türetilen tasarım önerileridir.

## Mevcut uygulamada doğrulanan yerler

- Karşılama: OnboardingView, Ragi 160 pt; en büyük erişilebilirlik boyutlarında 80 pt.
- Ana sayfa sahnesi: HomeSceneMascot, gündüz okuyan 92 pt, gece uyuyan 104 pt. Aynı alana ikinci Ragi eklenmemeli.
- Masal yaz/mod seçimi: StoryModeStep, üç seçim satırı simgeyle ve tek kalemli Ragi 72 pt ile kurulmuş. Seçime dokununca sonraki adıma geçiliyor.
- Hazırlık: StoryPreparationView içinde yazan/tekrar okuyan Ragi 80 pt.
- Kitaplık: LibraryView, okuyan Ragi 64 pt.
- Masal haritam: StoryMapView, boş durumda MPStateView; dolu durumda yürüyen Ragi 64 pt.
- Uyku modu: SleepModeView, normalde 200 pt ve erişilebilirlik boyutunda 140 pt; mevcut poz gözleri kapalı uyuyor.
- Masal sonu: StoryEndingLeaf, gündüz mutlu 180 pt, gece uyuyan 150 pt.
- Profil: KidCornerView tek el sallayan Ragi; çocuğun kahraman/avatar alanı ayrı.
- Masallar vitrini: GunlukComponents içinde sahnede zaten 88 pt kalemli Ragi var.
- Kategoriler sayfası raf/sayı listesi. Her satıra kostümlü Ragi eklemek hem listeyi ağırlaştırır hem tek Ragi ilkesini bozar.

Genişlikler koddan okundu; bu araştırmada simülatörde görsel okunabilirlik testi yapılmadı.

## Sekiz konseptin eşleştirmesi

| Konsept | En iyi yer | Nasıl kullanılır? | Hazırlık / öncelik |
|---|---|---|---|
| Masal Anlatıcısı | İlk karşılama; ikinci aday Kitaplık boş durumu | Mevcut Ragi’nin yerini alır. Kitabı ve yıldız tokası markanın masal vaadini anlatır. | P0. Karşılama 160 pt için aday; Kitaplık’ın 64 pt selamında tam kostüm yerine sade sürüm gerekir. |
| Uyku Arkadaşı | Uyku rutinine giriş ve uyku modu; gece masal sonu | Girişte yarı açık gözlü pijamalı sürüm; oynatma sırasında gözleri kapalı aynı kostüm. | P0. Mevcut şapka kenarı temizlenmeli; uyuyan devam pozu çizilmeli. Gece sahnesine ikinci ay eklenmemeli. |
| Orman Kâşifi | Masal haritam; gerçekten doğa/macera içeriğine ait giriş | Boş haritada büyük poz; dolu haritanın küçük selamında sade şapka/yelek. | P0. Genel haritada “keşif rehberi” anlamıyla kullanılır; her masalın ormanda geçtiği söylenmez. |
| Bahçe Dostu | Bahçe/doğa içerikli masalın hazırlık anı veya ilgili içerik vitrini | Filiz teması içerikte doğrulandığında mevcut tek Ragi alanına gelir. | P1. Bütün öğrenme moduna sabitlenmez: mevcut öğrenme konuları meslek, spor, bilim ve tarihi de kapsıyor. |
| Yıldız Gözlemcisi | Gökyüzü ve uzay teması doğrulanmış masalın hazırlığı; uygun tematik vitrin | Teleskop, gerçekten seçilen temayı işaret eder. | P1. Küçük ekranda yıldız düğmeleri yerine tek belirgin teleskop. Aktif yaş/güvenlik koşullarında içerik seçilebilir olmalı. |
| Deniz Gezgini | Denizin altı teması doğrulanmış masalın hazırlığı; uygun tematik vitrin | Denizci kıyafeti ve kabuk, deniz içeriğiyle eşleşir. | P1. Orman/gökyüzü masalında görünmez; bağımsız yeni “Deniz” sekmesi açılmaz. |
| Kış Masalı | Ana sayfanın mevcut Ragi sahnesinde isteğe bağlı kış varyantı | Tek sahne içindeki kıyafet değişir; gece pijama/uyku anlamı önceliklidir. | P2. Tarih tek başına kar/hava varsayımı yapmamalı; konum izni veya hava servisi gerekmiyor. Kış koleksiyonu editoryal olarak etkinleştirilebilir. |
| Minik Ressam | Gerçek çizim/boyama etkinliği varsa o alan; şimdilik ilerideki kullanım arşivi | Fırça yaratıcı etkinlik beklentisi doğurur. | Beklet. Mevcut masal yazma hazırlığına veya genel Kitaplık’a koymuyoruz. Böyle bir etkinlik bu araştırmada doğrulanmadı; sırf görsel için yeni özellik yapılmaz. |

## İçerik eşleştirmesinde önemli ayrım

MP.World içinde uzay/deniz etiketleri var; bu tek başına yeterli değildi. Güncel pilot_library_v1.json içinde Mercan Denizi, Ay Kıyısı ve Gümüş Kubbe mekânları; Denizin altı ve Gökyüzü ve uzay konu kayıtları da doğrulandı. Yani yalnızca eski görsel kategori adlarına dayanmıyoruz.

Yine de kayıt varlığı, her yaş ve güvenlik ayarında çalışabilen bir masal olduğunu kanıtlamaz. OfflineStoryService aktif kataloğu CatalogSourceResolver üzerinden alıyor; yaş ve güvenlik seçimleri ayrıca devrede. Kıyafet, etkin ve doğrulanmış masalın konu/mekân bilgisinden türetilmeli. Sadece MP.World.from(settingTags:) sonucu yeterli sayılmamalı: bu yardımcı, “water” etiketini de denize eşliyor; bir nehir masalını denizci kıyafetiyle sunmak yanlış olabilir.

## Mod seçiminde önerilen davranış

Mevcut üç satır ve tek kalemli Ragi korunsun. Uyku/öğrenme/macera satırlarına üç farklı kıyafetli Ragi koymayalım. Bu ekran seçilmiş bir moddan önce geliyor; rastgele kıyafet, seçimin sonucunu erkenden ima eder.

Seçimden sonraki “Masalda kimler olsun?” adımına Ragi eklemiyoruz; bu, mevcut açık istisna. Tema kesinleştiğinde hazırlık ekranındaki mevcut tek Ragi alanı ilgili kıyafete geçebilir. Ancak mevcut 80 pt sahneye ayrıntılı kostümü sıkıştırmak yerine sade varyant denenmeli; karakteri büyütmek için mevcut masal defteri ve metni aşağı itmek ilk çözüm olmamalı.

Hazırlığın yazma anında, eldeki kitaplı masal anlatıcısı veya fırçalı ressam yerine mevcut kalemli Ragi daha doğru. İlgili kostümün yazan pozu henüz yoksa mevcut çizim kullanılır.

## Üç yaklaşımın karşılaştırması

| Yaklaşım | Kazanç | Bedel | Öneri |
|---|---|---|---|
| Bağlama göre otomatik kıyafet | Çocuk ek seçim yapmadan ekrandaki işi anlar | Kıyafet/tema eşleştirmesi ve birkaç uygun poz gerekir | İlk tercih |
| Profilde Ragi’nin dolabı | Çocuk maskotla kişisel bağ kurabilir; test edilmeye değer | Yeni sayfa, kalıcılık ve avatar/dolap ayrımı; temaya uymayan kıyafetin sınırları | Sonraki aşamada araştır |
| Her açılışta rastgele/mevsimsel dönüşüm | Çok sayıda görsel kullanılır | Aynı kıyafet farklı anlamlara gelir; içerik ile çelişebilir | Rastgele dönüşümü önermiyorum; mevsim yalnızca sınırlı editoryal varyant |

Dolap ileride denenirse çocuğun kahraman dolabından açıkça ayrılmalı. İlk denemede kıyafetler ücretsiz ve kalıcı olmalı; bu araştırma yıldız harcama, mağaza, kıtlık veya bildirim sistemi önermez.

## Görsel hazırlık ve doğrulama

Önerilen deneme genişlikleri tasarım varsayımıdır: büyük karşılama 150–200 pt; küçük rehber 64–88 pt; ana sayfa mevcut sahne 92–104 pt. Kesin boyut cihaz testinden çıkmalı.

İlk üç kıyafet için büyük ana poz, sade küçük rehber pozu ve işlevsel devam pozu hazırlansın: masal anlatıcısı okur/yazar, pijamalı Ragi uyur, kâşif yön gösterir. Önden çizimden otomatik kırpma, kulak/şapka/kuyruk anatomisini bozuyorsa yeni poz gerekir. Görseller tek parça PNG; mevcut RagiRig göz/baş/kol/kuyruk koordinatları yeni kıyafetlere aynen uygulanamaz.

Kısa, ebeveyn eşlikli bir niteliksel pilot önerisi: 5–8 aile, farklı yaş bantları. Bu sayı istatistiksel etki kanıtı değildir. Çocuk “bu ekranda ne yapacağını” söyleyebiliyor/gösterebiliyor mu; maskotu yanlışlıkla düğme sanıyor mu; mod seçimi için ek açıklama gerekiyor mu; küçük boyutta kostüm ayırt ediliyor mu; okuma/uyku sırasında dikkat maskota kayıyor mu gözlemlensin. Başarı ölçüsü kostüme daha çok dokunulması veya uygulamada daha uzun kalınması değil, mevcut işi anlaşılır biçimde tamamlamaktır.

Kod kontrolü: ekran başına tek görünür Ragi, ebeveyn alanı ve okuma sayfalarında yeni maskot yok; Dynamic Type, SE/Pro Max, açık/koyu kâğıt, Reduce Motion, düşük güç ve gece sessizliği korunur. İlk deneme statik çizimle yapılabilir; animasyon zorunlu değildir.

## Yerel kanıt yolları

- MagicPaper/Views/OnboardingView.swift
- MagicPaper/DesignSystem/Pastel/MPHomeChrome.swift
- MagicPaper/Views/LibraryView.swift
- MagicPaper/Screens/StoryCreation/StoryModeStep.swift
- MagicPaper/Screens/StoryCreation/StoryPreparationView.swift
- MagicPaper/Screens/Collection/StoryMapView.swift
- MagicPaper/Screens/SleepMode/SleepModeView.swift
- MagicPaper/Screens/StoryReader/StoryEndingLeaf.swift
- MagicPaper/Screens/KidCorner/KidCornerView.swift
- MagicPaper/Screens/Gunluk/GunlukCategoriesView.swift
- MagicPaper/Screens/Gunluk/GunlukComponents.swift
- MagicPaper/StoryEngineBridge/OfflineStoryService.swift
- MagicPaper/DesignSystem/MPTheme.swift
- StoryEngine/Sources/StoryEngine/Resources/blueprints/pilot_library_v1.json
- docs/RAGI.md ve AGENTS.md
- design-handoff/proposals/2026-11-19-ragi-costume-concepts/README.md

İnceleme kaynak kodu ve dokümanlarla sınırlıdır; bu çalışma için simülatör, çocuk testi, ekran karşılaştırması veya dönüşüm deneyi yapılmadı. Uygulama kodu değiştirilmedi.

