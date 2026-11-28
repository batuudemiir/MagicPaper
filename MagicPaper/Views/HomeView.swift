import SwiftUI

/// 11 · Ana sayfa (`AnaSayfa`).
///
/// Tek soru: "Bu akşam ne okuyoruz?" (karar 7 Kasım 2026). Sıra: çocuğun başlığı,
/// bu akşamın kartı (4 durum), yeni masal için üç mod, varsa devam eden seri.
/// Günün masalı ayrı bölüm değil: bu akşamın kartında ve Masallar'da.
///
/// Yenileme (13 Ekim 2026): illüstrasyonlu başlık sahnesi (uyku saatinde gece),
/// sahnenin kenarında yıldız ve seri çipleri, sert alt kenarlı kartlar
/// (`MPHomeChrome.swift`).
///
/// 22 Ekim 2026 (Batuhan onayı): iOS düzeni. Düz beyaz sayfa, sola yaslı büyük
/// başlık ve altında tek satır yıldız/seri; tam genişlik sahne bu akşamın
/// kartının içine taşındı (Ragi orada, ekranın tek maskotu). Modlar resimli
/// kartlar yerine masal yazma adımlarıyla aynı satırlar. 7 Kasım 2026: bölümler
/// panelsiz, lavanta (`cardSoft`) yalnızca bu akşamın kartında.
///
/// 14 Kasım 2026 (Batuhan): iki kademe (`KidLevel`). Okul öncesi çocukta selam
/// ve yıldız satırı yok, mod karoları büyük; sayfa ad, bu akşamın kartı ve üç
/// karodan ibaret. Masallar önizlemesi iki kademede de kalktı: keşfin yeri
/// Masallar sekmesi.
///
/// 19 Kasım 2026 (İrem, tasarım): tam genişlik sahne sayfanın tepesine döndü
/// (`HomeHeaderScene`), selam ve ad sahnenin üstünde; 22 Ekim'deki "sahne bu
/// akşamın kartında" düzeninin yerine. Kart artık sahnesiz, Ragi başlıkta.
struct HomeView: View {
    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var settings: MPSettingsStore
    @ObservedObject private var profileManager = ProfileManager.shared
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    /// Rozet planı R4: yeni rozet ya da kat, selamın üst satırında bir kez.
    @ObservedObject private var badgeNews = MPBadgeNews.shared
    @StateObject private var streak = MPStreak.shared
    @AppStorage(FirstRunView.firstStoryIDKey) private var firstStoryID = ""

    var body: some View {
        // Sahne saat çubuğunun altına uzanır (19 Kasım 2026): kaydırma üst güvenli
        // alanı yok sayar, başlık güvenli alanın altından başlar.
        GeometryReader { geo in
            MPTabScroll(tab: .home) {
                content(topInset: geo.safeAreaInsets.top)
            }
            .ignoresSafeArea(edges: .top)
        }
        // Saat çubuğunun altında şerit yok: içerik iOS'un standart davranışıyla
        // altından akar. Beyaz şerit renkli kartların üstünde blok gibi
        // görünüyordu (Batuhan, 16 Ekim).
        .background(pageBackground.ignoresSafeArea())
        // Pahalı hesaplar kaydırma sırasında değil, veri değişince yapılır.
        .onAppear(perform: refreshCaches)
        // Rozet notu bir kez söylenir: ana sayfadan çıkınca düşer.
        .onDisappear { badgeNews.consumeHomeNote(profileManager.currentProfile?.id) }
        .onChange(of: storyManager.stories) { _, _ in refreshCaches() }
        .onChange(of: profileManager.currentProfile?.id) { _, _ in refreshCaches() }
        .onChange(of: profileManager.currentProfile?.age) { _, _ in
            availableModes = Self.modes(for: profileManager.currentProfile)
        }
    }

    private func refreshCaches() {
        let modes = Self.modes(for: profileManager.currentProfile)
        if modes != availableModes { availableModes = modes }
        stars = profileManager.currentProfile.map { MPStars.score(for: $0, stories: storyManager.stories) } ?? 0
    }

    private func content(topInset: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: MPSpacing.xl) {
            // 19 Kasım 2026 (İrem): selam ve ad tam genişlik sahnenin üstünde
            // (`HomeHeaderScene`); ekranın tek Ragi'si orada, kart sahnesiz.
            HomeHeaderScene(isNight: isNight, topInset: topInset) {
                // Yıldız ve gün başlığın sağında (13 Kasım 2026); en büyük yazı
                // boyutlarında ad daralmasın diye eski yerinde, başlığın altında.
                VStack(alignment: .leading, spacing: 0) {
                    // Rozet notu iki kademede de bir kez; selam yalnızca okuyan çocukta.
                    MPKidTabHeader(title: activeName,
                                   eyebrow: badgeNews.homeNote(for: profileManager.currentProfile?.id)
                                       ?? (level == .little ? nil : greeting),
                                   onArt: isNight) {
                        if showsStats, !typeSize.isAccessibilitySize { statLine(compact: true) }
                    }
                    if showsStats, typeSize.isAccessibilitySize { statLine(compact: false) }
                }
            }

            VStack(alignment: .leading, spacing: MPSpacing.xxxl) {
                Group {
                    if let firstStory {
                        let started = firstStory.lastReadPage != nil || firstStory.lastReadAt != nil
                        HomeHeroCard(
                            state: .unread(title: firstStory.title, meta: "Kitaplık’ta kayıtlı"),
                            showsScene: false,
                            storyCover: LibraryShelfModel.coverArt(firstStory),
                            eyebrowOverride: "İlk masalımız",
                            buttonTitleOverride: started ? "Kaldığımız yerden devam" : "İlk masalımızı okuyalım"
                        ) {
                            app.read(firstStory, fromStart: !started)
                        }
                    } else {
                        HomeHeroCard(state: tonightState, isNight: isNight, cover: tonightCover,
                                     showsScene: false, onPrimary: tonightAction)
                    }
                }
                .homeEntrance(0)

                // Modlar kartın hemen altında, kıvrımın üstünde (Faz 7): seri kartı
                // onları aşağı itiyordu.
                if !shownModes.isEmpty { modeStrip.homeEntrance(1) }

                if let child = profileManager.currentProfile?.id,
                   SeriesManager.shared.cardState(for: child) != nil {
                    HomeSection(title: "Devam eden seri") { SeriesCard(childID: child) }
                        .homeEntrance(2)
                }
            }
            .padding(.horizontal, MPSpacing.screenH)
        }
        .padding(.bottom, GunlukLayout.bottomClearance)
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    /// Açık çocuğun kademesi; profil yokken okuyan çocuğun düzeni.
    private var level: KidLevel { profileManager.currentProfile?.kidLevel ?? .big }

    /// Okul öncesi çocuk sayıyı okuyamaz: yıldız ve gün satırı Profil'de kalır.
    private var showsStats: Bool { level == .big }

    /// Satır Odam'a götürür: yıldız ve serinin ayrıntısı orada.
    /// Sıfırlar yazılmaz: "0 gün üst üste" kimseye bir şey söylemez.
    @ViewBuilder
    private func statLine(compact: Bool) -> some View {
        if stars > 0 || streak.currentStreak > 0 {
            Button { MPHaptics.tap(); app.router.openKidCorner() } label: {
                HomeStatLine(stars: stars, streak: streak.currentStreak, compact: compact, onArt: isNight)
            }
            .buttonStyle(MPPressStyle())
            .accessibilityHint("Profili açar")
        }
    }

    /// Uyku saatinde kartın sahnesi geceye döner; sayfa açık kalır.
    private var isNight: Bool {
        if case .bedtime = tonightState { return true }
        return false
    }

    /// Her sabah 1, sonuna kadar okunan her masal 1 (`MPStars`).
    @State private var stars = 0

    // MARK: - Başlık

    private var activeName: String {
        profileManager.currentProfile?.name ?? "Arkadaşım"
    }

    /// Saate göre selam: akşam açılan bir masal uygulamasına "günaydın"
    /// demek, ürünün ne için var olduğunu bilmemek olurdu.
    private var greeting: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<11:  return "Günaydın,"
        case 11..<17: return "İyi günler,"
        case 17..<22: return "İyi akşamlar,"
        default:      return "İyi geceler,"
        }
    }

    // MARK: - Bu akşamın masalı

    /// Kural `MPTonight`'ta (SCREENS.md 11): widget ve Siri de aynı masalı
    /// seçer. Görünüm yalnızca metne çevirir.
    private var tonight: MPTonightSource.Resolved { MPTonightSource.current(settings: settings) }

    private var firstStory: Story? {
        guard let id = UUID(uuidString: firstStoryID), let child = profileManager.currentProfile else { return nil }
        return storyManager.stories.first { $0.id == id && $0.belongs(to: child) && !$0.isFinished }
    }

    private var tonightState: TonightState {
        switch tonight.tonight() {
        case .bedtime(let bedtime):
            return .bedtime(time: bedtime.clockLabel)
        case .resume(let resume):
            return .resume(progress: resume.progress, title: resume.title,
                           meta: "Sayfa \(resume.page) / \(resume.pageCount)")
        case .unread(let daily):
            return .unread(title: daily.title, meta: "\(daily.minutes) dakika")
        case .readToday:
            return .readToday
        }
    }

    /// Okunmamış günün masalı bir klasikse kapağı sahneye konur. Yarım kalan
    /// masalın kapağı `MPTonight`'ta taşınmıyor; o durumda sahne kapaksız.
    private var tonightCover: (asset: String, focus: ClassicFocus)? {
        guard case .unread(let title, _) = tonightState,
              let tale = classics.todaysTale, tale.title == title,
              UIImage(named: tale.cover) != nil else { return nil }
        return (tale.cover, tale.coverFocus)
    }

    private func tonightAction() {
        MPHaptics.tap()
        app.openTonight()
    }

    private var classics: ClassicsLibrary { .shared }

    // MARK: - Mod şeridi

    /// Yaşa uygun modlar. Motor bütün kataloğu güvenlik kurallarına karşı
    /// tarar (yüzlerce ms): gövdede hesaplanınca her yeniden çizim, kaydırma
    /// sırasında 166 ms'lik donmalar yapıyordu (16 Ekim, cihaz ölçümü). Bu
    /// yüzden yalnızca profil ya da yaş değişince hesaplanıp saklanır.
    @State private var availableModes: [StoryMode] = []

    private static func modes(for profile: UserProfile?) -> [StoryMode] {
        let age = profile?.age ?? AgeBandResolver.mvp.upperBound
        return StoryChoiceSources.current.availableModes(forAge: age)
    }

    /// Uyku saatinde Uyku öncesi önde; diğer modlar da seçilebilir (15 Ekim 2026).
    private var emphasizedMode: StoryMode? {
        StoryCreationSteps.emphasizedMode(availableModes, isBedtime: MPBedtime.isBedtime(settings: settings))
    }

    private var shownModes: [StoryMode] {
        StoryCreationSteps.shownModes(availableModes, emphasized: emphasizedMode)
    }

    /// Masal yaratmaya giriş (13 Kasım 2026, Batuhan): yan yana üç karo, öne
    /// çıkan mod "Bu akşam" etiketli. Karo akışı o modla, ikinci adımdan açar.
    /// En büyük yazı boyutlarında 22 Ekim'in satırları: karoya ad sığmaz.
    private var modeStrip: some View {
        HomeSection(title: "Yeni bir masal yaz") {
            if typeSize.isAccessibilitySize { modeRows } else { modeTiles }
        }
    }

    private var modeTiles: some View {
        HStack(alignment: .top, spacing: MPSpacing.sm) {
            ForEach(shownModes, id: \.self) { mode in
                HomeModeTile(title: mode.title, systemImage: mode.symbol, tone: mode.tone,
                             badge: mode == emphasizedMode ? "Bu akşam" : nil, fillHeight: true,
                             large: level == .little) {
                    MPHaptics.tap()
                    app.startStoryCreation(mode: mode)
                }
                .accessibilityLabel(mode == emphasizedMode ? "\(mode.title), bu akşam için önerilen" : mode.title)
                .accessibilityHint("Masalda kimlerin olacağını seçmeye geçer")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        // Etiket karonun üst kenarına biner: başlığa değmesin.
        .padding(.top, emphasizedMode == nil ? 0 : MPSpacing.xs)
    }

    private var modeRows: some View {
            VStack(spacing: 0) {
                ForEach(Array(shownModes.enumerated()), id: \.element) { index, mode in
                    if index > 0 { MPRowDivider(area: .kid) }
                    Button {
                        MPHaptics.tap()
                        app.startStoryCreation(mode: mode)
                    } label: {
                        MPListRow(systemImage: mode.symbol, tone: mode.tone, title: mode.title,
                                  subtitle: mode == emphasizedMode ? "Bu akşam için önerilen" : mode.promise)
                            .frame(minHeight: MPSize.minTouchHero)
                    }
                    .buttonStyle(MPPressStyle(.highlight))
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(mode == emphasizedMode ? "\(mode.title), bu akşam için önerilen" : mode.title)
                    .accessibilityHint("Masalda kimlerin olacağını seçmeye geçer")
                }
            }
            // Satırın kendi boşluğu sayfa kenarıyla hizalansın: panel yok.
            .padding(.horizontal, -MPSpacing.md)
    }

    /// Sayfa zemini beyaz (15 Ekim, Apple düzeni); lavanta yalnızca bu akşamın kartında.
    private var pageBackground: Color { MPColor.backgroundSurface }
}

#Preview("11 · Ana sayfa") {
    HomeView()
        .environmentObject(MPAppState())
        .environmentObject(MPSettingsStore.shared)
}
