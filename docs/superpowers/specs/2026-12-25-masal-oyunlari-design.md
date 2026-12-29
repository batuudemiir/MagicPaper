# Masal oyunları: tasarım

Durum: Batuhan onayladı (25 Aralık 2026). Eşleştirme ve 3-6. oyunlar için güncel öneri:
`2026-12-26-yeni-masal-oyunlari-design.md` (Batuhan 26 Aralık'ta Tık sesi'ni çıkardı).
Oynatılabilir örnek: https://claude.ai/artifact/WtKGGT338mku4QSnEsC1iy (Yol işareti, Damla, Kâğıt sahne, Yorganı ört).

## Ne ve neden

Masal bitince çocuk, masaldaki işi bir kez de kendi eliyle yapar. Tarçın'la yol işaretini
onaran çocuğun masalını okuduysa tahtaları bu kez kendisi yerine koyar. Oyun masalın
içinde durmaz: araştırmalar okuma sırasında açılan oyunların anlamayı düşürdüğünü,
kahramanın hareketini tekrarlayan işlerin ise yardım ettiğini söylüyor
(oro.open.ac.uk/107389). Masal sonrası ekran oyununu doğrudan sınayan bir çalışma bulmadık.

## Batuhan'ın kararları

1. Oyunlar masalın devamıdır. Ayrı bir oyun köşesi yok.
2. Her masalın sonunda her zaman bir oyun vardır.
3. Aşağıdaki eşleşme ve uykuda "Yorganı ört" ("Evet, uyku dahil hepsi").

Diğer her şey Claude'un çağrısıydı ve bu belgeyle onaylandı.

## Hedefler

- Okunup bitirilen her masal, türü ve yaşı ne olursa olsun tek bir oyunla biter.
- Oyun masalın arkadaşını ve işini kullanır.
- Bir oyun 20-90 saniye sürer, uykuda iki dokunuştur.
- Çocuk oynamadan da çıkabilir. "Ana sayfaya dön" ve "İyi geceler" oyuna bağlı değildir.

## Hedef olmayanlar

- Oyun listesi, oyun sekmesi, bölüm, zorluk seviyesi.
- Masal sayfalarının içine oyun koymak.
- Ses kaydı. Kâğıt sahnede çocuk masalı anlatır, uygulama dinlemez ve kaydetmez.
- Albümdeki çıkartmadan oyunu yeniden açmak. İyi fikir, sonraki iş.

## Anti-hedefler (olursa iş başarısızdır)

- Puan, süre sayacı, yanlış sesi, yıldız ya da rozet.
- Oyun bitince ikinci oyunu önermek.
- Masal metnini atlayıp oyuna koşmayı ödüllendirmek: oyun yalnızca son sayfadan sonra görünür.
- Uyku vaktinde ses, parlak ekran ya da uzayan bir iş.
- Çocuğun yapamadığı bir oyunda kalması.

## Değerlendirilen yollar

| Yol | Artısı | Eksisi | Sonuç |
|---|---|---|---|
| Masalın devamı | Masalla bağı güçlü, kendiliğinden biter | Her masal türü için eşleşme ister | **Batuhan seçti** |
| Ayrı oyun köşesi | Yapması kolay, hep ulaşılır | Okumanın yerine geçer | Elendi |
| Sayfa içinde dokunulan yerler | Hemen görünür | Anlamayı düşürüyor | Elendi |

Yapım için de üç yol var. Oyun başına ayrı ekran yazmak aynı işi sekiz kez yaptırır. SpriteKit
yeni bir çizim dünyası getirir. Seçilen: masal sonunun SwiftUI sahnesi üstünde tek oyun
sahnesi, her oyun için saf bir durum dosyası. Örnekteki yapı da budur.

## Hangi masalda hangi oyun

Sıra: uyku mu → masalın kendi yapısı → motor ailesi → Kâğıt sahne.

| Masal | Oyun |
|---|---|
| Koyu kâğıttaki uyku masalı ya da uyku saatinde okunan her masal | Yorganı ört |
| Patikadaşlar A2 | Yol işareti |
| Patikadaşlar L3 | Damla |
| Patikadaşlar L1 | Tık sesi nereden? |
| Patikadaşlar L2 | İki yandan bak |
| Patikadaşlar A1 | Adım adım |
| Patikadaşlar A3 | Geldiğin yol |
| Genel motor `appeal` | Yol işareti |
| Genel motor `charge` | Damla |
| Genel motor `unexplained` | Tık sesi nereden? |
| Genel motor `misreading` | İki yandan bak |
| Genel motor `threshold` | Adım adım |
| Genel motor `absence` | Geldiğin yol |
| Masallar, Originals, günün masalı, eski masallar, tanınmayan her kayıt | Kâğıt sahne |

- Uyku koşulu `StoryEndingLeaf.isBedtime` ile aynıdır, ikinci bir kural yazılmaz. Uyku masalı
  gündüz açık kâğıtta okunursa gündüz oyunu gelir; U1-U3 ve `bedtime` yayı Kâğıt sahneye düşer.
- Yapı kodu `StoryOrigin.blueprintID` içindedir ("A2"). Genel motorda aile, kimliğin adından
  okunmaz: 103 kaydın yalnızca 6'sında kimlik `blueprint_` ve aile adıyla başlıyor. Aile
  katalogdaki `CatalogBlueprint.family` alanından, okuyucu açılırken hazırlanır
  (`SeriesManager.prepareEnding` ile aynı yerde). Hazır değilse ya da kayıt yoksa Kâğıt sahne.
- Dağıtılan kitaplarda 9 yapı var. Bekleyen iki dalgada (A4-A9, L4-L9, U4-U9) 18 yapı daha
  var. Onlar gelince tabloya satır eklenmezse Kâğıt sahne çıkar, oyunsuz masal kalmaz.
- Masal bir kez açıldığında oyunu seçilir ve o oturumda değişmez.

## Ekranda akış

**Gündüz.** Bugünkü sıra aynı kalır: kitap kapanır, varsa tek büyük an, kazanılanlar.
Kazanılanlar yerleşince "Ana sayfaya dön" düğmesinin üstünde "Sıra sende" kartı belirir.
Kartta oyunun adı ve küçük resmi vardır. Dokununca kazanılanlar çekilir, aynı tepede oyun
kurulur. Sol üstte her an kapatma düğmesi durur. Oyun bitince arkadaş bir kez sevinir,
altta yalnızca "Ana sayfaya dön" kalır ve bugünkü eve uçuş oynar.

```
 [arkadaş + balon]
 [kazanılanlar]
 ┌──────────────────────────┐
 │ (resim)  Sıra sende      │
 │          Yol işareti   > │
 └──────────────────────────┘
 [     Ana sayfaya dön     ]
```

**Uyku.** Gece paneli bugünkü gibi gelir. Tepedeki uyuyan arkadaşın yorganı açıktır. Çocuk
yorganı çeker, feneri söndürür, ekran kararır ve okuyucu bugünkü "İyi geceler" yoluyla kapanır.
"İyi geceler" baştan beri basılabilir. Kart yoktur, oyun panelin kendisidir.

**Özel durumlar**

- İlk açılıştaki ilk masal: kart çıkar, alttaki düğme "Devam et" kalır.
- Yarıda bırakılan masal ve okuma vakti masal ortasında dolan masal: oyun yok, çünkü masal bitmedi.
- Aynı masal yeniden okununca aynı oyun gelir, başlangıç düzeni değişir.
- Büyük yazı boylarında kart tek sütundur; oyun yönergesi sahnenin üstünde, kaydırılmadan okunur.
- Yatayda sahne ortada, tepsi yanda durur.

## Oyunlar

Ortak: tek dokunuşluk işler, dokunma alanı en az 64 pt, her sürüklemenin dokunma karşılığı.
Yanlış yere bırakılan parça sessizce yerine döner. 8 saniye dokunulmazsa sıradaki parça bir kez
sallanır; ikinci beklemede arkadaş yapılacak işi söyler. Üçüncüde parça yerine kendisi gider,
böylece hiçbir çocuk takılı kalmaz (Damla ve Kâğıt sahne hariç: ilkinde beklemek işin kendisi,
ikincisinde yanlış yok; Yorganı ört'te yalnızca yorgan kendiliğinden örtülür, feneri hep çocuk
söndürür, çünkü fener okuyucuyu kapatır).

1. **Yol işareti.** İki tahta tepside. Çocuk kütükteki yuvalara koyar. Ok ucu ters gelir,
   dokununca döner. Arkadaş okun gösterdiği yere koşar. Genel motorda aynı iki parça, masalın
   arkadaşı.
2. **Damla.** Çocuk parmağını taşta tutar, yaprağın ucundaki damla uzar ve düşer. Üç damla, en az
   24 saniye. Parmağını kaldırırsa damla olduğu yerde kalır. Üçüncüde çiçek açar.
3. **Tık sesi nereden?** Üç yer: sallanan dal, kuru yaprak, taş. Çocuk her birine dokunup dinler.
   Yaprak gövdeye değdiğinde "tık" gelir, dal ses çıkarmadan sallanır. Sesin yerine yaprağı
   koyunca biter. Sesi duymayan çocuk için her tık görünür bir halka da çizer.
4. **İki yandan bak.** Düşmüş dalın altında yeşil bir şey var. Çocuk sahneyi parmağıyla çevirir:
   bir yandan ince uç, öbür yandan yuvarlak kıvrım görünür. İki görüntüyü yan yana getirince tek
   yaprak ortaya çıkar. Dal ve yaprak yerinden oynamaz.
5. **Adım adım.** Açıklığın karşısında ağacın gölgesi var. Çocuk basılacak yeri seçer: yakın taş,
   orta taş, uzak taş. Her seçim doğrudur, 3-7 adımda gölgeye varılır. Arkadaş yanında yürür.
6. **Geldiğin yol.** Önce kısa bir yürüyüş: üç işaretin yanından geçilir, biri çatallı köktür.
   Mendil kökün yanında düşer. Çocuk geri dönerken yol ayrımlarında gördüğü işareti seçer. Öbür
   yolda arkadaş "Burayı görmedik" der ve geri dönülür. Yaş 3-4'te bir, büyükte iki ayrım.
   Genel motorda masalın nesnesinin resmi varsa mendilin yerine o gelir.
7. **Kâğıt sahne.** Çocuk yeri seçer, kâğıttan arkadaşları ve eşyaları dizer. Tepsi iner, üç soru
   gelir: "Önce ne oldu?", "Sonra ne yaptılar?", "Masal nasıl bitti?" Çocuk anlatır. Ses kaydı yok. Kart
   masalın yerini öne koyar. Masallar'ın kendi kahramanları çizilene kadar beşli kullanılır,
   bu yüzden kart "Masalı sen anlat" der ve sahnede Külkedisi varmış gibi konuşmaz.
8. **Yorganı ört.** Yorganı çek, feneri söndür. Ses ve kutlama yok.

3-6 arası henüz oynanır hâlde görülmedi. Kod yazılmadan önce bu dört oyun aynı örnek sayfaya
eklenir ve Batuhan bakar.

## Görünüş ve ses

- Masal sonunun tepe dünyası: Baloo 2 başlık, Nunito metin, mor sert kenarlı düğme, süreler
  `MP.M` içinde yeni `StoryGameBeat`'te. Oyunun sonu en çok 2,5 saniyelik küçük bir sevinçtir.
- Sahnede masalın arkadaşı var. Kayıtta beşliden biri yoksa Ragi. Beşlinin göründüğü Kâğıt
  sahnede Ragi yoktur.
- Çizimler var olanlardan kesilir. Yeni çizim gerekiyorsa ChatGPT istemi yazılır.
- Yönergeler yazıyla ve sesle gelir. Kayıt yoksa cihazın masal sesi okur, o da yoksa yazı kalır.
  Okuyucunun sesi kapalıysa oyun da susar.
- Titreşim yalnızca parça yerine oturunca. Uykuda titreşim yok.

## Erişilebilirlik

- VoiceOver: her parça adıyla, her yuva bir eylemle okunur ("Ok uçlu tahtayı sağdaki yuvaya koy").
  Damla'da basılı tutmak yerine "Bekle" düğmesi vardır.
- Hareketi Azalt: parçalar yerine solarak gelir, oyun aynı adımlarla biter.
- Hiçbir ipucu yalnız renkle ya da yalnız sesle verilmez.

## Süre sınırı ve ebeveyn

- Oyun süresi günlük sınırdan düşer, ama okuma süresi, okuma günü ve ebeveyne gösterilen okuma
  dakikası sayılmaz. Bugün `secondsToday` ikisine birden hizmet ediyor; oyun için çocuk başına ayrı
  bir günlük sayaç eklenir ve bütçe ikisinin toplamına bakar.
- Süre oyun sırasında dolarsa oyun yarıda kesilmez. Oyun bitince ya da en geç 2 dakika sonra
  "Okuma vakti doldu" sayfası gelir.
- Büyükler için, Ayarlar, Okuma sayfasında "Konuşalım soruları"nın yanında bir anahtar:
  "Masal oyunları", altında "Masal bitince kısa bir oyun gelir. Uyku vaktinde sessizdir."
  Açık gelir. Kapatılınca masal sonu bugünkü hâline döner.
- `MPRemoteFlags`'e varsayılanı açık bir bayrak eklenir; oyunda sorun çıkarsa güncelleme
  beklemeden kapatılır.
- Oyundan veri toplanmaz ve gönderilmez.

## Kodda yeri

- `Screens/StoryReader/Ending/Games/`: oyun seçimi (`StoryGame.pick`, saf fonksiyon), ortak oyun
  sahnesi, oyun başına bir durum dosyası (saf) ve bir çizim dosyası.
- `StoryEndingLeaf` yalnızca kartı ve oyuna geçişi bilir. Dosya 640 satır; oyun mantığı içine girmez.
- Gündüz oyunu kazanılanların üstünde ayrı bir katmandır; alttaki sahne durur ve eve uçuş oradan
  sürer. Gece oyunu `night` sahnesinin üstünde çalışır.
- Yeni metinler Türkçedir; uygulamanın çeviri düzeni neyse ona girer.

## Sınama

- Seçim: dağıtılan 90 kitabın ve 103 motor kaydının her biri, menşesiz masal, bilinmeyen kod ve
  uyku saati bir oyun verir. Bu test, yeni içerik geldiğinde de oyunsuz masal kalmadığını gösterir.
- Durum: her oyun dokunarak, sürükleyerek ve hiç dokunmadan (yardımla) biter. Damla ile Kâğıt
  sahne hiç dokunulmazsa açık kalır ve kapatma düğmesi çalışır.
- Süre: oyun dakikası sınırdan düşer, okuma dakikasına eklenmez.
- Görüntü: küçük ve büyük telefon, yatay, en büyük yazı, Hareketi Azalt, uyku.
- Mac'te derlenir, simülatörde ve iPhone 16'da bakılır. GitHub derlemesi beklenmez.
- 3-6 yaş bir çocuk her oyunu yönergeyi büyüğüne okutmadan başlatabiliyor mu, telefonda bakılır.

## Yapım sırası

1. Kart, ortak sahne, seçim, süre, anahtar ve hazır dört oyun. Bu adım bitince her masalın oyunu
   vardır: eksik dört oyunun masalları geçici olarak Kâğıt sahne alır.
2. Kalan dört oyunun oynanır örneği, Batuhan'ın bakışı, sonra kodu.
3. Masallar için kahraman kesimleri (ChatGPT istemleri), arkadaşların oyun cümlelerinin kayıtları.
4. Albümden yeniden oynama, ayrı onayla.

## Değişen eski karar

`docs/STARTUP_PLANI.md` "hotspot, mini oyun, puan eklenmez" diyor. Masala bağlı, puansız oyun bu
kuraldan çıkar; hotspot ve puan yasağı sürer. Kod işiyle birlikte o satır, `AGENTS.md` ve
`docs/HAREKET_SETI.md` ekran haritası güncellenir.

## Açık soru (tasarımı durdurmaz)

Avukata: 7578 sayılı kanun (1 Kasım 2026'da yürürlükte) uygulama içindeki küçük oyunları kapsıyor
mu? Cevap gelmeden mağazaya oyunlu sürüm gönderilmez.
