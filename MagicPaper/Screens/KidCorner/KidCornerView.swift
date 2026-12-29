import SwiftUI

/// 12 · Profil sekmesi (eski adları Odam ve Benim köşem, kodda `corner`).
///
/// 26 Aralık 2026 (Batuhan): tepede çocuğun resmi ve "Büyükler için" kapısı
/// (`ProfileHillScene`). Altında "Kim okuyor?" çipleri (tek dokunuş, 7 Kasım 2026), ad ve
/// yıldız katı, üç bilgi kartı (yıldız, masal, rozet), Masal dünyam satırları (menüdekilerin
/// aynısı) ve Rozetlerim'in açık vitrini: iki sıra büyük arma, ad ve durum. Sayı baskısı,
/// ilerleme çubuğu ya da "az kaldı" yok (ilke 7). Sayfada Ragi yok.
struct KidCornerView: View {
    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var settings = MPSettingsStore.shared
    @ObservedObject private var profileManager = ProfileManager.shared
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @ObservedObject private var stickerNews = MPStickerNews.shared
    @State private var earned: Set<String> = []
    /// Rozet → kazanıldığı an; Profil'de son kazanılanlar önce.
    @State private var earnedDates: [String: Date] = [:]
    /// Bugün kazanılan ve Profil'de henüz görülmemiş rozet: yerine bir kez mühürlenir.
    @State private var freshBadgeID: String?
    @State private var familyNames: [String] = []
    @State private var stickers: [MPSticker] = []
    /// Çocuğun kahramanı (Faz 9); kurulmadıysa `nil`.
    @State private var heroLook: HeroLook?
    @State private var heroLooks: [UUID: HeroLook] = [:]
    @State private var journey: ReadingJourney?
    /// Haritada açılan yerler; harita sayfasıyla aynı sayı.
    @State private var visitedPlaces = 0
    @State private var isNight = KidNight.isNight()
    @State private var scroll = HillScroll()
    @ObservedObject private var streak = MPStreak.shared
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var profile: UserProfile? { profileManager.currentProfile }
    private var ink: HomeInk { HomeInk(isNight: isNight) }

    private static let scene: CGFloat = 128

    /// Tepe ve altındaki bölümler; `body`'den ayrı, derleyici tek ifadede zorlanmasın.
    private var page: some View {
        HillPaperPage(sky: .kid(MP.C.Pages.profile, isNight: isNight, scene: Self.scene),
                      sceneHeight: Self.scene, apron: 30, spacing: MPSpacing.xxxl,
                      bottomPadding: GunlukLayout.bottomClearance, rises: true, scroll: scroll) {
            MPKidTabHeader(title: "Profil")
        } scene: { stage in
            if let profile {
                ProfileHillScene(name: profile.name, level: levelLine,
                                 avatar: ProfileAvatar.named(heroLook?.avatar) ?? .defaultAvatar,
                                 stage: stage, isNight: isNight,
                                 onPicture: {
                                     MPHaptics.tap()
                                     app.avatarPickerProfileID = profile.id
                                 },
                                 onDoor: openDoor)
            }
        } content: {
            VStack(spacing: MPSpacing.lg) {
                whoRow
                if let profile { HillWords(title: profile.name, note: levelLine) }
                stats
            }
            // Büyük yazıda kapının adı sahnede küçük kalır; aynı kapı burada tam boyda yazar.
            if typeSize.isAccessibilitySize {
                HomeListRow(systemImage: "lock.fill", tone: .lav, title: "Büyükler için",
                            subtitle: "Okuma özeti, ayarlar ve abonelik",
                            hint: "Face ID ya da büyük şifresiyle açılır", action: openDoor)
            }
            worldSection
            badgesSection
        }
    }

    var body: some View {
        page
        .mpKidNight($isNight)
        // Sekmeye yeniden dokununca başa döner.
        .onChange(of: app.router.tabReselections) { _, _ in if app.router.tab == .corner { scroll.go() } }
        .onAppear {
            refresh()
            // Profil açıldı: yeni rozetler burada görünüyor, sekmedeki nokta kalkar.
            MPBadgeNews.shared.clearDot(profile?.id)
        }
        .onChange(of: profile?.id) { _, _ in refresh() }
        .onReceive(NotificationCenter.default.publisher(for: .mpHeroLookChanged)) { _ in refresh() }
        // Sekme açıkken okuyucu kapanıp yeni rozet kazanılabilir.
        .onChange(of: storyManager.stories) { _, _ in refresh() }
        .onChange(of: streak.readDays) { _, _ in refresh() }
    }

    private func refresh() {
        heroLooks = Dictionary(uniqueKeysWithValues: profileManager.profiles.compactMap { p in
            HeroLookStore().look(for: p.id).map { (p.id, $0) }
        })
        heroLook = profile.flatMap { heroLooks[$0.id] }
        journey = profile.map { ReadingJourney.live(for: $0) }
        guard let profile else { earned = []; earnedDates = [:]; familyNames = []; stickers = []; visitedPlaces = 0; return }
        stickers = MPStickerAlbum.stickers(for: profile, stories: storyManager.stories)
            .sorted { $0.date > $1.date }
        let ledger = MPBadgeStore().ledger(for: profile, stories: storyManager.stories)
        earned = ledger.earnedIDs
        earnedDates = ledger.earned
        // `clearDot` bundan sonra çağrılır: nokta varken en son kazanılan taze sayılır.
        if MPBadgeNews.shared.hasDot(profile.id),
           let newest = ledger.earned.max(by: { $0.value < $1.value }), Calendar.current.isDateInToday(newest.value) {
            freshBadgeID = newest.key
        }
        visitedPlaces = StoryMapModel.places(stories: storyManager.stories.filter { $0.belongs(to: profile) },
                                             catalog: OfflineStoryService.shared.allPlaces(),
                                             companionName: { _ in nil }).filter(\.visited).count
        familyNames = FamilyCharacterStore().characters(for: profile.id).map(\.name)
    }

    // MARK: - Kim okuyor, ad, bilgi kartları

    /// Profil değiştirme: tek sıra çip, tek dokunuş (7 Kasım 2026). Seçili
    /// çocuk beyaz, çerçeveli ve onay işaretli; renk tek başına bilgi taşımaz.
    private var whoRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: MPSpacing.sm) {
                ForEach(profileManager.profiles) { child in
                    let selected = child.id == profile?.id
                    Button {
                        guard !selected else { return }
                        MPHaptics.selection()
                        profileManager.switchProfile(to: child)
                    } label: {
                        HStack(spacing: MPSpacing.xs) {
                            ProfilePhoto(avatarID: heroLooks[child.id]?.avatar, size: MPSize.circleButton)
                            Text(child.name).mpText(.supporting).fontWeight(.bold).lineLimit(1)
                            if selected {
                                MPIcon("checkmark", size: MP.G.sm, weight: .bold).accessibilityHidden(true)
                            }
                        }
                        .foregroundStyle(selected ? ink.action : ink.title)
                        .padding(.leading, MPSpacing.xxs)
                        .padding(.trailing, MPSpacing.md)
                        .frame(minHeight: MP.S.tapMin)
                        .background(isNight || selected ? ink.card : MPWorldTone.lav.soft, in: Capsule())
                        .overlay(Capsule().strokeBorder(selected ? ink.action : .clear, lineWidth: 2))
                    }
                    .buttonStyle(MPPressStyle())
                    .accessibilityLabel(child.name)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
                // İkinci çocuk abonelikle (20 Kasım 2026). Profil eklemek zaten
                // ebeveynin işi (çarpma kapısı); kilitliyse çocuğa "şimdilik
                // eklenmiyor" çıkmazı gösterilmez, kapıdan geçen ebeveyn odada
                // planları görür (9 Aralık incelemesi).
                Button {
                    let usage = EntitlementUsage.adding(existing: profileManager.profiles.count)
                    if app.isUnlocked(.multipleChildren, usage: usage) {
                        app.router.requestProfileAdd()
                        return
                    }
                    app.router.requestGate {
                        app.router.unlockParent()
                        app.unlock(.multipleChildren, usage: usage) {
                            app.router.requestProfileAdd()
                        }
                    }
                } label: {
                    HStack(spacing: MPSpacing.xs) {
                        MPIcon("plus", size: MP.G.sm, weight: .bold).accessibilityHidden(true)
                        Text("Ekle").mpText(.supporting).fontWeight(.bold)
                    }
                    .foregroundStyle(ink.action)
                    .padding(.horizontal, MPSpacing.md)
                    .frame(minHeight: MP.S.tapMin)
                    .overlay(Capsule().strokeBorder(ink.action, style: StrokeStyle(lineWidth: 2, dash: [5, 4])))
                    .contentShape(Capsule())
                }
                .buttonStyle(MPPressStyle())
                .accessibilityLabel("Profil ekle")
                .accessibilityHint("Önce bir büyüğün kapıyı açması gerekir")
            }
            .padding(.horizontal, MPSpacing.screenH)
        }
        .padding(.horizontal, -MPSpacing.screenH)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Kim okuyor?")
    }

    /// Yıldız puanı: ömür boyu kazanılan, harcamayla düşmez (rozet planı 5b).
    private var stars: Int {
        guard let profile else { return 0 }
        return MPStars.score(for: profile, stories: storyManager.stories)
    }

    private var starLevel: MPStarLevel? { MPStarLevel.current(score: stars) }

    private var levelLine: String { starLevel.map { "\($0.title) katı" } ?? "İlk yıldız katı yolda" }

    private var storyCount: Int {
        guard let profile else { return 0 }
        return storyManager.stories.filter { $0.belongs(to: profile) }.count
    }

    /// Ana sayfadaki bilgi kartlarının aynısı; yalnızca toplananı söyler.
    private var stats: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: MPSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .top, spacing: MPSpacing.sm))
        return layout {
            HomeStatCard(systemImage: "star.fill", tone: .yellow, label: "Yıldız", value: "\(stars)", unit: "")
            HomeStatCard(systemImage: "book.fill", tone: .lav, label: "Masallarım", value: "\(storyCount)", unit: "")
            HomeStatCard(systemImage: "rosette", tone: .peach, label: "Rozetler", value: "\(earned.count)", unit: "")
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Büyükler için

    /// Ebeveyn odasının tek girişi (14 Kasım 2026): tepenin kapısı. Kilit sallanır, sonra
    /// sahne kapıdan kendisi büyür; sistemin kayması olmaz.
    private func openDoor() {
        MPHaptics.tap()
        guard !reduceMotion, app.router.doorCardFrame != .zero else { return app.router.requestParentMode() }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(MP.M.doorWait))
            var still = Transaction()
            still.disablesAnimations = true
            withTransaction(still) { app.router.requestParentMode(fromCard: true) }
        }
    }

    // MARK: - Rozetlerim (açık vitrin)

    /// Son kazanılan altı arma; altıdan azsa her aileden sıradaki kilitli
    /// rozet. Hepsi "Tümü" ile Rozetlerim'de (rozet planı R3).
    private var shownBadges: [MPBadge] {
        let recent = earnedDates.sorted { ($0.value, $1.key) > ($1.value, $0.key) }
            .compactMap { MPBadgeCatalog.badge($0.key) }
        let locked = MPBadgeFamily.allCases.filter { $0 != .secret && $0 != .special }.compactMap { family in
            MPBadgeCatalog.badges(in: family).first { earnedDates[$0.id] == nil }
        }
        return Array((recent + locked).prefix(6))
    }

    private var badgesSection: some View {
        VStack(alignment: .leading, spacing: MPSpacing.lg) {
            MPSectionHeader(title: "Rozetlerim",
                            link: profile.map { p -> (title: String, action: () -> Void) in
                                (title: "Tümü", action: { app.router.openKidPage(.badges(p.id)) })
                            })
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MPSpacing.md, alignment: .top),
                                     count: typeSize.isAccessibilitySize ? 2 : 3),
                      spacing: MPSpacing.xl) {
                ForEach(shownBadges) { badgeCell($0) }
            }
        }
    }

    /// Açık rozet: kartsız, büyük arma, ad ve durum. Kilitli arma gri ve
    /// kilitli; durum yazısı da söyler (renk tek başına bilgi taşımaz).
    private func badgeCell(_ badge: MPBadge) -> some View {
        let unlocked = earned.contains(badge.id)
        let state = unlocked ? (badge.family.isTiered ? "\(badge.tier). kat" : "Kazanıldı") : "Kilitli"
        return Button {
            MPHaptics.tap()
            if let profile { app.router.openKidPage(.badges(profile.id)) }
        } label: {
            VStack(spacing: MPSpacing.xs) {
                MPBadgeArt(badge: badge, unlocked: unlocked, size: 80)
                    .mpArrival(3, .stamp, once: "badge.\(badge.id)", active: unlocked && badge.id == freshBadgeID)
                    .id(unlocked)
                    .padding(MPSpacing.xs)
                    .background(unlocked ? Color.clear : MPColor.lockedFill, in: Circle())
                    .overlay(alignment: .bottomTrailing) {
                        if !unlocked {
                            MPIcon("lock.fill", size: MP.G.xs, weight: .bold)
                                .foregroundStyle(MPColor.textSecondary)
                                .frame(width: MP.G.lg, height: MP.G.lg)
                                .background(MPColor.backgroundSurface, in: Circle())
                                .accessibilityHidden(true)
                        }
                    }
                Text(badge.displayTitle(unlocked: unlocked))
                    .mpText(.supporting).fontWeight(.bold).multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
                    .foregroundStyle(unlocked ? ink.title : ink.muted)
                Text(state).mpText(.footnote).foregroundStyle(ink.muted)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(badge.displayTitle(unlocked: unlocked))
        .accessibilityValue(MPBadgeArt.spokenState(badge, unlocked: unlocked))
        .accessibilityHint("Rozetlerim sayfasını açar")
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - Masal dünyam

    /// Menüdeki satırların aynısı: aynı simge, ton ve sıra (`KidMenuSheet`).
    @ViewBuilder
    private var worldSection: some View {
        if let profile {
            let freshSticker = stickerNews.isFresh(profile.id)
            VStack(alignment: .leading, spacing: MPSpacing.md) {
                MPSectionHeader(title: "Masal dünyam")
                HomeListRow(systemImage: "point.topleft.down.to.point.bottomright.curvepath", tone: .lav,
                            title: "Okuma yolculuğum", subtitle: journeySubtitle) {
                    open(.journey(profile.id))
                }
                HomeListRow(systemImage: "seal", tone: .pink, title: "Çıkartma albümüm",
                            subtitle: freshSticker ? "Yeni çıkartma geldi" : stickerSubtitle,
                            emphasized: freshSticker) {
                    open(.stickers(profile.id))
                }
                HomeListRow(systemImage: "textformat", tone: .mint, title: "Yeni kelimelerim", subtitle: wordsSubtitle) {
                    open(.newWords(profile.id))
                }
                HomeListRow(systemImage: "map", tone: .sky, title: "Masal haritam", subtitle: mapSubtitle) {
                    open(.storyMap(profile.id))
                }
                HomeListRow(systemImage: "person.2", tone: .peach, title: "Masal ailem", subtitle: familySubtitle) {
                    open(.familyCharacters(profile.id))
                }
                if settings.collectionEnabled {
                    HomeListRow(systemImage: "paintpalette", tone: .green, title: "Kitaplık renklerim",
                                subtitle: "Yıldızlarınla süsle") {
                        open(.decor(profile.id))
                    }
                }
            }
        }
    }

    private func open(_ route: MPKidRoute) {
        MPHaptics.tap()
        app.router.openKidPage(route)
    }

    private var stickerSubtitle: String {
        let count = stickers.count
        return count == 0 ? "Her masal bir çıkartma bırakır" : "\(count) çıkartma"
    }

    private var journeySubtitle: String {
        guard let nights = journey?.readDaysThisWeek, nights > 0 else { return "Evlerin hazır" }
        return "Bu hafta \(nights) akşam"
    }

    private var mapSubtitle: String {
        visitedPlaces == 0 ? "Gezdiğin masal dünyaları" : "\(visitedPlaces) yere gittin"
    }

    private var wordsSubtitle: String {
        guard let profile else { return "" }
        let count = MPVocabulary.collectedWords(in: storyManager.stories.filter { $0.belongs(to: profile) }).count
        return count == 0 ? "Masallarda öğrendiklerin" : "\(count) kelime topladın"
    }

    private var familySubtitle: String {
        switch familyNames.count {
        case 0:  return "Masallarına kimler katılsın?"
        case 1...3: return familyNames.joined(separator: ", ")
        default: return familyNames.prefix(3).joined(separator: ", ") + " ve diğerleri"
        }
    }
}

#Preview("12 · Benim köşem") {
    KidCornerView().environmentObject(MPAppState())
}
