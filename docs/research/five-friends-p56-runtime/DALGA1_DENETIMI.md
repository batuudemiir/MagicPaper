# P56 Dalga 1 kaynak denetimi

`python3 docs/research/five-friends-p56-runtime/audit_waves.py 27a50959`

Denetim, v4 uygulama paketinin motor SHA-256 değerini ve Dalga 1'deki 90 kitabın manifest hash'lerini doğruladı. Dalga 1, 720 sayfa ve 15 karakter-mod eşleşmesinin her birinde altı kitap içeriyor. Kitap kimlikleri ayrık. NFC, harf ve boşluk normalizasyonundan sonra v4 ile ortak tam sayfa ve Dalga 1 içinde tekrarlanan tam sayfa bulunmadı. Dokuz mekanizma kimliği v4'tekilerden farklı. Bu sonuç sayfa benzerliğini ve kurgu çeşitliliğini kendi başına kanıtlamaz.

## Motor durumlarına aktarılacak eylemler

| Kurgu | Metindeki karar ve gözlenebilir sonuç | V4 ile yakınlık ve doğrulama |
|---|---|---|
| U4 | Çocuk yağmur ritmini sayar, yavaşlar ve kendi kararıyla saymayı bırakır. | U1'de de sese dikkat bırakılır. Burada fark sayma ve tempo değişimi. Son damla yeniden bekleniyorsa sürekliliği düzelt. |
| U5 | Çocuk yarın için bir plan seçer, kalan planları sabaha bırakır. | U3 ile tek ayrıntı seçip bırakma ortak. U5'te seçilen plan geleceğe aittir, gerçekleşmiş eylem olarak kayda geçmez. |
| U6 | Çocuk ışık sırasını belirler, bir ışığı açık bırakır. | U2 ile rahatlık tercihi ortak. Açık ve kapalı ışıkları ayrı izle. Bir ışığın iki kez sönmesi ve lambanın sahneden kaybolması mevcut metinlerde düzeltme gerektiriyor. |
| L4 | Çocuk tahmin eder, nesneleri ayrı ayrı dener ve sonucu karşılaştırır. | L1 ile deney kanıtı ortak. Tahmin ile sonucu ayır. Gözlenen örneklerden evrensel ağır-batar/hafif-yüzer kuralı çıkarma. |
| L5 | Çocuk aynı nesne topluluğunu iki farklı özelliğe göre yeniden gruplar. | İkinci sınıflama farklı ölçüte dayanır. Simit'in süpürge olayında karışan gruplar sonraki sayfaya kendiliğinden taşınamaz. |
| L6 | Çocuk iki uzunluğu aynı birimle ölçer, farklı birimle sayının neden değiştiğini görür. | İki ölçümün nesne ve birim kimliğini sakla. Kestane'nin uyuyup sonra yürüdüğü olayda uyanma sırasını düzelt. |
| A4 | Çocuk adım aralığına uygun parçaları dizer ve kurduğu yolu geçer. | A1 ile geçiş hedefi ortak. A4'te çocuğun kurduğu yol, geçişten önce fiziksel olarak mevcut olmalı. |
| A5 | Çocuk sırayı teklif eder, beklerken tahmin eder ve sonra yerini paylaşır. | Paylaşılan nesne veya yer ile sıradaki kişiyi ayrı izle. Böğürtlen olaylarından birinde tahmini kimin söylediği belirsiz. |
| A6 | Çocuk işaretleri yere çizer, rotayı işaretlerle eşleştirir ve varır. | A3 ile işaret tanıma ortak. A6'da çocuğun çizdiği harita yerinde kalır. Simit'in piknikte haritaya yeniden baktığı kapanış, konum ve görüş açısıyla tutarlı hâle getirilmeli. |

Bu tablo kurgu tasarımlarını ve önceki semantik incelemede belirtilen açık noktaları temel alıyor. 90 kitabın tek tek ikinci editoryal okuması henüz yapılmadı. V4'e yakın görünen U4, U5, A4 ve A6 için okuyucuya ulaşan karar ve çözüm farkını özellikle kontrol et.

## Bir sonraki motor parçası

İlk uçtan uca aday L5. Durumlar aynı nesnelerin karışık hâlini, ilk sınıflandırma ölçütünü, ilk grup dağılımını, ikinci ölçütü ve yeniden gruplanmış dağılımı izler. Kitapta bir grup karıştığında o dağılım yeni bir ayırma eylemi olmadan tekrar geçerli sayılamaz. Geçişler çocuğun eylemine ve tam sayfa kaynağına bağlanır.

V4'te paket kapsamı, kaynak kanıtı ve olay geçişleri sürüme özgü. Yeni sözleşme, eski v4'ü okuyabilen motorun yanına eklenmeli. Yeni Dalga 1 geçişlerini v4 geçiş adlarına zorlamak, yağmur sayma, yeniden sınıflandırma ve harita çizme gibi kararları kaybettirir. İlk mekanizma art arda tüm olayları geçtikten sonra aynı uygulama noktası diğer sekiz mekanizma için kullanılır.

## İki dalganın ortak kaynak kontrolü

Denetim artık Dalga 2'yi de okuyor. Sabit `27a50959` girdisinde her dalga için 90 kitap, 720 sayfa, 15 karakter-mod eşleşmesi, dokuz kurgu ve kurgu-karakter çifti başına üç olay doğrulandı. Her sayfa, tekil kaynak kaydı ve metin içinde bulunan alıntıyla eşleşti. İki dalga arasındaki ve v4 ile tam sayfa tekrarları sıfır. Yapısal benzerlik değerlendirmesi ve metnin olay geçişini gerçekten gösterdiğinin denetimi ayrı çalışmalar.

Simit’in Süpürgesi düzeltmesi `Content/Pilots/five-friends-56-wave1-revisions/` içinde editoryal aday olarak duruyor. Eski kitabın sayfa 4 reddi ve düzeltmenin kabulü, çalışma ağacındaki gerçek kaynak dosyalarını kullanan Swift regresyonuna alındı. Adayın geri kalan L5 kitapları ve diğer kurgularla birlikte paketlenmesi açık.

## L5 dokuz kitapta gruplama sürekliliği

Bu okumada her kitabın 2–7. sayfaları karşılaştırıldı. İki ölçüt ve gözlenebilir sınıflama temel alındı. Bulgular yeni kaynak metni yazılırken açıklığa kavuşturulmalı.

| Kitap | Sayfa | İnceleme |
|---|---|---|
| Kestane Pütürlüler Grubunda | 3–6 | İki kozalak Kestane'nin dikeninde kalıyor. Altıncı sayfada tüm nesneler gruplandırılacaksa kozalakların geri dönmesi gösterilmeli. |
| Tırtıklı Kuzen | 3–6 | Dikenlerdeki yaprakların hangi kümeden geldiği ve yeniden sınıflama öncesi dönüp dönmediği açık değil. |
| Kestane Eğri Gruba Katıldı | 2–4 | İkinci sayfa uzun dalların ayrıldığını gösteriyor. Dördüncü sayfanın iki grup iddiası için kısa dalların da gruplandığı yazılmalı. |
| Uykulular ve Uyanıklar | 2–4 | Büyükler ayrılıyor, küçüklerin ayrı kümesi dördüncü sayfadan önce açıkça kurulmalı. |
| Yıldız’ın Tek Kişilik Grubu | 3–6 | Yuvaya ayrılan tek yaprak aynı kümenin yeniden gruplamasına katılacaksa geri bırakılmalı. |
| Rahat Dal, Rahatsız Dal | 3–6 | Yıldız'ın ayağındaki dalın ikinci gruplama öncesindeki durumu netleştirilmeli. |
| Simit’in Şehir Sırası | 3–4 | Simit'in dizdiği sıra önceki iki grubu bozup bozmadığını açık bırakıyor. İki grup korunuyorsa sıranın bunlarla ilişkisi yazılmalı. |
| Simit’in Süpürgesi | 3–4 | Tüm yapraklar karışıyor. Yeniden renk gruplarını kuran aday metin Swift regresyonundan geçti. |
| Kuyruk Gibi Bir Dal | 2–4 | Kısa dal grubu ikinci sayfada açık kurulmalı. Üçüncü sayfada kıvrılan kuyruğun Simit'e ait olduğu belirtilmeli. |

L5 kabulünde grup bilgisi kadar nesnelerin bir kısmının arkadaş tarafından ayrılması da ele alınmalı. Mevcut denetim tüm kümenin karışmasını modellediği için tek nesne çıkarma ve geri koyma vakaları ayrıca ele alınacak.

Tablodaki sekiz ek kitap için on sayfalık düzeltme `Content/Pilots/five-friends-56-wave1-revisions/l5-continuity.json` dosyasında ayrı editoryal adaylar olarak saklandı. Girdi kitap özetleri kanonik manifestle, değişen sayfa özetleri aday metinlerle eşleşti. Bu sekiz adayın sahne ve durum kanıtı henüz tamamlanmadı.
