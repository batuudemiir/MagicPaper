# Yeni masal oyunları: tasarım

Durum: On oyunu Batuhan seçti (26 Aralık 2026). Masallara dağılımı koordinatörün geçici kararı;
Batuhan henüz onaylamadı, isterse değişir.
Oynanabilir örnek: https://claude.ai/artifact/DsbEBsnQDeMPpRK4gAxfga
Önceki belge: `2026-12-25-masal-oyunlari-design.md`. Oradaki akış, ortak kurallar, süre sınırı,
ebeveyn anahtarı ve erişilebilirlik burada da geçerli. Bu belge yalnız değişeni ve ekleneni yazar.

## Ne ve neden

Batuhan "daha fazla oyun türet, çocuklara yönelik eğlenceli ve öğretici" dedi, örneği oynadı ve
on oyunu seçti. Bugün uygulamada dört oyun var. Kendi oyunu olmayan her masal Kâğıt sahne ile
bitiyor, her uyku masalı Yorganı ört ile. Aynı çocuk aynı oyunu üst üste görüyor. On oyun bunu
çözer ve her biri tek bir şey öğretir.

## Batuhan'ın kararları (26 Aralık)

- Olsun: Kelebeğin kanadı, Duvardaki gölge, Zil ezgisi, Böğürtlen sofrası, Önce ne oldu?,
  Heceden köprü, Yıldızları uyut, İki yandan bak, Adım adım, Geldiğin yol.
- Olmasın: Tık sesi nereden? Koddaki yeri (`StoryGame.knock`) silinir.

Aşağıdaki eşleştirme, dönüşüm kuralı ve yapım sırası Claude'un önerisidir.

## Hangi masalda hangi oyun

**Kendi oyunu olan masallar**

| Masal | Oyun | Değişti mi |
|---|---|---|
| Patikadaşlar A1 / motor `threshold` | Adım adım | hayır, ilk kez yazılıyor |
| Patikadaşlar A2 / motor `appeal` | Yol işareti | hayır |
| Patikadaşlar A3 / motor `absence` | Geldiğin yol | hayır, ilk kez yazılıyor |
| Patikadaşlar L1 | Zil ezgisi | Tık sesi'nin yerine: bu masallar da dinlemeyi anlatıyor |
| Patikadaşlar L2 / motor `misreading` | İki yandan bak | hayır, ilk kez yazılıyor |
| Patikadaşlar L3 / motor `charge` | Damla | hayır |
| Motor `unexplained` | Duvardaki gölge | Tık sesi'nin yerine: "bu neyin gölgesi?" merakı |

**Çeşit havuzu.** Masallar, Originals, günün masalı, eski kayıtlar ve gündüz okunan uyku
kitapları bu havuzdan alır: Kelebeğin kanadı, Böğürtlen sofrası, Önce ne oldu?, Heceden köprü,
Zil ezgisi, Duvardaki gölge, Kâğıt sahne.

| Havuz oyunu | Gelme koşulu |
|---|---|
| Kelebeğin kanadı, Kâğıt sahne | her masal, her yaş |
| Böğürtlen sofrası | 3-7 yaş |
| Zil ezgisi | 4 yaş ve üstü |
| Duvardaki gölge | 5 yaş ve üstü |
| Önce ne oldu? | 4 yaş ve üstü, masalda en az üç ayrı sayfa resmi |
| Heceden köprü | 5 yaş ve üstü, masalda 2-4 heceli tek sözcüklük bir yeni kelime |

**İki oyunun yeri dar.** Bugün 70 masal ve 5 seri dosyasının hiçbirinde sayfa resmi ya da yeni
kelime kaydı yok, Patikadaşlar kitaplarında da yeni kelime yok. Kural böyle bırakılırsa bu iki oyun
neredeyse hiç çıkmazdı. Bu yüzden Önce ne oldu? Patikadaşlar'ın yeniden okunuşuna bağlandı.
Heceden köprü için de Masallar'daki her masala, metninde geçen bir kelime ve kısa anlamı yazılır.
Motorun yazdığı masallar kendi yeni kelimelerini kullanır.

Yaş bilinmiyorsa yalnız ilk satır gelir. Yaşlar Claude'un tahminidir, telefonda bakılır.

**Dönüşüm kuralı**

1. Havuzdan, koşulu tutan oyunlar arasında çocuğun en uzun süredir görmediği seçilir.
2. Motor masalının oyunu o çocuğun son üç masalından birinde geldiyse yerine havuzdan seçilir.
   106 motor kaydının 38'i `charge`; kural olmazsa Damla çok sık gelirdi.
3. Patikadaşlar kitabı ilk okunuşta kendi oyunuyla biter, çünkü oyun o masalın işidir. İkinci
   okunuşta Önce ne oldu? gelir, sonra ikisi sırayla. Masalı bilen çocuk sıralamayı daha kolay yapar.
4. Öbür masallarda verilen oyun saklanır, yeniden okununca aynı oyun gelir.
5. Uykuda Yorganı ört ile Yıldızları uyut sırayla gelir. Yeniden okunan uyku masalında da sıra işler.

Kayıt çocuk başına, yalnız cihazda durur: masal kimliği, oyun adı, sıra. Gönderilmez. Kayıt yoksa
ya da bozuksa liste boş sayılır; hiçbir masal oyunsuz kalmaz.

## Oyunlar

Ölçüler ve sözler için örnek kaynak: `/mnt/project-files/masal-oyunlari/yeni-oyunlar/oyunlar.js`.
"Arkadaş" masalın arkadaşıdır, yoksa Ragi. Ragi ile beşli aynı karede görünmez.

1. **Kelebeğin kanadı (simetri).** Çocuk kâğıt kelebeğe dört boyayla benek koyar, parmağını
   sürerse çizgi olur. "Katla" iki kanadı birbirine basar, boya iki yanda da görünür. Yeni benek
   eklenirse düğme yine "Katla" olur, yoksa "Uçur". Kelebek arkadaşın başına konar. Yanlış yok,
   kendiliğinden bitmez. Boyalar saklanmaz.
2. **Duvardaki gölge (ışık ve uzaklık).** Fener masada ileri geri sürülür. Gölgenin boyu fenerin
   uzaklığıyla orantılıdır: `1 + 1/uzaklık`. İki tur: önce büyük, sonra küçük çizgi. Gölge çizgiye
   oturunca zıplar. Duvardaki kâğıt kukla, anlatan arkadaştan başka biridir; anlatan Ragi ise
   kukla uçurtmadır.
3. **Zil ezgisi (dinleme, sıra).** Üç zil: büyük kalın, küçük ince ses verir. Arkadaş 2, 3, 4
   sesli ezgi çalar, çocuk tekrarlar. Başka zil çalınırsa arkadaş ezgiyi bir daha çalar ve sıradaki
   zil sallanır. Sonda çocuk altı sesle kendi ezgisini kurar, arkadaş onu geri çalar. Her ses
   görünür halka ve alttaki noktalarla da izlenir, sessizde de oynanır.
4. **Böğürtlen sofrası (sayma, eşitlik).** Kâsede altı böğürtlen, üç arkadaş. Tabağa dokunmak bir
   tane koyar, sürüklemek de olur. Tabağın altında sayı yazar. Eşit değilse kimde kaç tane olduğu
   söylenir, çocuk düzeltir. Sonra dördüncü arkadaş gelir: dört böğürtlen, dört kişi. Ev sahibi
   Böğürtlen'dir, masalın arkadaşı sofradadır, Ragi yoktur.
5. **Önce ne oldu? (olay sırası).** Okunan masalın baştan, ortadan ve sondan üç ayrı resmi karışık
   gelir, çocuk ipe asar. Üçü de asılınca sıraya bakılır; yerinde olmayanlar tepsiye iner.
   Doğru sırada her resim öne çıkar ve o sayfanın ilk cümlesi okunur. Patikadaşlar'ın
   90 kitabından 89'unda en az üç ayrı resim var. Resmi yetmeyen masala gelmez.
6. **Heceden köprü (ilk okuma).** Masalın bir ya da iki yeni kelimesi hecelerine ayrılıp taş olur.
   Çocuk taşları sırayla suya koyar, arkadaş heceleri söyleyerek geçer. Kelimenin tamamı üstte
   yazılıdır; resmi yoksa sözlükteki anlamı yazar. Heceleme Türkçenin düzenli kuralıyla yapılır.
   Sözlükteki 37 kelimenin 33'ü uygun; testte hepsinin hecesi elle yazılmış listeyle karşılaştırılır.
   Uygulama başka dildeyse bu oyun gelmez.
7. **Yıldızları uyut (beşe kadar sayma, uyku).** Beş yıldıza dokunuldukça gözleri kapanır, sırası
   yazar, ekran koyulaşır. Ses, titreşim ve kutlama yok. Dokunulmayan yıldız 24 saniyede kendi uyur.
   Sonda ekran kendiliğinden kapanmaz, "İyi geceler" baştan beri oradadır.
8. **İki yandan bak (bakış açısı).** Çocuk sahneyi parmağıyla ya da iki okla çevirir. İnce uç ve
   kıvrım birer resim olur, iki resim birleşince tek yaprak çıkar.
9. **Adım adım (küçük adımlar, sayma).** Yedi taş, sonda ağacın gölgesi. Her seferinde yakın, orta,
   uzak taştan biri seçilir, hepsi doğrudur. 3-7 adımda varılır ve adım sayısı söylenir.
10. **Geldiğin yol (hatırlama).** Üç işaretin yanından yürünür: çatallı kök, yuvarlak taş, kuş
    yuvası. Mendil kökün yanında düşer. Dönüşte her ayrımda görülen işaret seçilir. Öbür yolda
    arkadaş "Burayı görmedik" der. 3-4 yaşta tek ayrım, büyükte iki.

Yardım sırası uygulamadakiyle aynıdır: 8 saniyede sallanır, 16'da söylenir, 24'te kendiliğinden
olur. Kelebekte ve zilin serbest bölümünde iş kendiliğinden olmaz, çünkü orada doğru cevap yok.

## Değerlendirilen yollar

| Yol | Artısı | Eksisi | Sonuç |
|---|---|---|---|
| Her masala sabit oyun, kalanlar Kâğıt sahne | En basit | Aynı oyun üst üste gelir, yeni oyunların çoğu hiç görünmez | Elendi |
| Her masalda rastgele oyun | Çeşit çok | Masalın kendi işi kaybolur, aynı masal her okumada değişir | Elendi |
| Kendi oyunu olan korur, kalanı en uzun görülmeyenden alır | Bağ ve çeşit birlikte | Çocuk başına küçük bir kayıt ister | **Öneri** |

## Kodda yeri

- `StoryGame`: `knock` silinir; `butterfly`, `shadow`, `bells`, `sharing`, `order`, `syllables`,
  `stars` eklenir. `pick` saf kalır; yaş, uygun oyunlar ve geçmiş dışarıdan verilir.
- `StoryGameHistory`: çocuk başına yerel kayıt.
- Her oyun için bugünkü düzen: saf durum dosyası ve çizim dosyası (`SignGame`, `SignGameStage` gibi).
  Gece oyunu `NightGameLayer`'ın yanına ikinci bir katman olur.
- `TurkishSyllables`: saf heceleme. Masallar'ın kelimeleri ayrı bir içerik dosyasında durur; test her
  kelimenin o masalın metninde geçtiğine bakar.
- Çizimler paketteki dosyalardan. Kelebek, kâse, tabak, su ve yıldızlar kodda çizilir. Yeni resim
  istenmez.
- Sözler `StoryGameCopy`'ye ve `docs/SESLENDIRME.md`'ye girer; kayıt gelene kadar cihazın sesi okur.

## Sınama

- Seçim: 90 kitap, bütün motor kayıtları, menşesiz masal, her yaş ve gece için yazılmış bir oyun
  çıkar. Art arda yirmi menşesiz masalda aynı oyun üst üste gelmez. Yeniden okuma aynı oyunu
  verir, Patikadaşlar'da kendi oyunu ile Önce ne oldu? sırayla gelir.
- Durum: her oyun dokunarak ve sürükleyerek biter; kelebek dışında hepsi hiç dokunmadan da ilerler.
- Görüntü: küçük ve büyük telefon, yatay, en büyük yazı, Hareketi Azalt, VoiceOver.
- Mac'te derlenir, simülatörde bakılır. GitHub derlemesi beklenmez.

## Yapım sırası

1. **Birinci parça:** seçim ve geçmiş, Zil ezgisi, Duvardaki gölge, İki yandan bak, Adım adım,
   Geldiğin yol. Bitince kendi oyunu olan her masal gerçek oyununu alır.
2. **İkinci parça:** Kelebeğin kanadı, Böğürtlen sofrası, Önce ne oldu?, Heceden köprü,
   Yıldızları uyut. Bitince havuz ve uyku dönüşümü tamamlanır. Masallar'ın kelime listesi bu parçada
   yazılır ve Batuhan'a gösterilir.

Her parça tek başına yayınlanabilir; yazılmamış oyun hiçbir masala seçilmez. Mağaza sürümü önceki
belgedeki avukat cevabını bekler.
