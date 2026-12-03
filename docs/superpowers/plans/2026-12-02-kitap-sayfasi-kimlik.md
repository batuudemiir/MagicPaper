# Kitap sayfası kimliği · uygulama planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ekranları tek "kitap sayfası" kimliğinde toplamak: boyalı sahne üstüne binen kâğıt kenarı, düz duran levhalar, krem/bejsiz nötrler, yazılı kural.

**Architecture:** Yeni bileşen yok denecek kadar az: ana sayfadaki kâğıt kenarı (`HomeHeaderScene`) paylaşılan `MPPaperLip` olur ve `MPArtHero`'ya da girer. Levha zaten var (`MPBookCover`: `MPRadius.md`, `mpKidSurface` sert kenar); plan onu kuralla bağlar ve eğik kapağı düzeltir. Renk düzeltmesi `MPColor` sabitlerinde.

**Tech Stack:** SwiftUI (iOS 17.6+), `Scripts/design_law_check.sh` (bash grep), GitHub Actions `ios-build.yml` (macOS derleme ve test).

**Spec:** `docs/superpowers/specs/2026-12-02-kitap-sayfasi-kimlik-design.md`

## Global Constraints

- Krem/bej arayüz yüzeyi yok (17 Kasım kararı); okuyucunun Krem/Sepya kâğıtları, kapak sanatı ve illüstrasyon hariç.
- Gradient arayüz yüzeyinde yok (Design law).
- Ekranda en fazla bir Ragi.
- Boşluk `MP.S`/`MPSpacing`, köşe `MP.R`/`MPRadius`, renk `MPColor`/`MP.C`; çıplak sayı ve `Color(red:)` yalnızca `MPColor.swift`'in sabitler bölümünde.
- Linux'ta derleme yok: doğrulama `design_law_check.sh` + CI `Build and Test`.

## Review Focus

1. En büyük Dynamic Type'ta `MPArtHero` metni kâğıt kenarının altında kalmamalı (alt dolgu kenardan büyük kalır).
2. Gece sahnesinde (koyu) kâğıt kenarı beyaz kalmalı; sayfa zemini beyaz olduğu için dikiş görünmez.
3. Kilitli rozet zemini yeni lila nötrde açık tonla karışmamalı: kilitli/açık ayrımı yalnızca renge dayanmıyor (kilit simgesi ve "Kilitli" yazısı var), yine de ton farkı görünür kalmalı.
4. Reduce Motion: kenar hareketsiz bir şekil, animasyonu yok.
5. VoiceOver: kâğıt kenarı süs, `accessibilityHidden(true)`.

---

### Task 1: Paylaşılan kâğıt kenarı (`MPPaperLip`)

**Files:**
- Create: `MagicPaper/DesignSystem/Pastel/MPPaperLip.swift`
- Modify: `MagicPaper/DesignSystem/Pastel/MPHomeChrome.swift` (`HomeHeaderScene.band`)
- Modify: `MagicPaper/DesignSystem/MPArtHero.swift` (gövdenin altına kenar)

**Interfaces:**
- Produces: `struct MPPaperLip: View { var radius: CGFloat = MPRadius.sheet; var fill: Color = MPColor.backgroundSurface }` — tam genişlik, `radius` yüksekliğinde, üst köşeleri yuvarlak dolgu; süs, VoiceOver'dan gizli.

- [ ] `MPPaperLip`'i yaz; `HomeHeaderScene.band` içindeki elle yazılmış `UnevenRoundedRectangle`'ı onunla değiştir.
- [ ] `MPArtHero`: `ZStack(alignment: .bottomLeading)` içinde içerikten önce `MPPaperLip()` (alt hizalı). İçeriğin alt dolgusu `MP.S.x7 + MPRadius.sheet` olur ki metin kenarın üstünde kalsın.
- [ ] `bash Scripts/design_law_check.sh` → "Tasarım yasası temiz."
- [ ] Commit.

### Task 2: Krem/bej nötrler lilaya

**Files:**
- Modify: `MagicPaper/DesignSystem/Pastel/MPColor.swift:191-199`

- [ ] `segmentTrack` `#EFE8DD` → `#EEEAF5`; `lockedIcon` `#A39D94` → `#A29BB3`; `lockedCircle` `#E4DED4` → `#E3DEEE`; `lockedFill` `#F1ECE4` → `#F2EFF7`. Yorumlara 2 Aralık 2026 kararını yaz.
- [ ] Design law grep temiz.
- [ ] Commit.

### Task 3: Levhalar düz durur

**Files:**
- Modify: `MagicPaper/DesignSystem/Pastel/MPHomeChrome.swift` (`HomeHeroCard.scene`, kapak `rotationEffect(-5)`)

- [ ] Kapağın eğikliğini kaldır, kenarı `MPWorldTone.lav.edge` (diğer kapaklarla aynı) yap. İkon karolarının oyunlu eğiklikleri (abonelik tacı, seri pati) çizim değil süs; dokunulmaz.
- [ ] Commit.

### Task 4: Kural ve marka kitabı

**Files:**
- Modify: `AGENTS.md` (Design law > Derinlik ve Renk)
- Modify: `docs/MARKA.md` (İmzalar ve yeni "Kitap sayfası" bölümü)
- Modify: `Scripts/design_law_check.sh` (yeni grep)

- [ ] Design law'a: "Boyalı sahne yalnızca ana sayfa başlığında, `MPArtHero`'da ve okuyucuda tam genişlik; altında kâğıt kenarı (`MPPaperLip`) olur, beyaza degrade ile erimez. Başka her çizim levhadır: `MPBookCover` ya da `mpKidSurface` sert kenarı, düz durur."
- [ ] MARKA.md İmzalar'a beşinci imza: "Kâğıt kenarı".
- [ ] Grep: `Screens/` ve `Views/` altında `LinearGradient(colors: [MPColor.backgroundSurface.opacity(0)` yeni kullanım olmasın (mevcut tek istisna `GunlukSceneFooter`, izin listesinde).
- [ ] `bash Scripts/design_law_check.sh` temiz.
- [ ] Commit.

### Task 5: Fısıldayan Orman manzarasının çizim tarifi

**Files:**
- Create: `docs/marka/FISILDAYAN_ORMAN_MANZARA_TARIFI.md` ve kopyası `/mnt/project-files/marka/fisildayan-orman-manzara-tarifi.md`

- [ ] Ölçü (1536×864, alt kenar çimen, krem geçiş yok), gündüz/gece iki görsel, gökyüzü üst satırı `sceneSkyDay`/`sceneSkyNight` ile aynı ton, sağ alt çeyrek Ragi için boş, sol üst selam için sade gök, öğeler (orman kıyısı, patika, kovuklu yaşlı ağaç; köy, yel değirmeni, karlı dağ yok), üslup (mat guaj, Patikadaşlar'la uyumlu), yasaklar.
- [ ] Commit.

### Task 6: Görsel maketin düzeltilmesi ve teslim

- [ ] Maketteki "Boş ekranlar" bölümünün "Bugün" paneli gerçeğe çekilir: kitaplığın boş hâli zaten Ragi'li `MPStateView`; yalnızca sonuçsuz süzgeç/arama düz metin.
- [ ] PR açıklaması güncellenir, CI yeşil beklenir.
