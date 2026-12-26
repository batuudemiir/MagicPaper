# Masal oyunları, 1. adım: uygulama planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Okunup bitirilen her masalın sonuna bir oyun koymak: gündüz Yol işareti, Damla ya da Kâğıt sahne, uykuda Yorganı ört.

**Architecture:** Oyunu saf bir fonksiyon seçer (`StoryGame.pick`). Her oyunun kuralları SwiftUI bilmeyen bir değer tipidir, çizimi ayrı dosyadadır. Gündüz oyunu masal sonunun üstünde ayrı bir katmandır; gece oyunu var olan `night` sahnesinin yorganını çocuğun eline verir. Oyun süresi ayrı bir günlük deftere yazılır, bütçe iki defterin toplamına bakar.

**Tech Stack:** Swift, SwiftUI, XCTest, var olan `DesignSystem/World` ve `Ending` parçaları; çizimleri kesmek için Python + Pillow.

**Spec:** `docs/superpowers/specs/2026-12-25-masal-oyunlari-design.md`. Hareketin ve yerleşimin kaynağı: `/mnt/project-files/masal-oyunlari/oyun.js` (`oyun0` Yol işareti, `oyun1` Damla, `oyun2` Kâğıt sahne, `oyun3` Yorganı ört; birimleri `EndingGeometry.unit` ile aynı, 282 x 582). Örnek koddan satır taşınmaz, ölçü ve süre taşınır.

## Global Constraints

- Puan, süre sayacı, yanlış sesi, yıldız, rozet, ikinci oyun önerisi yok. Oyundan veri toplanmaz.
- Gecede ses ve titreşim yok. "İyi geceler" ve "Ana sayfaya dön" oyuna bağlı değil.
- Dokunma alanı en az `MPSize.minTouchHero` (64). Her sürüklemenin dokunma karşılığı var.
- Yardım: 8 sn dokunulmazsa sıradaki parça sallanır, 16 sn'de arkadaş işi söyler, 24 sn'de parça yerine gider. Damla ve Kâğıt sahnede üçüncü adım yok; gecede yalnızca yorgan kendiliğinden örtülür, fener hep çocuğundur.
- Kahraman `EndingCast(story:).hero`. Beşli ile Ragi aynı karede durmaz: Kâğıt sahnede Ragi yok.
- Yeni metin Türkçe yazılır, `Localizable.xcstrings`'e İngilizcesiyle girer. Renk, font, boşluk, süre yalnızca token (`Scripts/design_law_check.sh` temiz). Süreler `MP.M.StoryGameBeat` içinde.
- `AGENTS.md`: testler görev görev yazılır, plan bitince bir kez koşulur (Görev 8). Bu iş Batuhan'ın Mac'inde derlenir; GitHub derlemesi beklenmez. Aynı anda tek derleme.
- Commit'ler `claude/project-thread-s5zbrz` dalına, dosya adıyla `git add`.

## Review Focus

1. Oyun ortasında uygulama arka plana gidip dönerse: oyun kaldığı yerden sürer, geçen süre iki kez ya da okuma diye yazılmaz. Test: Görev 2.
2. Süre sınırı oyun oynanırken dolarsa: oyun kesilmez, 2 dakikada ya da oyundan çıkınca "Okuma vakti doldu" gelir, biten oyunun üstüne gelmez. Test: Görev 2.
3. Aile bilgisi (katalog) çocuk son sayfaya gelmeden hazır olmazsa: kart Kâğıt sahne ile çıkar ve sonradan değişmez. Test: Görev 1.
4. Parça iki yuvanın arasına, ekran dışına ya da jest iptal edilerek bırakılırsa: parça tepsiye döner, kaybolmaz. Test: Görev 4.
5. İki çocuklu ailede kardeşin oyun süresi: kendi sınırından düşer, öbürününkinden düşmez; profil silinince silinir. Test: Görev 2.

## Dosyalar

| Dosya | İşi |
|---|---|
| `MagicPaper/Screens/StoryReader/Ending/Games/StoryGame.swift` | Oyun adları ve seçim |
| `.../Games/StoryGameCopy.swift` | Bütün sözler ve ses adları |
| `.../Games/StoryGameNudge.swift` | Bekleyen çocuğa yardımın sırası |
| `.../Games/StoryGameCard.swift` | "Sıra sende" kartı |
| `.../Games/StoryGameView.swift` | Ortak sahne: gök, tepe, kahraman, balon, kapatma, bitiş |
| `.../Games/SignGame.swift`, `SignGameStage.swift` | Yol işareti: kural, çizim |
| `.../Games/DropGame.swift`, `DropGameStage.swift` | Damla |
| `.../Games/PaperStageGame.swift`, `PaperStageStage.swift` | Kâğıt sahne |
| `.../Games/NightGame.swift`, `NightGameLayer.swift` | Yorganı ört |
| `MagicPaper/Screens/MPPlayTime.swift` | Oyun süresinin günlük defteri ve süre kararı |
| `Tools/make_game_art.py` | Kütük ve iki tahtanın kesimi |

Testler: `MagicPaperTests/StoryGamePickTests.swift`, `PlayTimeTests.swift`, `StoryGameRulesTests.swift`.

---

### Görev 1: Hangi masala hangi oyun

**Files:** Create `StoryGame.swift`; Modify `StoryEngineBridge/OfflineStoryService.swift`, `StoryEngineBridge/SeriesManager.swift`, `Screens/StoryReader/StoryReaderView.swift` (satır 371), `Screens/StoryReader/StoryReaderModel.swift`; Test `StoryGamePickTests.swift`

**Interfaces — Produces:**
```swift
enum StoryGame: String, CaseIterable {
    case sign, drop, knock, twoSides, steps, retrace, paperStage, blanket
    static let built: Set<StoryGame> = [.sign, .drop, .paperStage, .blanket]
    static func wanted(blueprintID: String?, family: NarrativeFamily?) -> StoryGame   // gündüz tablosu
    static func pick(blueprintID: String?, family: NarrativeFamily?, night: Bool) -> StoryGame
}
extension OfflineStoryService { func storyFamily(for origin: StoryOrigin) async -> NarrativeFamily? }
// okuyucu modelinde: @Published var family: NarrativeFamily?
```

- [ ] **Adım 1: Testleri yaz.**
  - `testFiveFriendsTable`: `wanted` için `A2→sign, L3→drop, L1→knock, L2→twoSides, A1→steps, A3→retrace, U1/U2/U3→paperStage`.
  - `testFamilyTable`: `appeal→sign, charge→drop, unexplained→knock, misreading→twoSides, threshold→steps, absence→retrace`.
  - `testNightAlwaysWins`: her kod ve aile için `pick(..., night: true) == .blanket`.
  - `testUnbuiltGamesFallBackToThePaperStage`: `pick(blueprintID: "L1", family: nil, night: false) == .paperStage`.
  - `testUnknownStoriesStillGetAGame`: `nil`, `""`, `"A7"`, `"bp_yeni_001"` → `.paperStage`.
  - `testEveryShippedStoryGetsABuiltGame`: paketteki 90 P56 kitabının `structureID`'si ve katalogdaki bütün blueprint'ler (`bedtime` yayı dışındakiler) için `built.contains(pick(...))`; ayrıca A1, A2, A3, L1, L2, L3'ün hiçbiri `wanted`'da `.paperStage` değil.
  - `testFamilyComesFromTheCatalogNotTheName`: `bp_charge_tending_001` → `.charge`; katalogda olmayan kimlik → `nil`.
- [ ] **Adım 2: `StoryGame`'i yaz.** Önce yapı kodu, sonra aile, sonra `paperStage`. `pick`, `wanted` sonucunu `built` içinde değilse `paperStage` yapar.
- [ ] **Adım 3: `storyFamily`'yi yaz.** `warmSeriesAnswer` ile aynı yol: ana iş parçacığı dışında `historicalCatalog(origin.contentSource, version:in:)`, `blueprints.first { $0.id == origin.blueprintID }?.family`. Hata `nil` döner. P56 kitabında (`p56BookID != nil`) katalog hiç açılmaz.
- [ ] **Adım 4: Okuyucuya bağla.** `prepareEnding` çağrısının yanında `model.family` doldurulur. Son yaprak `begin()` içinde oyununu bir kez seçip `@State private var game: StoryGame?`'de saklar; `family` sonradan gelirse değişmez.
- [ ] **Adım 5: Commit** `Masal oyunları: her masala bir oyun seçilir`

### Görev 2: Oyun süresi ve sınır

**Files:** Create `Screens/MPPlayTime.swift`; Modify `StoryReaderView.swift` (400-560), `Screens/Parent/ParentReadingView.swift:98`, `Services/ProfileManager.swift:345`, `StoryEngineBridge/Account/LocalDataEraser.swift:30`; Test `PlayTimeTests.swift`

**Interfaces — Produces:**
```swift
enum MPPlayTime {
    static let keyPrefix = "mp_playTime_"
    static func seconds(for child: UUID?, defaults: UserDefaults = .standard, now: Date = Date(), calendar: Calendar = .current) -> Double
    static func add(_ seconds: Double, for child: UUID?, defaults: UserDefaults = .standard, now: Date = Date(), calendar: Calendar = .current)
    static func erase(for child: UUID, in defaults: UserDefaults = .standard)
    static func eraseAll(in defaults: UserDefaults = .standard)
}
/// Okuyucunun saati: aynı anda ya okuma ya oyun sayılır.
struct ReaderClock {
    enum Activity { case reading, playing }
    private(set) var activity: Activity?
    mutating func start(_ activity: Activity, at now: Date)
    mutating func stop(at now: Date) -> (activity: Activity, seconds: Double)?
}
enum LimitDuringGame {
    static let grace: Double = 120
    enum Answer { case endNow, wait, letFinish }
    static func answer(playing: Bool, finished: Bool, overBy: Double) -> Answer
}
```
`StoryEndingLeaf` yeni parametre: `var onGame: (GameEvent) -> Void`, `enum GameEvent { case started, finished, left }`.

- [ ] **Adım 1: Testleri yaz.**
  - `testPlayTimeLastsOneDayAndBelongsToOneChild`: iki kez `add(30)` → 60; kardeş 0; ertesi gün 0; `erase` sonrası 0. Kurulum `ParentControlsTests.testExtraTimeLastsOneDayAndBelongsToOneChild` gibi.
  - `testReadingAndPlayingAreNeverCountedTogether`: okuma 0-100 sn, oyun 100-140 sn, okuma 140-150 sn → `stop` sonuçları 100 okuma, 40 oyun, 10 okuma.
  - `testStoppingTwiceCountsOnce`: ikinci `stop` `nil`.
  - `testTheLimitIncludesPlayButReadingMinutesDoNot`: 10 dk okuma + 6 dk oyun, 15 dk sınır → `MPReadingBudget.isExhausted` doğru, `MPStreak.minutesToday == 10`.
  - `testAGameIsNotCutShort`: oynarken 0 ve 119 sn aşımda `.wait`, 120'de `.endNow`; oyun bitmişse `.letFinish`; oyun yokken `.endNow`.
- [ ] **Adım 2: Üç tipi yaz.** `add` 1 saniyenin altını yazmaz. Kayıt `MPExtraTime` ile aynı biçim: `["day": Date, "seconds": Double]`.
- [ ] **Adım 3: Okuyucuyu `ReaderClock`'a geçir.** `openedAt` kalkar. `commitReadingTime()` duran saati türüne göre `streak.addReadingTime` ya da `MPPlayTime.add`'e yazar; `sessionSeconds` yalnızca okumayı toplar. `.started` okumayı yazar, oyunu başlatır; `.left` tersini yapar. Arka plandan dönüşte saat hangi iş sürüyorsa onunla başlar.
- [ ] **Adım 4: Bütçe.** `secondsBeforeSession`, `giveMoreTime` ve `ParentReadingView`'deki `secondsToday` değerine `MPPlayTime.seconds(for:)` eklenir. `startBudgetWatch` süre dolunca `LimitDuringGame.answer`'a bakar: `.wait` 20 saniyelik döngüde beklemeye devam eder, `.letFinish` döngüyü bitirir. `.left` geldiğinde süre dolmuşsa hemen `endForToday()`. 5 dakika uyarısı oyunda gösterilmez.
- [ ] **Adım 5: Silme.** `eraseLedger` ve `eraseAllLedgers` çağrılan iki yerde `MPPlayTime` da silinir.
- [ ] **Adım 6: Commit** `Okuma vakti: oyun süresi sınırdan düşer, okuma sayılmaz`

### Görev 3: Kart, ortak sahne ve ebeveyn anahtarı

**Files:** Create `StoryGameCopy.swift`, `StoryGameNudge.swift`, `StoryGameCard.swift`, `StoryGameView.swift`; Modify `StoryEndingLeaf.swift`, `MPSettingsStore.swift`, `MPFeatures.swift`, `ParentReadingView.swift`, `EndingMotion.swift` (yeni `MP.M.StoryGameBeat`), `docs/SESLENDIRME.md`; Test `StoryGameRulesTests.swift`

**Interfaces — Consumes:** `StoryGame`, `GameEvent`. **Produces:**
```swift
enum StoryGameNudge: Equatable { case none, wiggle, say, help
    static func after(_ idle: Double, helps: Bool) -> StoryGameNudge }   // 8, 16, 24
/// `seed`: masalın `StoryUsageStore.completions` sayısı; tekrar okumada başlangıç düzeni değişir.
struct StoryGameTheme { let hero: EndingHero; let sky: Color; let seed: Int; let settingID: String? }
/// Her oyunun çizimi bunu alır; yalnızca kendi sahnesini çizer.
struct StoryGameStageContext { let theme: StoryGameTheme; let geometry: EndingGeometry; let lively: Bool
    let say: (MPVoiceLine) -> Void; let touched: () -> Void; let finished: () -> Void }
struct StoryGameView: View  // init(game:theme:exitTitle:onEvent:onHome:)
```
`MPSettingsStore.storyGames: Bool` (`mp_storyGames`, varsayılan açık); `MPRemoteFlags.Flag.storyGames`.

Sözler (`StoryGameCopy`, her biri `MPVoiceLine`, ad `oyun_<oyun>_<iş>`):

| Yer | Söz |
|---|---|
| Kart | başlık `Sıra sende`; alt satır `İşareti sen tamamla`, `Damlayı sen bekle`, `Masalı sen anlat` |
| Yol işareti | `Önce çizgili tahta. Soldaki yuvaya koy.` / `Şimdi ok uçlu tahta.` / `Ok ters bakıyor. Dokun, çevir.` / `Ok bu yanı gösteriyor!` |
| Damla | `Parmağını taşın üstünde tut, damlayı bekleyelim.` / `Bak, uçta bir damla var.` / `Damla bizi bekliyor. Taşa geri dönelim.` / `Pıt!` / `Pıt! Topraktan bir şey çıktı.` / `Pıt! Çiçek açtı.` |
| Kâğıt sahne | `Masal nerede geçsin?` / `Masalda kim var?` / `Önce ne oldu?` / `Sonra ne yaptılar?` / `Masal nasıl bitti?` / `Bu masalı sen kurdun.`; düğmeler `Masalı anlat`, `Sonra`, `Masal bitti`; alt satır `Yüksek sesle anlat, hazır olunca dokun.` |
| Yorganı ört | `Üstünü örter misin?` / `Feneri de söndürelim.` (yalnız yazı, ses yok) |

- [ ] **Adım 1: Testleri yaz.**
  - `testHelpComesInOrder`: 7.9→none, 8→wiggle, 16→say, 24→help; `helps: false` iken 24→say.
  - `testEveryLineHasItsOwnValidVoiceName`: bütün anahtarlar farklı ve `MPVoiceClips.isValidKey`.
  - `testVoiceListMatchesTheDocument`: `docs/SESLENDIRME.md` her anahtarı ve sözü içerir (`LittleFriendFirstTests`'teki karşılaştırma gibi).
  - `testGamesAreOnByDefault`: boş `UserDefaults` ile ayar ve bayrak açık.
- [ ] **Adım 2: Sözleri, yardım sırasını ve anahtarı yaz.** Ebeveyn satırı "Birlikte okuma" bölümünde, "Konuşalım soruları"nın altında: başlık `Masal oyunları`, alt satır `Masal bitince kısa bir oyun gelir. Uyku vaktinde sessizdir.`
- [ ] **Adım 3: Kart.** `earnedPanel`'in `action` bölümünde, ana düğmenin üstünde; aynı adımda (`after + 2`) gelir. En az 72 pt yükseklik, solda oyunun resmi, sağda ok. Onboarding'de de görünür, alttaki düğme "Devam et" kalır. VoiceOver etiketi `Sıra sende: <alt satır>`. Ana düğmeyi küçük telefonda ekrandan itmez: sığmazsa bilgi ve künye kayar (`EndingPanel` bunu zaten yapar).
- [ ] **Adım 4: Oyun katmanı.** `StoryEndingLeaf`'in `ZStack`'inde, `EndingShow`'un üstünde; alttaki sahne durur ve VoiceOver'a kapanır. Kendi göğü (`cast.earnedSky`), `HillWorld`'ü, kahramanı ve `WorldBubble`'ı var. Geliş `hillRoll`. Sol üstte kapatma düğmesi (etiket `Oyunu kapat`) kazanılanlara döndürür ve `.left` verir. Son yaprağın "boşluğa dokun, sona atla" jesti oyun açıkken çalışmaz; sayfa kaydırması da oyuna karışmaz.
- [ ] **Adım 5: Bitiş.** `.finished`, kahramanın kendi hareketi, `MPSound.play(.ending)`, en çok 2,5 sn. Altta tek düğme: "Ana sayfaya dön" (onboarding'de "Devam et"). Basınca oyun katmanı `MP.M.easeOut` ile çekilir ve var olan `goHome()` oynar.
- [ ] **Adım 6: Ses.** `settings.sounds` açıksa `MPSpeech.shared.speak(line)`; kapatınca, bitince ve ekran kaybolunca `stop()`. VoiceOver açıkken konuşmaz, söz duyuru olarak verilir.
- [ ] **Adım 7: Commit** `Masal sonu: "Sıra sende" kartı ve oyun sahnesi`

### Görev 4: Yol işareti

**Files:** Create `SignGame.swift`, `SignGameStage.swift`, `Tools/make_game_art.py`, `StoryArtResources/game_stump_r1.mpart`, `game_stump_done_r1.mpart`, `game_plank_line_r1.mpart`, `game_plank_arrow_r1.mpart`; Test `StoryGameRulesTests.swift`

**Interfaces — Produces:**
```swift
struct SignGame: Equatable {
    enum Part: CaseIterable { case line, arrow }
    let trayOrder: [Part]                 // seed'e göre
    private(set) var placed: Set<Part>
    private(set) var arrowFacesRight: Bool // başta false
    var isDone: Bool
    init(seed: Int)
    mutating func drop(_ part: Part, x: Double, y: Double) -> Bool  // prototip birimi
    mutating func tap(_ part: Part)        // tepsideyse yerine koyar, yerindeki oku çevirir
    mutating func help()                   // sıradaki tek işi yapar
}
```

- [ ] **Adım 1: Testleri yaz.**
  - `testSignIsDoneByTapsAlone`: line, arrow, arrow → `isDone`.
  - `testSignIsDoneByHelpAlone`: üç `help()` → `isDone`.
  - `testAPartOnlyFitsItsOwnSlot`: `line` sağ yuvaya, iki yuvanın ortasına ve ekran dışına bırakılınca `false`, `placed` boş.
  - `testTheArrowTurnsOnlyOnceItIsInPlace` ve `testNothingMovesAfterTheEnd`: bittikten sonra `tap` durumu değiştirmez.
  - `testTheTrayChangesWithTheSeed`: seed 0 ve 1 farklı sıra, ikisi de bitirilebilir.
- [ ] **Adım 2: Kuralı yaz.** Yuvaya uzaklık 46 birimden azsa ve öbür yuvadan yakınsa oturur.
- [ ] **Adım 3: Çizimleri kes.** `make_game_art.py`, `/mnt/project-files/masal-oyunlari/mk_assets.py`'nin ilk 35 satırındaki kesimi yapar (boş kütük, tamam kütük, iki tahta); PNG, en geniş kenar kütükte 1000, tahtada 460 px. Dört dosya toplam 1,5 MB'ı geçmez. Var olan `mpart` dosyalarına dokunulmaz.
- [ ] **Adım 4: Sahneyi çiz.** Yerler `oyun0`'dan: kütük, yuvalar, tepsi. Oturunca titreşim ve `MPSound`'un var olan `.page` sesi. Bitince ok yanar, tepe döner, kahraman okun gösterdiği yere koşar. Jest iptalinde parça tepsiye döner. VoiceOver düğmeleri: `Çizgili tahtayı soldaki yuvaya koy`, `Ok uçlu tahtayı sağdaki yuvaya koy`, `Ok uçlu tahtayı çevir`.
- [ ] **Adım 5: Commit** `Masal oyunu: Yol işareti`

### Görev 5: Damla

**Files:** Create `DropGame.swift`, `DropGameStage.swift`; Test `StoryGameRulesTests.swift`

**Interfaces — Produces:**
```swift
struct DropGame: Equatable {
    let waits: [Double]        // 6, 8, 10 saniye; sıra seed'e göre, toplam 24
    private(set) var fallen: Int
    private(set) var growth: Double   // 0...1, asılı damla
    private(set) var isWaiting: Bool
    var isDone: Bool
    init(seed: Int)
    mutating func press(at t: Double)
    mutating func release(at t: Double)
    mutating func toggle()             // VoiceOver
    mutating func advance(_ dt: Double) -> Bool  // damla düştüyse true
}
```

- [ ] **Adım 1: Testleri yaz.**
  - `testThreeDropsTakeAtLeastTwentyFourSeconds`: 1/60 adımlarla, basılıyken 23,9 sn'de bitmez, düşüşler dahil 30 sn'de biter.
  - `testLiftingTheFingerKeepsTheDrop`: 3 sn bekle, bırak, 60 sn geçir → `growth` aynı.
  - `testAShortTapWaitsOnItsOwn`: 0,35 sn'den kısa basış kilitler; ikinci dokunuş kaldırır.
  - `testALateFrameDoesNotSkipADrop`: `advance(20)` en çok bir damla düşürür.
- [ ] **Adım 2: Kuralı yaz.** Düşen damladan sonraki 1,1 sn büyüme durur.
- [ ] **Adım 3: Sahneyi çiz.** `v4_green_leaf_r1` ve `v4_round_stopping_stone_r1`; damla, filiz ve çiçek `Canvas` ile. Uyarı: damla yaprağın ucunda asılı kalır, çiçek damla yere değince açar. Hareketi Azalt'ta damla büyür ama yaprak sallanmaz. VoiceOver düğmesi `Bekle` / `Beklemeyi bırak`; her düşüş duyurulur.
- [ ] **Adım 4: Commit** `Masal oyunu: Damla`

### Görev 6: Kâğıt sahne

**Files:** Create `PaperStageGame.swift`, `PaperStageStage.swift`; Test `StoryGameRulesTests.swift`

**Interfaces — Produces:**
```swift
struct PaperStageGame: Equatable {
    struct Piece: Equatable, Identifiable { let id: String; let name: String; let isFriend: Bool }
    let places: [String]       // beş yer, settingID varsa ilk o
    let pieces: [Piece]        // beş arkadaş + seed'e göre altı eşya
    private(set) var place: Int
    private(set) var onStage: [String: CGPoint]
    private(set) var question: Int?   // nil: diziyor, 0...2: anlatıyor
    var isDone: Bool
    init(settingID: String?, seed: Int)
    mutating func choosePlace(_ index: Int)
    mutating func put(_ id: String, at point: CGPoint?)   // nil: boş yere
    mutating func takeBack(_ id: String)
    mutating func tell()       // sahne boşsa bir şey yapmaz
    mutating func next()
}
```

- [ ] **Adım 1: Testleri yaz.**
  - `testTheStorysOwnPlaceComesFirst`: resmi olan bir `settingID` (`story_map_<settingID>`) ilk ve seçili; bilinmeyen kimlikte beş geçerli yer.
  - `testAnEmptyStageCannotBeTold`; `testTellingTakesThreeQuestions`: tell, next x3 → `isDone`.
  - `testAPieceDroppedOutsideGoesBack` ve `testTappedPiecesDoNotHideEachOther`: 11 parça dokunarak konur, hiçbir ikisi aynı noktada değil.
  - `testEveryPieceHasArtInTheBundle`: her seed (0...10) için resimler paketten açılır.
  - `testRagiIsNeverAPiece`.
- [ ] **Adım 2: Kuralı yaz.** Yerler `StoryMap` resimleri, eşyalar `mp-story-spot-*`. Yerlerin öbür dördü `forest, meadow, moon_surface, snowy_valley, castle` listesinden.
- [ ] **Adım 3: Sahneyi çiz.** Kâğıttan kesilmiş beyaz kenar, aşağıdaki parça yakın ve büyük. Tepsi iner, üç soru, perde. Sahnedeki parçaya dokununca zıplar. VoiceOver: `<ad>, sahneye çıkar` / `<ad>, tepsiye döndür`. En büyük yazıda tepsi iki satır eşya yerine kayan tek satır.
- [ ] **Adım 4: Commit** `Masal oyunu: Kâğıt sahne`

### Görev 7: Yorganı ört

**Files:** Create `NightGame.swift`, `NightGameLayer.swift`; Modify `EndingStage.swift` (`inFront`, `nightHero`), `EndingShow.swift`, `EndingMotion.swift`, `StoryEndingLeaf.swift` (`sleep`, `nightPanel`); Test `StoryGameRulesTests.swift`, `EndingMotionTests.swift`

**Interfaces — Produces:**
```swift
struct NightGame: Equatable {
    private(set) var isCovered: Bool; private(set) var isLampOut: Bool
    mutating func release(pulled: Double)  // 0...1; 0.35 ve üstü örter
    mutating func tapBlanket()             // örter
    mutating func putOutLamp()             // örtülmeden çalışmaz
    mutating func help()                   // yalnızca örter
}
struct EndingCover: Equatable { var held: Double?; var from: Double; var since: Date?
    func value(at now: Date, lively: Bool) -> Double }
```
`EndingShow` ve `EndingStage` yeni parametre `var cover: EndingCover? = nil`; `nil` bugünkü kendiliğinden örtülen yorgandır.

- [ ] **Adım 1: Testleri yaz.**
  - `testTheLampWaitsForTheBlanket`, `testHelpNeverPutsOutTheLamp`, `testAHalfPullFallsBack` (0.2 → örtülmez), `testATapCovers`.
  - `testWithoutAGameTheBlanketStillCoversItself`: `cover == nil` iken `EndingMotion.blanket` değerleri değişmez.
  - `testCoverMovesSmoothlyAndStillnessJumpsToTheEnd`: `lively: false` iken `value` 0 ya da 1.
- [ ] **Adım 2: Yorganı bağla.** Oyun açıksa `sleep()` yorganı 0'da bırakır; sürükleme `held`, bırakınca `since` ile 1,25 sn'de örter ya da geri düşer.
- [ ] **Adım 3: Fener ve sözler.** `mp-story-spot-old-lantern-r1`, tepenin sağ üstünde, ayla çakışmadan. Sönünce ışık halkası kapanır, 1,2 sn sonra var olan `sayGoodNight()`. Onboarding'de fener söner, ekran kapanmaz, "Devam et" kalır.
- [ ] **Adım 4: Düğme.** Oyun açıkken "İyi geceler" birinci adımda görünür ve basılır. Gece oyunu `GameEvent` göndermez: süresi bugünkü gibi sayılır.
- [ ] **Adım 5: Commit** `Uyku sonu: yorganı çocuk örter, feneri o söndürür`

### Görev 8: Belgeler, tek test koşusu, bakış

**Files:** Modify `docs/STARTUP_PLANI.md:234,301`, `AGENTS.md` (masal sonu maddesi), `docs/HAREKET_SETI.md` (ekran haritası, masal sonu kuralları), `CHANGELOG.md`, `design-handoff/reference/DEMO_CHANGELOG.md`

- [ ] **Adım 1: Belgeler.** "Mini oyun eklenmez" kararı şöyle olur: masala bağlı, puansız tek oyun 25 Aralık 2026'da Batuhan'ın kararıyla geldi; hotspot, puan ve ayrı oyun köşesi yok.
- [ ] **Adım 2: Kural denetimi.** `Scripts/design_law_check.sh` → temiz.
- [ ] **Adım 3: Testler (Mac, bir kez).** `xcodebuild test -project MagicPaper.xcodeproj -scheme MagicPaper -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:MagicPaperTests` → `Executed ... with 0 failures`. Düşen olursa yalnızca düşenler yeniden koşulur.
- [ ] **Adım 4: Simülatörde bak ve görüntü al.** A2, L3, bir Masallar masalı, uyku saatinde bir masal; her biri dokunarak ve sürükleyerek. En küçük desteklenen telefon, yatay, en büyük yazı, Hareketi Azalt, VoiceOver sırası. Sınır 15 dakikayken oyunda dolması. Anahtar kapalıyken bugünkü masal sonu.
- [ ] **Adım 5: PR aç, Batuhan'a görüntülerle göster.** main'e almak ve telefona kurmak onun sözüyle. Mağaza sürümü avukatın 7578 sayılı kanun cevabını bekler.

## Bu planda olmayanlar

Tık sesi nereden?, İki yandan bak, Adım adım, Geldiğin yol: önce oynanır örnek, sonra ikinci plan. Masallar kahramanlarının kesimleri, ses kayıtları ve albümden yeniden oynama da sonra.
