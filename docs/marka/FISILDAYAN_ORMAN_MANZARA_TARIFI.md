# Fısıldayan Orman · ana sayfa manzarasının çizim tarifi

2 Aralık 2026. Ana sayfanın üstündeki manzara (`Scenes/homeSceneDay`,
`Scenes/homeSceneNight`) bugün dağlı, yel değirmenli bir Avrupa köyü. Kitap
sayfası kimliğinde (`docs/MARKA.md`) bu sahne masalların dünyası olur:
Fısıldayan Orman. Çizimi Batuhan üretir (önceki sahneler gibi); bu belge
ölçüyü, yerleşimi ve üslubu sabitler. Ragi sahneye çizilmez, ayrı katman
olarak sağ altta durur.

**3 Aralık 2026 güncellemesi (Batuhan):** beşli (Patikadaşlar) sahneye
çizildi; her biri kendi işiyle meşgul, gece aynı yerlerde uyuyor (istem:
proje dosyalarında `marka/ana-sayfa-besli-prompt.md`). Görsel 16:9 değil
**6:5** (1374 × 1145): telefon 16:9'un yalnızca ortadaki %62'sini
gösterdiği için Tarçın kesiliyor, Ragi ayının üstüne biniyordu; 6:5'te
genişliğin ~%91'i görünür, üstteki gök selamın yeri olur. Aşağıdaki
16:9 ölçüsü ve "beşli olmasın" maddesi bu güncellemeyle geçersiz.

**3 Aralık 2026, son hâli:** sahne "Masal Çayırı · Buluşma Ağacı". Geniş
çayırda tek kovuklu ağaç, beşli uzakta köklerinde; üst yarı açık gök.
Dört zaman dilimi, dört görsel (`homeSceneMorning`, `homeSceneDay`,
`homeSceneEvening`, `homeSceneNight`), hepsi 1374 × 1145 ve aynı kadraj.
Saat aralıkları ve kural `HomeScenePhase` (`Screens/Home/HomeFeed.swift`).

## Teslim

| | Gündüz | Gece |
|---|---|---|
| Dosya | `homeSceneDay.jpg` | `homeSceneNight.jpg` |
| Ölçü | 1536 × 864 px (16:9), JPEG kalite ~88 | aynı |
| En üst satırın rengi | `#3DA0F3` gök mavisi, düz (`MPColor.sceneSkyDay`) | `#0C215D` gece laciverti, düz (`MPColor.sceneSkyNight`) |
| Alt kenar | Çimen ya da patika, son satıra kadar boya | aynı |

İki görsel aynı sahnenin gündüz ve gece hâli: aynı çizgi, aynı kadraj,
yalnızca ışık değişir. Uygulama ikisi arasında çapraz geçiş yapıyor; öğeler
kayarsa geçişte titrer.

## Yerleşim

Uygulama görseli telefon genişliğine **alttan** hizalayıp yanlardan kırpar:
393 pt genişlikte ortadaki ~%62'lik dilim görünür. Önemli her şey o dilimde.

```
┌──────────────────────────────────────────────┐
│ sade gök: selam ve çocuğun adı burada        │  üst %35
│ (bulut olabilir, nesne yok)          ay/güneş│
│                                              │
│      orman kıyısının ağaç çizgisi            │  orta
│   kovuklu yaşlı ağaç (sahnenin kalbi)        │
│        patika ormana kıvrılarak girer        │
│ çimen                     [ boş: Ragi burada]│  alt %30
└──────────────────────────────────────────────┘
```

- **Sol üst ve üst orta sade gök.** Avatar, "Merhaba," ve çocuğun adı buraya
  biner; gündüz koyu, gece açık yazı. Burada dal, kuş ya da desen olmasın.
- **Sağ alt çeyrek boş çimen.** Ragi (92 pt) buraya ayrı katman olarak
  oturur; ayakları alttaki beyaz kâğıt kenarında durur.
- **Alttan ~80 px (tam çözünürlükte) yalnızca çimen.** Bu şerit sayfanın
  yuvarlak kâğıt kenarının altında kalır; önemli bir şey koyma.
- **Alt kenarda geçiş yok.** Çimen son piksel satırına kadar devam eder.
  Beyaza, kreme ya da sarıya erime boyama; kâğıt kenarı bu işi yapıyor.

## Sahnenin öğeleri

- Orman kıyısı: yuvarlak taçlı yaprak ağaçları, arkada daha soluk ikinci sıra.
- Kovuklu yaşlı bir ağaç, sahnenin odağı, ortanın biraz solunda.
- Ormana kıvrılarak giren toprak patika (Patikadaşlar'ın adı buradan).
- Gündüz: birkaç yumuşak bulut, çimende küçük çiçekler, belki bir kelebek.
- Gece: hilal ay sağ üstte, seyrek yıldızlar, kovuğun içinde sıcak sarı bir
  ışık, birkaç ateş böceği.

**Olmasın:** köy, ev, yel değirmeni, karlı dağ, göl, insan, hayvan, Ragi,
beşliden biri, yazı, logo.

## Üslup

- Mat guaj dokusu, yumuşak kenarlar, çağdaş resimli çocuk kitabı
  (Patikadaşlar karakter kartlarıyla aynı aile).
- Sıcak ama aşırı doygun olmayan yeşiller; gökte temiz mavi.
- Mor ve lila sahnede baskın olmasın: arayüzün mürekkebi mor, sahne onunla
  yarışmasın. Küçük lila çiçekler yeter.
- Fotoğraf gerçekçiliği, 3B görünüm, parlak plastik ışık yok.

## Hazır istem (ChatGPT görsel)

> Children's picture-book illustration, matte gouache texture, soft edges,
> 16:9 landscape, 1536×864. The edge of a gentle forest: round-crowned
> deciduous trees with a paler second row behind, one old tree with a
> hollow slightly left of center, a dirt path curving into the forest.
> Top third is plain clean sky (#3DA0F3 at the very top) with a few soft
> clouds and nothing else. Bottom-right quarter is open grass with nothing
> on it. The grass continues to the very bottom edge with no fade, no
> cream or white band. No houses, no windmill, no mountains, no lake, no
> people, no animals, no text. Calm, warm, not oversaturated.

Gece için aynı istem, sonuna: *"Same scene and framing at night: sky
#0C215D at the top, crescent moon top right, sparse stars, warm yellow glow
inside the tree hollow, a few fireflies."*

## Uygulamaya alma

İki dosya `MagicPaper/Assets.xcassets/Scenes/homeScene{Day,Night}.imageset/`
içindekilerin yerine konur, kod değişmez. Gökyüzü üst satırı tutmazsa
`MPColor.sceneSkyDay`/`sceneSkyNight` yeni görselin en üst satırına göre
güncellenir.
