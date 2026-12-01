# Dalga 1 metin adayı · 180 kitap

Etkin v4 kataloğu ve Dalga 1'in 90 kitabı, iç Swift doğrulama yolunda birlikte seçilebiliyor. Her karakter-mod eşleşmesinde altı v4 ve altı Dalga 1 kitabı var. v4 kitapları tarihsel paketin doğrulanmış motor yolundan geçiyor. Yeni kitaplar kendi kaynak kimliğini taşıyor, mevcut Türkçe ad çekimini kullanıyor ve aynı sayfa, cümle ve uyku kapanışı denetiminden geçiyor.

```sh
python3 Content/Pilots/five-friends-56-wave1-revisions/build_candidate.py > /tmp/p56-wave1-candidate.json
P56_WAVE1_CANDIDATE=/tmp/p56-wave1-candidate.json swift test --package-path StoryEngine --filter P56Wave1CandidateTests
```

Doğrulanan aday SHA-256 `347231916ea8a8d48b133c123390e9ed1ff56318ce12ecbe4372bfadc04690bc`. Bu koşuda SwiftPM test hedefi derlendi ve aynı XCTest paketi macOS'ta doğrudan çalıştırıldı. Tüm 15 eşleşme ilk 12 seçimde 12 benzersiz kitap verdi. Aynı seed ve geçmiş yeniden aynı kitabı verdi. 90 yeni kitap yedi adla işlendi. İki A6 dördüncü sayfası Ali Can ile ilk koşuda cümle bütçesini aştı. Cümleler bölündükten sonra aynı test sıfır hatayla geçti. Güncel main tabanında 1.500 ilk seçimde hata oluşmadı ve 180 kitabın tamamı gözlendi.

## Uygulamaya geçiş durumu

- İç aday açık mod ve arkadaş tercihlerini koruyor. Arkadaş serbest olduğunda Sürpriz seçimi okuma geçmişini ve arkadaş ağırlıklarını kullanıyor. Ebeveyn içerik filtresi seçimden önce v4 ve aday kitaplara uygulanıyor. Aile bağlamı bu iç yolda reddediliyor.
- Eski Dalga 1 içerik incelemesi 689 değişmemiş sayfaya bağlı. 31 değişen sayfa için yeni kaynak özeti ve içerik değerlendirmesi var. Dokuz yeni düzeltme uyku, ölçme, ışık, harita ve gözlem devamlılığına ait.
- Dokuz Dalga 1 kurgusunun sayfa sırası, modu, izinli arkadaşları ve metin kaynakları paket yüklemesinde denetleniyor. 90 yeni kitabın karar ve sonuç sayfalarında çocuk eylemi kaynak kimliği ve tam metin alıntısıyla bağlı. L5 ve U4 ayrıca durum geçişleriyle sınanıyor. A4 paketinde dokuz kitap için yolun tamamlanması ve çocuğun geçmesi ayrı kaynak alıntılarıyla doğrulanıyor. L4’te tahmin, iki farklı nesnenin su denemesi ve Deniz’in karşılaştırması ayrı olaylar olarak kaynağa bağlı. Diğer kurgular için bu kontrol kaynak ve sırayla sınırlı.
- Uygulama pini v4. 180 kitaplık aday için iOS kaydetme, eski kitap okuma, Sürpriz ve cihaz performansı henüz ölçülmedi. Dalga 2 ayrı bekliyor.

## Debug uygulama bağlantısı

`-mpP56Wave1Preview YES` ile Debug açıldığında, mevcut P56 yönlendiricisinin kabul ettiği Masal yaz isteği önce Dalga 1 adayını dener. Gömülü aday dosyası Python üreticisinin birebir çıktısıdır. Uygulama özeti doğrular ve aday baytlarını kitap kaydından önce P56 kaynak arşivine yazar. Aday yüklenemez veya istek karşılanamazsa v4 yazıcısı çalışır. Kitap kaydına masalı yazan gerçek kaynak atanır. Release ayarı `*.p56payload.json` dosyalarını dışarıda bırakır.

Bu bağlantı Dalga 1'in v4 yönlendirici tarafından reddedilecek istekleri devralmasını sağlamıyor. Simülatörde Debug bayrağıyla Masal yaz, okuma, kitaplığa kaydetme ve yeniden açma koşusu hâlâ gerekiyor.

macOS denemesinde gerçek yazıcı, model ve kitaplık katmanı v4 ve Dalga 1 kitabını dosya tabanlı kitaplığa geçiş sonrasında yeniden açtı. Dalga 1 kaynak kimliği, sayfa zinciri ve üçüncü sayfadaki okuma ilerlemesi korundu. Görsel katmanı ve iOS bağımlılıkları için uyarlayıcı kullanıldı. iOS görünümü ve simülatör akışı bu denemenin kapsamında değildi.

Seçim, güvenlik filtresi ve okunmamış kitap önceliğinden sonra her modun en son kurgusunu hatırlar. Aynı modda uygun başka kurgu varsa onu seçer. Açıkça istenen kurgu veya son uygun kitap söz konusuysa seçim devam eder. Bu tercih tohum ve geçmiş sabitken deterministiktir.
