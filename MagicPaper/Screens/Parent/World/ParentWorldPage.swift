import SwiftUI

// Ebeveyn odasının sayfaları (karar: 23 Aralık 2026, Batuhan: "alt ayarları da aynı
// tarzda"). Her sayfa kâğıt bir tepedir: üstünde göğü, tepede sayfanın işini
// gösteren tek bir şekil; ayarlar tepenin içinde, kâğıtta durur. Satın alma, silme
// ve hata ekranları bu çatıyı kullanmaz, sakin kalır.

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

/// Ebeveyn sayfasının tepesi: ortak çatı (`HillPaperPage`) ebeveyn başlığıyla.
struct ParentWorldPage<Stage: View, Content: View>: View {
    private let header: MPParentHeader
    private let sky: RoomSky
    private let sceneHeight: CGFloat
    private let apron: CGFloat
    private let spacing: CGFloat
    private let scene: (RoomStage) -> Stage
    private let content: Content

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

    var body: some View {
        HillPaperPage(sky: sky, sceneHeight: sceneHeight, apron: apron, spacing: spacing) {
            header.environment(\.parentHeaderInk, sky.ink)
        } scene: { stage in
            scene(stage)
        } content: {
            content.environment(\.isParentRoom, true)
        }
    }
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
    ParentWorldPage("Ses ve titreşim", prop: .bell, sky: .cat, onBack: {}) {
        ParentSection(title: "Akşam") {
            ParentRowButton(systemImage: "bell", title: "Masal saati") {}
        }
    }
    .environmentObject(MPAppState())
}
