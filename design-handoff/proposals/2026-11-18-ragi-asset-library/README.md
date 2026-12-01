# Ragi görsel kütüphanesi

18 Kasım 2026 · Kullanıcının kanonik karakter paftasına dayanır.

45 ayrı PNG üretildi. Yerleşik image_gen ile her varlık ayrı çağrıda, şeffaf arka plan istenerek yeniden çizildi. Özgün paftadan piksel kesimi değildir. Tam promptlar [PROMPTS.md](PROMPTS.md), görsel katalog [index.html](index.html). Gerçek üretim sayısı, dosya boyutları ve alfa bilgisi VALIDATION.json içinde doğrulanır.

## Kullanım eşlemesi

| Varlık | Kullanım önerisi |
|---|---|
| 01–05 | Karakter tutarlılığı ve farklı bakış açıları; ekran süsü olarak hepsi birlikte kullanılmaz |
| 06–11 | Dar konuşma alanları ve ifade portreleri |
| 12-wave | İlk açılış, Kim okuyor, selamlama |
| 13-celebrate | Yalnızca gündüz masal sonu; sürekli zıplama yok |
| 14–15, 17 | Karşılama, kitaplık, okuma daveti |
| 16-detective | Öğrenme / keşif modu |
| 18, 29–31 | Uyku modu, gece masal sonu |
| 19, 22–23, 27 | Sakin bekleme ve eşlik |
| 20–21 | Macera modu; koşu yalnızca görsel alternatif |
| 24-heart-hug | Favoriler ve sıcak masal sonu |
| 25-peek | Karşılama için alternatif; ahşap kenar görselin parçasıdır |
| 26-butterfly | Merak / yeni şeyler öğrenelim |
| 28-seated-back | Sahne içine arka bakış |
| 32-crown | İsteğe bağlı karakter alternatifi; rekabet/sıralama göstergesi değil |
| 33–42 | Tekil aksesuarlar; çanta, kitap, kalem, büyüteç, yıldız, kalp, kuyruk, pati, uyku ve heyecan işaretleri |
| 43-writing-new | Masal hazırlanıyor; mevcut Mascot.pencil için aday |
| 44-guide-new | Rehberlik ve yön gösterme |
| 45-retry-new | Nazik hata / yeniden deneme durumu; suçlama ve üzüntü yok |

## Entegrasyon sınırı

Bu paket uygulamaya yönelik görsel teslimidir. Aktif Assets.xcassets/Brand dosyaları ve SwiftUI ekranları değiştirilmedi. Mevcut MascotImage, RagiRig ve Metal kuklası eski çizimin konumlarına dayanır; yeni çizime körlemesine dosya değişimi yapmak göz kırpma/kol/kuyruk hareketlerini bozabilir. Uygulamaya geçişte 14 mevcut katalog rolü için görsel seçilmeli, rig normalize koordinatları ayarlanmalı, aydınlık/koyu ve küçük ekranlarda denenmeli. Bu görseller bir animasyonun ayrı eklem katmanları değildir; her biri tek parça poz PNG'sidir.

Tek ekranda en fazla bir Ragi, ebeveyn alanında yok; uyku ve okuyucu istisnaları docs/RAGI.md ve AGENTS.md ile korunur. Yeni battaniye/taç alternatifleri kullanıcının verdiği paftadan gelir; varsayılan kıyafet değiştirilmez. Referansta ayrı duran parıltı ve renk paleti karakter pozu değildir; renkler kanonik kimlikte sabit, yıldız 37 numarada bağımsızdır.

## Dosyalar

- [Önden](assets/01-front.png)
- [Üç çeyrek](assets/02-three-quarter.png)
- [Sağ profil](assets/03-profile.png)
- [Arkadan üç çeyrek](assets/04-back-three-quarter.png)
- [Arkadan](assets/05-back.png)
- [Mutlu yüz](assets/06-face-happy.png)
- [Sakin yüz](assets/07-face-calm.png)
- [Huzurlu yüz](assets/08-face-content.png)
- [Gülen yüz](assets/09-face-laugh.png)
- [Şaşıran yüz](assets/10-face-surprised.png)
- [Düşünen yüz](assets/11-face-thinking.png)
- [El sallama](assets/12-wave.png)
- [Küçük kutlama](assets/13-celebrate.png)
- [Masal kitabı](assets/14-magic-book.png)
- [Ayakta okuma](assets/15-reading.png)
- [Büyüteçle keşif](assets/16-detective.png)
- [Oturarak okuma](assets/17-seated-reading.png)
- [Kıvrılarak uyku](assets/18-curled-sleep.png)
- [Oturarak düşünme](assets/19-seated-thinking.png)
- [Yürüyüş](assets/20-walking.png)
- [Koşu](assets/21-running.png)
- [Sakin duruş](assets/22-neutral.png)
- [Oturuş](assets/23-seated.png)
- [Kalbe sarılma](assets/24-heart-hug.png)
- [Kenardan bakış](assets/25-peek.png)
- [Kelebeği izleme](assets/26-butterfly.png)
- [Kuyrukta dinlenme](assets/27-tail-rest.png)
- [Arkadan oturuş](assets/28-seated-back.png)
- [Patilerde uyku](assets/29-paws-sleep.png)
- [Battaniyede uyku](assets/30-blanket-sleep.png)
- [Battaniyede uyanık](assets/31-blanket-awake.png)
- [Taçlı Ragi](assets/32-crown.png)
- [Çanta](assets/33-backpack.png)
- [Kitap](assets/34-book.png)
- [Kalem](assets/35-pencil.png)
- [Büyüteç](assets/36-magnifier.png)
- [Yıldız](assets/37-star.png)
- [Kalp](assets/38-heart.png)
- [Kuyruk](assets/39-tail.png)
- [Pati izi](assets/40-pawprint.png)
- [Uyku işareti](assets/41-sleep-symbol.png)
- [Heyecan işareti](assets/42-exclamation.png)
- [Yeni: masal yazma](assets/43-writing-new.png)
- [Yeni: rehberlik](assets/44-guide-new.png)
- [Yeni: yeniden deneyelim](assets/45-retry-new.png)


## Kalite durumu

Bu set görsel inceleme ve entegrasyon hazırlığı teslimidir; tamamı yayın onaylı değildir. Özellikle 39-tail, 40-pawprint, 41-sleep-symbol ve 42-exclamation çevresinde üretim aracının gideremediği hale/arka plan kalıntısı var; bunlar uygulamada kullanılmamalı. Tekrar üretimler denendi, başarısız sürümler ana pakete çoğaltılmadı. Diğer pozların küçük ekran ve koyu zemin kenar incelemesi ile RagiRig ayarı uygulamada henüz yapılmadı. Bazı yüz portrelerinin düz alt kenarı mevcut büst kullanımına uygundur; referans paftanın birebir kesimi değildir. Çanta biçiminde fermuar/kapak ayrıntıları arasında küçük üretim farkları bulunuyor; kanonik çanta ayrıntısı son seçimde tekleştirilmeli.
