# Yeni masal oyunları: uygulama planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** On yeni oyunu uygulamaya koymak ve aynı oyunun üst üste gelmesini önlemek.

**Architecture:** Oyunu yine saf bir fonksiyon seçer; masalın kendi oyunu, uygun havuz ve çocuğun geçmişi dışarıdan verilir. Her oyun bir saf durum dosyası (`XGame.swift`) ve bir çizim dosyasıdır (`XGameStage.swift`). Sürükleme, kart, kuş yuvası gibi ortak parçalar `StoryGameParts.swift`'te.

**Tech Stack:** Swift, SwiftUI, XCTest. Saf dosyalar Linux'ta `swift:6.1-noble` ile de denenir, uygulama Mac'te derlenir.

**Spec:** `docs/superpowers/specs/2026-12-26-yeni-masal-oyunlari-design.md`. Ölçü ve sürelerin kaynağı `/mnt/project-files/masal-oyunlari/yeni-oyunlar/oyunlar.js` (birim 282 x 582).

**Karar durumu:** On oyun Batuhan'ın seçimi. Dağılım (hangi masala hangisi) koordinatörün verdiği geçici karar, Batuhan değiştirebilir; bu yüzden dağılım tek dosyada (`StoryGame.swift`) durur.

## Global Constraints

- Puan, sayaç, yanlış sesi, yıldız, rozet, ikinci oyun önerisi yok. Oyundan veri toplanmaz; geçmiş yalnız cihazda.
- Uykuda ses, titreşim, kutlama yok. "İyi geceler" ve "Ana sayfaya dön" oyunu beklemez.
- Dokunma alanı en az `MPSize.minTouchHero`. Her sürüklemenin dokunma ve VoiceOver karşılığı var.
- Yardım 8 / 16 / 24 saniye. Kelebekte ve zilin serbest bölümünde iş kendiliğinden olmaz.
- Beşli ile Ragi aynı karede durmaz.
- Söz okunurken zil çalmaz: `MPSound` konuşma sürerken susar, bu yüzden sıradaki iş sözün bitmesini bekler.
- Sözler `StoryGameCopy` + `docs/SESLENDIRME.md` + `Localizable.xcstrings` (İngilizcesiyle). Renk, font, boşluk, süre token (`Scripts/design_law_check.sh`).
- Testler plan bitince Mac'te bir kez. GitHub derlemesi beklenmez. Mac'te tek derleme.

## Review Focus

1. Çocuk söz bitmeden zile basarsa: söz susar, zil duyulur. Test: Görev 3 (`ring` her evrede güvenli).
2. Feneri çizginin üstünden hızla geçirirse: yalnız bırakınca oturur, tur atlanmaz. Test: Görev 3.
3. Geçmiş dosyası bozuksa ya da artık olmayan bir oyunun adını taşıyorsa: masal yine oyunlu biter. Test: Görev 1.
4. Aynı masal iki kez üst üste açılırsa: oyun değişmez, Patikadaşlar'da sıra işler. Test: Görev 1.
5. İki parmakla aynı anda iki parça tutulursa: biri bırakılınca öbürü kaybolmaz. Ortak sürükleme tek parça tutar. Test: Mac'te elle.

## Görevler

### Görev 1: Seçim ve geçmiş

**Files:** Modify `StoryGame.swift`, `StoryEndingLeaf.swift`, `StoryLeafView.swift`, `StoryReaderModel.swift`, `StoryReaderView.swift`, `RagiStudioView.swift`, `ProfileManager.swift`; Create `StoryGameHistory.swift`; Test `StoryGamePickTests.swift`

```swift
enum StoryGame { case sign, drop, twoSides, steps, retrace, bells, shadow, butterfly, sharing, order, syllables, paperStage, blanket, stars }
static func own(blueprintID: String?, family: NarrativeFamily?) -> StoryGame?      // kendi oyunu; yoksa nil
static func isFriendsBook(_ blueprintID: String?) -> Bool
static func pool(age: Int?, pictures: Int, hasWord: Bool) -> [StoryGame]           // hep .paperStage içerir
static func day(own:keepsOwn:pool:story:history:) -> StoryGame
static func night(history:) -> StoryGame
struct StoryGameHistory: Codable, Equatable { mutating func add(_ game: StoryGame, story: UUID); var days: [Entry]; var nights: [Entry] }
struct StoryGameHistoryStore { func history(for:) ; func record(_:story:for:) ; func delete(for:) }
```

- [ ] Testler: yapı ve aile tablosu; `L1 → bells`, `unexplained → shadow`; yirmi kendi oyunu olmayan masalda üst üste aynı oyun yok; yeniden okuma aynı oyun; Patikadaşlar'da `own, order, own`; `charge` üç masal içinde ikinci kez gelmez; gece `blanket, stars, blanket`; bozuk dosya boş geçmiş; bilinmeyen oyun adı atlanır; yaş bilinmiyorsa yalnız `butterfly` ve `paperStage`
- [ ] Kod, commit

### Görev 2: Ortak parçalar

**Files:** Create `StoryGameParts.swift`; Modify `StoryGameHost.swift`, `StoryGameView.swift`, `MPSound.swift`, `Tools/make_ragi_sounds.py`, `Sounds/mp_bell_{low,mid,high}.m4a`

```swift
extension StoryGameHost { func after(_ seconds: Double, _ work: @escaping @MainActor () -> Void); func hush() }
struct GameHold<ID: Hashable>: Equatable { var id: ID?; var pulled: CGSize }
func gameDrag(_ id:, hold:, from:, space:, onLift:, tap:, drop:) -> some View
struct GamePicture: View            // paketteki çizim, birimle en
struct GameDots: View               // "kaçıncı": ses, adım, tur
```

- [ ] `StoryGameHero` isteğe bağlı `y: Double?` alır (kahraman tepede değil, dalda ya da yolda); commit

### Görev 3: Birinci parçanın beş oyunu

**Files:** Create `BellsGame(.swift, Stage)`, `ShadowGame`, `TwoSidesGame`, `StepsGame`, `RetraceGame`; Test `StoryGameNewRulesTests.swift`

- [ ] Durum testleri: her oyun dokunarak biter; yalnız `help()` ile biter (zilde serbest bölüme kadar); yanlış seçim durumu bozmaz; bittikten sonra hiçbir şey değişmez; `seed` düzeni değiştirir
- [ ] Durum, çizim, sözler; commit (oyun başına bir)

### Görev 4: İkinci parçanın gündüz oyunları

**Files:** Create `ButterflyGame`, `SharingGame`, `OrderGame`, `SyllableGame`, `TurkishSyllables.swift`, `StoryGameWords.swift`, `Resources` içinde Masallar kelimeleri; Test aynı dosya

- [ ] `TurkishSyllables.split("böğürtlen") == ["bö","ğürt","len"]`; sözlüğün 33 kelimesi elle yazılmış listeyle; Masallar'ın her kelimesi masalın metninde geçer
- [ ] Durum, çizim, sözler; commit (oyun başına bir)

### Görev 5: Yıldızları uyut

**Files:** Create `StarsGame.swift`, `StarsGameLayer.swift`; Modify `StoryEndingLeaf.swift`

- [ ] Beş dokunuşta biter; yardımla biter; ses, titreşim yok; "İyi geceler" baştan görünür; commit

### Görev 6: Sözler, Mac, bakış

- [ ] `SESLENDIRME.md`, `Localizable.xcstrings`; `Scripts/design_law_check.sh`
- [ ] Mac'te derle, ilgili testler bir kez, her oyunun simülatör görüntüsü (iPhone 16, SE, yatay, en büyük yazı, Hareketi Azalt)
- [ ] Batuhan'a görüntüler ve kelime listesi
