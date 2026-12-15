# ChatGPT çizim paketi

**Tarih:** 9 Aralık 2026 · **Kaynak:** 9 Aralık simülatör incelemesi raporu + `docs/art/GORSEL_PILOT_LISTESI.md`, `docs/ROZET_PLANI.md`, `docs/MARKA.md`
**İş bölümü:** çizimleri Batuhan ChatGPT ile yaptırır; adlandırma, katalog ve kod bağlantısı Claude'da (karar: 20 Kasım 2026).
Bu dosya ChatGPT'ye verilecek bütün çizim işlerinin tek listesidir. Her bölüm kendi başına ChatGPT'ye verilebilir.

## İlk teslim ve stil onayı (10 Aralık 2026)

İlk teslim (31 dosya) geldi; kapaklar, mod karoları ve üç rozet uygulamada. **Stil onayı (Batuhan, 10 Aralık): rozet armaları, referans büst ve orman stil sayfası devam eder.** Sıradaki üç iş: 5. bölümde Kademe 1, 3. bölümde Dolap parçaları, 4. bölümde kalan armalar (12'şerli).

## 0. Her işte aynı kurallar

**Üslup cümlesi** (her isteme olduğu gibi eklenir):

> Hand-painted children's picture book illustration, gouache and colored pencil texture, visible paper grain, soft rounded shapes, warm muted palette with lavender and golden light, soft diffused light, gentle low-contrast shadows, calm and friendly mood. No text, no letters, no numbers, no logos, no watermark.

**Referans:** her isteme, onaylanmış stil görseli eklenir ("match the style of the attached reference"). Bugünkü referanslar: `Cizim-Taslaklari/tarcin-orman-kapagi.png` (kapak), `Cizim-Taslaklari/macera.png` (mod karosu), `Cizim-Taslaklari/ragi.png` (Ragi).

**Elemeden geçmeyen görsel:** yazı ya da harf var; gölge sert ve koyu; hayvan yüzü korkutucu ya da fazla insansı; öğe kesik; şeffaf istenen yerde beyaz zemin geldi; neon, parlak 3B, çıkartma görünümü.

**Teknik şartlar**

| Tür | Boyut | Zemin | Not |
|---|---|---|---|
| Kapak | 1086 × 1448 (3:4) | dolu | Üst %35 sakin gökyüzü ya da sade zemin: başlık oraya yazılır. Resimde yazı yok. |
| Mod karosu | 724 × 724 (1:1) | dolu | Sahne alt yarıda, üst yarı sakin. |
| Karakter, nesne, arma | 1024 × 1024 (1:1) | **şeffaf PNG** | Kenarda en az %8 boşluk. Kenarda leke, hale, artık piksel yok. |
| Sayfa arka planı | 2048 × 1536 (4:3) | dolu | Karakter yok; alt ortada sade, açık zemin. |

**Teslim:** her görsel ayrı dosya, aşağıdaki dosya adıyla, tek klasörde. Aynı isimle ikinci çeşit `_02`. Adları Claude'a vermen yeter; kataloğa Claude ekler.

---

## 1. İncelemeden gelen, hemen gereken işler

Durum, `Cizim-Taslaklari/` klasörüne bakılarak (9 Aralık).

| # | İş | Durum | Ne yapılacak |
|---|---|---|---|
| 1.1 | `uyku` mod karosu | **yanlış dosya**: `uyku.png` ile `ogrenelim.png` aynı (kitap + filiz) | Yeni çizim gerekmez. `mod-karolari.png`'nin ilk paneli (yatak, ay, fener) doğru uyku karosu. Üç paneli ayrı 724×724 dosyaya böl, bölme çizgilerinden 8 px pay bırak. Ya da 1.1 isteminden tek tek yeniden çiz. |
| 1.2 | `ragi` (tek dile çekme) | **temizlenmeli**: kenarda dağınık pembe/mor lekeler (sol kulak, kuyruk üstü, el çizgileri) | Kenarı temizle, ya da 1.2 isteminden yeniden çiz. Şeffaf PNG, 1199×1312 kalsın. |
| 1.3 | Tarçın orman kapağı | kullanılır | Onay bekliyor; dosya adı: `cover_world_orman_01`. |
| 1.4 | Kelile ve Dimne kapağı | kullanılır, stil Tarçın'dan daha gerçekçi | Karar Batuhan'da: kalsın ya da 1.4 isteminden Tarçın diline yaklaştırılsın. |
| 1.5 | Üç Turunçlar kapağı | **yok** | 1.5 istemi. |
| 1.6 | Billur Köşk kapağı | **yok** | 1.6 istemi. |

**1.1 Mod karoları** (kare; üslup cümlesi + referans `macera.png`)

| Dosya | İstem |
|---|---|
| `modtile_bedtime_01` | A small wooden bed with a lavender-and-gold quilt and a white pillow, a tiny glowing lantern on a stump beside it, a vase of lavender, a golden crescent moon in the soft lilac sky above. Scene in the lower half, quiet empty sky in the upper half. |
| `modtile_learning_01` | An open old book lying in soft grass with a small green sprout growing from its middle, a warm glow around the sprout, a wooden magnifying glass resting on the page, two small yellow wildflowers beside it. Scene in the lower half, quiet empty sky in the upper half. |
| `modtile_adventure_01` | A cream canvas tent with a glowing lantern inside, a folded paper map lying on the ground beside it, soft violet mountains with snowy tops behind, a few small round trees. Scene in the lower half, quiet empty sky in the upper half. |

**1.2 Ragi** (şeffaf, 1024×1024 ya da mevcut oran): *"The attached raccoon mascot Ragi, a small lavender-purple raccoon with a cream chest, dark purple eye mask, big warm brown eyes, striped tail, waving one paw. Keep exactly the same character and pose. Clean transparent background, no stray pixels or halos along the edges, soft contact shadow only."*

**1.4 Kelile ve Dimne (isteğe bağlı yeniden çizim):** *"Two jackals talking on a patterned rug in a quiet Persian-style courtyard with a small fountain, a glowing lantern, a pomegranate tree in a blue-patterned vase. Soft rounded storybook animals with gentle expressions, same painted style as the attached forest cover. Calm lilac sky across the top third."*

**1.5 Üç Turunçlar:** *"Three golden citrons on a leafy branch glowing softly in a quiet garden at dusk, a stone fountain, a slim path leading away. A hint of a fairy maiden's silhouette in the glow of the last citron, gentle and magical, not scary. Calm lilac sky across the top third."*

**1.6 Billur Köşk:** *"A small crystal pavilion with a slender dome glowing softly on a hill above a still lake, lantern light in its arched windows, reflections in the water, a few cypress trees. Dreamy, calm, evening lavender sky across the top third."*

---

## 2. Kendi masal kapağı şablonları (dünya başına bir tane)

12 dünya, her biri tek şablon; çocuğun adı kod ile yazılır, çizimde yazı yok. Kapak boyutu, üstte sakin boşluk. Her birine arka planda küçük bir **yol arkadaşı** olmayabilir: yalnızca dünya sahnesi.

| Dosya | Dünya | İstem konusu |
|---|---|---|
| `cover_world_krallik_01` | Sihirli Krallık | a small storybook castle with soft turrets on a green hill, a winding path, tiny banners, warm morning light |
| `cover_world_uzay_01` | Uzay Macerası | a friendly little rocket on a pale moon surface, a ringed planet and soft stars, deep lilac and warm gold, not dark |
| `cover_world_orman_01` | Orman Macerası | (hazır) Tarçın orman kapağı |
| `cover_world_kahraman_01` | Süper Kahraman | a quiet rooftop city skyline at dusk with a small flying cape fluttering in the sky, no character, warm sunset |
| `cover_world_deniz_01` | Deniz Altı | a gentle underwater coral garden, soft sunbeams from above, a small shell, round friendly fish silhouettes |
| `cover_world_dinozor_01` | Dinozorlar | a lush prehistoric valley with large ferns, a calm round-faced baby dinosaur far in the background, a soft volcano |
| `cover_world_peri_01` | Peri Masalı | a toadstool cottage in a glowing flower meadow, fireflies, a tiny winding path |
| `cover_world_korsan_01` | Korsanlar | a small wooden ship at sunset on calm water, a distant island with a palm, soft clouds |
| `cover_world_kar_01` | Kar Diyarı | a snowy village with warm lit windows, fir trees, soft falling snow, a lantern on a post |
| `cover_world_ciftlik_01` | Çiftlik | a red barn in rolling fields, a fence, a windmill, hay bales, warm golden morning |
| `cover_world_robot_01` | Robotlar | a tidy garden workshop with a tiny round friendly robot far in the background, gears as flowers, soft pastel metal |
| `cover_world_sirk_01` | Sirk | a striped round tent in a meadow, bunting flags, a quiet evening, string lights |

---

## 3. Kahraman ve kıyafet çizimleri (Dolap)

Biçim (karar: 12 Kasım 2026): Duolingo tarzı düz büst, **çizgi (outline) yok**, düz renk alanları, sakin yüz. Kod bugün bunları parçalarla çiziyor (`HeroAvatarView`); çizimler parça parça gelir, yerine geçer. 1024×1024, şeffaf, büst ortada.

| Grup | Parçalar | Adet |
|---|---|---|
| Tür | çocuk, kedi, ayı, tavşan, tilki, panda | 6 |
| Saç (çocuk) | kısa, çok kısa, kıvırcık, uzun, küt, at kuyruğu, topuz, örgü, afro, dikenli | 10 (saçsız = parça yok) |
| Yüz | yuvarlak, gülen, kocaman, göz kırpan, uykulu × ağız: gülümseme, kocaman gülüş, şaşkın, dil, sakin | 5 + 5 |
| Gözlük | yuvarlak, köşeli, güneş | 3 |
| Şapka | bere, şapka, taç, başörtüsü, çiçek tacı, büyücü şapkası | 6 |
| Kıyafet | tişört, kapüşonlu, yakalı, çizgili, tulum, kazak | 6 |

**İstem kalıbı:** *"Flat vector-like soft illustration, no outlines, [parça], front view bust of a friendly child hero, centered, isolated on a transparent background, soft flat shading only, warm muted palette. Matches the attached reference."* Önce bir referans büst (çocuk + kısa saç + tişört) onaylanır; diğer parçalar bu büstün üstüne oturacak biçimde, aynı ölçekte istenir.
Dosya adları: `hero_<grup>_<parça>_01` (ör. `hero_hat_wizard_01`). Ragi'nin kendi kıyafetleri ayrı iş: aşağıda 6.

---

## 4. Rozet ve çıkartma armaları

Ayrıntı ve rozet listesi: `docs/ROZET_PLANI.md` (4.1). **80 çizim:** 69 rozet arması + 11 yıldız katı halkası; ayrıca Masal yolu'nda Ragi'nin 4 güçlenme hâli.

- Dil: kâğıt kesik / nakış yama; parlak 3B ve metal yok; el yapımı.
- Kat dikiş halkası ve küçük yıldız sayısıyla gösterilir (1-8), renk ya da metalle değil.
- Mod ailelerinde o modun dünyası, Dostlar'da yol arkadaşları, Masal yolu'nda Ragi.
- 1024×1024, şeffaf, ortada tek arma.
- Dosya adı: `badge_<aile>_<ad>_01`, katlar `_t1` ... `_t8`; halkalar `starlevel_01` ... `starlevel_12`; Ragi hâlleri `badge_masalyolu_ragi_10/50/100/200`.

**İstem kalıbı:** *"Embroidered felt patch badge, hand-stitched border, paper-cut layered shapes, [rozetin konusu], centered, isolated on a transparent background, soft shadow only, warm muted palette, no text."* Önce üç aileden (okuma, uyku, macera) birer arma yaptırıp stil onaylanır, sonra kalan aileler 12'şerli gruplar hâlinde istenir.

**Çıkartmalar (masal sonunda albüme girer):** her masalın tek çıkartması; 512×512 şeffaf, kalın beyaz kâğıt kenarlı. Liste masal kataloğundan çıkarılır, Claude kapakla aynı sırayla ayrı bir liste verir (bu paketin kapsamı dışında; istendiğinde `docs/art/CIKARTMA_LISTESI.md` olarak yazılır).

---

## 5. Sayfa görselleri (Fısıldayan Orman pilotu)

Tam liste ve istemler `docs/art/GORSEL_PILOT_LISTESI.md` içinde, buraya kopyalanmadı (iki yerde tutulursa ayrışır).

| Kademe | İçerik | Adet |
|---|---|---|
| Stil sayfası | 3 nesne + 1 hayvan + 1 orman parçası, yan yana (önce bu, onaylanınca devam) | 1 |
| Kademe 1 | 2 arka plan (gündüz, akşam) + 6 yol arkadaşı × 3 poz + 6 nesne (9 hâl) | 29 |
| Kademe 2 | kalan 5 arkadaş × 3 poz + nesneler + `close` hâlleri | 42 |
| Sonra | diğer dünyalar (A9 tam kapsam 400-450) | — |

---

## 6. Ragi kıyafetleri ve hâlleri

15 poz yeni kütüphaneden çizildi (18 Kasım). Bekleyen: **ana sayfa başlığı** için büyük, temiz bir Ragi (1.2 temizliği yeter) ve özel gün aksesuarları (`docs/OZEL_GUN_TEMA_PLANI.md`: temaya özel tek aksesuar). İstem kalıbı: *"The attached raccoon mascot Ragi, same character and proportions, wearing [aksesuar], [poz], isolated on a transparent background."* Aksesuar listesi o plandan alınır.

---

## 7. İş sırası (öneri)

1. 1.1 ve 1.2: bölme ve temizlik, yeni çizim yok (hemen).
2. 1.5, 1.6 ve 2: kapaklar (12 + 2), tek oturumda aynı referansla.
3. 5: stil sayfası, onay, Kademe 1.
4. 3: Dolap parçaları.
5. 4: armalar (en büyük iş, en son).
