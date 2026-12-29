<!-- Codex kuralları. Kaynak: ../CLAUDE.md (17 Kasım 2026'da aktarıldı). Yollar bu repo köküne göre. -->

> **Codex için not:** Uzmanlık ajanları `.codex/agents/*.toml` içinde (eski adı `.claude/agents/`).
> Geçmiş kararlar, fazların kaldığı yer ve bilinen tuzaklar: `docs/PROJE_HAFIZASI.md`. Bir alana dokunmadan önce ilgili bölümü oku.
> Testler ve simülatör yalnızca plan bitince bir kez çalıştırılır; ara adımlarda kodu okuyarak ilerle.

# MagicPaper

## Product Identity

MagicPaper is a premium personalized children's storybook platform.

It is not a generic AI story generator.

The core product idea is:

> Every child can have a story world that belongs to them.

The child should become a recurring character across stories.

The product should feel like a premium children's publishing experience first and an AI product second.

---

## Product Pillars

1. Child personalization
2. Story quality
3. Character consistency
4. Beautiful illustration
5. Storybook reading
6. Parent simplicity
7. Family memories
8. Privacy and safety
9. Low operating cost

---

## Current product decisions (3 Ekim 2026'dan beri; son güncelleme 11 Aralık 2026)

Active roadmap: `docs/MagicPaper_Faz_Plani_Ekim.md` (continues `MagicPaper_Faz_Plani.md` from Faz 9).
Where an older doc disagrees with that plan, the plan wins.

- Text stories: on-device offline engine only. No LLM for text stories.
- Modes: Uyku öncesi (`bedtime`), Yeni şeyler öğrenelim (`learning`), Maceraya çıkalım (`adventure`); "Bana sürpriz yap" is a selection strategy, not a mode.
- Masal oluşturma her yaşta ve ebeveyn alanında “Kim gelsin?” ile başlar (26 Kasım; her yaşa 23 Aralık 2026, Batuhan). Ardından mod seçilir; ana sayfadaki tür kartından gelindiyse mod sorulmaz. Konu yalnızca işe yaradığında sorulur (karar: 24 Aralık 2026, Batuhan; 9 Aralık kararının yerine): seçilen arkadaşın bu türde kendi kitapları varsa (5-6 yaş) sorulmaz, öbür durumlarda en az iki konu yazılabiliyorsa sorulur; uyku öncesinde konu yok. Son seçime dokununca masal yazılır. Çocuğun etkin özel günleri konu adımında karodur. 5-6 yaş dışında arkadaşlar asıl motordan gelir: uyku öncesinde yalnızca Kestane ve Yıldız. Eski sıra (mod, konu, arkadaş) yalnızca beşliden kimse yazılamıyorsa kalır.
- Masal ailem "Kim gelsin?"te (karar: 11 Aralık 2026, Batuhan): beşlinin yanında, Sürpriz'den önce (yalnızca en az bir modun taşıyabildiği ilişkide ve abonelikte açık olanlar; iki kişilik sınır 23 Aralık 2026'da kalktı). Her kişi kendi kuklasıyla durur (`FamilyDoll`: kardeş, arkadaş, yedi hayvan, hayali arkadaş), kendi hareketini yapar. Kişiye dokununca onu taşıyabilen modlar, varsa konu sorulur; arkadaş yeniden sorulmaz.
- Okuma bilgisini paylaşma (`shareUsageData`) varsayılan açık (karar: 11 Aralık 2026, Batuhan; 10 Aralık'taki "kapalı" önerisinin yerine). Ebeveyn onay ekranı bunu söyler; ebeveyn orada ya da Gizlilik ve veri'de kapatır.
- Koyu mod şimdilik olduğu gibi kalır (karar: 11 Aralık 2026, Batuhan); yeni ekran yine koyu modda bozulmamalı.
- Age bands: 3-4 / 5-6 / 7-8 / 9-10 (`AgeBandResolver`).
- Series: a liked story (not a surprise one) can be continued; 5 episodes, one unlocks per day, one active series per child.
- Parent account: Google + Apple sign-in, required in onboarding.
- Action color #6A47B8. Fonts: Baloo 2 + Nunito.
- Mascot: raccoon "Ragi".
- Masal sonu ve profil resmi (karar: 24 Kasım 2026, Batuhan; İrem'in 21-24 Kasım tasarımlarının aktarımı): masal sonunda tek eylem "Ana sayfaya dön"; "Bir masal daha" yok, çocuğa okuma süresi gösterilmez, ana sayfanın akşam kartı okunduktan sonra yeni masal önermez (masal bitirmek bir olay). Profil resmi masal arkadaşlarının yüzlerinden (Tarçın, Kestane); Ragi maskottur, profil resmi olmaz. Resim "Profilini düzenle" tam sayfasında seçilir (`ProfileAvatarPage`; karar: 26 Aralık 2026, Batuhan), ebeveyn ad, renk ve yaşı `ProfileEditView`'da değiştirir.

---

## Engineering Principles

### 1. Inspect before changing

Never assume an architecture exists.

Before modifying a subsystem:

- inspect existing implementation
- identify dependencies
- identify persistence
- identify consumers
- identify tests
- identify shared files

Reuse existing systems when possible.

---

### 2. Do not rewrite working systems

Prefer incremental refactoring.

Never perform a large rewrite simply because a different architecture looks cleaner.

---

### 3. Domain logic must not live inside SwiftUI views

Views should render state and handle user interaction.

Business logic belongs in appropriate services/models/view models.

---

### 4. Story content must not be hard-coded inside views

Story content belongs in the Story Engine / Content Library.

---

### 5. Character identity is canonical

The Child Profile and Character Bible are the source of truth for the child's visual identity.

Do not independently redefine the child's appearance on every story page.

---

### 6. Low-cost first

MagicPaper should not require expensive remote AI generation for every basic text story.

Prefer:

- deterministic generation
- local templates
- cached content
- on-device processing

when they provide sufficient quality.

Remote AI should be used where it creates meaningful value.

---

### 7. Calm UX

MagicPaper may use lightweight reading continuity mechanisms such as `MPStreak`,
provided they reinforce reading rituals rather than compulsive engagement or
competitive gamification.

Continuity should mean reading continuity and family storytelling ritual — not
app engagement. A day counts because a family actually read a story together.

Calm milestone badges (rozet) are allowed (karar: 3 Ekim 2026). Rules:

- earned only by reading (e.g. "İlk masal", "7 uyku masalı", "10 masal"), never by time spent in the app
- never lost, never expire, no countdowns, no "almost there" pressure
- no comparison with other children or families
- shown at the end of a story and in Profil (eski adı Benim köşem); never announced by push notification
- Profil shows all badges, unearned ones locked, with an "3 / 8" count (karar: 13 Ekim 2026); no progress bars or "2 masal kaldı" copy
- Rozet planı (karar: 15 Kasım 2026, Batuhan; `docs/ROZET_PLANI.md`): 69 rozet, 12 aile, kademeli katlar ve 4 gizli rozet; Rozetlerim sonunda "Masal anıları" (rekor değil). Okuma günü rozeti toplam farklı günü sayar, ardışık günü değil. Kilitli rozete dokununca yalnızca eylem cümlesi ("Bir macera masalı okuyunca açılır"), sayı yok. Gündüz masal sonunda tam ekran rozet anı (okuyucunun içinde sahne, yeni modal değil); gece sessiz tek satır. Rozet yıldız vermez
- Tepe dünyası (karar: 25 Aralık 2026, Batuhan; `docs/ROZET_PLANI.md` 9): 89 rozet, 15 yer, 7 gizli rozet. Her aile beş tepeden birinde büyüyen bir yerdir. Özel gün rozetleri (doğum günü, okulun ilk günü, yeni kardeş, ilk düşen diş) kazanılana kadar hiç görünmez. Rozetler kodla çizilir (`BadgeMedal`), PNG yok

Stars (yıldız, karar: 13 Ekim 2026; sabah kuralı 15 Kasım 2026): one per finished story, and one morning star only on a day a story is finished (earlier passive mornings are kept, the score never drops). Spending (karar: 8 ve 11 Kasım 2026, Batuhan; `docs/VIZYON_PLANI.md` Faz 9): a calm collection, not a reward economy:

- stars are earned only by reading; a re-read gives no star; never sold for money, never linked to a plan
- stars buy optional, permanent decorations only (today: Kitaplık colours, `MPDecor`: the hard bottom edge of the covers; the shelf itself was removed on 13 Kasım 2026); nothing bought is ever lost or expires; no countdowns, no limited-time items, no random packs: every item shows its price
- the story's sticker is never bought: it enters the album when the story is finished (`MPStickerAlbum`)
- no shop on the story ending, no "N stars left" copy, no notification; Ragi never guilt-trips
- the parent sees earned/spent in the child's profile page and can turn spending off or halve prices (Güvenlik)
- Yıldız puanı (karar: 15 Kasım 2026, Batuhan; `docs/ROZET_PLANI.md` 5b): ömür boyu kazanılan yıldız çocuğun toplam puanıdır; harcama puanı düşürmez (harcanan yalnızca "cepteki yıldız"dan gider). Puan arttıkça profil 12 Yıldız katı alır (Kıvılcım → Masal göğü). Puan ve kat asla düşmez, kardeşler arasında yan yana gösterilmez, sıralanmaz, parayla alınmaz. Aşağıdaki "points" yasağının yalnızca yıldız için istisnası
- the child's hero (`HeroLook`, `HeroAvatarView`, karar: 12 Kasım 2026): Duolingo-style flat bust, no outlines, child or animal friend (kedi, ayı, tavşan, tilki, panda); identity parts (kind, skin, fur, hair, face) are free and saved without a parent gate (karar: 14 Kasım 2026, Batuhan); cosmetics (hats, outfits, sunglasses) belong to the child, some cost stars; hijab and glasses are always free. Ragi's own outfits are illustrator work

Do not introduce:

- points
- leaderboards
- competitive rankings
- reward economies
- artificial engagement loops
- social pressure
- excessive notifications
- aggressive push notifications
- unnecessary dashboards

Continuity copy should sound like:

- "3 gün üst üste birlikte okudunuz."
- "Bu hafta 4 hikâye tamamlandı."
- "Okuma yolculuğunuz devam ediyor."
- "Yarın yeni bir hikâyeye devam edebilirsiniz."

Never like:

- "Don't break your streak!"
- "Come back now!"
- "You're about to lose your streak!"
- "Only 2 hours left!"

MagicPaper should feel calm, magical and intimate.

---

### 8. Parent-first UX

The parent is the primary customer.

The child is the beneficiary.

The parent should never be asked for information that MagicPaper already knows.

---

### 9. Premium children's publishing aesthetic

Avoid:

- generic SaaS UI
- cheap sticker aesthetics
- neon
- excessive gradients
- glossy 3D
- random AI illustration styles
- excessive animation

The visual language should feel:

- warm
- editorial
- handcrafted
- poetic
- timeless
- premium

#### Design law

The adjectives above are the intent; the rules below are the law. Tokens have
one source: `MagicPaper/DesignSystem/MPTheme.swift`. Kod düzeni: `docs/ARCHITECTURE.md`. Inventory and
history: `docs/MagicPaper_Design_System.md`.

**Tipografi**
- İki aile, rolleri sabit: **Baloo 2** yalnızca başlık ve kapak (`MP.F.display*`), **Nunito** geri kalan her şey (`MP.F.body*`, `label*`, `caption`, `read`).
- Baloo 2 dosyası satır kutusu düzeltilmiş Latin kopyasıdır: `Baloo2-Latin-Variable.ttf` (`Tools/make_baloo_latin.py`). Roller sekiz (`MPTextStyle`), tablo `docs/MARKA.md`'de: `cover` 34, `page` 28, `section` 21 (Baloo 2); `cardTitle` 17 bold, `body` 17 regular, `supporting` 15, `footnote` 13, `button` 17 bold (Nunito) (karar: 7 Kasım 2026).
- Font yalnızca `MP.F`'ten. Satır içi `.custom(...)` yok, `.custom(_:fixedSize:)` hiç yok (Dynamic Type'ı öldürür).
- `.system(...)` yalnızca `MP.F.glyph(_:)` ile, boyut `MP.G`'den.
- Ölçekte olmayan boyut açılmaz. Hiyerarşi önce boşlukla, sonra boyutla, en son ağırlıkla kurulur.
- Masal metni yalnızca `MP.F.read(ReadSize.points)` + `lineSpacing = points × ReadSpacing.factor` (Normal 0.72, Rahat 0.9, Geniş 1.1; karar: 21 Ekim 2026). "Kolay okuma" yalnızca harf arasını açar, font Nunito kalır. Metindeki ses kelimeleri ("pıt pıt") yalnızca `MP.F.sound(points)`; çocuğun adı vurgu renginde ve kalın.

**Renk**
- `Color(hex:)` yalnızca `MP.Palette` içinde. Tek istisna: `MagicPaperCoverColor` (kapak sanatının paleti).
- Bileşenler `MP.C` okur; `MP.Palette`'i yalnızca `World`, `ReadTheme`, `C.avatarAccents` okur.
- Saf siyah ve soğuk gri yok: `.black.opacity(...)` yerine `MP.Palette.murekkep900.opacity(...)` ya da bir `MP.C` token'ı.
- `sepya` yalnızca okuyucu kâğıdında. Dünya aksanları arayüzde tek başına kullanılmaz.

**Boşluk ve biçim**
- Boşluk yalnızca `MP.S`; `.padding(12)` gibi çıplak sayı yok. Ekran kenarı `MP.S.screenGutter`, dokunma alanı ≥ `MP.S.tapMin` (48).
- Okul öncesi ölçüleri (karar: 11 Kasım 2026, `docs/VIZYON_PLANI.md`; Sesame 2012, NN/g): çocuk ekranının tek birincil öğesi `MPSize.minTouchHero` 64 (`MPButton(size: .hero)`); çocuk akışında seçim çipi `chipHeightKid` 44, seçenek satırı `choiceRowKid` 72; alt kenarda aktif hedef yok. Sayfa düzenlerinde kıvrım ~700 pt: başlık + kahraman alan + ikinci bölümün ilk satırı görünür.
- Ebeveyn kapısı tek yerden: `app.router.requestGate(then:)` (karar: 11 Kasım 2026); ekran kendi `ParentalGateView` kapağını tutmaz. Kapı (karar: 23 Aralık 2026, Batuhan): tepedeki yuvarlak kapı, Face ID ya da Touch ID, yoksa dört rakamlı büyük şifresi (`ParentDoorGate`, kurallar `ParentGateState`). Telefonun kendi parolası kapıyı açmaz, yalnızca unutulan şifreyi yeniletir. Üç yanlışta 30 saniye beklenir; ilk kurulum çarpma sorusuyla, unutulan şifre hesaba yeniden girişle, hesap yoksa telefonun kilidiyle.
- Köşe yarıçapı `MP.R`, önce semantik olan (`card`, `button`, `sheet`, `input`).

**Derinlik**
- Sistemin imzası sert alt kenar: `mpEdge`. Kart derinliği gölgeden gelmez. Dokunulan kart ve birincil düğme kenar taşır.
- Düğme yalnızca `MPButton` ve `MPCircleButton` (karar: 7 Kasım 2026): `primary` 56 pt, ekranda bir tane, basınca yüzü kenarın üstüne iner (`MPPressStyle.onEdge`); `secondary` lavanta 52; `ghost` 48; `danger` yalnızca ebeveyn alanı; `outline` yalnızca giriş sağlayıcısı. Devre dışı düz gri ve kenarsız, saydamlık yok.
- Gölge yalnızca `mpShadow(MP.Sh.*)`; çıplak `.shadow(...)` yok.
- Gradient arayüz yüzeyinde ve butonda yok. Yalnızca malzeme taklidinde: kâğıt gölgelemesi, sayfa kıvrımı, kapak sanatı, parlaklık maskesi — ve illüstrasyon üstü metnin karartması (`MP.Scrim`, yalnızca `MPArtHero`; metin `MP.C.textOnArt*`). Gündüz masal sonunun mor gradienti kalktı (23 Aralık 2026); orada gök düz tek renktir. Gök her sayfada düz tek renktir: ana sayfada `MP.C.Meadow`, menü sayfalarında ve sekmelerde `MP.C.Pages`, koyu yazıyla (karar: 26 Kasım 2026, Batuhan: mor gök gradienti kötü duruyordu).
- **Kitap sayfası** (karar: 2 Aralık 2026, Batuhan; `docs/superpowers/specs/2026-12-02-kitap-sayfasi-kimlik-design.md`): arayüz bir resimli kitabın sayfasıdır. Tam genişlikte sahne ana sayfa başlığında (`HomeMeadow`, kodla çizilir), menü sayfalarının ve sekmelerin tepesinde (`HillPaperPage`, aşağıda) ve okuyucudadır; altında sayfanın kâğıdı yuvarlak omuzlarla sahnenin üstüne biner (`MPPaperLip`), sahne beyaza ya da kreme degrade ile erimez. Başka her çizim (kapak, Originals, klasik, mod resmi, arkadaş portresi) bir levhadır: `MPBookCover` ya da `mpKidSurface` sert kenarlı çerçevede, düz durur, eğilmez. Ragi okuru gezdiren rehberdir; beşli masalların içindedir, tek istisna ana sayfa manzarası (3 Aralık 2026, Batuhan; aşağıda). Sahne Masal Çayırı'ndaki Buluşma Ağacı'dır ve saate göre dört ışığı vardır (`HomeScenePhase`: sabah 06–10, gündüz 10–17, akşam 17–20, gece 20–06; uyku saati her zaman gece).
- **İlk açılış istisnası** (karar: 23 Aralık 2026, Batuhan; 12 Aralık'taki tanıtım sayfalarının yerine): ilk açılış tek bir dünyadır (`OnboardingView`, parçalar `DesignSystem/World`). Sayfa yok: büyük bir daire olan tepe tekerlek gibi döner (`MP.M.Hill.roll`), her soru düz tek bir renk (`MP.C.World`, `MP.C.intro*`). Beş şekil: tepe, çocuğun kitabı, kabarık düğme (`MPButton(chunky:)`), konuşma balonu, yıldız. Ragi sorar, arkadaş sorusunda kitabı alıp sahneden çıkar; beşli ile aynı karede durmaz. Arkadaş yalnız o yaşa yazılabiliyorsa sorulur. Giriş ve ebeveyn onayı sakindir: Ragi, ses ve kutlama yok. Hatırlatma aynı tepede gecedir. Bu şekiller, ikinci spring ve sıçrayışlar yalnızca burada ve masal yazma akışında; uygulamanın geri kalanında yukarıdaki kurallar geçerli. "Masal yazılıyor" ekranı moda göre tek doygun zemin ve dev başlık taşır, sahnesi tepe dünyasıdır (aşağıda). Bu ekranda dokunulacak hiçbir şey yok (karar: 17 Aralık 2026, Batuhan): atlama, X, "Masalı oku" ve "Sonra oku" yok; ritüel sonuna kadar oynar, kapak görünür ve masal kendiliğinden açılır (ilk masalda da).
- **Tepe dünyası istisnası** (karar: 23 Aralık 2026, Batuhan): her yaşın masal oluşturma adımları ve herkesin "Masal yazılıyor" ekranı tek dünyada geçer (`DesignSystem/World`, `Screens/StoryCreation/World`). Sayfa değişmez, tepe döner; gök seçilen arkadaşın ya da türün doygun rengidir (`MP.C.World`, `MP.C.Creation`), kitap ve çıkartma hafif eğik durabilir, kart rengi seçilince mora döner. Yalnızca var olan çizimler ve basit şekiller. Ragi bu ekranlarda çizilmez (beşliyle aynı kareye girmez), yalnızca okul öncesinde soruyu sesiyle sorar; büyükte hoparlöre dokununca. Sürpriz bir pakettir; kimin geldiği masal hazır olunca belli olur. Yazılırken dokunulacak bir şey yok.
- **Masal sonu tepe dünyasındadır** (karar: 23 Aralık 2026, Batuhan; `Screens/StoryReader/Ending`, kurallar `docs/HAREKET_SETI.md`): son sayfa çevrilmez, kitaba çekilir; sahnenin kahramanı masalın kaydındaki arkadaş, o yoksa Ragi'dir (ikisi aynı karede durmaz). Kitap kapanır, en çok bir büyük an, kazanılanlar, Kitaplık'a uçuş. Uyku vaktinde sessizdir. Okuma vakti doldu aynı dünyadadır.
- **Her masalın sonunda o masala bağlı tek bir oyun var** (karar: 25 Aralık 2026, Batuhan; `Screens/StoryReader/Ending/Games`, tasarım `docs/superpowers/specs/2026-12-25-masal-oyunlari-design.md`): gündüz "Sıra sende" kartı (Yol işareti, Damla, kalan bütün masallarda Kâğıt sahne), uyku vaktinde "Yorganı ört". İsteğe bağlıdır; "Ana sayfaya dön" ve "İyi geceler" onu beklemez. Puan, süre sayacı, yanlış sesi, yıldız, rozet, ikinci oyun önerisi ve veri toplama yok. Her sürüklemenin dokunma karşılığı var, dokunma alanı en az `MPSize.minTouchHero`. Gecede ses ve titreşim yok. Oyun süresi günlük sınırdan düşer, okuma sayılmaz (`MPPlayTime`). Kapatma: Büyükler için, "Masal oyunları".
- **Tam sayfa resimli masal** (karar: 27 Aralık 2026, Batuhan; `Content/Originals/README.md`): resimli kitapta resim bütün sayfayı kaplar, kısa yazı onun boş bıraktığı yerdedir ve resme basılmaz. Tepe çizilmez, yerine sayfa noktaları gelir (`ReaderPageDots`). Kitabın ortasında satın alma ekranı çıkmaz.
- **Saat çubuğunun arkası** (karar: 25 Aralık 2026, Batuhan: "yukarıda beyaz oluyor"): düz beyaz şerit yok. Kaydırınca içerik orada yalnızca bulanıklaşır (`MPStatusBarBackdrop`); sahneyle ya da gökle başlayan sayfada sahne saatin altından çıkana kadar hiçbir şey çizilmez (`mpTracksScene`). Aşağı çekince sahne yukarı uzar (`mpSkyAbove`, `mpMirrorAbove`), beyaz boşluk açılmaz.
- **Ana sayfa** (karar: 26 Aralık 2026, Batuhan, oynanabilir taslak üzerinden; `Screens/Home`): tepe dünyası yalnızca başlıktadır (`HomeMeadow`). Ortada bu akşamın kitabı ve sayfanın tek birincil düğmesi (kabarık), solda Ragi, sağda günün konuğu: o çocuğa yazılabilen arkadaşlardan biri, her gün değişir, "Kim gelsin?" sorusunu atlatır. Ragi ile beşliden biri yalnızca burada aynı karededir. Altı düz ve sadedir, en çok üç bölüm: "Yeni bir masal yaz", "Devam et" (yarım kitap ve seri, en çok iki satır), "Bir masal seç" (tek raf). Bölümlere renkli tepe, dönen raf ya da ikinci sahne eklenmez (Batuhan: "aşağılar çok karışık"); yıldız, gün ve okuma yolculuğu Profil'dedir.
- **Menü sayfaları ve sekmeler tepe dünyasındadır** (karar: 26 Aralık 2026, Batuhan, oynanabilir taslak üzerinden): Okuma yolculuğum, Çıkartma albümüm, Masal haritam, Yeni kelimelerim, Masal ailem, Kitaplık, Masallar ve Profil. Çatı `HillPaperPage`, ortak parçalar `HillPageParts.swift`. Sayfa başına tek tepe ve sayfanın işini gösteren tek sahne: ev sokağı, albüm, tabelalı yol, kelime ağacı, aile kuklaları, Ragi ile son kitap, öne çıkan kitaplar, şövale ile kapı. Altındaki bölümler düzdür: renkli tepe ya da ikinci sahne eklenmez. Uyku saatinde bütün sayfa geceye döner (`mpKidNight`, bileşenler `\.pageInk`'i okur); gece ses ve titreşim yok. Sahnedeki yazı küçük kalır, aynı bilgi altında tam boyda durur. Boş hâl sahnenin kendisidir (soluk evler, boş yuvalar, tomurcuklar) ve altında bir söz ile tek düğme vardır (`HillWords`).
- **Masallar'ın içi de tepe dünyasındadır** (karar: 29 Aralık 2026, Batuhan, oynanabilir taslak üzerinden; `Screens/Gunluk/Hill`): raf, masal sayfası, seri ve arama `HillPaperPage` çatısındadır. Her rafın bir işareti (`ShelfMark`: kale, yel değirmeni, kaplumbağa, uyuyan ay...) ve kendi göğü (`MP.C.Shelves`) vardır; aynı işaret rafın kartında, rafın tepesinde ve masalın sayfasında durur, yeni raf yeni işaretle gelir. Yukarıdaki "bölümler düzdür" kuralının tek istisnası Masallar'daki raf kartlarıdır (`ShelfHillCard`): küçük tepe, işaret, üç kitap. Kapağa dokununca kitap açılan sayfanın tepesine uçar (`BookFlights`); Hareketi Azalt'ta sayfa olağan geçişle açılır.
- **Kitaplık renklerim tepe dünyasındadır** (karar: 25 Aralık 2026, Batuhan): çatı `HillPaperPage`, ekranın Ragi'si tepede. Satın alma düğmesi kitapların hemen altında; sayfanın altına sabit beyaz çubuk konmaz.
- Cam (Liquid Glass) yalnızca içeriğin üstünde yüzen gezinme kontrollerinde: alt sekme çubuğu ve okuyucunun yüzen kontrolleri: kapat, favori/ayarlar kapsülü, alt çubuk ve sayfa kaydırıcısı (karar: 21 Ekim 2026). Yalnızca sistemin `glassEffect`'i, ayarı `MP.Glass`'tan (gece kâğıdının üstünde `barAtNight`: cam koyuya dönüp sekme adlarını örtmesin, 29 Aralık 2026); elle yapılmış cam taklidi yok. Çocuk alanının alt çubuğu bütün sürümlerde kendi çubuğumuz (`KidTabBar`; karar: 13 Kasım 2026, Batuhan, 9 Aralık 2026'de yeniden; 22 Ekim'deki "iOS 26'da sistemin `TabView`'ı" kararının yerine): dört sekme cam kapsülde, "Masal yaz" yanında ayrı, marka renginde sert kenarlı dairede (cam değil), seçilmez, masal yazmayı açar; sürükleyerek seçme bizde, lavanta seçim yastığı parmağı izleyerek kayar, dokununca yolda uzar. Kart, sayfa, sheet ve içerik butonu cam olmaz. iOS 26 öncesi yedek `.ultraThinMaterial` + `MP.C.edgeGlass`; Saydamlığı Azalt açıkken opak `MP.C.surfaceCard`. Üst başlıklar henüz bu kurala dahil değil.

**Hareket**
- **Hareket seti** (karar: 23 Aralık 2026, Batuhan; `docs/HAREKET_SETI.md`): uygulamanın hareketi tek dilden gelir: hazırlık, vuruş, kısa donma, takip. Hangi ekrana hangi hareketin gideceği o belgenin haritasındadır; yeni ekran haritaya satır ekler. Sakin kalan yerler: okunan sayfa, gece ve uyku, paywall, giriş, onay, silme ve hata. Ebeveyn odası ve kapısı 23 Aralık 2026'dan beri tepe dünyasındadır; orada Ragi ve arkadaşlar yoktur. Uyku saati sayfasında ay sürüklenirken her çeyrek saatte bir seçim titreşimi olur (tek istisna).
- Süre ve eğri yalnızca `MP.M` (`press`, `easeOut`, `base`, `slow`, `page`; kutlamalar `RagiBeat` ve `SealBeat`, küçük anlar `StampBeat`, `HopBeat`, `StretchBeat`, `SpinBeat`, `DressBeat`, `ArrivalBeat`; masal oluşturma `CreateLeapBeat`, `CreationBeat`, `WritingBeat`, `StoryReadyBeat`; büyük anlar `StickBeat`, `PinBeat`, `CoverOpenBeat`; masal sonu `Ending*Beat`). Spring iki tane: `MP.M.spring` (yerleşim, seçim) ve `MP.M.jelly` (bırakılan düğme, yerine konan ödül, Ragi'nin gelişi). `MP.M.pop` ve `MP.M.Hill` yayları yalnızca ilk açılışta, tepe dünyasında (masal sonu ve ana sayfa çayırı dahil) ve Masal yazılıyor'da.
- Günlük kutlama en çok 2,5 sn, nadir büyük an en çok 3,5 sn; dokununca sona atlar (Masal hazır 4,3 sn: ilk sayfaya geçiştir, dokunulmaz; masal sonu sahneleri 4,7 sn'ye kadar, dokununca atlanır). Ekran başına aynı anda tek kahraman hareket. Aynı an iki kez kutlanmaz.
- Her animasyon Reduce Motion'dan geçer (`MP.M.gated(...)` ya da `accessibilityReduceMotion`) ve kapalıyken anlamı koruyan bir alternatifi olur (çapraz geçiş), boşluk değil.
- Birden çok parçası aynı saate bağlı an `MPClock` ile, hesabı saf fonksiyonda (`MPScenes.swift`, `MPBigMotion.swift`); masal sonunun sahneleri `EndingShow` ve `EndingMotion` ile.
- Küçük anlar `mpPose`/`mpStamp`/`mpArrival` ile oynar (`MPMoment.swift`): dinlenme duruşuyla başlar ve biter. Ekrana sırayla geliş açılış başına bir kezdir (`once`). Dokunuşu adımı geçen karo `MPStampButton`.
- Basma davranışı yalnızca `MPPressStyle`. Sürüklerken hiçbir şey zıplamaz, parlamaz, titremez.

**Dokunsallık**
- Titreşim yalnızca `MPHaptics` üzerinden (kullanıcı ayarına bağlı); doğrudan `UIFeedbackGenerator` ya da `.sensoryFeedback` yok.
- Tamamlanan eylem başına en fazla bir titreşim; sürükleme sırasında hiç.

**Erişilebilirlik** (her yeni ya da değişen ekran)
- Her etkileşimli öğenin Türkçe `accessibilityLabel`'ı var; süs öğeleri `accessibilityHidden(true)`.
- En büyük Dynamic Type boyutunda kesilme ve yatay taşma yok.
- Bilgi yalnızca renkle verilmez.
- Gövde metni beş okuma kâğıdında da (`Gündüz`, `Krem`, `Sepya`, `Akşam`, `Gece`) kâğıda karşı ≥ 4.5:1 kontrast.

**Üst başlık** (karar: 22 Ekim 2026)
- Ebeveyn alanında yalnızca `MPParentHeader`. Kök sayfa tek: "Büyükler için" (`ParentOverviewView`, eski Özet) `MPParentHeader(title:subtitle:)`: büyük başlık, altında hep aynı yerde "Ayarlar" ve "Çocuk modu" (karar: 24 Aralık 2026, Batuhan). Kök sayfa yalnızca haftayı gösterir; her ayar tek bir listeden, Ayarlar'dan bulunur (`SettingsView`): Akşam, Okuma, Ses ve titreşim, Yıldız ve süsler, Abonelik, Giriş ve hesap, Yardım. Satırın alt yazısı bugünkü değeri söyler; yeni ayar bir konunun sayfasına girer, kök sayfaya satır eklenmez. Anahtarlı satırın tamamı dokunulur (`MPSwitchRow`). Alt sayfa `MPParentHeader(title:subtitle:onBack:)`: "Geri" + küçük başlık; "Çocuk modu" alt sayfada görünmez. Sayfanın çatısı `ParentWorldPage` (karar: 23 Aralık 2026, Batuhan): üstte gök ve tepe, tepede sayfanın işini gösteren tek şekil, ayarlar kâğıtta; yeni alt ayar sayfası da bununla açılır. Satın alma, silme, onay ve hata ekranları kullanmaz.
- Çocuk alanının alt sayfalarında `MPTopBar`, tepe sayfalarında onu saran `HillPageHeader`. Çocuk kök sekmelerinde yalnızca `MPKidTabHeader` (karar: 7 Kasım 2026): başlık solda, sayfanın üst boşluğu `MPSpacing.lg`. Ana sayfa'nın selamı (`eyebrow`) ile Masallar'ın (eski adı Günlük, kodda `GunlukView`; karar: 7 Kasım 2026) vitrini ve araması (`accessory`) istisna değil.
- Alt çubuk (karar: 7 Kasım 2026, Batuhan; ad: 13 Kasım 2026): Ana sayfa · Masallar · Kitaplık · Profil + "Masal yaz". Profil (eski adları Odam ve Benim köşem, kodda `KidCornerView`) sekme çünkü profil değiştirme sık yapılır: "Kim okuyor?" sayfanın en üstünde, tek dokunuş. Sekme başlıklarında avatar yok. Masal ve seri sayfaları `HillPageHeader` kullanır.
- Sayfa açılışı (karar: 7 Kasım 2026, `design-handoff/docs/SCREENS.md`): bir seviye derin sayfa push, alt çubuk görünür, çıkış "Geri" ve kenardan kaydırma (`MPKidRoute`, `MPParentRoute`). Kısa iş yalnızca sistem sheet'i (`mpSheet`; içerik düzeni `MPSheet`), kendi çizdiğimiz katman yok. Çok adımlı ya da sürükleyici akış (okuyucu, masal yazma, uyku, ilk açılış, kapı, paywall) `fullScreenCover`, çıkış X. "Geri" yalnızca push'ta.
- Bir modal açıkken başka modal açılmaz (karar: 7 Kasım 2026). İstisna: ebeveyn kapısı ve sistemin paylaşım penceresi. Sheet kapandıktan sonra modal açılacaksa `app.closeSheet(then:)`.
- Ebeveyn odası (karar: 7 Kasım 2026, 23 Ekim'deki kilit kararının yerine; `docs/SAYFA_MIMARISI.md`): uygulama çocuğundur, ebeveyn alanı üstüne açılan bir odadır. Tek giriş Profil sekmesinin tepesindeki adı yazılı "Büyükler için" kapısıdır (`ProfileHillScene`; karar: 26 Aralık 2026, Batuhan; 14 Kasım'daki satırın yerine); en büyük yazılarda aynı giriş altta satır olarak da durur; çocuk sekmelerinin başlığında kilit yok, gizli hareket yok. Odaya giriş ve kapı isteyen bütün işler aynı kapıdan geçer (karar: 23 Aralık 2026, basılı tutmanın yerine): silme, paylaşma, dışa aktarma, giriş, profil ekleme, satın alma, Masal ailem'e ekleme/düzenleme (ad yazılır). Kahraman ve kitap karakterinin görünüşü kapısız. Oda tek sayfa, sekme çubuğu yok; sağda yazılı "Çocuk modu" odayı kapatır ve çocuk bıraktığı yerde olur. Masal onayı yok (karar: 14 Kasım 2026): yazılan masal doğrudan kitaplığa girer. Simgeli mod anahtarı yok.
- Geri her yerde `MPCircleButton("chevron.left")` + "Geri"; başlık metni `isHeader` trait'i taşır.
- Başlık kendi kenar boşluğunu eklemez: yatay boşluk `screenGutter`, üst boşluk sayfanın. Ekran kendi başlık satırını yazmaz, negatif boşlukla başlığı kaydırmaz.

**Bölüm başlığı ve boş durum** (karar: 22 Ekim 2026)
- Bölüm başlığı yalnızca `MPSectionHeader`: rol `section`, alan `area:` ile; "Tümü ›" `link:`, sayaç `note:`, ekranın kendi denetimi `trailing:`. `HomeSection`, `ParentSection` ve `GunlukSection` bunun üstüne kurulu.
- Bölümü boşluk ayırır, panel ya da kart değil (karar: 7 Kasım 2026). Kart yalnızca kendi başına dokunulan öğede; kart içinde kart yok. Lavanta (`cardSoft`) yalnızca bu akşamın kartında, seçili öğede ve ikincil düğmede; bölüm zemini olmaz.
- Boş ve hata durumu yalnızca `MPStateView`: Ragi + bir başlık + bir cümle + tek eylem; yalnızca çocuk alanında. Tepe sayfalarında boş hâl sahnededir (`HillWords`), `MPStateView` kullanılmaz. Ebeveyn alanında boş durum liste satırı (`MPListRow`) dilinde, Ragi'siz. Ekranda Ragi zaten görünüyorsa (Kitaplık'ta "Eşleşen kitap yok") ikinci Ragi konmaz, yalnızca söz kalır.

**Ragi** (karar: 16 ve 23 Ekim 2026)
- Her çocuk ekranında bir Ragi (karar: 16 Ekim 2026): karşılama, konuşma balonu (`MascotSays`) ya da sahne. Ekran başına en fazla bir Ragi, tek duygu; ebeveyn alanında Ragi yok.
- İstisnalar (karar: 23 Ekim 2026): okuyucu sayfaları (masal sonunda var), raf, masal ve seri sayfaları (kahraman kitabın kendisi ve rafın işareti; aramada Ragi tepededir), ebeveyn kapısı, bir akışın Ragi'li adımından hemen sonraki seçim adımı ("Masalda kimler olsun?") tepe dünyası (masal oluşturma, Masal yazılıyor; 23 Aralık 2026) ve kahramanı başka olan tepe sayfaları: Okuma yolculuğum, Çıkartma albümüm, Masal haritam (yolda Tarçın), Yeni kelimelerim, Masal ailem, Masallar, Profil (26 Aralık 2026). Kitaplık'ta Ragi tepededir.
- Ragi yalnızca `MascotImage` / `MascotSays` / `MPStateView` ile; poz `Mascot` kataloğundan, ekrana göre (`Mascot.usage`).
- Hareket yalnızca `MascotImage`'ın kuklası (`RagiMotion`, `docs/RAGI.md`); ekran Ragi'ye kendi nefesini eklemez. Zıplama yalnızca gündüz masal sonu (kahramanı Ragi ise) ve dokununca (`MascotTouch`: sıçrama, takla, gıdıklanma; karar: 23 Aralık 2026, Batuhan). Uyuyan Ragi dokununca uyanmaz. Ses yalnızca `MPSound`; uyku vaktinde ve masal okunurken çalmaz (karar: 7 Kasım 2026).

**İkon**
- İkon yalnızca `MPIcon`, boyut `MP.G`'den.

**Dil** (karar: 20 Ekim 2026)
- Masal **yazılır, hazırlanır, ciltlenir**; "üretilmez", "oluşturulmaz", "generate" edilmez. Profil, PDF, davet ve hesap için "oluştur" serbesttir.
- Hız bir özellik olarak sunulmaz: "saniyeler içinde", "anında", "hızlı" ve "hemen" masal anlatısında geçmez.
- "Yapay zeka" arayüzde ve masal metninde geçmez.

**Doğrulama** — bir ekran "bitti" sayılmadan önce, değiştirilen dosyalarda bu kontroller boş döner ve simülatörde açık + koyu, en büyük Dynamic Type, iPhone SE + Pro Max ekran görüntüsü alınır:

```bash
grep -rn "Color(hex:" --include='*.swift' MagicPaper | grep -v -e MPTheme.swift -e MagicPaperCoverPalette.swift
grep -rn "\.shadow(" --include='*.swift' MagicPaper | grep -v "func mpShadow"
grep -rnE "\.padding\((\.[a-z]+, )?[0-9]" --include='*.swift' MagicPaper
grep -rn "fixedSize:" --include='*.swift' MagicPaper
grep -rn -e "UIImpactFeedbackGenerator" -e "sensoryFeedback" --include='*.swift' MagicPaper | grep -v MPHaptics.swift
grep -rnE "\"[^\"]*([Üü]ret|[Oo]luştur|saniyeler içinde|anında|[Yy]apay zeka)[^\"]*\"" --include='*.swift' MagicPaper | grep -v -e "///" -e "#Preview" -e "print(" -e "logger\." -e "[Pp]rofil" -e PDF -e "[Dd]avet" -e hesab
grep -rnE "MPColor\.(backgroundSurface|backgroundKid)\.opacity\(0\)" --include='*.swift' MagicPaper
```

Bu yedi kontrol tek komutta: `Scripts/design_law_check.sh` (bilinçli istisnalar `Scripts/design_law_allowlist.txt`). GitHub her PR'da ve `main` / `irem` gönderiminde aynı betiği koşar (`.github/workflows/design-law.yml`); ihlal PR'ı kırmızı yapar ve satırı gösterir (karar: 25 Kasım 2026, Batuhan).

Dil grep'inin bilinen, canlı olmayan isabetleri (20 Ekim 2026): `Story.swift`'teki `displayName`'ler, `MPMascot` katalog notu, örnek masal metinleri ve `ClassicsCatalog` doğrulama mesajı.

Mevcut ihlaller (2026-09-30 ölçümü) ve açık tasarım soruları: `docs/DESIGN_LAW_DRAFT.md`. Eski koddaki ihlaller dosya sahibi ajanla, ayrı turda düzeltilir; yeni kod bu kurallara uyar.

---

### 10. Privacy by design

Never log:

- child photos
- sensitive child information
- private family content
- raw prompts containing sensitive information

Minimize collected data.

Do not retain raw child photos unnecessarily.

---

## Agent Rules

Specialized agents exist under:

`.claude/agents/`

Each agent has a narrow responsibility.

Agents must:

1. inspect relevant code first
2. stay within their scope
3. avoid unrelated refactoring
4. report changed files
5. report tests
6. report architectural decisions
7. report conflicts
8. preserve existing functionality

Do not allow multiple agents to modify the same core files concurrently unless the task explicitly requires it.

---

## Shared File Rule

Before editing a shared file, determine whether another active agent owns it.

Prefer creating small focused components rather than modifying giant shared files.

If a shared file must change:

1. document why
2. keep the change minimal
3. inform the lead agent

---

## Değişiklik günlüğü (karar: 13 Ekim 2026)

Tamamlanan her işten sonra, kim istemese ya da hatırlatmasa bile,
`design-handoff/reference/DEMO_CHANGELOG.md` dosyasının
**Değişiklik günlüğü** bölümüne bir kayıt eklenir. Bu kural uygulama kodu, tasarım
canvas'ı, içerik ve belgeler dahil her iş için geçerlidir.

- Kayıt en üste eklenir (en yeni en üstte).
- Başlık: `### YYYY-MM-DD · <sürüm> · <kısa başlık>`. Sürüm, canvas işinde canvas
  sürümüdür (`v22`); uygulama işinde dal ve commit'tir (`main@ab6f02c`, commit
  yoksa `main, commit yok`).
- Altında maddeler halinde: ne değişti, ne bilerek değişmedi, test sonucu ve
  etkilenen dosyalar.
- İş, günlük kaydı yazılmadan bitmiş sayılmaz (bkz. Definition of Done).

**Gelişim bu dosyadan takip edilir (Batuhan, 14 Ekim 2026).** Bu yüzden:

- **Her biten iş yazılır**, küçüğü de: tek bir düzeltme, bir tasarım turu, bir içerik
  düzeltmesi, bir birleştirme ya da gönderim. Bir sohbette birden fazla iş bittiyse
  her biri ayrı kayıt olur ya da tek kayıtta ayrı maddeler olarak yazılır.
- **Kayıt ertelenmez.** Dosyada başka bir oturumun commit edilmemiş değişikliği varsa
  bile kendi kaydın yazılır: onların satırlarına dokunmadan en üste eklenir ve
  yalnızca kendi kaydın commit'lenir (`git add -p` ile yalnızca kendi hunk'ın).
  Bunu yapmak mümkün değilse kayıt metni kullanıcıya verilir ve sohbet "bitti"
  denmeden önce bunu açıkça söyler.
- **Sıra:** iş biter → kayıt yazılır → commit → (istendiyse) gönderilir. Gönderim
  kaydın içindeki commit'i de içerir.
- **Dürüst kayıt:** test çalıştırılmadıysa "test çalıştırılmadı" yazılır; cihazda
  ya da simülatörde görülmediyse yazılır. Yapılmayan doğrulama yapılmış gibi yazılmaz.
- Önceden kaydı eksik kalan işler fark edildiğinde geriye dönük kayıt eklenir
  (başlıkta gerçek tarih ve commit).

---

## Definition of Done

A task is not complete when code compiles.

It is complete when:

- implementation works
- relevant tests pass
- existing flows still work
- architecture remains coherent
- UI follows MagicPaper design language
- no unnecessary duplication was introduced
- documentation is updated when architecture changed
- a Değişiklik günlüğü entry was added

---

## Product Direction

The long-term product architecture is:

Family
→ Child Profile
→ Character
→ Story Engine
→ Story
→ Illustration
→ Storybook Reader
→ Library
→ Story Memory
→ Future Stories

Future systems may include:

- story series
- audio
- read together
- photo → story
- drawing → story
- family sharing
- gift books
- physical books

Do not implement future features prematurely.

Build foundations that allow them later.

## Graphify

For codebase questions, start with `.git/graphify-bin/graphify query "<question>"` from the MagicPaper repository root when `graphify-out/graph.json` exists. Use `path` and `explain` for focused relationship queries. Verify relevant findings in the source and use ordinary search when the graph is unavailable, stale, or lacks coverage.

Use the project Graphify skill for explicit `$graphify` requests. After changing code, refresh the local graph with `.git/graphify-bin/graphify update .`. To create the graph from scratch, run `.git/graphify-bin/graphify extract . --code-only`.
