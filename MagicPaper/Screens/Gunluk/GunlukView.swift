import SwiftUI

/// Günlük içindeki sayfalar.
enum GunlukRoute: Hashable {
    /// `nil`: hepsi. Yaş bandı Kategoriler'den gelir.
    case shelf(ClassicShelf?, MPAgeRange? = nil)
    case search
    case tale(UUID)
    case series(UUID)
    /// Çocuk sayfaları (`MPKidRoute`) bu sekmede açılırsa.
    case kid(MPKidRoute)
}

/// Günlük · ücretsiz masallar (FAZ 20, `Gunluk`).
///
/// 26 Aralık 2026 (Batuhan): tepede öne çıkan kitaplar (`FeaturedBooksScene`), altında
/// seçili masal ve "Masalı oku", raf çipleri, aynı ölçüde kapak rafları (Original, seçki,
/// klasikler, Anadolu, fabllar, uyku vakti) ve "Kendi masalını yaz" satırı.
struct GunlukView: View {
    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var library = ClassicsLibrary.shared
    @EnvironmentObject private var settings: MPSettingsStore
    @State private var showCategories = false
    @State private var featured = 0
    @State private var isNight = KidNight.isNight()
    @State private var scroll = HillScroll()

    private static let scene: CGFloat = 140

    /// Tepe ve raflar; `body`'den ayrı, derleyici tek ifadede zorlanmasın.
    private func page(_ slides: [ClassicHeaderSlide]) -> some View {
        HillPaperPage(sky: .kid(MP.C.Pages.tales, isNight: isNight, scene: Self.scene),
                      sceneHeight: Self.scene, apron: 6, spacing: MPSpacing.xxxl,
                      bottomPadding: GunlukLayout.bottomClearance, rises: true, scroll: scroll) {
            titleBar
        } scene: { stage in
            FeaturedBooksScene(slides: slides, position: $featured, stage: stage, isNight: isNight) {
                app.readClassic($0)
            }
        } content: {
            VStack(alignment: .leading, spacing: MPSpacing.xl) {
                featuredWords(slides)
                shelfChips
            }
            // MagicPaper Original: boşsa hiç çizilmez.
            shelfSection(.orijinal)
            weeklySection(without: slides)
            shelfSection(.klasikler)
            shelfSection(.anadolu)
            shelfSection(.fabllar)
            bedtimeSection
            HomeListRow(systemImage: "wand.and.sparkles", tone: .lav, title: "Kendi masalını yaz",
                        subtitle: "Adınla, sevdiklerinle yepyeni bir masal", hint: "Yeni bir masal yazar") {
                MPHaptics.tap()
                app.startStoryCreation()
            }
        }
    }

    var body: some View {
        // Bir kez hesaplanır: vitrin de seçki de aynı slaytlara bakar.
        let slides = library.headerSlides(isBedtime: isBedtime, includesResume: false)
        return NavigationStack(path: $app.router.masallarPath) {
            page(slides)
            .mpKidNight($isNight)
            .onAppear(perform: scrollToTarget)
            .onChange(of: app.router.masallarScrollTarget) { _, _ in scrollToTarget() }
            // Sekmeye yeniden dokunmak: açık sayfalar kapanır, sayfa başa döner.
            .onChange(of: app.router.tabReselections) { _, _ in
                guard app.router.tab == .gunluk else { return }
                if app.router.masallarPath.isEmpty { scroll.go() } else { app.router.masallarPath = [] }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: GunlukRoute.self) { route in
                destination(route)
            }
        }
        .sheet(isPresented: $showCategories) {
            GunlukCategoriesView { shelf, band in
                showCategories = false
                app.router.masallarPath = [.shelf(shelf, band)]
            }
            .mpSheet(.full)
        }
    }

    @ViewBuilder
    private func destination(_ route: GunlukRoute) -> some View {
        switch route {
        case .shelf(let shelf, let band):
            GunlukShelfView(shelf: shelf, ageBand: band, path: $app.router.masallarPath)
        case .search:
            GunlukShelfView(shelf: nil, startsSearching: true, path: $app.router.masallarPath)
        case .tale(let id):
            if let tale = library.tale(id) {
                ClassicDetailView(tale: tale, path: $app.router.masallarPath)
            }
        case .series(let id):
            if let series = library.catalog.series(id) {
                ClassicSeriesView(series: series, path: $app.router.masallarPath)
            }
        case .kid(let page):
            KidPageView(route: page)
        }
    }

    /// "Bu haftanın seçkisi" bölümü; zilden açılınca buraya kaydırılır.
    static let weeklyAnchor = "gunluk-weekly"

    private var titleBar: some View {
        MPKidTabHeader(title: "Masallar") {
            MPCircleButton(systemImage: "magnifyingglass", accessibilityLabel: "Masal ara") {
                app.router.searchReturnsHome = false
                app.router.masallarPath.append(.search)
            }
        }
    }

    /// Ortadaki kitabın adı ve sayfanın tek ana düğmesi. Noktalar VoiceOver'da ayarlanır:
    /// yukarı aşağı kaydırınca öne çıkan masal değişir.
    @ViewBuilder
    private func featuredWords(_ slides: [ClassicHeaderSlide]) -> some View {
        if !slides.isEmpty {
            let index = FeaturedOrder.slide(at: featured, count: slides.count)
            let slide = slides[index]
            HillWords(eyebrow: slide.eyebrow, title: slide.tale.title, note: slide.tale.fullMeta) {
                VStack(spacing: MPSpacing.lg) {
                    if slides.count > 1 {
                        MPPageDots(count: slides.count, current: index, onDark: isNight)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Öne çıkan masallar")
                            .accessibilityValue("\(index + 1) / \(slides.count), \(slide.tale.title)")
                            .accessibilityAdjustableAction { direction in
                                switch direction {
                                case .increment: featured += 1
                                case .decrement: featured -= 1
                                @unknown default: break
                                }
                            }
                    }
                    HillMainButton(title: "Masalı oku") {
                        app.readerZoomID = slide.tale.id
                        app.readClassic(slide.tale)
                    }
                    .accessibilityHint("\(slide.tale.title) masalını okuyucuda açar")
                }
            }
        }
    }

    // MARK: - Raf çipleri

    /// Bütün raflar başlığın altında tek satırda; "Tüm raflar" kategorileri
    /// ve yaş seçimini açar.
    private var shelfChips: some View {
        GunlukRow(spacing: MPSpacing.sm) {
            GunlukShelfChip(title: "Tüm raflar", symbol: "square.grid.2x2", tone: .gray) {
                showCategories = true
            }
            .accessibilityHint("Kategorileri ve yaş seçimini açar")
            ForEach(Self.doorShelves) { shelf in
                GunlukShelfChip(title: shelf.chipTitle, symbol: shelf.symbol, tone: shelf.tone) {
                    app.router.masallarPath.append(.shelf(shelf))
                }
                .accessibilityLabel("\(shelf.chipTitle), \(count(shelf)) masal")
            }
        }
    }

    private static let doorShelves: [ClassicShelf] = [.klasikler, .anadolu, .fabllar, .uyku, .seriler]

    private func count(_ shelf: ClassicShelf) -> Int {
        library.items(in: shelf).count + (shelf == .uyku ? library.originals(in: .uyku).count : 0)
    }

    private var isBedtime: Bool { MPBedtime.isBedtime(settings: settings) }

    // MARK: - Raflar


    /// Bekleyen bölüme kaydırır ve isteği boşaltır.
    private func scrollToTarget() {
        guard let target = app.router.masallarScrollTarget else { return }
        app.router.masallarScrollTarget = nil
        scroll.go(target)
    }

    /// Vitrindeki masalları seçki tekrarlamaz.
    private func weeklySection(without slides: [ClassicHeaderSlide]) -> some View {
        let shown = Set(slides.map(\.tale.id))
        return TimelineView(.periodic(from: .now, by: 60)) { _ in
            let picks = library.weeklyPicks.filter { !shown.contains($0.id) }
            if !picks.isEmpty {
                GunlukSection(title: "Bu haftanın seçkisi", subtitle: "Editörün bu hafta için seçtikleri") {
                    GunlukRow {
                        ForEach(picks) { item in
                            ClassicShelfCard(item: item, width: Self.coverWidth, height: Self.coverHeight) { open(item) }
                        }
                    }
                }
                .id(Self.weeklyAnchor)
            }
        }
    }

    /// Bütün rafların kapak ölçüsü: kitap her rafta aynı boyda durur.
    private static let coverWidth: CGFloat = 128
    private static let coverHeight: CGFloat = 176

    @ViewBuilder
    private func shelfSection(_ shelf: ClassicShelf) -> some View {
        let items = library.items(in: shelf)
        if !items.isEmpty {
            GunlukSection(title: shelf.title, subtitle: shelf.subtitle,
                          action: { app.router.masallarPath.append(.shelf(shelf)) },
                          titleArt: shelf.titleArt) {
                GunlukRow {
                    ForEach(items) { item in
                        ClassicShelfCard(item: item, width: Self.coverWidth, height: Self.coverHeight) { open(item) }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var bedtimeSection: some View {
        let items = library.items(in: .uyku)
        let originals = library.originals(in: .uyku)
        if !items.isEmpty || !originals.isEmpty {
            GunlukSection(title: ClassicShelf.uyku.title, subtitle: ClassicShelf.uyku.subtitle,
                          action: { app.router.masallarPath.append(.shelf(.uyku)) }) {
                // Boyalı kapaklar önde; çizimi bekleyen orijinaller sonda.
                GunlukRow {
                    ForEach(items) { item in
                        ClassicShelfCard(item: item, width: Self.coverWidth, height: Self.coverHeight) { open(item) }
                    }
                    ForEach(originals) { original in
                        ClassicShelfCard(title: original.story.title, meta: original.meta, cover: original.cover.cover,
                                         focus: original.cover.coverFocus, width: Self.coverWidth, height: Self.coverHeight) {
                            app.readOriginal(original.story)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Gezinme

    private func open(_ item: ClassicItem) {
        switch item {
        case .tale(let tale): app.router.masallarPath.append(.tale(tale.id))
        case .series(let series, _): app.router.masallarPath.append(.series(series.id))
        }
    }
}
