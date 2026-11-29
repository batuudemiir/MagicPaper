# Dalga 1 metin adayı · 180 kitap

Etkin v4 kataloğu ve Dalga 1'in 90 kitabı, iç Swift doğrulama yolunda birlikte seçilebiliyor. Her karakter-mod eşleşmesinde altı v4 ve altı Dalga 1 kitabı var. v4 kitapları tarihsel paketin doğrulanmış motor yolundan geçiyor. Yeni kitaplar kendi kaynak kimliğini taşıyor, mevcut Türkçe ad çekimini kullanıyor ve aynı sayfa, cümle ve uyku kapanışı denetiminden geçiyor.

```sh
python3 Content/Pilots/five-friends-56-wave1-revisions/build_candidate.py > /tmp/p56-wave1-candidate.json
P56_WAVE1_CANDIDATE=/tmp/p56-wave1-candidate.json swift test --package-path StoryEngine --filter P56Wave1CandidateTests
```

Doğrulanan aday SHA-256 `5f1dbce3b55783336b9f2ed94d8832fba2ce980287e92466e46128624bd24a89`. Bu koşuda SwiftPM test hedefi derlendi ve aynı XCTest paketi macOS'ta doğrudan çalıştırıldı. Tüm 15 eşleşme ilk 12 seçimde 12 benzersiz kitap verdi. Aynı seed ve geçmiş yeniden aynı kitabı verdi. 90 yeni kitap yedi adla işlendi. İki A6 dördüncü sayfası Ali Can ile ilk koşuda cümle bütçesini aştı. Cümleler bölündükten sonra aynı test sıfır hatayla geçti. Güncel main tabanında 1.500 ilk seçimde hata oluşmadı ve 180 kitabın tamamı gözlendi.

## Uygulamaya geçiş durumu

- İç aday açık mod ve arkadaş tercihlerini koruyor. Arkadaş serbest olduğunda Sürpriz seçimi okuma geçmişini ve arkadaş ağırlıklarını kullanıyor. Ebeveyn içerik filtresi seçimden önce v4 ve aday kitaplara uygulanıyor. Aile bağlamı bu iç yolda reddediliyor.
- Eski Dalga 1 içerik incelemesi 698 değişmemiş sayfaya bağlı. L5’te 19, A6’da iki ve U4’te bir değişen sayfa kendi kaynak özeti ve metin kanıtıyla yeniden değerlendirildi. 720 sayfanın kayıtları aday paketinde kullanılıyor.
- Dokuz Dalga 1 kurgusunun sayfa sırası, modu, izinli arkadaşları ve metin kaynakları paket yüklemesinde denetleniyor. L5 ve U4 ayrıca durum geçişleriyle sınanıyor. Diğer kurgular için bu kontrol kaynak ve sırayla sınırlı.
- Uygulama pini v4. 180 kitaplık aday için iOS kaydetme, eski kitap okuma, Sürpriz ve cihaz performansı henüz ölçülmedi. Dalga 2 ayrı bekliyor.

## Debug uygulama bağlantısı

`-mpP56Wave1Preview YES` ile Debug açıldığında, mevcut P56 yönlendiricisinin kabul ettiği Masal yaz isteği önce Dalga 1 adayını dener. Gömülü aday dosyası Python üreticisinin birebir çıktısıdır. Uygulama özeti doğrular ve aday baytlarını kitap kaydından önce P56 kaynak arşivine yazar. Aday yüklenemez veya istek karşılanamazsa v4 yazıcısı çalışır. Kitap kaydına masalı yazan gerçek kaynak atanır. Release ayarı `*.p56payload.json` dosyalarını dışarıda bırakır.

Bu bağlantı Dalga 1'in v4 yönlendirici tarafından reddedilecek istekleri devralmasını sağlamıyor. Simülatörde Debug bayrağıyla Masal yaz, okuma, kitaplığa kaydetme ve yeniden açma koşusu hâlâ gerekiyor.
