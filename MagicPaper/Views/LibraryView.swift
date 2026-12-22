import SwiftUI

/// Kitaplık sekmesi (yenileme: 20 Ekim 2026; zaman çizgisi: 21 Ekim 2026).
///
/// Çocuğun kendi masalları ve Günlük'ten açtığı klasikler, tek yerde. Dil
/// Ana sayfa ve Benim köşem'le aynı: beyaz sayfa, sert alt kenarlı yüzeyler,
/// ekranın tek Ragi'si. Kapaklar `MPBookCover`, hepsi aynı ölçüde.
///
/// Düzen (13 Kasım 2026, Batuhan: raf sistemi kalktı): başlık ve arama ·
/// Ragi'nin özeti · "Kaldığın yerden" · Serim · süzgeç çipleri · sayaç ve
/// sıra menüsü · üç sütunlu kapak duvarı. Varsayılan sıra son okunan; küçük
/// menüden yeni yazılan ya da ada göre. Ne zaman okunduğu kapağın altında
/// ("Dün · 4 dk"). Çip ve arama aynı diziyi daraltır.
///
/// Sadeleşme (26 Kasım 2026, Batuhan: "karışık görünüyor, daha basit ve
/// erişilebilir olsun"): "Kaldığın yerden" kartları yerine tek "Yarım kalanlar"
/// rafı (kapağın altında ilerleme çizgisi); çipler üçe indi (Tümü · Masallarım
/// · Klasikler), sıra menüsü kalktı (hep son okunan önde); kapak duvarı iki
/// sütun, adlar kapağın altında okunur boyda.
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
    @State private var filter: LibraryFilter = .all
    @State private var width: CGFloat = 390
    /// Arama kutusu yalnızca büyütece dokununca açılır (Faz 7).
    @State private var searching = false
    @FocusState private var searchFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var chipPillow
    /// İlk kitabın boş kitaplığa konması: çocuk başına bir kez.
    @State private var firstBookRun = 0
    @State private var firstBookWaits = false

    var body: some View {
        MPTabScroll(tab: .library) {
            VStack(alignment: .leading, spacing: MPSpacing.xxxl) {
                titleBar.homeEntrance(0)
                if model.isEmpty {
                    emptyLibrary.homeEntrance(1)
                } else {
                    // Faz 7: Ragi ve kısa özet, sonra "Kaldığın yerden"in tek evi;
                    // arama ve süzgeç Kitaplarım'ın başlığında.
                    greeting
                        .homeEntrance(1)
                    shelf
                }
            }
            .padding(.horizontal, MPSpacing.screenH)
            // Son sıra yüzen alt çubuğun arkasında kalmasın.
            .padding(.bottom, GunlukLayout.bottomClearance)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(MPColor.backgroundSurface.ignoresSafeArea())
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
            filter = .all
            refresh()
        }
    }

    /// Süzgeç ve arama yokken öne çıkanlar ("Kaldığın yerden", Serim) görünür.
    private var isBrowsing: Bool {
        filter == .all && query.trimmingCharacters(in: .whitespaces).isEmpty
    }

    // MARK: - Üst bölüm

    private var titleBar: some View {
        MPKidTabHeader(title: "Kitaplık", eyebrow: "Sizin masallarınız ve okuduklarınız") {
            if !model.isEmpty, LibraryShelfModel.showsFinding(itemCount: model.items.count) { searchButton }
        }
        .padding(.top, MPSpacing.lg)
    }

    /// Ekranın tek Ragi'si: kitap okur, yanında kitaplığın sakin özeti.
    private var greeting: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: MPSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .center, spacing: MPSpacing.md))
        return layout {
            RagiGreeting(mascot: .reading, width: 64)
                // İlk kitap yerine konunca Ragi de sevinir.
                .modifier(FirstBookCheer(run: firstBookRun))
            // Dokunulmayan söz kart değil, konuşma balonu (Faz 7: kart içinde kart yok).
            SpeechBubble(text: summary, style: .supporting)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    /// "5 masalın, 2 klasik": sayar, baskı yapmaz (CLAUDE.md §7).
    private var summary: String {
        var parts: [String] = []
        if model.storyCount > 0 { parts.append("\(model.storyCount) masalın") }
        if model.classicCount > 0 { parts.append("\(model.classicCount) klasik") }
        return parts.joined(separator: ", ") + " burada."
    }

    private var chips: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: MPSpacing.sm) {
                    ForEach(model.availableFilters) { option in
                        GunlukChip(title: option.chipTitle, isSelected: filter == option, pillow: chipPillow) {
                            select(option)
                        }
                        .accessibilityLabel(option.title)
                        .id(option)
                    }
                }
                .padding(.horizontal, MPSpacing.screenH)
            }
            .padding(.horizontal, -MPSpacing.screenH)
            // Rafın "Tümü" bağlantısıyla seçilen çip kenarda yarım kalmasın.
            .onChange(of: filter) { _, selected in
                withAnimation(MP.M.gated(MP.M.easeOut)) { proxy.scrollTo(selected, anchor: .center) }
            }
        }
    }

    private func select(_ option: LibraryFilter) {
        guard option != filter else { return }
        MPHaptics.selection()
        withAnimation(reduceMotion ? MP.M.easeOut : MP.M.spring) { filter = option }
    }

    // MARK: - Öne çıkanlar

    /// Yalnızca süzgeçsiz, aramasız görünümde: yarım kalan kitap ve açık seri.
    @ViewBuilder
    private var highlights: some View {
        // Yarım kitaplar doğrudan kaldıkları sayfayı açar.
        let continuing = model.continueItems(limit: model.items.count)
        if !continuing.isEmpty {
            VStack(alignment: .leading, spacing: MPSpacing.md) {
                MPSectionHeader(title: "Yarım kalanlar")
                GunlukRow {
                    ForEach(continuing) { item in
                        LibraryHalfReadCover(item: item, width: Self.halfReadWidth) { open(item, continuing: true) }
                    }
                }
            }
            .homeEntrance(3)
        }

        if let child = profileManager.currentProfile?.id, series.openSeries(for: child) != nil {
            HomeSection(title: "Serim") { SeriesCard(childID: child) }
                .homeEntrance(4)
        }
    }

    // MARK: - Kitaplarım

    @ViewBuilder
    private var shelf: some View {
        let items = model.items(for: filter, query: query)
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            if searching || !query.isEmpty {
                LibrarySearchField(text: $query, focused: $searchFocused)
                    .transition(reduceMotion ? .opacity : .mpSearchGrow)
            }
            MPSectionHeader(title: "Kitaplarım", note: "\(items.count)", noteSpoken: "\(items.count) kitap")
            if model.availableFilters.count > 1 { chips }
            if items.isEmpty {
                noMatch
            } else {
                if isBrowsing {
                    bookSection("Yazdığımız masallar", items: items.filter {
                        $0.kind == .story && $0.progress == 0 && !$0.isPartlyRead
                    })
                    highlights
                    bookSection("Bitirdiğimiz kitaplar", items: items.filter { $0.progress >= 1 })
                    bookSection("Okumayı bekleyen kitaplar", items: items.filter {
                        $0.kind == .classic && $0.progress == 0
                    })
                } else {
                    bookGrid(items)
                }
            }
        }
        .homeEntrance(5)
    }

    @ViewBuilder
    private func bookSection(_ title: String, items: [LibraryItem]) -> some View {
        if !items.isEmpty {
            HomeSection(title: title) { bookGrid(items) }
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
        LibraryCoverGrid(items: items, pageWidth: width, wide: true,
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
        }
    }

    /// Çocuğun yıldızla aldığı kitaplık rengi (Faz 9; raf kalkınca kapakların
    /// alt kenarında); varsayılansa `nil`.
    private var shelfTone: MPWorldTone? {
        guard settings.collectionEnabled, let id = profileManager.currentProfile?.id else { return nil }
        let item = MPStarWalletStore().wallet(for: id).equippedItem(.shelf)
        return item == .defaultShelf ? nil : item.tone
    }

    /// "Yarım kalanlar" rafının kapak genişliği.
    private static let halfReadWidth: CGFloat = 112

    /// Süzgeç ya da arama boş döndü. Ragi zaten yukarıda; burada yalnızca söz.
    private var noMatch: some View {
        let searching = !query.trimmingCharacters(in: .whitespaces).isEmpty
        return VStack(spacing: MPSpacing.md) {
            Text(searching ? "Eşleşen kitap yok" : "Burada henüz kitap yok")
                .mpText(.section).foregroundStyle(MPColor.textPrimary)
            Text(searching ? "\u{201C}\(query)\u{201D} için bir şey bulamadık. Başka bir sözcük dene."
                           : "Okudukça kitapların burada toplanır.")
                .mpText(.body).foregroundStyle(MPColor.textSecondary).multilineTextAlignment(.center)
            MPButton(title: searching ? "Aramayı temizle" : "Bütün kitaplar", kind: .secondary, size: .small) {
                query = ""
                select(.all)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, MPSpacing.xxl)
    }

    // MARK: - Boş kitaplık

    private var emptyLibrary: some View {
        VStack(spacing: MPSpacing.lg) {
            MPStateView(mascot: .reading, tone: .lav, title: "Kitaplığın henüz boş",
                        message: "İlk masalını yaz. Okuduğun masallar burada birikir; klasikler Masallar sekmesinde.") {
                MPButton(title: "İlk masalını yaz", systemImage: "wand.and.sparkles") {
                    app.startStoryCreation()
                }
            }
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
        if !model.availableFilters.contains(filter) { filter = .all }
    }
}

/// İlk kitap konunca Ragi bir kez sıçrar.
private struct FirstBookCheer: ViewModifier {
    let run: Int

    func body(content: Content) -> some View {
        content.mpPose(on: run, seconds: MP.M.FirstBookBeat.total, anchor: .bottom) { t in
            MPMoment.leap(at: t - MP.M.FirstBookBeat.ragi)
        }
    }
}

#Preview("Kitaplık") {
    LibraryView()
        .environmentObject(MPAppState())
        .environmentObject(MPSettingsStore.shared)
}
