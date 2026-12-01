# V4 çizim kapsaması, ikinci tur

1 Aralık 2026 · Dal: `claude/project-thread-idbjrz` · Taban: `entegrasyon/codex-dallari-aralik`

## Sonuç

Uygulamadaki 90 V4 kitabının 21'inde çizim vardı (42 sayfa). Bu turda kalan 69 kitabın 552 sayfası tek tek okundu ve yalnız mevcut 35 onaylı çizimle 155 yeni kural yazıldı. Yeni görsel üretilmedi; metin, seed, motor seçimi ve payload pini değişmedi.

| | Önce | Sonra |
| --- | --- | --- |
| Çizimli kitap | 21 / 90 | **88 / 90** |
| Çizimli sayfa | 42 | **181** |
| 3 çizimli kitap | 6 | 28 |
| 2 çizimli kitap | 9 | 37 |
| 1 çizimli kitap | 6 | 23 |
| Gösterilen farklı çizim | 30 | 35 |

Mod bazında: uyku 30/30 kitap (51 sayfa), öğrenme 28/30 (63), macera 30/30 (67). Çizimsiz kalan iki kitap `l2_bear_v1` ve `l2_hedgehog_v1`: "düşmüş dalın altındaki yaprak" sahnesine uyan bir çizim yok.

Ölçüm `measure.py` ile yapıldı: `P56StoryArtBinder.planned` seçimini (öncelik, pencere [1-2]/[3-6]/[7-8], kitap başına en çok 3, aynı dosya SHA'sı bir kez) Python'da aynen yürütür. Aynı betik eski politikada Codex'in ölçtüğü 21 kitap / 42 sayfa / 30 çizim sonucunu birebir verir. Seçimin kitap kitap dökümü `coverage.json` içinde.

## Kurallar nasıl seçildi

Her kural sayfanın tam metnine bakılarak yazıldı; not, şablon kimliği ve şablon SHA'sıyla birlikte `reviewed-rules-r2.json` içinde. İlk turdaki ölçütler korundu:

- Nesne yalnız o sayfada fiziksel olarak sahnedeyse çizilir. Hatırlama sayfalarına (örneğin A3 p2 kök, U3 p2 yaprak) çizim bağlanmadı.
- Çizim metinle çelişen bir durum göstermez. Örnek: "düz minder" için kabarık minder değil alçak döşek; iki yapraklı L1 sayfalarında tek yapraklı "boşluk" çizimi açılışa konmadı, yalnız temas anı (p5) kırpımı kullanıldı; kısa/uzun çizgili A2 tahtalarına düz çizgi/ok çizimi bağlanmadı.
- Tarçın pozları yalnız metindeki pozla eşleşince kullanıldı ("kuyruğunu burnuna örttü" sayfalarına burnu patilerinde pozu bağlanmadı).

Yeni olan tek şey **kimlik çizimleri**: beş arkadaşın onaylı karakter çizimi, arkadaşın uyanık, yerde ya da dalda, nötr durduğu ve imza eşyasının metinle çelişmediği sayfalarda (çoğu açılış sayfası) kullanıldı. 181 sayfanın 38'i bu türden; öncelikleri (100) nesne kurallarından (150) düşük olduğu için aynı pencerede nesne varsa nesne seçilir. Böğürtlen'in çantası askıdayken kimlik çizimi kullanılmadı. Kimlik çizimleri çıkarılırsa çizimli kitap sayısı 79'a iner.

`reviewID` `v4-app-art-review-2026-12-01-r2` oldu. Kaydedilmiş masallar etkilenmez: bağlama yalnız yeni masal üretilirken yapılır, kayıtlı `StoryPageArt` yeniden seçilmez.

## Doğrulama

- Kural geçerliliği (`P56StoryArtPolicy.isValid` kural kısmı): yinelenen kural yok, tüm asset'ler mevcut, sayfalar 1-8, kitaplar politikada. `measure.py` bunu her çalışmada denetler.
- `resourceSHA256` yeni JSON baytlarına güncellendi; JSON biçimi önceki dosyayla aynı yazıcıyla üretildi (`indent=2`, `ensure_ascii=False`).
- iOS testleri bu ortamda çalıştırılamadı (Linux, Xcode yok). `P56StoryArtPolicyTests` ilk kuralın kitabını kullanır; ilk kural değişmedi. CI ya da Mac'te çalıştırılacak komut ilk raporda.

## Tam kapsama için gereken yeni çizimler

3 çizim penceresinin hepsini doldurmak için 89 boş pencere kalıyor. Hepsi birkaç tekrar kullanılabilir çizimle kapanır. Stil: `magicpaper-gouache-v4-1`, şeffaf arka plan, karakter kartlarındaki renk ve imza eşyaları.

**A. Uyuyan pozlar (5 çizim, uyku kapanışları, ~24 pencere)**
- Tarçın minderde kıvrılmış, kuyruğu burnunun üstünde, gözler kapalı.
- Kestane minderde top olmuş; yalnız burnu ve hardal yaprağı görünür.
- Yıldız tüneğinde tüyleri kabarmış, yuvarlak, gözler kapalı.
- Simit minderde kıvrılmış, kuyruğu burnunda, zili patisinin altında.
- Böğürtlen yan yatmış, mor lekeli patisi başının altında.

**B. Yanında yürüyen pozlar (5 çizim, öğrenme ve macera kapanışları, ~20 pencere)**
Her arkadaş yandan, patikada sakin yürürken. Çoğu kapanış sayfası "patikaya döndüler, X yanında yürüdü" diye biter.

**C. Odada uyanık dinleyen pozlar (5 çizim, uyku orta sayfaları, ~15 pencere)**
Minderde ya da tünekte oturmuş, başı hafif eğik, dinleyen arkadaş. U3 anı sayfalarında çocuk anlatırken arkadaşın dinlemesi.

**D. Sahne nesneleri (~10 çizim, ~30 pencere)**
- L2: düşmüş dalın altından görünen yeşil yaprak ucu; aynı dal, altında bütün yaprak (2).
- L2: yerde kıvrılmış büyük yaprak, yakın kenarı öbürünü gizliyor; öbür yandan görünüş (2).
- L1: alçak dalda iki kuru yaprak, biri dala yakın (1).
- L3: yaprağın ortasında, damar üstünde damla; uçta yan yana iki damla (2).
- A2: kısa ve uzun çizgili iki ayrı tahta; tamamlanmış kısa-uzun-ok işareti (2).
- A1: düz açıklıkta açık kahve ve koyu toprak sınırı, ötede geniş ağaç (1).

A ve C setleri tek başına uyku kitaplarının hepsini 3 çizime yaklaştırır. Çizimler gelince bu klasördeki `add_rules.py` yeni asset'lerle genişletilip yeniden çalıştırılır.

## Metin notu

`a2_fox_event03_v1` p1'de "Tarçın de oradaydı" yazıyor; "Tarçın da" olmalı. Metin değişikliği payload pinini değiştireceği için bu turda dokunulmadı.
