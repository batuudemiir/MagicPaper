import SwiftUI

/// Günlük içindeki sayfalar.
enum GunlukRoute: Hashable {
    /// `nil`: bütün masallar.
    case shelf(ClassicShelf?)
    case search
    case tale(UUID)
    case series(UUID)
    /// Çocuk sayfaları (`MPKidRoute`) bu sekmede açılırsa.
    case kid(MPKidRoute)
}

/// Masallar sekmesi (karar: 30 Aralık 2026, Batuhan: "make simple"): tepede MagicPaper
/// Originals'ın büyük kapakları, altında beş raf ve bütün öbür masallar. Her şey bir kapak ve
/// adı; dokunulan kitap açılan sayfanın tepesine uçar (`BookFlights`).
struct GunlukView: View {
    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var library = ClassicsLibrary.shared
    @StateObject private var flights = BookFlights()
    @State private var scroll = HillScroll()
    @State private var width: CGFloat = 390

    /// Kapakların tepeye değdiği yer: gök kapakların üst yarısını sarar.
    private static let sky: CGFloat = 84

    /// Tepe ve raflar; `body`'den ayrı, derleyici tek ifadede zorlanmasın.
    private var page: some View {
        // Kapaklar göğün içinden başlar, adları kâğıtta yazar; büyük yazıda aşağı uzar.
        let stage = RoomStage(width: width, scene: Self.sky, apron: 0)
        return HillPaperPage(sky: RoomSky(color: MP.C.Pages.tales), sceneHeight: Self.sky, spacing: MPSpacing.xxxl,
                             bottomPadding: GunlukLayout.bottomClearance, column: PageWidth.shelfColumn, rises: true, scroll: scroll) {
            VStack(alignment: .leading, spacing: MPSpacing.md) {
                titleBar
                OriginalsLogo()
            }
        } scene: { _ in
            Color.clear
        } content: {
            OriginalsRow(items: library.featuredOriginals, pageWidth: width, unit: stage.unit)
                .padding(.top, -(stage.height + MPSpacing.lg))
            ShelfMarksRow(marks: ShelfMark.allCases.filter { !library.items(in: $0.shelf).isEmpty })
            GunlukSection(title: "Daha çok masal") { BookGrid(items: library.otherTales) }
                .id(Self.otherTalesAnchor)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    var body: some View {
        NavigationStack(path: $app.router.masallarPath) {
            page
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
        .overlay { BookFlightLayer(flights: flights) }
        .environmentObject(flights)
    }

    @ViewBuilder
    private func destination(_ route: GunlukRoute) -> some View {
        switch route {
        case .shelf(let shelf):
            GunlukShelfView(shelf: shelf, path: $app.router.masallarPath)
        case .search:
            ClassicSearchView(path: $app.router.masallarPath)
        case .tale(let id):
            if let tale = library.tale(id) {
                ClassicDetailView(tale: tale, path: $app.router.masallarPath, arrivesFlying: flights.isFlying(id))
            }
        case .series(let id):
            if let series = library.catalog.series(id) {
                ClassicSeriesView(series: series, path: $app.router.masallarPath, arrivesFlying: flights.isFlying(id))
            }
        case .kid(let page):
            KidPageView(route: page)
        }
    }

    /// "Daha çok masal" haftanın seçkisiyle başlar; zil buraya kaydırır.
    static let otherTalesAnchor = "gunluk-others"

    private var titleBar: some View {
        MPKidTabHeader(title: "Masallar") {
            MPCircleButton(systemImage: "magnifyingglass", accessibilityLabel: "Masal ara") {
                app.router.searchReturnsHome = false
                app.router.masallarPath.append(.search)
            }
        }
    }

    /// Bekleyen bölüme kaydırır ve isteği boşaltır.
    private func scrollToTarget() {
        guard let target = app.router.masallarScrollTarget else { return }
        app.router.masallarScrollTarget = nil
        scroll.go(target)
    }
}

/// Kapakların üstündeki logo; VoiceOver başlık olarak okur.
private struct OriginalsLogo: View {
    @ScaledMetric(relativeTo: .title2) private var height = MPSize.titleArt

    var body: some View {
        Image("Brand/originalsLogo")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(height: min(height, MPSize.titleArtMax))
            .foregroundStyle(HomeInk.day.title)
            .frame(maxWidth: .infinity)
            .accessibilityLabel("MagicPaper Originals")
            .accessibilityAddTraits(.isHeader)
    }
}

/// MagicPaper Originals: yana kayan büyük kapaklar. Kaydırma bırakınca bir kapak ortada durur;
/// ortadaki tam boydadır, yandakiler biraz küçük.
private struct OriginalsRow: View {
    let items: [ClassicItem]
    let pageWidth: CGFloat
    let unit: CGFloat

    private static let width: CGFloat = 136
    private static let largeTextWidth: CGFloat = 320
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.pageGutter) private var gutter

    var body: some View {
        // Büyük yazıda kapak genişler: altındaki adın kelimeleri bölünmez.
        let card = typeSize.isAccessibilitySize ? min(pageWidth * 0.72, Self.largeTextWidth).rounded() : (Self.width * unit).rounded()
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: MPSpacing.sm) {
                ForEach(items) { OriginalBook(item: $0, width: card, pageWidth: pageWidth) }
            }
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, max(0, (pageWidth - card) / 2), for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollClipDisabled()
        .padding(.horizontal, -gutter)
        .accessibilityIdentifier("masallar.originals")
    }
}

private struct OriginalBook: View {
    let item: ClassicItem
    let width: CGFloat
    let pageWidth: CGFloat

    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var flights: BookFlights
    @State private var box = FrameBox()

    /// Yandaki kapağın küçülme payı.
    private nonisolated static let shrink: CGFloat = 0.14

    /// Ortadan `away` kart ötedeki kapağın boyu.
    nonisolated static func scale(away: CGFloat) -> CGFloat { 1 - shrink * min(1, abs(away)) }

    var body: some View {
        let height = (width * MPBookCover.aspect).rounded()
        Button {
            flights.open(item, from: box.frame, router: app.router)
        } label: {
            VStack(spacing: MPSpacing.md) {
                ClassicCoverTile(asset: item.cover, focus: item.coverFocus, seed: item.title, width: width, height: height)
                    .mpFrame(in: box)
                    .visualEffect { [width, pageWidth] cover, proxy in
                        let away = (proxy.frame(in: .scrollView(axis: .horizontal)).midX - pageWidth / 2) / max(width, 1)
                        return cover.scaleEffect(Self.scale(away: away), anchor: .bottom)
                    }
                Text(item.title).mpText(.cardTitle).foregroundStyle(HomeInk.day.title)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: width)
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(.isButton)
    }
}

/// Raflar: küçük işaretler yana kayar. Dokununca işaret kendi hareketini yapar, raf ardından açılır.
private struct ShelfMarksRow: View {
    let marks: [ShelfMark]

    var body: some View {
        GunlukSection(title: "Raflar") {
            GunlukRow(spacing: MPSpacing.md) {
                ForEach(marks, id: \.self) { ShelfMarkButton(mark: $0) }
            }
        }
    }
}

private struct ShelfMarkButton: View {
    let mark: ShelfMark

    @EnvironmentObject private var app: MPAppState
    @State private var taps = 0
    @State private var opening = false

    private static let width: CGFloat = 104

    var body: some View {
        Button(action: open) {
            VStack(spacing: MPSpacing.xs) {
                ShelfMarkView(mark: mark, unit: Self.width / ShelfMarkView.size.width, taps: taps)
                    .padding(.vertical, MPSpacing.xs)
                    .background(mark.ground, in: RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous))
                Text(mark.title).mpText(.supporting).fontWeight(.bold).foregroundStyle(HomeInk.day.title)
                    .fixedSize()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel("\(mark.title) rafı")
        .onAppear { opening = false }
    }

    private func open() {
        guard !opening else { return }
        opening = true
        MPHaptics.tap()
        MPSound.play(.twinkle)
        taps += 1
        Task { @MainActor in
            if !MP.M.reduceMotion { try? await Task.sleep(for: .seconds(MP.M.ShelfBeat.wait)) }
            app.router.masallarPath.append(.shelf(mark.shelf))
            opening = false
        }
    }
}
