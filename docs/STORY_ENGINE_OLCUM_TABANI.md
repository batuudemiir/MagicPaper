# Story Engine ölçüm tabanı

## Karşılaştırma yöntemi

28 Kasım 2026 ölçümünün kaynak sürümü `00310ff9`. Ölçüm bu sürümün temiz bir kopyasında çalıştırıldı. Birebir tekrar sayacı, tohumdan bağımsız olarak bir çocuğa sunulan kitabın bütün sayfa metinlerini sırasıyla karşılaştırır.

- **Kapsam** gerçek seçim ve içerik bağlama akışından sayılır. En koruyucu filtre altında gösterilen konular en az üç olay örgüsü mekanizmasına ulaşmıştır. Gizli konular katalogda tanımlı olduğu halde bu kesitte eşiğe ulaşamayanlardır.
- **Çeşitlilik** her yaş ve mod için `roadmap-v1-0` ile `roadmap-v1-49` arasındaki 50 sabit tohumla ölçülür.
- **Okuma dizisi** her yaş ve mod için üç ayrı okur, okur başına yüz kitapla ölçülür. Tanıdık satır oranı 4–10, 11–25 ve 51–100. kitap aralıkları için yazılır. Olay örgüsü tekrarı, üç okurun ilk tekrar gördüğü kitap numaralarını gösterir.
- **Otomatik doğrulama** için paket dizininde `MP_ENGINE_MATRIX=1 swift test --filter 'EngineRoadmapBaselineTests|CoverageReportTests|ReadingSequenceTests'` çalıştırılır.

## Yaş ve mod matrisi

Kapsam sütunu en koruyucu ayardaki yazılabilir şablon ve olay örgüsü mekanizması sayılarını gösterir. Okuma dizisi ve çeşitlilik ölçümü filtresiz çalışır.

| Yaş | Mod | Kapsam | Yazılan / tohum | Başarısız / birebir tekrar | İlk olay örgüsü tekrarı | Tanıdık satır (%) |
|---|---|---:|---:|---:|---:|---:|
| 3-4 | Öğrenme | 8/8 | 50/50 | 0 / 0 | 5 / 6 / 6 | 29,8 / 64,8 / 95,7 |
| 3-4 | Macera | 4/4 | 50/50 | 0 / 0 | 5 / 5 / 4 | 53,0 / 85,3 / 98,9 |
| 3-4 | Uyku öncesi | 4/4 | 50/50 | 0 / 0 | 4 / 4 / 4 | 71,7 / 93,3 / 100,0 |
| 5-6 | Öğrenme | 16/13 | 50/50 | 0 / 0 | 10 / 5 / 7 | 9,2 / 42,2 / 86,5 |
| 5-6 | Macera | 4/4 | 50/50 | 0 / 0 | 5 / 6 / 4 | 12,0 / 54,3 / 92,3 |
| 5-6 | Uyku öncesi | 4/4 | 50/50 | 0 / 0 | 5 / 5 / 5 | 62,3 / 93,2 / 100,0 |
| 7-8 | Öğrenme | 10/10 | 50/50 | 0 / 0 | 6 / 9 / 7 | 17,1 / 55,7 / 91,9 |
| 7-8 | Macera | 4/4 | 50/50 | 0 / 0 | 2 / 5 / 5 | 18,2 / 67,9 / 96,5 |
| 7-8 | Uyku öncesi | 4/4 | 50/50 | 0 / 0 | 5 / 5 / 4 | 64,9 / 93,8 / 99,9 |
| 9-10 | Öğrenme | 10/10 | 50/50 | 0 / 0 | 4 / 6 / 6 | 25,0 / 66,2 / 92,9 |
| 9-10 | Macera | 4/4 | 50/50 | 0 / 0 | 4 / 5 / 2 | 27,7 / 79,1 / 99,3 |
| 9-10 | Uyku öncesi | 4/4 | 50/50 | 0 / 0 | 4 / 5 / 2 | 31,1 / 89,5 / 99,9 |

## Modları dönüşümlü okuma

| Yaş | İlk olay örgüsü tekrarı | Tanıdık satırlar (4–10 / 11–25 / 51–100) |
|---|---:|---:|
| 3–4 | 5 / 7 / 4 | %23 / %60 / %91 |
| 5–6 | 7 / 7 / 9 | %11 / %40 / %84 |
| 7–8 | 9 / 7 / 7 | %16 / %47 / %88 |
| 9–10 | 6 / 7 / 10 | %7 / %52 / %90 |

## Değişikliklerden sonraki ölçüm

Güncel katalog aynı 12 kesitte 600 sabit tohumlu denemenin tamamını yazdı. 3.600 kitaplık dizide yazım hatası veya birebir tekrar görülmedi. 3–4 yaş uyku öncesi havuzu koruyucu ayarda dört olay örgüsünden beşe çıktı. Yeni olay örgüsü okuma geçmişi olduğunda seçime katılır.

| 3–4 yaş uyku öncesi | Önce | Sonra |
|---|---:|---:|
| Tanıdık satır oranı, 4–10. kitaplar | %71,7 | %70,3 |
| Tanıdık satır oranı, 11–25. kitaplar | %93,3 | %90,6 |
| Tanıdık satır oranı, 51–100. kitaplar | %100 | %99,8 |

Diğer yaş ve mod kesitlerinde tanıdık satır oranı aynı kaldı. Simülasyon katalog, olay dizisi ve yazılmış masal geçmişini karşılaştırır. Uygulamadaki favori ve tamamlama ağırlıkları ayrı seçim testleriyle ölçülür.

## Katalogda görülen boşluklar

- 3–4 öğrenme bandında meslekler ve bilim konuları üç mekanizma eşiğine ulaşmıyor. Hayvanlar, tarih ve sporlar seçilebiliyor.
- Uyku öncesi havuzu her yaş bandında dört olay örgüsüyle sınırlı. Konu seçimi uyku akışında bulunmuyor.
- Macera havuzunda en koruyucu ayarda her yaş bandında dört olay örgüsü bulunuyor. 5–6 yaşta filtre kaldırıldığında bu sayı altıya çıkıyor. Ek olay örgüsü yazarken koruyucu ayarın da yararlanabileceği içerik önceliklidir.

## Editoryal doğrulama

Her yaş ve mod için sabit tohumlu örnekler incelenir. Uyku masalında duygunun yumuşaması ve son sayfanın sakinliği, öğrenme masalında keşfedilen olgunun doğruluğu ve hikâyedeki yeri, macerada ise çocuğun eyleminin çözümü ilerletmesi kontrol edilir. Yapısal doğrulama anlatının bu niteliklerini destekleyen beat dizilerini denetler. Örnek okuması, cümlelerin akıcılığı ve yaşa uygunluğu için ayrı bir yayın adımıdır.

Sabit tohumlu metin örnekleri için paket dizininde `MP_EDITORIAL_SAMPLES=1 swift test --filter StoryDraftQualityTests` çalıştırılır.

İlk örnek turunda 12 masal okundu. Dört uyku masalı sakin bitiyor. Dört macerada da çocuğun kararı veya eylemi çözümü ilerletiyor. Öğrenme masallarında 9–10 örneği bir yöntem gösteriyor, fakat keşfedilen sırrı açıklamıyor. 3–4 örneğinde pusulanın işlevi, 5–6 örneğinde düşmüş yuvayla yapılan iş, 7–8 örneğinde ise gözlenen düzenin anlamı belirsiz kalıyor. 7–8 örneğinde ayrıca “Pazar Yeri'de” çekimi düzeltilmeli. Bu örnekler teknik denetimden geçti ve editoryal geçiş için içerik çalışması gerekiyor.

İkinci turda dört yaş bandında ve üç modda otomatik anlatı denetimi geçti. Düşmüş yuva örneğinde çocuğun ne yaptığı belirginleşti. Pazar Yeri çekimi düzeldi. Pusulanın olay içindeki işlevi, gözlenen düzenin anlamı ve 9–10 yaş örneğinde gizemin somut karşılığı editoryal incelemede açık kaldı.
