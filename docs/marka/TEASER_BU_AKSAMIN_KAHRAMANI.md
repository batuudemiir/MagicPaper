# MagicPaper teaser · "Bu akşamın kahramanı"

## Sürüm 3 (geçerli): yalnızca var olan görsellerle, Remotion

Batuhan yeni görsel üretemedi. Film, yeni hiçbir görsel istemeden var olan onaylı çizimlerle ve uygulamanın gerçek ekranlarıyla yapıldı. Aşağıdaki sürüm 2 paketi (Y1-Y8) ileride oda ve çocuk sahneleri eklenmek istenirse diye duruyor.

- Proje: `MagicPaperAPP/video/teaser-kahraman/studio` (Remotion 4.0.545, depo dışında). Açmak: `npx remotion studio src/index.ts`. Render: `npx remotion render src/index.ts Teaser30 ../MagicPaper-Teaser-30sn.mp4`. Bu Mac'te GPU ile render takılıyor; `remotion.config.ts` yazılımsal çizime (`swangle`) ayarlı.
- Çıktılar: `video/teaser-kahraman/MagicPaper-Teaser.mp4` (31,4 sn), `MagicPaper-Teaser-Kisa.mp4` (17,7 sn), `MagicPaper-Teaser-Kapak.png` (1080 × 1920). Render: `npx remotion render src/index.ts Teaser30 ../MagicPaper-Teaser.mp4` (kısa kesim `TeaserKisa`).
- Seslendirme ElevenLabs ile (Batuhan, 5 Aralık): ebeveyn sesi `public/ses/ebeveyn.mp3` (Şevval Kılınç), çocuk sesi `public/ses/cocuk.mp3` (Deniz). Ebeveyn kaydı satırlara aradaki sessizliklerden ayrıldı; satır sınırları `src/Root.tsx` içinde saniye olarak duruyor. Sahne süreleri seslere göre ayarlandı, masal satırının kelimeleri okuma hızında (11 kare arayla) belirir.
- Odada çocuk yok, çocuk filme adıyla girer: "Elif" yazılır, masal satırında mor ve kalın geçer, "Benim adım!" ekran yazısıdır.
- Kitap sayfasında süs çizimi yok (uygulamadan da kalktı): yalnızca yol arkadaşı ve masal satırı.

| # | Süre | Sahne | Kaynak |
|---|---|---|---|
| 1 | 0-3,5 | Akşam çayırı, beşi ağacın altında: "Bu akşamın masalında bir kahraman var." | `homeSceneEvening` |
| 2 | 3,5-7 | Kâğıda "Elif" yazılır, altını çizen mor çizgi, el sallayan Ragi | Ragi `12-wave` |
| 3 | 7-11,5 | Telefonda gerçek ekran: "Kim gelsin?" → Simit → "Simit ile ne yapalım?" → Maceraya çıkalım | `cocuk-akisi-ekranlar/1, 1b, 2` |
| 4 | 11,5-14 | "Masal yazılıyor..." Ragi kitabıyla; "Elif için, Simit'le." | Ragi `43-writing-new` |
| 5 | 14-21 | Kâğıt kenarı açılır: Simit koşuyor, satır kelime kelime: "**Elif** ile Simit, çayırın öbür ucuna kadar koştu." Sonra "Benim adım!" | Simit `macera` |
| 6 | 21-25 | Her akşam bir masal: Uyku öncesi (Yıldız), Yeni şeyler öğrenelim (Kestane), Maceraya çıkalım (Tarçın) | mod çizimleri |
| 7 | 25-27 | Gece, beşi uyuyor, yıldızlar: "Her akşam, yeni bir masal." | `homeSceneNight` |
| 8 | 27-30 | MagicPaper, uyuyan Ragi, "Her çocuğun kendi masal dünyası.", "Yakında App Store'da" | Ragi `18-curled-sleep` |

### Seslendirme transkripti

İki ses: **Ebeveyn** (sakin, sıcak, yatak başında okur gibi; fısıltıya yakın ama net) ve **Çocuk** (5-7 yaş, şaşkın bir sevinç). Her satır ayrı dosya olarak kaydedilir: önünde ve arkasında yarım saniye sessizlik, sessiz bir oda, telefonun ses kaydı yeterli. Dosya adı satır kodu (`S1.m4a` gibi). Zamanlar hedeftir; kayıt gelince görüntü sesin süresine uyar.

**30 sn**

| Kod | Zaman | Kim | Söz | Not |
|---|---|---|---|---|
| S1 | 0,3-3,2 | Ebeveyn | Bu akşamın masalında bir kahraman var. | Merak uyandıran, yavaş |
| S2 | 3,8-5,8 | Ebeveyn | Adı... Elif. | "Adı"dan sonra kısa durak, "Elif" gülümseyerek |
| S3 | 8,0-10,8 | Ebeveyn | Yol arkadaşını Elif seçiyor. | Düz, sıcak |
| | 11,5-14 | | (söz yok) | Kalem sesi, Ragi yazıyor |
| S4 | 14,8-18,0 | Ebeveyn | Elif ile Simit, çayırın öbür ucuna kadar koştu. | Masal okur gibi, "Elif"i hafif vurgula |
| S5 | 18,2-19,4 | Çocuk | Benim adım! | Şaşkın sevinç, bağırmadan |
| S6 | 21,3-24,6 | Ebeveyn | Uyku öncesi... yeni şeyler... ya da macera. | Her biri bir sayfa çevirmesi kadar aralıklı |
| S7 | 25,3-27,0 | Ebeveyn | Her akşam, yeni bir masal. | Yavaşlayan, uykulu |
| S8 | 27,8-29,8 | Ebeveyn | MagicPaper. Her çocuğun kendi masal dünyası. | Son, en sakin satır |

**15 sn** (aynı kayıtlar kullanılır): S1 · S2 · S4 · S5 · S8.

Alternatif: S2'deki "Elif" yerine kendi çocuğunun adı söylenecekse ekrandaki ad da değişir; bunu Remotion'da tek yerden değiştiririm.

Açık: müzik yok, yalnızca seslendirme. Platformun kendi müzik kütüphanesinden sakin bir piyano parçası eklenebilir ya da aşağıdaki müzik tarifiyle bir parça alınıp Remotion'a eklenir. "Yakında App Store'da" satırı yayın tarihine göre değişmeli.

---

Sosyal medya için lansman öncesi teaser. İlk sürüm: 5 Aralık 2026. **Sürüm 2 (aynı gün): animasyon.**

Sürüm 1 fotoğraf gerçekçi kareler ve görselden-videoya araçları üzerine kuruluydu. Batuhan "çok yapay zeka gibi durur" dedi, haklı: yapay zekâ havasını en çok iki şey verir, gerçekçi insan yüzü ve videoya çevrilen karenin akıp eriyen hareketi. Sürüm 2'de ikisi de yok:

- Film baştan sona **resimli kitap animasyonu**: guaj ve kuru boya, karakter kartlarıyla aynı dil.
- Hareketi yapay zekâ üretmez. Her şey **katmanlı kesme animasyonu**: ayrı çizilmiş katmanlar kodla (Remotion) oynatılır. Nefes, salınım, göz kırpma, ışık, paralaks. Hiçbir piksel "akmaz", çizim her karede aynı çizimdir.
- Mümkün olan her katman **var olan onaylı çizimden** gelir: beş arkadaşın 15 mod çizimi, Ragi kütüphanesi, ana sayfanın gece sahnesi. Yeni üretilecek görsel 8 tane.

## Fikir

Bir çocuk odası, bir akşam. Ebeveyn masalı okurken çocuğun adı geçer, çocuk bunu duyar. Filmin tek anı: **"Benim adım!"**

İki dünya var. **Oda** (çocuk ve ebeveyn) sıcak lamba ışığında, sade. **Masal** (beş arkadaş) kâğıt kenarıyla açılan boyalı sayfalar. Çocuk masal sayfalarında hiç görünmez, uygulamada olduğu gibi masala adıyla girer.

- Hedef: 25-34 yaş ebeveyn, Instagram Reels, TikTok, YouTube Shorts.
- Biçim: 1080 × 1920, 30 fps, 30 sn ana film + 15 sn kısa kesim + 4:5 kapak karesi.
- Ton: sıcak, sakin, kitapsı. Hızlı kesme yok, parıltı yok, "yapay zeka" sözü yok, hız vaadi yok.
- Ses kapalıyken de anlaşılır: her söz ekranda yazıyla da var.

## Kurgu · 30 sn ana film

Katman kodları aşağıdaki pakette (Y = yeni üretilecek, V = var olan dosya, K = ekran kaydı).

| # | Süre | Görüntü ve hareket | Ekran yazısı | Ses |
|---|---|---|---|---|
| 1 | 0,0-2,5 | **Kanca.** Oda karanlık (kodla koyu mavi örtü). Lamba "tık" yanar, sarı ışık lambadan dışa doğru yayılır ve odayı açar. Kamera çok yavaş içeri. (Y1) | "Bu akşamın masalında bir kahraman var." | Lamba tık. Tek piyano notası. |
| 2 | 2,5-5,0 | Yatakta oturan Elif, battaniye kucağında, merakla sola bakar. Nefes alır, bir kez göz kırpar. (Y1 + Y2a, Y2b) | "Adı Elif." | Battaniye hışırtısı. |
| 3 | 5,0-9,0 | Yakın plan: ebeveynin çizilmiş eli telefonu tutar. Ekranda gerçek uygulama: "Uyku öncesi" seçilir, "Masalda kimler olsun?" adımında Tarçın seçilir. El hafifçe salınır. (Y3 + K1, K2) | "Uyku öncesi. Tarçın da gelsin." | Yumuşak dokunuş sesi, müzik başlar. |
| 4 | 9,0-11,0 | Uygulamanın kendi ekranı: Ragi masalı yazıyor. (K3) | "Masal yazılıyor..." | Kalem çizik sesi. |
| 5 | 11,0-17,0 | **Masalın içi.** Beyaz kâğıt yuvarlak omuzla aşağı çekilir, alacakaranlık orman sayfası açılır. Üç katman paralaks (ön çimen, patika, uzak ağaçlar). Tarçın patikadaki izi koklar, kuyruğu salınır. Kodla çizilen birkaç ateş böceği. Altta masal satırı kelime kelime belirir. (Y4 + V Tarçın macera) | "**Elif** ile Tarçın, patikadaki izi takip etti." (Elif mor ve kalın) | Ebeveyn sesi satırı okur. Uzakta baykuş. |
| 6 | 17,0-20,5 | **Filmin anı.** Odaya kesme. Elif doğrulur, gözleri açılır, eli göğsünde, ebeveyne döner. Çok küçük bir zıplama (bir kez). (Y1 + Y2c) | "Benim adım!" | Elif: "Benim adım!" Müzik bir an susar. |
| 7 | 20,5-24,5 | Üç mod, üç sayfa, her biri 1,3 sn, kâğıt kenarı geçişiyle: Yıldız ay altında esner (uyku), Simit yaprağa bakar (öğrenme), Böğürtlen tepede iz sürer (macera). (Y5, Y6, Y7 + V mod çizimleri) | "Uyku öncesi · Yeni şeyler öğrenelim · Maceraya çıkalım" | Sayfa çevirme sesi, üç kez. |
| 8 | 24,5-27,0 | Elif uyumuş, lamba kısılır. Çapraz geçişle masal dünyası da uyur: beş arkadaş ağacın altında. Yıldızlar yavaşça yanıp söner. (Y2d + V gece sahnesi) | "Her akşam, yeni bir masal." | Derin nefes, müzik iner. |
| 9 | 27,0-30,0 | **Son kart.** Krem kâğıt zemin, ortada kıvrılıp uyuyan Ragi (yavaş nefes), üstünde MagicPaper, altında marka cümlesi. (Y8 + V Ragi) | "MagicPaper" · "Her çocuğun kendi masal dünyası." · "Yakında App Store'da" | Kitap kapanma sesi. |

### 15 sn kısa kesim

1 (0-2) → 2 (2-4) → 5 (4-9) → 6 (9-12) → 9 (12-15). Uygulama ekranı yok, yalnızca duygu.

### Kapak karesi (Reels kapağı ve 4:5 gönderi)

Sahne 6'nın son karesi: Elif'in "Benim adım!" yüzü, üstte "Bu akşamın kahramanı sensin." Logo sağ altta.

### Alternatif kancalar (ilk 2,5 sn için A/B)

- "Çocuğun bu akşam masalda adını duyunca ne yapar?"
- "Masal okurken çocuğun adını söyledin mi hiç?"
- "Bu masalın kahramanı her akşam aynı: senin çocuğun."

## Hareket dili (montaj kuralları)

Yapay zekâ havasını önleyen asıl şey bu bölüm. Hareket az ve kitapsı olur.

- **Kamera:** yalnızca yavaş itiş, yavaş çekiliş ve yatay kayma. Sahne başına en fazla yüzde 6 ölçek değişimi.
- **Karakter:** nefes (dikeyde yüzde 1,5, 3-4 sn döngü), kuyruk ya da kulak salınımı (pivot noktasından 2-4 derece), göz kırpma (iki ayrı çizim arasında 3 kare geçiş). Yürüme, konuşma, ağız oynatma yok.
- **Işık:** lamba ve fener sıcaklığı kodla bindirilen yumuşak ışık katmanı; titreme çok hafif.
- **Geçiş:** düz kesme ya da kâğıt kenarı (boyalı sahnenin üstüne beyaz kâğıdın yuvarlak omuzla binmesi ya da çekilmesi). Zoom geçişi, bulanıklık geçişi, ışık sızıntısı yok.
- **Kâğıt dokusu:** bütün filmin üstünde Y8'den gelen çok hafif kâğıt dokusu (yüzde 6 çarpma), çizimler aynı kâğıda basılmış gibi durur.
- **Yazı:** başlıklar Baloo 2, geri kalan Nunito. Marka moru `#6A47B8`, metin koyu mürekkep, saf siyah yok. Yazı üst kenardan yüzde 16 aşağıda başlar, alt yüzde 22 boş kalır (platform düğmeleri).
- **Dürüstlük:** uygulama görüntüleri gerçek ekran kaydıdır. Uygulamada olmayan bir şey gösterilmez: masal sayfasında çocuk çizimi, kişiye özel görsel, sesli okuma yok.

---

## Üretim paketi

### Var olan katmanlar (üretme, ben alacağım)

| Kod | Dosya | Nerede |
|---|---|---|
| V-Tarçın | `Karakterler/Tarcin/mod/macera.png` (iz koklayan) | Sahne 5 |
| V-Yıldız | `Karakterler/Yildiz/mod/uyku.png` (esneyen) | Sahne 7 |
| V-Simit | `Karakterler/Simit/mod/ogrenme.png` (yaprak tutan) | Sahne 7 |
| V-Böğürtlen | `Karakterler/Bogurtlen/mod/macera.png` (iz süren) | Sahne 7 |
| V-gece | `MagicPaper/MagicPaper/Assets.xcassets/Scenes/homeSceneNight.imageset/homeSceneNight.jpg` (beşi ağaç altında uyuyor) | Sahne 8 |
| V-Ragi | `MagicPaper/design-handoff/proposals/2026-11-18-ragi-asset-library/assets/18-curled-sleep.png` | Sahne 9 |

Hepsi 2048 piksel ve saydam zeminli, doğrudan katman olur. Ragi yeniden ürettirilmez: ikinci bir Ragi çizimi karakteri bozar.

### Yeni üretilecek 8 görsel

**Nasıl üreteceksin:**
1. Her üretime şu iki referansı ekle: `video/teaser-kahraman/_referans/stil-tarcin.png` (çizim dili) ve gerekiyorsa `video/teaser-kahraman/_referans/cocuk-stil.png` (Elif).
2. Önce **Y4**'ü üret. Beğendiğini seç ve Y5, Y6, Y7, Y1'e de stil referansı olarak ekle. Bütün sayfalar aynı kâğıt ve boyada olsun.
3. Görsellerde hiç yazı olmaz, yazılar montajda eklenir.
4. Dosyaları `video/teaser-kahraman/` içine aşağıdaki adlarla koy.

Ortak stil cümlesi her promptun başında, değiştirme: tutarlılığı o sağlar.

#### Y1 · oda.png · odanın arka planı (sahne 1, 2, 6)

```
Vertical 9:16 children's picture-book illustration, delicate matte gouache and colored pencil on warm uncoated paper, warm thin soft contours, no black outlines, same drawing style as the attached fox illustration. A cozy child's bedroom in the evening, seen straight on from the foot of the bed at child height. A simple wooden single bed with a white pillow and a cream linen duvet fills the lower half, the bed is empty. On the left a small wooden nightstand with a round fabric lamp that is switched on, casting a warm amber glow. Behind the bed a dusty-blue wall, a small window with a dark blue night sky and a thin moon, a low wooden shelf with a few picture books and a small knitted toy. Calm, simple, uncluttered, soft warm light. Upper third of the frame is quiet wall space. No people, no animals, no text, no frame, no border.
```

#### Y2 · elif-levha.png · Elif'in dört hâli (tek görselde, tutarlılık için)

```
Children's picture-book character sheet, delicate matte gouache and colored pencil on warm uncoated paper, warm thin soft contours, no black outlines. Match the attached girl exactly: a five-year-old girl with a shoulder-length chestnut-brown bob, warm light-olive skin, rosy cheeks, dark brown eyes. She now wears simple pajamas: a sage green long-sleeved top with tiny cream dots. Four separate cutouts of the same girl on a perfectly flat cream #F9F3E9 background, identical scale, clear gutters between them, no shadows, no props except a cream linen duvet over her lap:
A) sitting up in bed, duvet over her lap, looking to the left with wide curious eyes, hands resting on the duvet;
B) exactly the same pose and framing as A, but eyes gently closed (a blink frame);
C) same sitting pose, turned slightly to the left, eyes wide and shining, mouth open in a delighted smile, one hand on her chest as if saying "me?";
D) lying asleep on her side on a white pillow, duvet up to her shoulder, peaceful closed eyes.
Waist-up figures for A to C, cut at the duvet. No text, no labels, no frame.
```
Kontrol: A ile B'de baş, saç ve kollar birebir aynı yerde mi? Değilse yalnızca B'yi yeniden iste ("same as A, only the eyes closed").

#### Y3 · el-telefon.png · ebeveynin eli ve telefon (sahne 3)

```
Vertical 9:16 children's picture-book illustration, delicate matte gouache and colored pencil on warm uncoated paper, warm thin soft contours, same style as the attached fox illustration. Close-up of an adult hand with warm skin and a soft oatmeal knit sleeve, holding a modern smartphone upright in portrait, phone filling about 60 percent of frame height, centered. The phone screen is a perfectly flat uniform pure green #00FF00, no reflections, no drawing on it. Background: a softly painted, out-of-focus cream duvet in warm lamp light. No face, no text, no logos.
```

#### Y4 · sayfa-orman.png · masal sayfası, alacakaranlık orman (sahne 5) · **sayfaların stil referansı**

```
Vertical 9:16 full-bleed children's picture-book page, delicate matte gouache and colored pencil on warm uncoated paper, warm thin soft contours, no black outlines, same drawing style as the attached fox illustration. A calm forest at dusk: a narrow winding moss path starts at the lower left and curves toward the center, soft ink-blue and plum tree trunks on both sides, warm golden last light between the trees, a pale moon high in a lavender-grey sky. The middle of the path, at frame center, is an empty open clearing where a small animal will later be placed. Lower quarter is a calm, lighter mossy ground with almost no detail, room for a line of text. Painterly, restrained palette, quiet. No animals, no people, no text, no border.
```

#### Y5 · sayfa-ay.png · uyku sayfası (sahne 7)

```
Vertical 9:16 full-bleed children's picture-book page, same paper, pigments and drawing style as the attached forest page. A deep, calm night sky in layered ink blues with a few hand-painted stars and a huge soft crescent moon in the upper right. A single gnarled tree branch enters from the left edge at frame center, ending in empty space where a small owl will later sit. Lower quarter is a quiet dark blue hill with no detail, room for text. No animals, no people, no text, no border.
```

#### Y6 · sayfa-bahce.png · öğrenme sayfası (sahne 7)

```
Vertical 9:16 full-bleed children's picture-book page, same paper, pigments and drawing style as the attached forest page, warm morning palette. A small sunny autumn garden: soft cream sky, a low wooden fence, a few big orange and yellow leaves drifting down, tall grass and late flowers at the edges. Frame center is an open patch of soft grass where a small cat will later sit. Lower quarter calm and lighter, room for text. No animals, no people, no text, no border.
```

#### Y7 · sayfa-tepe.png · macera sayfası (sahne 7)

```
Vertical 9:16 full-bleed children's picture-book page, same paper, pigments and drawing style as the attached forest page, golden afternoon palette. A grassy hilltop in the foreground, far blue mountains and a winding river in the valley behind, a few small birds, wind in the grass. The flat top of the hill at frame center is empty, where a bear will later stand. Lower quarter calm and lighter, room for text. No animals, no people, no text, no border.
```

#### Y8 · kagit.png · kâğıt zemin ve doku (sahne 9 ve bütün film)

```
Flat top-down scan of a single sheet of warm cream uncoated watercolor paper, color around #F9F3E9, subtle natural fiber texture and fine tooth, even soft lighting, no shadows, no vignette, no folds, no stains, no marks, no text. Vertical 9:16, edge to edge.
```

### Uygulama ekran kayıtları (sen alacaksın)

Gündüz görünümü, büyük metin kapalı, çocuk adı "Elif". iPhone 16/17 Pro, ekran kaydı.

| Kod | Ne kaydedilecek | Süre |
|---|---|---|
| K1 | "Masal yaz" → mod ekranı → "Uyku öncesi" karosuna dokunuş | 2 sn |
| K2 | "Masalda kimler olsun?" → Tarçın seçilir → devam | 2 sn |
| K3 | Hazırlık ekranı, Ragi yazıyor | 2-3 sn |

K1 ve K2 Y3'teki yeşil ekrana oturur, K3 tam ekran gösterilir.

### Müzik ve ses

Müzik (ör. Suno, ya da lisanslı kütüphane):

```
Gentle lullaby-style instrumental, 30 seconds, 72 BPM. Felt piano lead with a soft celesta countermelody, warm upright bass entering at 5 seconds, light pizzicato strings from 11 seconds. A brief full stop at 17 seconds (one second of silence), then the theme returns softer and resolves on a sustained major chord at 27 seconds, fading by 30. Warm, intimate, tender, storybook feeling. No vocals, no drums, no synth pads, no risers.
```

Efektler (tek tek ayrı):

```
Close-miked isolated foley sounds with silence between each: a small bedside lamp click, a soft duvet rustle, one gentle phone tap, a pencil scratching on paper for two seconds, a soft page turn three times, a distant owl hoot, a quiet child's breath while sleeping, a book closing softly. No music, no voices.
```

Sesler gerçek kişiyle kaydedilir (yapay ses yapay zekâ havasını geri getirir):
- Ebeveyn (sahne 5): "Elif ile Tarçın, patikadaki izi takip etti." Yavaş, fısıltıya yakın.
- Çocuk (sahne 6): "Benim adım!" İzinli bir çocuk kaydı. Ses yoksa film yalnız yazıyla da çalışır.

### Montaj (ben yapacağım)

Görseller gelince Remotion ile: Y2'yi dört katmana ayırma, oda karartması ve lamba ışığı, yeşil ekrana kayıt yerleştirme, kâğıt kenarı geçişi, paralaks ve nefes, ateş böcekleri ve yıldızlar, yazı katmanları, 30 sn + 15 sn + kapak karesi. Y4-Y7 sayfalarını ön, orta ve arka katmana ben ayıracağım; ayrı ayrı üretmene gerek yok.

## Teslim kontrol listesi

- [ ] Y1-Y8 `video/teaser-kahraman/` içinde, adları yukarıdaki gibi
- [ ] K1-K3 ekran kayıtları
- [ ] Müzik + efekt dosyaları
- [ ] Ebeveyn ve çocuk ses kayıtları (ya da yalnızca yazı kararı)
- [ ] Kontrol: Y2'de dört Elif aynı çocuk mu? Y1 ve Y4-Y7, Tarçın çizimiyle aynı boyada mı? Sayfalarda karakterin konacağı orta alan boş mu?
