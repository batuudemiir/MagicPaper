# Ritüel kapıları ve tekrar: uygulama planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Çocuğa yazılan masallara sabit bir açılış ve kapanış cümlesi eklemek, en çok okunan masalı kitaplıkta ve "Büyükler için"de sakin bir dille anmak.

**Architecture:** Metin motoruna dokunulmaz. Açılış ve kapanış `StoryColophon`'da saf fonksiyonlardır, okuyucunun ithaf ve kapanış yapraklarında gösterilir. "En çok okunan" kararı `StoryUsageStore`'un var olan `completions` sayısından türetilir; kitaplık modeli ve `ParentInsight` bu tek kararı okur.

**Tech Stack:** Swift, SwiftUI, XCTest; `StoryEngine` paketindeki `TurkishGrammar`.

**Spec:** `docs/superpowers/specs/2026-12-15-rituel-ve-tekrar-design.md`

## Global Constraints

- Masal metni, motor şablonları, P56 paketi ve hash'leri değişmez.
- Açılış metni tam olarak `Bir varmış, bir yokmuş…` (İngilizce `Once upon a time…`).
- Kapanış metni tam olarak `Gökten üç elma düştü: biri anlatana, biri dinleyene, biri de <adın yönelme hâli>.` (örn. `İrem'e`, `Ela'ya`); İngilizcede kapanış yok.
- "En çok okunan" eşiği: en az **3** tamamlanmış okuma. Eşitlikte en son okunan (`lastReadAt`).
- Çocuk tarafında sayı yok: yalnızca `En çok okunan`. Ebeveyn cümlesi tam olarak `En çok okunan masal: “<başlık>”, <n> kez.`
- Yıldız, rozet, bildirim eklenmez; tekrar okumada yıldız verilmez kuralı aynen kalır.
- Design law (`AGENTS.md`): font `MP.F` / `mpText`, renk token, boşluk `MP.S`; `Scripts/design_law_check.sh` temiz döner.
- `AGENTS.md`: testler ara adımlarda değil, plan bitince bir kez koşulur (Görev 6). Ara adımlarda kod okunarak ilerlenir.
- Her biten iş `design-handoff/reference/DEMO_CHANGELOG.md`'ye kaydedilir.

## Review Focus

1. İlk sayfası zaten "Bir varmış" ile açılan masal (motor şablonu `space_discovery_002`): açılış iki kez söylenmemeli. Test: Görev 1.
2. Adın sonu ünlüyle, ünsüzle ya da iki sözcükle bitmesi (`Ela`, `Can`, `Ayşe Nur`): kapanıştaki yönelme hâli doğru çekilmeli (`Ela'ya`, `Can'a`, `Ayşe Nur'a`). Test: Görev 2.
3. Klasikler ve başlangıç kitapları (ithafsız): ne açılış ne kapanış gösterilmeli. Test: Görev 1 ve 2.
4. İki çocuklu aile: "En çok okunan" çocuk başına hesaplanmalı; kardeşin okumaları karışmamalı. Test: Görev 3.
5. Silinmiş masal kullanım dosyasında kalmışsa (`Usage/<çocuk>.json`'da id var, kitaplıkta yok): o id hiçbir yerde anılmamalı. Test: Görev 3.

---

### Görev 1: Ritüel açılışı

**Files:**
- Modify: `MagicPaper/StoryEngineBridge/StoryColophon.swift`
- Modify: `MagicPaper/Screens/StoryReader/ReaderStory.swift` (satır ~215, `dedication` kurulduğu yer)
- Modify: `MagicPaper/Screens/StoryReader/StoryDedicationLeaf.swift`
- Test: `MagicPaperTests/StoryColophonTests.swift`

**Interfaces:**
- Produces: `StoryColophon.ritualOpening(for story: Story) -> String?`; `StoryColophon.Dedication` yeni alan `var opening: String? = nil` (var olan `init(line:date:)` çağrıları bozulmaz).

- [ ] **Adım 1: Testleri yaz** (`StoryColophonTests`, var olan `story(_:name:minutesAgo:pages:)` yardımcısı sayfa metnini "Bir varmış." yaptığı için açılış testlerinde sayfa metnini açıkça ver)
  - `testRitualOpeningForAChildsStory`: ilk sayfası "Deniz patikada yürüdü." olan, adlı masal → `"Bir varmış, bir yokmuş…"`.
  - `testNoRitualOpeningWhenTheTextAlreadyOpensWithIt`: ilk sayfası `"Bir varmış bir yokmuş, uzak bir gezegende…"` → `nil`. Karşılaştırma büyük/küçük harf ve virgülden bağımsız.
  - `testNoRitualOpeningWithoutADedication`: `childName == ""` → `nil`.
  - `testEnglishRitualOpening`: `language: .english` → `"Once upon a time…"`.
- [ ] **Adım 2: `ritualOpening(for:)`'ı yaz.** `hasDedication(story)` yanlışsa `nil`; ilk sayfanın metni `MPText.foldedForSearch` ile katlanıp `"bir varmis"` ile başlıyorsa `nil`.
- [ ] **Adım 3: `ReaderStory`'de** `dedication` kurulurken `opening = StoryColophon.ritualOpening(for: story)` ata.
- [ ] **Adım 4: `StoryDedicationLeaf`'te** `opening` varsa ithaf satırının üstünde göster: `MP.F.read(readSize.points)`, italik değil, `theme.foreground`; araya `MP.S.x4`. Önizlemeye açılışlı bir örnek ekle. VoiceOver birleşik okumaya devam eder.
- [ ] **Adım 5: Commit** — `Okuyucu: ithaf yaprağında "Bir varmış, bir yokmuş…" açılışı`

### Görev 2: Ritüel kapanışı

**Files:**
- Modify: `MagicPaper/StoryEngineBridge/StoryColophon.swift`
- Modify: `MagicPaper/Screens/StoryReader/StoryEndingLeaf.swift` (künyenin gösterildiği iki yer: satır ~237 gündüz, ~401 gece)
- Test: `MagicPaperTests/StoryColophonTests.swift`

**Interfaces:**
- Produces: `StoryColophon.ritualClosing(for story: Story) -> String?`

- [ ] **Adım 1: Testleri yaz**
  - `testRitualClosingNamesTheChild`: `Ela` → `"Gökten üç elma düştü: biri anlatana, biri dinleyene, biri de Ela'ya."`; `Can` → `"… biri de Can'a."`; `İrem` → `"… biri de İrem'e."`; `Ayşe Nur` → `"… biri de Ayşe Nur'a."`.
  - `testNoRitualClosingWhenTheTextAlreadyHasIt`: son sayfada "Gökten üç elma düşmüş" geçen masal → `nil`.
  - `testNoRitualClosingWithoutADedicationOrInEnglish`: ad boş → `nil`; `language: .english` → `nil`.
- [ ] **Adım 2: `ritualClosing(for:)`'ı yaz.** Yönelme hâli `TurkishGrammar.inflect(TurkishNoun(name, isProperNoun: true), into: .dative)` (`SeriesCopy.genitive` ile aynı yol). Herhangi bir sayfanın katlanmış metninde `"gokten uc elma"` geçiyorsa `nil`.
- [ ] **Adım 3: `StoryEndingLeaf`'te** iki sütunda da künyenin hemen üstüne kapanış satırı: künye ile aynı font (`MP.F.labelSM(.semibold)`), rengi gündüz `onSky.muted`, gece `theme.muted`, ortalı. Ayrı bir `closingLine` görünümü; künye ile aynı `hasDedication` koşulunun içinde.
- [ ] **Adım 4: Commit** — `Masal sonu: "Gökten üç elma düştü…" kapanışı`

### Görev 3: En çok okunan masalın kararı

**Files:**
- Modify: `MagicPaper/StoryEngineBridge/StoryUsageStore.swift`
- Create: `MagicPaperTests/MostReadStoryTests.swift`

**Interfaces:**
- Produces: `struct MostRead: Equatable { let storyID: UUID; let completions: Int }` (StoryUsageStore içinde) ve `func mostRead(among stories: [Story], for childID: UUID) -> MostRead?`; `static let mostReadThreshold = 3`.

- [ ] **Adım 1: Testleri yaz** (geçici klasör: `StoryUsageStore(subdirectory: "Usage-test-\(UUID())")`, `tearDown`'da `eraseAll()`; `ReadingEventTests` düzeni)
  - `testNothingBelowThreeReadings`: bir masal 2 kez tamamlanmış → `nil`.
  - `testTheMostCompletedStoryWins`: A 3, B 5 → B, `completions == 5`.
  - `testATieGoesToTheMostRecentlyRead`: A ve B 4'er; B'nin `lastReadAt`'i daha yeni → B.
  - `testASiblingsReadingsDoNotCount`: Ela'nın A'sı 1, Can'ın kimliğiyle A 5 kayıtlı → Ela için `nil`.
  - `testADeletedStoryIsNeverNamed`: kullanım dosyasında C 6, ama `stories` C'yi içermiyor; A 3 → A.
- [ ] **Adım 2: `mostRead(among:for:)`'ı yaz.** Yalnızca verilen `stories` içinde, `stats(for:)`'tan `completions`; eşik altı elenir; sıralama `completions` sonra `lastReadAt ?? createdAt`.
- [ ] **Adım 3: Commit** — `Okuma kaydı: en çok okunan masal kararı`

### Görev 4: Kitaplıkta "En çok okunan"

**Files:**
- Modify: `MagicPaper/Screens/Library/LibraryShelfModel.swift`
- Modify: `MagicPaper/Views/LibraryView.swift` (satır ~330, `build` çağrısı)
- Modify: `MagicPaper/Views/HomeView.swift` (satır ~366, `build` çağrısı; varsayılan değerle değişmeden kalabilir)
- Test: `MagicPaperTests/LibraryShelfModelTests.swift`

**Interfaces:**
- Consumes: `StoryUsageStore.mostRead(among:for:)` (Görev 3).
- Produces: `LibraryItem.isMostRead: Bool` (varsayılan `false`); `LibraryShelfModel.build(..., mostRead: UUID? = nil, ...)`.

- [ ] **Adım 1: Testleri yaz**
  - `testTheMostReadStorySaysSoUnderItsCover`: `mostRead` verilen masalın `meta`'sı `"En çok okunan · Dün"`; diğerleri yalnızca `"Dün"`.
  - `testMostReadIsAlsoSpokenToVoiceOver`: o kitabın `accessibilityStatus`'u "en çok okunan" içerir.
  - `testTheCoverBadgeIsUnchanged`: `isMostRead` olan bitmiş, favori masalda `badge == .favorite` kalır.
- [ ] **Adım 2: `LibraryItem`'a `isMostRead` ekle,** `meta` ve `accessibilityStatus`'u genişlet; `build` yeni parametreyi masallara uygular (klasiklere değil).
- [ ] **Adım 3: `LibraryView`'da** profil varsa `StoryUsageStore().mostRead(among: stories, for: profile.id)?.storyID` geç.
- [ ] **Adım 4: Commit** — `Kitaplık: en çok okunan masal kapağın altında anılır`

### Görev 5: "Büyükler için"de tek cümle

**Files:**
- Modify: `MagicPaper/Screens/Parent/ParentInsight.swift`
- Modify: `MagicPaper/Screens/Parent/ParentOverviewView.swift` (haftanın cümlesinin hemen altı, satır ~41)
- Test: `MagicPaperTests/KidCornerTabTests.swift` (var olan `ParentInsight` testlerinin yanı)

**Interfaces:**
- Consumes: `StoryUsageStore.MostRead` (Görev 3).
- Produces: `ParentInsight.mostReadSentence(title: String, completions: Int) -> String`.

- [ ] **Adım 1: Testi yaz** — `testMostReadSentence`: `("Böğürtlen Tutuyor", 4)` → `"En çok okunan masal: “Böğürtlen Tutuyor”, 4 kez."`
- [ ] **Adım 2: Fonksiyonu yaz.**
- [ ] **Adım 3: `ParentOverviewView`'da** seçili çocuğun `childStories`'i için `mostRead` varsa cümleyi `.mpText(.supporting)`, `MPColor.textSecondary` ile haftanın cümlesinin altında göster; yoksa hiçbir şey.
- [ ] **Adım 4: Commit** — `Büyükler için: en çok okunan masal cümlesi`

### Görev 6: Doğrulama, günlük ve PR

- [ ] **Adım 1:** `bash Scripts/design_law_check.sh` → çıktı temiz.
- [ ] **Adım 2:** Günlük kaydı: `design-handoff/reference/DEMO_CHANGELOG.md` en üstüne `### 2026-12-XX · claude/project-thread-64nie6@<commit> · Ritüel kapıları ve en çok okunan masal` (ne değişti, ne bilerek değişmedi: motor metni; test sonucu dürüstçe). Commit.
- [ ] **Adım 3:** Dalı gönder, `main`'e PR aç. iOS derleme ve test işi (`.github/workflows/ios-build.yml`) tüm `MagicPaperTests`'i koşar; beklenen: yeni testler dahil hepsi geçer. Mac'te tek seferlik eşdeğeri:
  `xcodebuild test -project MagicPaper.xcodeproj -scheme MagicPaper -destination "id=$(bash Scripts/ci_snapshot_device.sh)" -only-testing:MagicPaperTests/StoryColophonTests -only-testing:MagicPaperTests/MostReadStoryTests -only-testing:MagicPaperTests/LibraryShelfModelTests -only-testing:MagicPaperTests/KidCornerTabTests CODE_SIGNING_REQUIRED=NO`
- [ ] **Adım 4:** Görsel kontrol (simülatör ya da Batuhan'ın telefonu): ithaf yaprağı ve gece/gündüz masal sonu, en büyük Dynamic Type'ta kesilme yok. Bu adım yapılmadıysa PR açıklamasında öyle yazılır.

---

## Bu planın dışında kalanlar (rapordaki diğer hamleler)

| Hamle | Neden bu planda değil | Kim |
| --- | --- | --- |
| 8-10 ebeveynle derin görüşme | Kod değil; 7 soru raporda hazır | Batuhan görüşür, Claude sentezler |
| "Kahramanı o. Anlatıcısı sen." ve mağaza ürün sayfası testi | Ekran görüntüleri ChatGPT'de çizilir; test App Store Connect'te açılır | Claude prompt paketi, Batuhan ASC |
| Onboarding'de "Bu masalları kim anlatacak?" | Batuhan onboarding'i kendisi yeniden yapıyor | Batuhan |
| "Bu akşam kısa olsun" | Motor sayfa sayısını blueprint'ten alıyor; ayrı tasarım ister | Ayrı beyin fırtınası |
| Güvenli gölge içerik kuralı | Masal metni ve çocuk güvenliği kararı | İçerik işi, Batuhan onayıyla |
| "Bu akşam hangisi?" | Görüşmelerden sonra | Sonra |
| Masal köşesi kampanyası, öğretmenler, masal gecesi | Pazarlama, kod değil | Batuhan, Claude içerik taslağı |
</content>
</invoke>
