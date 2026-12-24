import SwiftUI

// Ebeveyn odasının sayfaları (karar: 23 Aralık 2026, Batuhan: "alt ayarları da aynı
// tarzda"). Her sayfa kâğıt bir tepedir: üstünde göğü, tepede sayfanın işini
// gösteren tek bir şekil; ayarlar tepenin içinde, kâğıtta durur. Satın alma, silme
// ve hata ekranları bu çatıyı kullanmaz, sakin kalır.

/// Sayfanın göğü ve üstündeki yazının rengi.
struct RoomSky {
    let color: Color
    /// Alt kattaki rengin üstüne binen katmanlar (akşamın kararması).
    var layers: [(color: Color, amount: Double)] = []
    var isNight = false
    /// Sahnenin ayı (282'lik genişlikte, tepenin üstünden yukarı); yıldızlar ondan uzak durur.
    var moon: CGPoint?

    var ink: Color { isNight ? MP.C.Room.white : MPColor.textPrimary }

    static let night = RoomSky(color: MP.C.Room.night, isNight: true)
    static let lilac = RoomSky(color: MP.C.World.lilac)
    static let fox = RoomSky(color: MP.C.World.foxSky)
    static let hedgehog = RoomSky(color: MP.C.World.hedgehogSky)
    static let bear = RoomSky(color: MP.C.World.bearSky)
    static let cat = RoomSky(color: MP.C.World.catSky)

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

private struct ParentHeaderInkKey: EnvironmentKey { static let defaultValue: Color? = nil }
private struct ParentRoomKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    var parentHeaderInk: Color? {
        get { self[ParentHeaderInkKey.self] }
        set { self[ParentHeaderInkKey.self] = newValue }
    }
    /// Tepe çatısındaki sayfa: bölümler sırayla yükselir, satır simgeleri bir kez
    /// kıpırdar, kartların kalın alt kenarı olur. Sakin sayfalarda kapalı.
    var isParentRoom: Bool {
        get { self[ParentRoomKey.self] }
        set { self[ParentRoomKey.self] = newValue }
    }
}

struct ParentWorldPage<Stage: View, Content: View>: View {
    private let header: MPParentHeader
    private let sky: RoomSky
    private let sceneHeight: CGFloat
    private let apron: CGFloat
    private let spacing: CGFloat
    private let scene: (RoomStage) -> Stage
    private let content: Content

    @State private var landed = false
    @State private var scrolled = false
    @State private var pastSky = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    init(_ header: MPParentHeader, sky: RoomSky, sceneHeight: CGFloat = 104, apron: CGFloat = 0,
         spacing: CGFloat = MPSpacing.section,
         @ViewBuilder scene: @escaping (RoomStage) -> Stage, @ViewBuilder content: () -> Content) {
        self.header = header
        self.sky = sky
        self.sceneHeight = sceneHeight
        self.apron = apron
        self.spacing = spacing
        self.scene = scene
        self.content = content()
    }

    private var still: Bool { reduceMotion || holdsStill }

    var body: some View {
        GeometryReader { geo in
            let inset = geo.safeAreaInsets
            let stage = RoomStage(width: geo.size.width + inset.leading + inset.trailing, scene: sceneHeight, apron: apron)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    VStack(spacing: 0) {
                        header
                            .environment(\.parentHeaderInk, sky.ink)
                            .padding(.leading, MPSpacing.screenH + inset.leading)
                            .padding(.trailing, MPSpacing.screenH + inset.trailing)
                            .padding(.top, inset.top + MPSpacing.lg)
                            .padding(.bottom, MPSpacing.sm)
                            // Bulut ve ay başlığın arkasına taşabilir.
                            .zIndex(1)
                        hillside(stage)
                    }
                    .background { skyLayers }
                    .onGeometryChange(for: Bool.self) { $0.frame(in: .scrollView).maxY < inset.top + MPSpacing.xl } action: {
                        pastSky = $0
                    }

                    VStack(alignment: .leading, spacing: spacing) { content }
                        .environment(\.isParentRoom, true)
                        .padding(.leading, MPSpacing.screenH + inset.leading)
                        .padding(.trailing, MPSpacing.screenH + inset.trailing)
                        .padding(.top, MPSpacing.lg)
                        .padding(.bottom, MPSpacing.xxxl)
                        .frame(maxWidth: .infinity, minHeight: geo.size.height / 2, alignment: .topLeading)
                        .background(MP.C.Room.paper)
                }
                .mpTracksScroll($scrolled)
            }
            .ignoresSafeArea(edges: [.top, .horizontal])
            .overlay(alignment: .top) {
                MPStatusBarBackdrop(visible: scrolled, fill: pastSky ? MP.C.Room.paper : (sky.layers.isEmpty ? sky.color : MP.C.Room.paper),
                                    height: inset.top)
                    .ignoresSafeArea(edges: [.top, .horizontal])
            }
        }
        // Yukarı çekince gök, aşağı çekince kâğıt görünür.
        .background {
            VStack(spacing: 0) {
                skyLayers
                MP.C.Room.paper
            }
            .ignoresSafeArea()
        }
        .onAppear {
            guard !landed else { return }
            if still { landed = true } else { withAnimation(MP.M.Hill.roll) { landed = true } }
        }
    }

    private var skyLayers: some View {
        ZStack {
            sky.color
            ForEach(Array(sky.layers.enumerated()), id: \.offset) { _, layer in layer.color.opacity(layer.amount) }
        }
        .accessibilityHidden(true)
    }

    private func hillside(_ stage: RoomStage) -> some View {
        ZStack(alignment: .topLeading) {
            RoomAir(stage: stage, isNight: sky.isNight, moon: sky.moon, still: still || pastSky)
            Circle()
                .fill(MP.C.Room.paper)
                .frame(width: stage.radius * 2, height: stage.radius * 2)
                .position(x: stage.middle, y: stage.crest + stage.radius)
                .accessibilityHidden(true)
            // Sahne tepeyle birlikte döner ve yerine oturur.
            scene(stage)
                .frame(width: stage.width, height: stage.height, alignment: .topLeading)
                .rotationEffect(.radians(landed || still ? 0 : 0.42), anchor: stage.wheel)
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .clipShape(OpenSky())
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

// MARK: - Tepedeki şekil

/// Alt ayar sayfasının tepesi: iki ağaç ve ortada sayfanın işini gösteren şekil.
/// Sayfa açılınca bir kez oynar, dokununca yeniden.
struct RoomPropScene: View {
    let prop: RoomProp
    let stage: RoomStage
    @State private var run = 0

    private static let trees: [(CGFloat, CGFloat)] = [(-112, 0.9), (-90, 0.6), (108, 1)]

    var body: some View {
        MPClock(run: run, seconds: MP.M.PropBeat.total, waits: true) { t in
            Canvas { context, _ in
                let u = stage.unit
                for (i, spot) in Self.trees.enumerated() {
                    let p = stage.spot(spot.0)
                    RoomArt.tree(context.placed(p.x, p.y + 2 * u, turn: Double(spot.0) / 520, scaleX: spot.1 * u),
                                 leaf: MP.C.World.leaves[i], trunk: MP.C.World.trunk)
                }
                let p = stage.spot(0)
                context.placed(p.x, p.y + 1, scaleX: u).oval(0, 1, 34, 4, MP.C.World.ground)
                prop.draw(context.placed(p.x, p.y, scaleX: u), at: t)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            MPHaptics.selection()
            run += 1
        }
        .onAppear { if run == 0 { run = 1 } }
        .accessibilityHidden(true)
    }
}

extension ParentWorldPage where Stage == RoomPropScene {
    /// Alt ayar sayfası: başlık, gök ve tepedeki şekil.
    init(_ title: String, subtitle: String? = nil, prop: RoomProp, sky: RoomSky,
         spacing: CGFloat = MPSpacing.section,
         onBack: (() -> Void)?, @ViewBuilder content: () -> Content) {
        self.init(MPParentHeader(title: title, subtitle: subtitle, onBack: onBack), sky: sky, spacing: spacing,
                  scene: { RoomPropScene(prop: prop, stage: $0) }, content: content)
    }
}

// MARK: - Kâğıdın üstünde

extension View {
    /// Tepe çatısındaki sayfada bölüm, ekrandaki sırasıyla yükselerek gelir.
    func roomRise() -> some View { modifier(RoomRise()) }

    /// Satır simgesi ilk görününce bir kez kıpırdar; zil sallanır, öbürleri zıplar.
    func roomIconMove(_ systemImage: String) -> some View { modifier(RoomIconMove(swings: systemImage.hasPrefix("bell"))) }
}

private struct RoomRise: ViewModifier {
    @Environment(\.isParentRoom) private var isRoom
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @State private var order = 0
    @State private var arrived = false

    func body(content: Content) -> some View {
        let there = arrived || !isRoom || holdsStill
        content
            .onGeometryChange(for: Int.self) { Int($0.frame(in: .scrollView).minY / 120) } action: {
                if !arrived { order = $0 }
            }
            .offset(y: there || reduceMotion ? 0 : MP.S.x4)
            .opacity(there ? 1 : 0)
            .task {
                guard !there else { return }
                // Yerini öğrensin, sırası ondan sonra gelsin.
                try? await Task.sleep(for: .seconds(MP.M.ArrivalBeat.start))
                let curve = reduceMotion ? MP.M.easeOut : MP.M.spring
                withAnimation(curve.delay(MP.M.ArrivalBeat.delay(order))) { arrived = true }
            }
    }
}

private struct RoomIconMove: ViewModifier {
    let swings: Bool
    @Environment(\.isParentRoom) private var isRoom
    @State private var run = 0

    func body(content: Content) -> some View {
        if isRoom {
            let move = MPIconMove(kind: swings ? .swing : .hop, delay: 0)
            content
                .mpPose(on: run, seconds: move.seconds, pose: move.pose)
                .onGeometryChange(for: Int.self) { proxy in
                    guard let seen = proxy.bounds(of: .scrollView),
                          seen.intersects(CGRect(origin: .zero, size: proxy.size)) else { return -1 }
                    return Int(proxy.frame(in: .scrollView).minY / 90)
                } action: { row in
                    guard row >= 0, run == 0 else { return }
                    Task { @MainActor in
                        try? await Task.sleep(for: .seconds(MP.M.menuIcon(min(row, 6))))
                        if run == 0 { run = 1 }
                    }
                }
        } else {
            content
        }
    }
}

#Preview("Alt ayar") {
    ParentWorldPage("Masal güvenliği", subtitle: "Masallar iki kez kontrol edilir", prop: .shield, sky: .cat, onBack: {}) {
        ParentSection(title: "Akşam") {
            ParentRowButton(systemImage: "bell", title: "Masal saati") {}
        }
    }
    .environmentObject(MPAppState())
}
