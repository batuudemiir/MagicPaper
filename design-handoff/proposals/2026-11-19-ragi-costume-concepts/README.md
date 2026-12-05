# Ragi · Kıyafet ve tema konseptleri

19 Kasım 2026. Kullanıcının açık isteği üzerine sekiz yeni kıyafet/tema çalışması. Bunlar varsayılan kıyafeti değiştiren ürün kararı değil, ayrı konsept görselleridir. Yerleşik image_gen ile her konsept ayrı çağrıda ve şeffaf arka plan istenerek üretildi.

[Galeriyi aç](index.html) · [Prompt seti](PROMPTS.json)

## Sabit kimlik

Referans: `../2026-11-18-ragi-asset-library/assets/01-front.png`. Mor ve erik tonlu tüy, krem yüz bantları, bal rengi gözler, kulaklar, alın tüyü, kısa tombul gövde ve büyük halkalı kuyruk korunur. Sarı çanta ve mor yıldız tema bağını sürdürür. Kıyafetler yüzü ve kuyruğu kapatmamalı; dokular mat ve boyalı kalmalı. Sahne, yazı, arka plan ve görsel efekt istenmedi.

## Konseptler

### 1. Masal Anlatıcısı

Kısa mor pelerin, yıldız tokası ve açık kitap. Marka için en güçlü aday: karşılama ve masal daveti.

Palet: Erik moru · sıcak altın · krem. Tema: Masallar ve ilk karşılama.

[Görsel](assets/01-masal-anlaticisi.png)

### 2. Uyku Arkadaşı

Yıldız işlemeli pijama ve ay yastığı. Uyku modunda sakin giriş; hareket yavaş ve düşük genlikte olmalı.

Palet: Gece mavisi · lavanta · krem. Tema: Uyku öncesi.

[Görsel](assets/02-uyku-arkadasi.png)

### 3. Orman Kâşifi

Yosun yeşili yelek, keşif şapkası ve harita. Macera modunu küçük boyutta ayırt etmeye yardımcı olur.

Palet: Yosun yeşili · hardal · mor. Tema: Maceraya çıkalım.

[Görsel](assets/03-orman-kasifi.png)

### 4. Yıldız Gözlemcisi

İndigo ceket ve küçük teleskop. Uzay temalı keşif; yüzü kapatan kask yerine iki göz açıkta kalır.

Palet: İndigo · yumuşak turkuaz · altın. Tema: Uzay ve merak.

[Görsel](assets/04-yildiz-gozlemcisi.png)

### 5. Minik Ressam

Turkuaz önlük, mor bere ve tek fırça. Renkler ve yaratıcı etkinlikler için; çizimden masal özelliğinin mevcut olduğu anlamına gelmez.

Palet: Turkuaz · mercan · lavanta. Tema: Renkler ve yaratıcılık.

[Görsel](assets/05-minik-ressam.png)

### 6. Bahçe Dostu

Adaçayı tulum, hasır şapka ve küçük filiz. Doğa, bakım ve sabır anlatıları; öğrenme modu için sıcak aday.

Palet: Adaçayı · leylak · hardal. Tema: Doğa ve yeni şeyler öğrenelim.

[Görsel](assets/06-bahce-dostu.png)

### 7. Kış Masalı

Kiremit hırka, kısa krem atkı ve leylak bere. Mevsimsel karşılama ve birlikte okuma; zaman baskısı veya süreli koleksiyon önerilmez.

Palet: Kiremit · yulaf kremi · leylak. Tema: Kış ve birlikte okuma.

[Görsel](assets/07-kis-masali.png)

### 8. Deniz Gezgini

Çizgili denizci üstü ve küçük deniz kabuğu. Deniz dünyası ve merak; sakin keşif karakteri.

Palet: Deniz mavisi · krem · mercan. Tema: Deniz ve keşif.

[Görsel](assets/08-deniz-gezgini.png)

## Önerilen öncelik

İlk üç aday: Masal Anlatıcısı (marka/karşılama), Uyku Arkadaşı (uyku modu), Orman Kâşifi (macera modu). Bahçe Dostu öğrenme modu için aday. Diğerleri masal dünyasına veya mevsime bağlı alternatifler.

## Teslim ve sınır

Görseller tek parça kıyafetli Ragi çizimleridir; ayrı giydirme katmanları veya animasyon dosyaları değildir. Kıyafetin otomatik olarak çocuk avatarına uygulanacağı bir sistem kurulmadı. SwiftUI, Assets.xcassets ve RagiRig değiştirilmedi. Uygulama boyutlarında ve hareketle doğrulama yapılmadı. Son seçimden sonra birden fazla poz gerekirse her kostüm için ön/yan/arka görünüş ve ifade devamlılığı ayrıca çalışılmalı. Görsel boyutları, alfa ve SHA-256 bilgisi VALIDATION.json içinde.


## Görsel kontrol

Sekiz çıktı tek tek incelendi: tema aksesuarları, mor tüyler, krem yüz çizgileri, bal rengi gözler, çanta ve kuyruk okunuyor. 02 Uyku Arkadaşı şapka çevresinde açık renk kesim/maskeleme kalıntısı taşıyor; konsept yönünü incelemek için tutuldu, yayın varlığı olarak kullanılmadan önce temizlenmeli. Kış kıyafetinde örgü atkı içeriden dolanıyor; küçük boyutta gövdeyi çok doldurup doldurmadığı ayrıca denenmeli. Bu paket konsept teslimidir; sekiz dosyanın da uygulama kullanımına hazır olduğu iddia edilmez.
