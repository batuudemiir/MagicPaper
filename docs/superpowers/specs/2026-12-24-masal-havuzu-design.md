# Masal motoru ve havuz: ölçüm, karar ve yol

24 Aralık 2026. Batuhan'ın isteği: "story motorunu geliştirmemiz ve havuzu büyütmemiz gerekiyor, hedefimizde olan hikaye konularını yapmalıyız" ve ardından "ama önce mevcut konularda yeteri kadar varyasonumuz var mı onlara da bakalım".

## Karar

Önce mevcut 11 konu derinleşir (Aşama 1). Yeni konular (Aşama 2) ve özel günler (Aşama 3) ondan sonra gelir. Her aşamanın kendi planı olur; Aşama 1'in planı `docs/superpowers/plans/2026-12-24-mevcut-konulari-derinlestirme.md`.

## Ölçüm (main a2774be, `.mostProtective`)

Hep aynı konuyu seçen 2 çocuk, çocuk başına 30 masal, okuma geçmişi motora veriliyor. "Tanıdık" = o çocuğun daha önce okuduğu satır. Hücre: 10-20. masallardaki tanıdık satır oranı.

| Konu | 3-4 | 5-6 | 7-8 | 9-10 |
|---|---|---|---|---|
| Meslekler | kapalı | %51 | %75 | %80 |
| Sporlar | %88 | %64 | %70 | %77 |
| Hayvanlar | %58 | %38 | %47 | %46 |
| Bilim ve uzay | kapalı | %45 | %66 | %68 |
| Tarih | %63 | %39 | %62 | %61 |
| Yeni bir ülke | %71 | %60 | %60 | %71 |
| Yeni bir şehir | %76 | %58 | %59 | %71 |
| Denizin altı | %87 | %61 | %61 | %77 |
| Gökyüzü ve uzay | %73 | %53 | %58 | %66 |
| Vahşi doğa | %75 | %46 | %54 | %67 |
| Hazine avı | %71 | %46 | %52 | %62 |

Satırların yarısının tanıdık olduğu ilk masal: 3-4'te 4-12, 5-6'da 9-16, 7-8'de 7-13, 9-10'da 7-14. Olay örgüsü 2-7. masalda tekrar ediyor. Geçmiş verilince başlık tekrarı neredeyse yok.

## Üç neden

1. **İnce beat'ler.** Standart yay beat'lerinde, 12'den az genel satırı olan 103 beat × uzunluk hücresi var. 3-4 yaşta engel sayfasının (`obstacle_raises`) 4 satırı var. Konu ne olursa olsun bu sayfa aynı dört satırdan geliyor.
2. **Konu metne az giriyor.** Dünya satırı (`settingTags`) yalnızca şehir, ülke ve tarihte, yalnızca ilk ve son sayfada var. Gökyüzü, deniz, vahşi doğa, spor ve mesleklerde sıfır. (Meslek satırları `occupationRequire` ile ayrı tutuluyor, onlar var.)
3. **İçerik dar.** Sporlar 3 nesne ve 1 alan. Bilim 2 keşif. 3-4'te Meslekler 0, Bilim 1 mekanizma. Beş arkadaş; Sporlar, Meslekler, Tarih, Ülke, Deniz ve Gökyüzü'nde hiç çıkmıyor, Şehir'de yalnızca Simit var.

## Denenen çözümler (deneme kopyasında, metin yazılmadan)

Yeni satırın yerini tutan, kimliği farklı kopya satırlarla ölçüldü. Sayılar tekrarı gösterir, metin kalitesini göstermez.

| Deneme | 3-4 | 5-6 | 7-8 | 9-10 |
|---|---|---|---|---|
| Gökyüzü, bugün | %73 | %53 | %58 | %66 |
| Dünya satırı eklendi, motor aynı (uzunluk sınıfı başına 2) | %74 | %62 | %68 | %74 |
| Aynı 2 satır, motor okunmuş dünya satırını bırakıyor | %73 | %47 | %52 | %62 |
| Uzunluk sınıfı başına 4 satır, motor değişmiş | %69 | %47 | %48 | %58 |
| İnce beat'ler 12 satıra çıktı | %60 | %48 | %52 | %53 |
| İkisi birlikte (4 dünya satırı, 12 genel satır) | %55 | %44 | %44 | %48 |

Sonuç: dünya satırı yazmadan önce motor değişmeli. Bugünkü motor dünya satırını hep öne aldığı için az sayıda dünya satırı tekrarı artırıyor.

Yedi beat'e (`notice_anomaly`, `meet_companion`, `obstacle_raises`, `commit`, `first_attempt`, `succeed`, `warm_close`) dünya satırı koyunca masalın 8 sayfasından 5-6'sı o dünyayı anlatıyor (dinozor denemesi, geçmişsiz).

Beş arkadaşın `habitat`'ına dünya etiketleri eklenince yeni blueprint yazmadan Şehir, Ülke, Tarih, Deniz ve Gökyüzü'nde bağlanıyorlar. Mekanizma sayısı: Kestane 3-9, Simit 2-6, Böğürtlen 2-5, Tarçın 1-2, Yıldız 1-4.

Yeni konu tarifi (3 mekân, 2 arkadaş, 3 keşif, 1 konu kaydı) dinozor, korsan, araba ve prenses için denendi: dört yaşta da 5-7 mekanizma, sıfır hata. Yeni olay örgüsü gerekmiyor.

## Aşama 1 hedefleri

- Açık her konuda 10-20. masallardaki tanıdık satır oranı: 3-4'te en çok %60, öbür yaşlarda en çok %55.
- Konu seçilen masalın ilk okunuşunda 8 sayfadan en az 5'i o dünyayı anlatır (dünya satırı yazılan yedi konu).
- 11 konunun 11'i dört yaşta da açık.
- Şehir, Ülke, Tarih ve Gökyüzü'nde beş arkadaştan en az üçü seçilebilir.

## Kurallar

Yazım ve içerik kuralları planın "Global Constraints" bölümünde. Konu adımının ekranda ne zaman sorulacağı "Masal oluşturma adımlarını canlandır" işinde; Batuhan 24 Aralık'ta "Yalnızca işe yaradığında sor"u seçti (5-6 yaşta arkadaş seçilince konu sorulmaz, özel kitap gelir; öbür yaşlarda en az iki konu varsa sorulur). Bu yüzden Aşama 1'de metin sırası 3-4, 9-10, 7-8, 5-6.

## Sonraki aşamalar

**Aşama 2, yeni konular** (sıra: Dinozorlar, Korsanlar, Arabalar, Prensesler). Dördü de `interests` listesinde duruyor ama içeriği sıfır. Konu başına: 3 mekân, 2 arkadaş, 3 keşif, 1 `storyTopics` kaydı, dünya satırları, `MP.World.from(settingTags:)` etiketi, ChatGPT için kapak ve sahne paketi. Korsanlar'da silah, kaçırma ve hırsızlık yok; Prensesler'de kurtarılma ve güzellik ölçüsü yok; Arabalar'da yarış ve hız övgüsü yok.

**Aşama 3, özel günler.** Dört kişisel gün 7-8 ve 9-10'a yazılır, sonra takvim günleri: Dünya Masal Günü (20 Mart), 23 Nisan, yaz tatili, okula dönüş. Kaynak: `docs/OZEL_GUN_TEMA_PLANI.md`. Ramazan Bayramı 9-11 Mart 2027'de.

**Karar bekleyen:** doktora gitmek ve taşınmak gibi hazırlık masalları (rakip belgesindeki 5. öneri).

## Ölçümün sınırı

Okuma ölçümü Linux'ta, konu başına 2 çocuk × 30 masalla yapıldı; hücreler birkaç puan oynayabilir. Kesin taban Aşama 1'in 2. işinde kaydedilir.
