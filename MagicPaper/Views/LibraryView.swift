import SwiftUI

/// Kitaplık sekmesi (tepe: 26 Aralık 2026; sade hâli: 30 Aralık 2026, Batuhan).
///
/// Çocuğun kendi masalları ve açtığı klasikler, tek yerde. Tepede Ragi ve yarım kalan
/// kitap (`LibraryHillScene`), altında "Okumaya devam et"; sonra kalan kitaplar tek duvarda,
/// son okunan önde, iki sütun. Süzgeç ve bölüm yok; kitap çoksa büyüteç arama açar.
///
/// Kendi masalına dokununca Masal aksiyonları (17), klasiğe dokununca okuyucu.
/// İçerik `LibraryShelfModel`'den gelir ve yalnızca veri değişince kurulur.
struct LibraryView: View {
    @Environment(\.locale) private var interfaceLocale
    @Environment(\.dynamicTypeSize) private var typeSize
    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var settings: MPSettingsStore
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @ObservedObject private var profileManager = ProfileManager.shared
    @ObservedObject private var series = SeriesManager.shared
    @ObservedObject private var classicProgress = ClassicProgressStore.shared
    @ObservedObject private var favorites = MPFavorites.shared

    @State private var model = LibraryShelfModel.empty
    @State private var query = ""
    @State private var width: CGFloat = 390
    /// Arama kutusu yalnızca büyütece dokununca açılır (Faz 7).
    @State private var searching = false
    @FocusState private var searchFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// İlk kitabın boş kitaplığa konması: çocuk başına bir kez.
    @State private var firstBookRun = 0
    @State private var firstBookWaits = false
    @State private var scroll = HillScroll()

    private static let scene: CGFloat = 112
    private static let searchAnchor = "library-search"
    private var ink: HomeInk { .day }

    /// Yarım kalan son kitap: yalnız tepede durur, duvarda yinelenmez.
    private var halfRead: LibraryItem? { model.continueItems().first }
    /// Tepedeki kitap: yarım kalan, yoksa en son okunan.
    private var hillBook: LibraryItem? { halfRead ?? model.items.first }

    /// Tepe, sözler ve raf. `body`'den ayrı: tek ifadede derleyici türleri çözemiyor.
    private var page: some View {
        HillPaperPage(sky: RoomSky(color: MP.C.Pages.library),
                      sceneHeight: Self.scene, apron: 8, spacing: MPSpacing.xxxl,
                      // Son sıra yüzen alt çubuğun arkasında kalmasın.
                      bottomPadding: GunlukLayout.bottomClearance, column: PageWidth.shelfColumn, rises: true, scroll: scroll) {
            titleBar
        } scene: { stage in
            LibraryHillScene(book: hillBook, stage: stage, isZoomSource: !isSearching && halfRead != nil,
                             cheers: firstBookRun) {
                open($0, continuing: true)
            } menu: {
                quickActions($0)
            }
        } content: {
            if model.isEmpty {
                emptyLibrary
            } else {
                words
                shelf
            }
        }
    }

    var body: some View {
        page
        // Sekmeye yeniden dokununca başa döner.
        .onChange(of: app.router.tabReselections) { _, _ in if app.router.tab == .library { scroll.go() } }
        .scrollDismissesKeyboard(.immediately)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        // İçerik kaydırırken değil, veri değişince kurulur.
        .onAppear {
            refresh()
            landFirstBook()
        }
        .onChange(of: interfaceLocale) { _, _ in refresh() }
        .onChange(of: storyManager.stories) { _, _ in refresh() }
        .onChange(of: app.showStoryCreation) { _, open in if !open { landFirstBook() } }
        .onChange(of: app.bookmark) { _, _ in landFirstBook() }
        .onChange(of: favorites.ids) { _, _ in refresh() }
        .onChange(of: classicProgress.entries) { _, _ in refresh() }
        .onReceive(NotificationCenter.default.publisher(for: .mpStoryUsageChanged)) { _ in refresh() }
        .onChange(of: profileManager.currentProfile?.id) { _, _ in
            query = ""
            searching = false
            searchFocused = false
            refresh()
        }
    }

    private var isSearching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }

    // MARK: - Üst bölüm

    private var titleBar: some View {
        MPKidTabHeader(title: "Kitaplık") {
            if !model.isEmpty, LibraryShelfModel.showsFinding(itemCount: model.items.count) { searchButton }
        }
    }

    /// Yarım kitap varsa kaldığın yer ve sayfanın tek ana düğmesi; yoksa sakin özet.
    @ViewBuilder
    private var words: some View {
        if let book = halfRead {
            HillWords(eyebrow: "Kaldığın yerden", title: book.title, note: book.pageLabel) {
                HillMainButton(title: "Okumaya devam et") {
                    app.readerZoomID = book.id
                    open(book, continuing: true)
                }
                .accessibilityHint("\(book.title), \(book.pageLabel)")
            }
        } else {
            HillWords(title: summary)
        }
    }

    /// "5 masalın, 2 klasik": sayar, baskı yapmaz (CLAUDE.md §7).
    private var summary: String {
        var parts: [String] = []
        if model.storyCount > 0 { parts.append("\(model.storyCount) masalın") }
        if model.classicCount > 0 { parts.append("\(model.classicCount) klasik") }
        return parts.joined(separator: ", ") + " burada"
    }

    // MARK: - Kitaplarım

    @ViewBuilder
    private var shelf: some View {
        // Arama her kitaba bakar; aramazken tepedeki yarım kitap duvarda yinelenmez.
        let items = model.items(for: .all, query: query).filter { isSearching || $0.id != halfRead?.id }
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            if searching || !query.isEmpty {
                LibrarySearchField(text: $query, focused: $searchFocused)
                    .frame(maxWidth: PageWidth.textColumn)
                    .id(Self.searchAnchor)
                    .transition(reduceMotion ? .opacity : .mpSearchGrow)
            }
            if !items.isEmpty {
                MPSectionHeader(title: "Kitaplarım")
                bookGrid(items)
            } else if isSearching {
                noMatch
            }
        }
    }

    @ViewBuilder
    private func bookGrid(_ items: [LibraryItem]) -> some View {
        // İlk kitap yukarıdan döner gelir ve boş kitaplığa basılır.
        MPClock(run: firstBookRun, seconds: MP.M.FirstBookBeat.total, waits: firstBookWaits) { t in
            let f = firstBookRun > 0 || firstBookWaits ? LandingMotion.frame(at: t) : LandingFrame()
            covers(items)
                .scaleEffect(x: f.scaleX, y: f.scaleY, anchor: .bottom)
                .rotationEffect(.radians(f.angle))
                .offset(y: f.lift * Self.landingHeight)
                .opacity(f.opacity)
        }
    }

    /// İlk kitabın düştüğü yükseklik.
    private static let landingHeight: Double = 220

    private func covers(_ items: [LibraryItem]) -> some View {
        LibraryCoverGrid(items: items, pageWidth: width, column: PageWidth.shelfColumn, wide: true,
                         open: { open($0) }, menu: { quickActions($0) }, tone: shelfTone)
    }

    /// Büyüteç: arama kutusunu açar ya da kapatıp aramayı temizler.
    private var searchButton: some View {
        MPCircleButton(systemImage: searching ? "xmark" : "magnifyingglass",
                       accessibilityLabel: searching ? "Aramayı kapat" : "Kitap ara") {
            withAnimation(reduceMotion ? MP.M.easeOut : MP.M.spring) {
                if searching { query = ""; searching = false } else { searching = true }
            }
            searchFocused = searching
            // Kutu tepenin altında: açılınca görünür yere gelir.
            if searching { scroll.go(Self.searchAnchor) }
        }
    }

    /// Çocuğun yıldızla aldığı kitaplık rengi (Faz 9; raf kalkınca kapakların
    /// alt kenarında); varsayılansa `nil`.
    private var shelfTone: MPWorldTone? {
        guard settings.collectionEnabled, let id = profileManager.currentProfile?.id else { return nil }
        let item = MPStarWalletStore().wallet(for: id).equippedItem(.shelf)
        return item == .defaultShelf ? nil : item.tone
    }

    /// Arama boş döndü. Ragi zaten yukarıda; burada yalnızca söz.
    private var noMatch: some View {
        VStack(spacing: MPSpacing.md) {
            Text("Eşleşen kitap yok").mpText(.section).foregroundStyle(ink.title)
            Text("\u{201C}\(query)\u{201D} için bir şey bulamadık. Başka bir sözcük dene.")
                .mpText(.body).foregroundStyle(ink.muted).multilineTextAlignment(.center)
            MPButton(title: "Aramayı temizle", kind: .secondary, size: .small) { query = "" }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, MPSpacing.xxl)
    }

    // MARK: - Boş kitaplık

    @ViewBuilder
    private var emptyLibrary: some View {
        HillWords(title: "Rafın hazır", note: "Yazdığın ve okuduğun masallar burada durur.") {
            HillMainButton(title: "İlk masalını yaz") { app.startStoryCreation() }
        }
        let waiting = Array(ClassicsLibrary.shared.items(in: .klasikler).prefix(6))
        if !waiting.isEmpty {
            GunlukSection(title: "Okumayı bekleyen kitaplar", action: { app.router.tab = .gunluk }) {
                GunlukRow {
                    ForEach(waiting) { item in
                        ClassicShelfCard(item: item, width: 128, height: 176) { openWaiting(item) }
                    }
                }
            }
        }
    }

    private func openWaiting(_ item: ClassicItem) {
        MPHaptics.tap()
        switch item {
        case .tale(let tale): app.readClassic(tale)
        case .series(let series, _):
            app.router.masallarPath = [.series(series.id)]
            app.router.tab = .gunluk
        }
    }

    // MARK: - Kapak menüsü

    /// Kapağa basılı tutunca açılan kısa menü: okuma ve favori. Yazdır ve sil
    /// burada yok: ebeveyn kapısı isteyen işlemler "Masal ayrıntıları"nda
    /// (`StoryActionsSheet`) kalır. Sistem menüsü ikonu yalnızca
    /// `Label(systemImage:)` ile alır, `MPIcon` burada kullanılamaz.
    @ViewBuilder
    private func quickActions(_ item: LibraryItem) -> some View {
        Button { open(item, continuing: true) } label: {
            Label(item.isPartlyRead ? "Okumaya devam et" : "Okumaya başla", systemImage: "book")
        }
        if item.kind == .story {
            if item.progress > 0 {
                Button { readFromStart(item) } label: {
                    Label("Baştan oku", systemImage: "arrow.counterclockwise")
                }
            }
            Button { toggleFavorite(item) } label: {
                Label(item.isFavorite ? "Favorilerden çıkar" : "Favorilere ekle",
                      systemImage: item.isFavorite ? "heart.slash" : "heart")
            }
            Divider()
            Button { open(item) } label: {
                Label("Masal ayrıntıları", systemImage: "ellipsis.circle")
            }
        }
    }

    private func readFromStart(_ item: LibraryItem) {
        guard let story = storyManager.getStory(id: item.id) else { return }
        app.read(story, fromStart: true)
    }

    private func toggleFavorite(_ item: LibraryItem) {
        let now = favorites.toggle(item.id)
        MPHaptics.selection()
        app.showToast(now ? "Favorilere eklendi" : "Favorilerden çıkarıldı", symbol: "heart.fill")
    }

    // MARK: - Açma

    private func open(_ item: LibraryItem, continuing: Bool = false) {
        switch item.kind {
        case .story:
            guard let story = storyManager.getStory(id: item.id) else { return }
            // Devam kartı doğrudan okuyucuya; duvardaki kapak seçenekleri açar.
            if continuing { app.read(story) } else { app.actionsStory = story }
        case .classic:
            guard let tale = ClassicsLibrary.shared.tale(item.id) else { return }
            app.readClassic(tale)
        }
    }

    // MARK: - İlk kitap

    /// Kitaplıkta ilk ve tek kitap varsa bir kez kutlanır. Okuyucu ya da yazma
    /// ekranı üstteyken beklenir: an görünmeden harcanmaz.
    private func landFirstBook() {
        guard let child = profileManager.currentProfile?.id, model.items.count == 1,
              app.readerStory == nil, !app.showStoryCreation else { return }
        let key = "mp_firstBookLanded_" + child.uuidString
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        guard !reduceMotion else { return }
        firstBookWaits = true
        Task { @MainActor in
            firstBookRun += 1
            try? await Task.sleep(for: .seconds(MP.M.FirstBookBeat.hit))
            MPHaptics.success()
            MPSound.play(.ready)
        }
    }

    // MARK: - Veri

    /// Raf süzgeci en başta: "hangi masallar var" sorusunun cevabını o verir;
    /// raflar, süzgeç ve arama o cevabın üstünde çalışır.
    private func refresh() {
        let profile = profileManager.currentProfile
        let stories = MPStoryGate.visible(storyManager.stories)
            .filter { $0.belongs(to: profile) }
        let library = ClassicsLibrary.shared
        classicProgress.reload()
        let classics = classicProgress.entries.compactMap { id, entry in
            library.tale(id).map { (tale: $0, fraction: entry.isFinished ? 1 : entry.fraction, openedAt: entry.openedAt) }
        }
        let next = LibraryShelfModel.build(
            stories: stories,
            isFavorite: { favorites.contains($0) },
            seriesTotal: { series.series(containing: $0)?.episodes.count },
            // En çok okunan masal (15 Aralık 2026): alt satırda, sayısız.
            mostRead: profile.flatMap { StoryUsageStore().mostRead(among: stories, for: $0.id)?.storyID },
            classics: classics, locale: interfaceLocale)
        if next != model { model = next }
    }
}

#Preview("Kitaplık") {
    LibraryView()
        .environmentObject(MPAppState())
        .environmentObject(MPSettingsStore.shared)
}
