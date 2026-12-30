import SwiftUI

// Tepenin üstünde sahnesi, içinde kâğıdı olan kaydırılan sayfa. Ebeveyn odası
// (`ParentWorldPage`) ve çocuğun tepe dünyasındaki sayfaları (Kitaplık renklerim)
// aynı çatıyı kullanır (25 Aralık 2026).

/// Sayfanın göğü ve üstündeki yazının rengi.
struct RoomSky {
    let color: Color
    /// Alt kattaki rengin üstüne binen katmanlar (akşamın kararması).
    var layers: [(color: Color, amount: Double)] = []
    var isNight = false
    /// Sahnenin ayı (282'lik genişlikte, tepenin üstünden yukarı); yıldızlar ondan uzak durur.
    var moon: CGPoint?
    /// Çocuk sayfası uyku vaktinde: tepenin kâğıdı da gece rengidir.
    var hasNightPaper = false

    var paper: Color { hasNightPaper ? MP.C.Meadow.paper[HomeScenePhase.gece.index] : MP.C.Room.paper }
    var ink: Color { isNight ? MP.C.Room.white : MPColor.textPrimary }

    static let night = RoomSky(color: MP.C.Room.night, isNight: true)
    static let lilac = RoomSky(color: MP.C.World.lilac)
    static let fox = RoomSky(color: MP.C.World.foxSky)
    static let hedgehog = RoomSky(color: MP.C.World.hedgehogSky)
    static let bear = RoomSky(color: MP.C.World.bearSky)
    static let cat = RoomSky(color: MP.C.World.catSky)

    /// Çocuk sayfasının göğü: gündüz kendi rengi, uyku vaktinde bütün sayfalarda aynı gece.
    static func kid(_ color: Color, isNight: Bool, scene: CGFloat) -> RoomSky {
        guard isNight else { return RoomSky(color: color) }
        return RoomSky(color: MP.C.Meadow.sky[HomeScenePhase.gece.index], isNight: true,
                       moon: CGPoint(x: 240, y: scene - 12), hasNightPaper: true)
    }

    /// Uyku saatinin göğü: gün batımından geceye.
    static func evening(_ darkness: Double, moon: CGPoint? = nil) -> RoomSky {
        RoomSky(color: MP.C.Room.sunset,
                layers: [(MP.C.Room.dusk, min(1, darkness * 2)), (MP.C.Room.lateNight, max(0, darkness * 2 - 1))],
                isNight: darkness > 0.3, moon: moon)
    }
}

/// Tepenin ve sahnenin ölçüleri. 282 birimlik tasarım genişliğinden.
struct RoomStage: Equatable {
    let width: CGFloat
    /// Tepenin üstündeki sahnenin ve altındaki payın (adlar, günler) boyu, birim.
    let scene: CGFloat
    let apron: CGFloat
    /// Sahne saatin altından çıktı: süren hareketler durur.
    var isAway = false

    /// Geniş ekranda şekiller büyür ama sahne ekranı kaplamaz.
    var unit: CGFloat { min(max(width, 1) / 282, 1.7) }
    private var hill: HillGeometry { HillGeometry(size: CGSize(width: width, height: 1)) }
    var radius: CGFloat { hill.radius }
    var crest: CGFloat { scene * unit }
    var height: CGFloat { crest + drop(0) + apron * unit }
    var middle: CGFloat { width / 2 }

    /// Tepenin `x`'teki yüzeyinin doruktan ne kadar aşağıda olduğu.
    func drop(_ x: CGFloat) -> CGFloat { hill.rimY(x: x, top: 0) }
    func ground(_ x: CGFloat) -> CGFloat { crest + drop(x) }
    /// Ortadan `units` birim ötedeki nokta, tepenin üstünde.
    func spot(_ units: CGFloat) -> CGPoint {
        let x = middle + units * unit
        return CGPoint(x: x, y: ground(x))
    }
    var wheel: UnitPoint { UnitPoint(x: 0.5, y: (crest + radius) / max(height, 1)) }
}

/// Sayfaya dışarıdan "şuraya kaydır" isteği; `anchor` yoksa başa döner.
struct HillScroll: Equatable {
    var id = 0
    var anchor: String?

    mutating func go(_ anchor: String? = nil) { self = HillScroll(id: id + 1, anchor: anchor) }
}

/// Başlık ve sahne göğün üstünde, içerik tepenin kâğıdında. Kaydırınca gök saatin
/// altından olduğu gibi geçer; aşağı çekince yine gök görünür, beyaz boşluk açılmaz.
struct HillPaperPage<Header: View, Stage: View, Content: View>: View {
    private let sky: RoomSky
    private let sceneHeight: CGFloat
    private let apron: CGFloat
    private let spacing: CGFloat
    private let bottomPadding: CGFloat
    private let column: CGFloat
    private let rises: Bool
    private let scroll: HillScroll
    private let header: Header
    private let scene: (RoomStage) -> Stage
    private let content: Content

    @State private var landed = false
    @State private var pastSky = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    /// - Parameter rises: tepe dönerek değil aşağıdan yükselerek gelir (çocuk sayfaları).
    /// - Parameter column: geniş ekranda başlığın ve içeriğin ortadaki sütunu.
    /// - Parameter settled: tepe baştan yerindedir; uçan bir kitap üstüne konacak.
    init(sky: RoomSky, sceneHeight: CGFloat = 104, apron: CGFloat = 0,
         spacing: CGFloat = MPSpacing.section, bottomPadding: CGFloat = MPSpacing.xxxl,
         column: CGFloat = PageWidth.textColumn,
         rises: Bool = false, scroll: HillScroll = HillScroll(), settled: Bool = false,
         @ViewBuilder header: () -> Header,
         @ViewBuilder scene: @escaping (RoomStage) -> Stage,
         @ViewBuilder content: () -> Content) {
        self.sky = sky
        self.sceneHeight = sceneHeight
        self.apron = apron
        self.spacing = spacing
        self.bottomPadding = bottomPadding
        self.column = column
        self.rises = rises
        self.scroll = scroll
        _landed = State(initialValue: settled)
        self.header = header()
        self.scene = scene
        self.content = content()
    }

    private var still: Bool { reduceMotion || holdsStill }

    var body: some View {
        GeometryReader { geo in
            let inset = geo.safeAreaInsets
            let gutter = PageWidth.gutter(geo.size.width, column: column)
            let stage = RoomStage(width: geo.size.width + inset.leading + inset.trailing, scene: sceneHeight, apron: apron,
                                  isAway: pastSky)
            ScrollViewReader { reader in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        VStack(spacing: 0) {
                            // Büyük yazıda başlık ve düğme alt alta dizilince de sola yaslı kalır.
                            header
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .mpClearsWindowButtons(after: gutter)
                                .padding(.leading, gutter + inset.leading)
                                .padding(.trailing, gutter + inset.trailing)
                                .padding(.top, inset.top + MPSpacing.lg)
                                .padding(.bottom, MPSpacing.sm)
                                // Bulut ve ay başlığın arkasına taşabilir.
                                .zIndex(1)
                            hillside(stage)
                        }
                        .background { skyLayers }
                        .mpTracksScene($pastSky)

                        VStack(alignment: .leading, spacing: spacing) { content }
                            .padding(.leading, gutter + inset.leading)
                            .padding(.trailing, gutter + inset.trailing)
                            .padding(.top, MPSpacing.lg)
                            .padding(.bottom, bottomPadding)
                            .frame(maxWidth: .infinity, minHeight: geo.size.height / 2, alignment: .topLeading)
                            .background(sky.paper)
                    }
                    .id(Self.top)
                }
                .ignoresSafeArea(edges: [.top, .horizontal])
                .onChange(of: scroll) { _, request in
                    // Bölüm sayfayla birlikte kuruluyor olabilir: kaydırma bir sonraki turda.
                    DispatchQueue.main.async {
                        withAnimation(MP.M.gated(MP.M.base)) {
                            // Bölüm başlığı saatin altında kalmasın diye biraz aşağıda durur.
                            if let anchor = request.anchor {
                                reader.scrollTo(anchor, anchor: UnitPoint(x: 0.5, y: 0.12))
                            } else {
                                reader.scrollTo(Self.top, anchor: .top)
                            }
                        }
                    }
                }
            }
            .overlay(alignment: .top) {
                MPStatusBarBackdrop(visible: pastSky)
            }
        }
        // Yukarı çekince gök, aşağı çekince kâğıt görünür.
        .background {
            VStack(spacing: 0) {
                skyLayers
                sky.paper
            }
            .ignoresSafeArea()
        }
        .environment(\.pageInk, HomeInk(isNight: sky.hasNightPaper))
        .onAppear {
            guard !landed else { return }
            if still { landed = true } else { withAnimation(MP.M.Hill.roll) { landed = true } }
        }
    }

    private static var top: String { "hill-page-top" }

    private var skyLayers: some View {
        ZStack {
            SkySpread(color: sky.color)
            ForEach(Array(sky.layers.enumerated()), id: \.offset) { _, layer in layer.color.opacity(layer.amount) }
        }
        .accessibilityHidden(true)
    }

    private func hillside(_ stage: RoomStage) -> some View {
        let waits = !(landed || still)
        let sunk = waits && rises ? 60 * stage.unit : 0
        return ZStack(alignment: .topLeading) {
            RoomAir(stage: stage, isNight: sky.isNight, moon: sky.moon, still: still || pastSky)
            Circle()
                .fill(sky.paper)
                .frame(width: stage.radius * 2, height: stage.radius * 2)
                .position(x: stage.middle, y: stage.crest + stage.radius)
                .offset(y: sunk)
                .accessibilityHidden(true)
            // Sahne tepeyle birlikte döner ve yerine oturur.
            scene(stage)
                .frame(width: stage.width, height: stage.height, alignment: .topLeading)
                .rotationEffect(.radians(waits && !rises ? 0.42 : 0), anchor: stage.wheel)
                .offset(y: sunk)
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .clipShape(OpenSky())
    }
}

/// Göğün rengi değişince yenisi tepenin üstünden kıvrımlı bir daire gibi yayılır.
/// Hareketi Azalt'ta solarak gelir.
private struct SkySpread: View {
    let color: Color

    private struct Coat: Identifiable, Equatable {
        let id: Int
        let color: Color
    }

    /// Altta bitmiş renk, üstünde yayılanlar.
    @State private var coats: [Coat] = []

    var body: some View {
        ZStack {
            coats.first?.color ?? color
            ForEach(coats.dropFirst()) { SpreadingCoat(color: $0.color) }
        }
        .onAppear { if coats.isEmpty { coats = [Coat(id: 0, color: color)] } }
        .onChange(of: color) { _, new in coats.append(Coat(id: (coats.last?.id ?? 0) + 1, color: new)) }
        .task(id: coats.last?.id) {
            guard coats.count > 1 else { return }
            // Son renk her yeri kaplayınca alttakiler kalkar.
            try? await Task.sleep(for: .seconds(MP.M.PaintBeat.sky + 0.2))
            guard !Task.isCancelled, let last = coats.last else { return }
            coats = [last]
        }
    }
}

private struct SpreadingCoat: View {
    let color: Color
    @State private var spread = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let reach = (geo.size.width + geo.size.height) * 1.8
            ScallopCircle()
                .fill(color)
                .frame(width: reach, height: reach)
                .scaleEffect(spread || reduceMotion ? 1 : 0.01)
                .opacity(spread || !reduceMotion ? 1 : 0)
                .position(x: geo.size.width / 2, y: geo.size.height * 0.75)
        }
        .clipped()
        .onAppear { withAnimation(MP.M.skySpread) { spread = true } }
    }
}

/// Sahneyi yanlardan ve alttan keser; üstü açıktır, gök başlığın arkasına uzanır.
private struct OpenSky: Shape {
    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: rect.minX, y: rect.minY - rect.width, width: rect.width, height: rect.height + rect.width))
    }
}

/// Bulutlar ya da yıldızlar: sahnenin arkasında ağır ağır kıpırdar.
private struct RoomAir: View {
    let stage: RoomStage
    let isNight: Bool
    let moon: CGPoint?
    let still: Bool

    /// `Canvas` kendi sınırının dışına çizemez; bulutların tepesi başlığın arkasına taşar.
    private var headroom: CGFloat { 40 * stage.unit }

    var body: some View {
        TimelineView(.animation(minimumInterval: MP.M.RagiBeat.frame, paused: still)) { timeline in
            let t = still ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { canvas, _ in
                let u = stage.unit
                let context = canvas.placed(0, headroom)
                if isNight {
                    for (i, spot) in Self.stars.enumerated() {
                        let r = spot.2 * u * (1 + 0.25 * CGFloat(sin(t * 1.6 + Double(i) * 2)))
                        let x = spot.0 * stage.width, y = spot.1 * u
                        context.placed(0, 0, alpha: clearOfMoon(x, y)).star(x, y, r, i % 2 == 0 ? MP.C.introStar : MP.C.Room.white)
                    }
                } else {
                    for (i, spot) in Self.clouds.enumerated() {
                        RoomArt.cloud(context.placed(spot.0 * stage.width + 5 * u * CGFloat(sin(t * 0.5 + Double(i) * 2)),
                                                     spot.1 * u, scaleX: spot.2 * u))
                    }
                }
            }
        }
        .padding(.top, -headroom)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Ayın ve ışığının üstüne gelen yıldız söner.
    private func clearOfMoon(_ x: CGFloat, _ y: CGFloat) -> Double {
        guard let moon else { return 1 }
        let dx = x - stage.middle - (moon.x - 141) * stage.unit
        let dy = y - stage.crest + moon.y * stage.unit
        return MPCurve.part(hypot(dx, dy) / stage.unit, from: 42, to: 54)
    }

    private static let clouds: [(CGFloat, CGFloat, CGFloat)] = [(0.13, 26, 0.72), (0.87, 14, 0.86), (0.72, 58, 0.5)]
    private static let stars: [(CGFloat, CGFloat, CGFloat)] = [
        (0.08, 20, 4.5), (0.24, 6, 3), (0.44, 14, 3.5), (0.62, 4, 3), (0.8, 18, 5), (0.94, 40, 3.5), (0.05, 58, 3)
    ]
}
