# P56 içerik genişletme ve motor iyileştirme planı

## Başlangıç

`main@27a50959` uygulamaya gömülü, SHA-256 ile doğrulanmış P56 v4 paketini kullanıyor. 5–6 yaş için 90 kitap ve 720 sayfa var. Tarçın, Kestane, Yıldız, Simit ve Böğürtlen'in her biri uyku, öğrenme ve macerada altı kitaba sahip. Her karakter-mod eşleşmesinde iki anlatı mekanizması ve mekanizma başına üç olay var. Havuz genelinde dokuz mekanizma bulunuyor.

`Content/Pilots/five-friends-56-wave1-v1/` ve `Content/Pilots/five-friends-56-wave2-v1/` altında 90'ar kitaplık iki yazarlı kaynak dalgası var. İki dalganın kaynak metni ve inceleme kanıtları mevcut. Yeni mekanizmaların motor durumlarına eşlenmesi ve çalıştırılabilir paket doğrulaması bekliyor.

## İçerik genişletmesi

| Aşama | Toplam | Karakter ve mod başına | Teslim |
|---|---:|---:|---|
| Etkin v4 | 90 kitap / 720 sayfa | 6 | Karşılaştırma noktası |
| İlk dalga | 180 kitap / 1.440 sayfa | 12 | İlk 90 adayın editoryal ve motor kabulü |
| İkinci dalga | 270 kitap / 2.160 sayfa | 18 | İlk dalga kabulünden sonra ikinci 90 kitabın eklenmesi |

1. **Önce ilk dalgayı v4 ile karşılaştır.** Kitap başına başlangıç durumu, çocuğun kararı, çözümü mümkün kılan eylem ve sonuç kaydedilir. Benzer karakter katkıları ve ortak sayfa metinleri de taranır. Aynı çözümün yeni dekorla tekrarlandığı adaylar yeniden yazılır. İkinci dalga, ilk dalga da dahil edilerek aynı kontrolden geçer.
2. **Her karakterin katkısını metinden doğrula.** Tarçın çocuğun kararına zaman tanır. Kestane boyutuna uygun gözlem ve eylemlerle katkı verir. Yıldız ipucunu görür, çözümü çocuğa bırakır. Simit şehirlidir ve ormanda misafirdir. Böğürtlen gücünü çocuğun seçtiği eylemi desteklemek için kullanır.
3. **Modu her sayfada koru.** Uyku masalı sakin kapanır. Öğrenme masalında çocuk çıkarımını gördüğü veya denediği bir şeye dayandırır. Macerada çocuğun kararı olayın sonucunu değiştirir. Her kitapta sekiz sayfa, yaşa uygun Türkçe, ad çekimi ve sayfa bazında kaynak bağı bulunur.
4. **Kapsamı doğrula.** 180 ve 270 hedefleri her dalganın 90 kitabı kabul edilirse geçerli. Hücre eksiği varsa aynı hücre için yeni aday yazılır. Doğrulama raporu kabul edilen kitapları, yeniden yazılanları ve açık eksikleri sayar.

## Motor iyileştirmeleri

| Öncelik | İş | Kabul ölçütü |
|---|---|---|
| P0 | **Yeni sürümlü paket.** V4 yükleyicisinin 90 kitap, dokuz mekanizma ve sabit olay sözleşmesini tarihsel kaynak olarak koru. Geniş paket için sürümlü manifestte karakter, mod, mekanizma, olay ve kaynak ilişkilerini tanımla. | V4 ve geniş paket kendi byte ve SHA kimliğiyle açılır. Bozuk hash, eksik hücre, çakışan kimlik veya geçersiz olay bağı yüklemede reddedilir. |
| P0 | **Yeni olay geçişleri.** Dalgadaki her yeni mekanizma için sayfanın önceki durumu, çocuğun eylemi ve sonraki durumunu açık doğrula. Mevcut ad çekimi, güvenlik ve kaynak denetimini yeniden kullan. | Her kitap kaynak sayfalarına bağlanır. İmkânsız geçiş, kaynaksız iddia veya eksik sayfa görünür hata üretir. Güvenlik filtresi bütün adayları elerse mevcut uygulama davranışı korunur ve sonuç testte sayılır. |
| P1 | **Tekrarı okuma sırasıyla ölç.** Mevcut seçim görülmemiş kitabı önceliklendiriyor, sonra göz atılanlara ve en eski kitaba dönüyor. Son kurgu ve yakın nesne tekrarını tercihle azaltıyor. Sürpriz, okuma geçmişinden arkadaş ağırlığı alıyor. Bu akışı geniş havuzda aynı çocuk ve sabit seed dizileriyle ölç. | 15 hücrenin her birinde, tüm kitapların güvenli ve uygun olduğu senaryoda ilk 12 yazım birbirinden farklı. Geçmiş, güvenlik ve tükenmiş havuz senaryoları ayrı ölçülür. Aynı seed, kaynak ve geçmiş aynı seçimi verir. |
| P1 | **Benzer çözümün art arda gelmesini azalt.** Editoryal karşılaştırma aynı çözümün farklı kurgu kimlikleriyle tekrarlandığını gösterirse, mevcut kurgu tercihine çözüm türü ekle. Bunu güvenlik ve görülmemiş kitap önceliğinden sonra uygula. | Görülmemiş ve uygun seçenek varsa aynı çözüm arka arkaya gelmez. Tek uygun seçenek kaldığında masal yazılabilir. Açıkça seçilen mod ve arkadaş korunur. |
| P2 | **Geniş paketin açılış maliyetini ölç.** V4 ile v5'i aynı cihazda soğuk yükleme, ilk seçim ve sonraki seçim sürelerinde karşılaştır. Ölçümde darboğaz görülürse yükleme sırasında kitap kimliği ve karakter-mod dizinlerini bir kez çıkarıp mevcut önbellekten kullan. | Ölçüm sonuçları raporlanır. Yapılan performans değişikliği sabit girdiler için kitap seçimini değiştirmez. |

## Doğrulama ve geçiş

- İlk dalganın her kitabını zorlanmış seçimle aç. Yedi Türkçe adla tam metin ve sayfa bütçesini doğrula. V4 raporundaki aynı doğrulama 630 koşuydu. 180 kitaplık adayda 1.260 koşu olur.
- 15 hücre × 100 ilk denemeli mevcut örneklemeyi karşılaştırma için koru. Buna tek çocukla ardışık yazım senaryosu ekle. İlk tekrar, benzersiz kitap ve çözüm sayısı, sayfa metni tekrarları, reddedilme ve geri dönüş oranları raporda yer alsın.
- Uygulamada **Masal yaz**, **Sürpriz**, kitaplığa kaydetme, eski kitabı açma ve görselli/görselsiz sayfa akışını dene. Görsel kapsamı ayrıca say. Görsel uyumu için kitabın seçimi veya seed değiştirilmez.
- İlk dalga adayı doğrulanana kadar uygulama pini v4'te kalır. Aday kabul edilirse motor pini ve uygulama paketi birlikte güncellenir. İlk dalganın sonuçları ikinci dalgaya geçiş kararında kullanılır.
