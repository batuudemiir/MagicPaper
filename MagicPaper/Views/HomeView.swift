import SwiftUI

/// 11 · Ana sayfa (`AnaSayfa`).
///
/// Tek soru: "Bu akşam ne okuyoruz?" (karar 7 Kasım 2026).
///
/// 26 Aralık 2026 (Batuhan; oynanabilir taslağı "onaylıyorum"): üstte Masal Çayırı
/// (`HomeMeadow`): Buluşma Ağacı, ortada bu akşamın kitabı, solda Ragi, sağda günün
/// konuğu. Altı düz zemin, üç bölüm: "Yeni bir masal yaz", "Devam et", "Bir masal
/// seç" (`HomeSections`). Yıldız, gün ve okuma yolculuğu Profil'de. Önceki
/// düzenler için git geçmişi.
///
/// Veri `HomeFeedStore`'dan (21 Kasım, A3/A4): selam, bu akşamın durumu ve seri;
/// saat ve kaynaklar değişince yenilenir.
struct HomeView: View {
    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var settings: MPSettingsStore
    @ObservedObject private var profileManager = ProfileManager.shared
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    /// Rozet planı R4: yeni rozet ya da kat; bildirim noktası ve başlıkta bir kez.
    @ObservedObject private var badgeNews = MPBadgeNews.shared
    /// Ekranın kararları ve canlı verisi (`HomeFeed`).
    @StateObject private var feedStore = HomeFeedStore()
    @ObservedObject private var series = SeriesManager.shared
    private var feed: HomeFeed { feedStore.feed }
    @AppStorage(FirstRunView.firstStoryIDKey) private var firstStoryID = ""
    /// Manzara saat çubuğunun altından çıktı mı.
    @State private var pastScene = false

    private var firstStory: Story? {
        guard let id = UUID(uuidString: firstStoryID), let child = profileManager.currentProfile else { return nil }
        return storyManager.stories.first { $0.id == id && $0.belongs(to: child) && !$0.isFinished }
    }

    private var recoveredStory: Story? {
        guard let id = profileManager.currentProfile?.id else { return nil }
        return Story.awaitingFirstOpening(in: MPStoryGate.visible(storyManager.stories), for: id)
    }

    @Environment(\.locale) private var interfaceLocale
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Başlığın göğü saat çubuğunun altına uzanır: kaydırma üst güvenli alanı
        // yok sayar, düğmeler güvenli alanın altından başlar.
        GeometryReader { geo in
            MPTabScroll(tab: .home, ownsBackdrop: true) {
                content(geo)
            }
            .ignoresSafeArea(edges: .top)
            // Kaydırınca içerik saatin arkasından geçmesin (9 Aralık incelemesi).
            .overlay(alignment: .top) {
                MPStatusBarBackdrop(visible: pastScene)
            }
        }
        .background(paper.ignoresSafeArea())
        .onAppear {
            refreshCaches()
            refreshHalfRead()
            // Sekmeye dönünce: başka sekmedeyken kaçan bir değişim kalmasın.
            feedStore.refresh()
            refreshNews()
        }
        // Rozet notu bir kez söylenir: ana sayfadan çıkınca düşer.
        .onDisappear { badgeNews.consumeHomeNote(profileManager.currentProfile?.id) }
        .onChange(of: interfaceLocale) { _, _ in refreshHalfRead() }
        .onChange(of: storyManager.stories) { _, _ in refreshCaches(); refreshHalfRead() }
        .onChange(of: profileManager.currentProfile?.id) { _, _ in refreshCaches(); refreshNews(); refreshHalfRead() }
        .onChange(of: feed) { _, _ in refreshNews(); refreshHalfRead() }
        .onReceive(app.router.$sheet) { sheet in if sheet == nil { refreshNews() } }
        .onChange(of: profileManager.currentProfile?.age) { _, _ in
            refreshCaches()
        }
    }

    private func refreshCaches() {
        let profile = profileManager.currentProfile
        let modes = Self.modes(for: profile)
        if modes != availableModes { availableModes = modes }
        let friends = Self.friends(for: profile)
        if friends != availableFriends { availableFriends = friends }
    }

    private var ink: HomeInk { HomeInk(isNight: feed.isNight) }
    private var paper: Color { MP.C.Meadow.paper[feed.scene.index] }

    /// Çayır (tek birincil düğme orada), altında düz zeminde üç bölüm: yaz, devam et, seç.
    private func content(_ geo: GeometryProxy) -> some View {
        let width = geo.size.width
        let hill = HillGeometry(size: CGSize(width: width, height: 1)).rimY(x: 0, top: 0)
        return VStack(spacing: 0) {
            HomeMeadow(phase: feed.scene, story: tonight, guest: guest, width: width,
                       screenHeight: geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom,
                       topInset: geo.safeAreaInsets.top, isLittle: level == .little, isAway: pastScene,
                       onBook: openTonightBook, onWriteWithGuest: startCreation(with:)) { header }
                .mpTracksScene($pastScene)
                .mpSkyAbove(MP.C.Meadow.sky[feed.scene.index])

            VStack(alignment: .leading, spacing: MPSpacing.xxxl) {
                if !shownModes.isEmpty { modeSection.homeEntrance(1) }
                if !continueRows.isEmpty { continueSection.homeEntrance(2) }
                if !shelf.isEmpty { shelfSection.homeEntrance(3) }
            }
            .padding(.horizontal, PageWidth.gutter(width))
            .environment(\.pageGutter, PageWidth.gutter(width))
            .padding(.top, hill + MPSpacing.sm)
            .padding(.bottom, GunlukLayout.bottomClearance)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { HillTop().fill(paper) }
        }
        .animation(MP.M.gated(MP.M.slow), value: feed.scene)
    }

    // MARK: - Başlık

    /// Göğün üstünde: avatar (menüyü açar), selam ve çocuğun adı, sağda zil ve arama.
    private var header: some View {
        HStack(alignment: .center, spacing: MPSpacing.sm) {
            Button(action: openMenu) {
                ProfilePhoto(avatarID: avatarID, size: MPSize.circleButton)
                    .overlay(Circle().strokeBorder(MPColor.backgroundSurface, lineWidth: 2))
                    .mpGlobalFrame { ProfileFlight.shared.home = $0 }
            }
            .buttonStyle(MPPressStyle())
            .accessibilityLabel("Menü")
            VStack(alignment: .leading, spacing: 0) {
                if level == .big {
                    Text(feed.greeting).mpText(.footnote).fontWeight(.bold).foregroundStyle(headerInk)
                }
                Text(activeName).font(MP.F.displayLG()).foregroundStyle(headerInk)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            MPCircleButton(systemImage: "bell", accessibilityLabel: hasUnseenNews ? "Yenilikler, yeni bir şey var" : "Yenilikler",
                           action: openNews)
                // Yeni bir şey varsa zil bir kez sallanır; gece susar.
                .mpPose(on: bellRings, seconds: MP.M.bellRing, pose: MPMoment.bell(at:))
                .onChange(of: hasUnseenNews) { _, new in if new && !feed.isNight { bellRings += 1 } }
                .overlay(alignment: .topTrailing) {
                    // Sessiz marka noktası: görülmemiş bir yenilik var.
                    if hasUnseenNews {
                        Circle().fill(MPWorldTone.lav.edge)
                            .frame(width: MP.S.x2 + MP.S.x1, height: MP.S.x2 + MP.S.x1)
                            .overlay(Circle().strokeBorder(MPColor.backgroundSurface, lineWidth: 2))
                            .offset(x: -MP.S.x1, y: MP.S.x1)
                            .accessibilityHidden(true)
                    }
                }
            MPCircleButton(systemImage: "magnifyingglass", accessibilityLabel: "Masal ara", action: openSearch)
        }
    }

    private var headerInk: Color { ink.title }

    /// Açık çocuğun profil resmi (`HeroLookStore`); yoksa sade yer tutucu.
    @State private var avatarID: String?

    /// Zilin listesi ve noktası (`HomeNews`); ana sayfa görünür olunca yenilenir.
    @State private var news = HomeNews(items: [])
    @State private var hasUnseenNews = false
    @State private var bellRings = 0

    private func refreshNews() {
        let child = profileManager.currentProfile?.id
        news = HomeNews.live(childID: child)
        hasUnseenNews = news.hasUnseen(seen: HomeNewsSeen.ids(for: child))
    }

    /// Menü (23 Kasım 2026, `KidMenuSheet`): var olan sayfalar ve okuma yolculuğu.
    private func openMenu() {
        MPHaptics.tap()
        app.router.sheet = .menu
    }

    /// Zil: "Yenilikler" sayfası (26 Kasım 2026; önceden yalnızca Profil'e geçiyordu).
    private func openNews() {
        MPHaptics.tap()
        hasUnseenNews = false
        app.router.sheet = .news
    }

    /// Arama Masallar'da odakla açılır.
    private func openSearch() {
        MPHaptics.tap()
        app.router.tab = .gunluk
        app.router.masallarPath = [.search]
        app.router.searchReturnsHome = true
    }

    /// Açık çocuğun kademesi; profil yokken okuyan çocuğun düzeni.
    private var level: KidLevel { profileManager.currentProfile?.kidLevel ?? .big }

    private var activeName: String {
        profileManager.currentProfile?.name ?? "Arkadaşım"
    }

    // MARK: - Bu akşamın masalı

    /// Çayırdaki kitap: bekleyen ya da ilk masal varsa o, yoksa bu akşamın masalı.
    private var tonight: HomeMeadowStory {
        if let recoveredStory {
            return HomeMeadowStory(mood: .waiting, eyebrow: "Masal hazır", title: recoveredStory.title,
                                   note: "Kitaplık’ta kayıtlı", button: "Masalı aç",
                                   art: LibraryShelfModel.coverArt(recoveredStory), bookID: recoveredStory.id)
        }
        if let firstStory {
            let started = MPContinueReading.isResumable(firstStory)
            return HomeMeadowStory(mood: .waiting, eyebrow: "İlk masalımız", title: firstStory.title,
                                   note: "Kitaplık’ta kayıtlı",
                                   button: started ? "Kaldığın yerden oku" : "İlk masalımızı okuyalım",
                                   art: LibraryShelfModel.coverArt(firstStory), bookID: firstStory.id,
                                   isHalfRead: started)
        }
        return HomeMeadowStory(feed.tonight, cover: feed.cover, bookID: feed.featuredBookID, lastRead: lastReadArt)
    }

    private func openTonightBook() {
        if let story = recoveredStory ?? firstStory {
            MPHaptics.tap()
            app.readerZoomID = story.id
            app.read(story, fromStart: recoveredStory != nil || !MPContinueReading.isResumable(story))
        } else {
            tonightAction()
        }
    }

    /// Bugün okunan son kitabın kapağı: okuduktan sonra Ragi'nin yanında durur.
    private var lastReadArt: MPBookCover.Art? {
        guard case .readToday = feed.tonight else { return nil }
        let story = MPStoryGate.visible(storyManager.stories)
            .filter { $0.belongs(to: profileManager.currentProfile) && $0.isFinished && $0.lastReadAt != nil }
            .max { ($0.lastReadAt ?? .distantPast) < ($1.lastReadAt ?? .distantPast) }
        let classic = ClassicProgressStore.shared.entries.filter(\.value.isFinished)
            .max { $0.value.openedAt < $1.value.openedAt }
        if let classic, let tale = ClassicsLibrary.shared.tale(classic.key),
           classic.value.openedAt > (story?.lastReadAt ?? .distantPast) {
            return .image(tale.cover, focus: tale.coverFocus)
        }
        return story.map(LibraryShelfModel.coverArt)
    }

    private func tonightAction() {
        MPHaptics.tap()
        // Okuyucu çayırdaki kitaptan büyür.
        app.readerZoomID = feed.featuredBookID
        if let book = feed.resumeBook {
            app.openTonight(matching: .resumeBook(book.storyID, book.source))
        } else {
            app.openTonight()
        }
    }

    // MARK: - Günün konuğu

    /// Bu çocuğa masal yazılabilen arkadaşlar; modlar gibi yalnızca profil ya da yaş değişince.
    @State private var availableFriends: [WorldFriend] = []

    private static func friends(for profile: UserProfile?) -> [WorldFriend] {
        let age = profile?.age ?? AgeBandResolver.mvp.upperBound
        return StoryChoiceSources.current.worldFriends(age: age).compactMap { WorldFriend(companionID: $0.id) }
    }

    private var guest: WorldFriend? {
        HomeGuest.ofTheDay(availableFriends, childID: profileManager.currentProfile?.id, on: Date())
    }

    /// "Birlikte yazalım": "Kim gelsin?" sorulmaz, sıradaki soru masalın türü.
    private func startCreation(with friend: WorldFriend) {
        MPHaptics.tap()
        app.startStoryCreation(friend: friend.companionID, zoomID: HomeMeadowZoom.guest)
    }

    // MARK: - Yeni bir masal yaz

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

    /// Resimli üç mod karosu yan yana (27 Kasım 2026); en büyük yazıda liste satırları.
    private var modeSection: some View {
        HomeBlock(title: "Yeni bir masal yaz", ink: ink) {
            if typeSize.isAccessibilitySize {
                VStack(spacing: MPSpacing.sm) {
                    ForEach(shownModes, id: \.self) { mode in
                        HomeModeRow(mode: mode, emphasized: mode == emphasizedMode) { startCreation(mode) }
                    }
                }
            } else {
                HStack(alignment: .top, spacing: MPSpacing.sm) {
                    ForEach(shownModes, id: \.self) { mode in
                        HomeModeArtTile(mode: mode, emphasized: mode == emphasizedMode, isNight: feed.isNight) {
                            startCreation(mode)
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func startCreation(_ mode: StoryMode) {
        MPHaptics.tap()
        // En büyük yazıda karo yok, satır var: olağan geçiş.
        app.startStoryCreation(mode: mode,
                               zoomID: typeSize.isAccessibilitySize ? nil : HomeModeArtTile.zoomID(mode))
    }

    // MARK: - Devam et

    /// Kitaplığın yarım kitapları (`LibraryShelfModel`); bu akşamın kartındaki
    /// masal tekrar edilmez.
    @State private var halfRead: [LibraryItem] = []

    /// Çocuğun süren serisi; o bölüm zaten çayırdaysa ya da yarımsa ikinci kez yazılmaz.
    private var seriesState: SeriesManager.CardState? {
        guard let child = profileManager.currentProfile?.id, let state = series.cardState(for: child) else { return nil }
        if case .ready(let storyID, _, _) = state, visibleBookIDs.contains(storyID) { return nil }
        return state
    }

    private var continueRows: [HomeContinue.Row] {
        let ready = seriesState.map { state in
            if case .ready = state { return true }
            return false
        }
        return HomeContinue.rows(books: halfRead.map(\.id), seriesReady: ready)
    }

    private var continueSection: some View {
        HomeBlock(title: "Devam et", ink: ink, onAll: { app.router.tab = .library }) {
            VStack(spacing: MPSpacing.md) {
                ForEach(continueRows, id: \.self) { row in
                    switch row {
                    case .book(let id):
                        if let item = halfRead.first(where: { $0.id == id }) { halfReadRow(item) }
                    case .series:
                        if let seriesState { seriesRow(seriesState) }
                    }
                }
            }
        }
    }

    private func halfReadRow(_ item: LibraryItem) -> some View {
        HomeContinueRow(art: item.art, title: item.title, note: item.pageLabel, progress: item.progress,
                        hidesNote: level == .little, ink: ink, zoomID: item.id.uuidString,
                        label: "\(item.title), \(item.pageLabel)", hint: "Kaldığın yerden devam eder") {
            app.readerZoomID = item.id
            openHalfRead(item)
        }
    }

    @ViewBuilder private func seriesRow(_ state: SeriesManager.CardState) -> some View {
        if let child = profileManager.currentProfile?.id {
            let art = seriesArt(child: child, state: state)
            switch state {
            case .ready(_, let episode, let title):
                HomeContinueRow(art: art, title: title, note: SeriesCopy.readyTitle(episode), ink: ink,
                                label: SeriesCopy.readyAccessibility(episode, title), hint: "") { openSeries(child) }
            case .waiting(let episode, let title):
                HomeContinueRow(art: art, title: title, note: SeriesCopy.waitingTitle(episode), ink: ink,
                                label: SeriesCopy.waitingAccessibility(episode, title),
                                hint: SeriesCopy.waitingNote) { openSeries(child) }
            case .locked(let episode, let title):
                HomeContinueRow(art: art, title: title, note: SeriesCopy.lockedTitle(episode), ink: ink,
                                label: SeriesCopy.lockedAccessibility(episode, title), hint: SeriesCopy.lockedHint) {
                    app.unlock(.seriesStories, usage: .seriesEpisode(episode)) { openSeries(child) }
                }
            }
        }
    }

    /// Serinin kapağı: hazır bölümün, yoksa ilk masalın kapağı.
    private func seriesArt(child: UUID, state: SeriesManager.CardState) -> MPBookCover.Art {
        var title = ""
        var ids = [series.openSeries(for: child)?.firstStoryID].compactMap { $0 }
        switch state {
        case .ready(let storyID, _, let name):
            ids.insert(storyID, at: 0)
            title = name
        case .waiting(_, let name), .locked(_, let name):
            title = name
        }
        return ids.lazy.compactMap(storyManager.getStory(id:)).first.map(LibraryShelfModel.coverArt)
            ?? .title(title, tone: .peach, modeSymbol: nil, worldSymbol: "pawprint")
    }

    /// 18 · Seri masal; bölüm oradan okunur.
    private func openSeries(_ child: UUID) {
        series.refreshUnlocks(for: child)
        app.router.openKidPage(.series(child))
    }

    private func openHalfRead(_ item: LibraryItem) {
        switch item.kind {
        case .story:
            guard let story = storyManager.getStory(id: item.id) else { return }
            app.read(story)
        case .classic:
            guard let tale = ClassicsLibrary.shared.tale(item.id) else { return }
            app.readClassic(tale)
        }
    }

    private func refreshHalfRead() {
        let profile = profileManager.currentProfile
        let stories = MPStoryGate.visible(storyManager.stories).filter { $0.belongs(to: profile) && ($0.mpProgress > 0 || MPContinueReading.isResumable($0)) && $0.mpProgress < 1 }
        let library = ClassicsLibrary.shared
        let classics: [(tale: ClassicTale, fraction: Double, openedAt: Date)] = ClassicProgressStore.shared.entries.compactMap { id, entry in
            guard !entry.isFinished, entry.fraction > 0, entry.fraction < 1 else { return nil }
            return library.tale(id).map { (tale: $0, fraction: entry.isFinished ? 1 : entry.fraction, openedAt: entry.openedAt) }
        }
        let model = LibraryShelfModel.build(
            stories: stories,
            isFavorite: { MPFavorites.shared.contains($0) },
            seriesTotal: { SeriesManager.shared.series(containing: $0)?.episodes.count },
            classics: classics, locale: interfaceLocale)
        let heroID = recoveredStory?.id ?? firstStory?.id ?? feed.featuredBookID
        let entries = ClassicProgressStore.shared.entries
        let items = model.continueItems(limit: 7).filter { $0.id != heroID }.map { item in
            var item = item
            if item.kind == .classic, let entry = entries[item.id], entry.pageCount > 0 {
                item.page = (min(max(0, entry.resumePage ?? entry.page) + 1, entry.pageCount), entry.pageCount)
            }
            return item
        }
        if items != halfRead { halfRead = items }
        avatarID = profile.flatMap { HeroLookStore().look(for: $0.id)?.avatar }
    }

    // MARK: - Bir masal seç

    private var visibleBookIDs: Set<UUID> {
        var ids = Set(halfRead.map(\.id))
        if let hero = recoveredStory?.id ?? firstStory?.id ?? feed.featuredBookID { ids.insert(hero) }
        return ids
    }

    /// Haftanın seçkisi ve Originals tek rafta; "Hepsi" Masallar'ı açar.
    private var shelf: [ClassicItem] {
        let library = ClassicsLibrary.shared
        return HomeShelf.mix(library.weeklyPicks, library.items(in: .orijinal), hiding: visibleBookIDs)
    }

    private var shelfSection: some View {
        HomeBlock(title: "Bir masal seç", ink: ink, onAll: {
            app.router.tab = .gunluk
            app.router.masallarPath = []
        }) {
            HomeShelfRow(items: shelf, ink: ink) { item in
                app.router.tab = .gunluk
                switch item {
                case .tale(let tale): app.router.masallarPath = [.tale(tale.id)]
                case .series(let series, _): app.router.masallarPath = [.series(series.id)]
                }
            }
        }
    }
}

#Preview("11 · Ana sayfa") {
    HomeView()
        .environmentObject(MPAppState())
        .environmentObject(MPSettingsStore.shared)
}
