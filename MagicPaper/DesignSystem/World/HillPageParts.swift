import SwiftUI

// Çocuğun tepe sayfalarının ortak parçaları (karar: 26 Aralık 2026, Batuhan; sekiz sayfanın
// oynanabilir taslağını onayladı): uyku vakti, başlık, sahnenin ağaçları, dokunulan şeyin
// balonu ve sahnenin altındaki söz.

// MARK: - Uyku vakti

private struct PageInkKey: EnvironmentKey {
    static let defaultValue = HomeInk(isNight: false)
}

extension EnvironmentValues {
    /// Düz zeminin yazı ve kart renkleri. Ortak parçalar (`MPSectionHeader`, `HomeListRow`,
    /// çipler, kapak adları) buradan okur; gece kâğıdı koyu, yazı açıktır.
    var pageInk: HomeInk {
        get { self[PageInkKey.self] }
        set { self[PageInkKey.self] = newValue }
    }
}

/// Çocuk sayfası gece mi: ana sayfanın gecesi (20.00-06.00) ya da ailenin uyku saati.
enum KidNight {
    @MainActor
    static func isNight(now: Date = Date()) -> Bool {
        #if DEBUG
        if let scene = MPDebugLaunch.homeScene { return scene == .gece }
        #endif
        return HomeScenePhase.at(now) == .gece || MPBedtime.isBedtime(settings: .shared, now: now)
    }
}

extension View {
    /// Sayfa açıkken saat ilerler: uyku vakti gelince sayfa kendiliğinden geceye döner.
    func mpKidNight(_ isNight: Binding<Bool>) -> some View {
        task {
            while !Task.isCancelled {
                let now = KidNight.isNight()
                if now != isNight.wrappedValue { isNight.wrappedValue = now }
                try? await Task.sleep(for: .seconds(MP.M.nightCheck))
            }
        }
    }

    /// Sahnenin parçası tepe yerleşince büyüyerek gelir. Hareketi Azalt'ta yerindedir.
    /// `active` kapalıysa baştan yerindedir (uçarak gelen kitap).
    func sceneArrival(_ delay: Double, anchor: UnitPoint = .bottom, active: Bool = true) -> some View {
        modifier(SceneArrival(delay: delay, anchor: anchor, active: active))
    }

    /// Dokunulan parça çömelip zıplar.
    func sceneHop(_ taps: Int) -> some View {
        mpPose(on: taps, seconds: MP.M.HopBeat.total, anchor: .bottom, pose: MPMoment.hop(at:))
    }
}

private struct SceneArrival: ViewModifier {
    let delay: Double
    let anchor: UnitPoint
    let active: Bool
    @State private var here = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    func body(content: Content) -> some View {
        let on = here || !active || reduceMotion || holdsStill
        content
            .scaleEffect(on ? 1 : 0.01, anchor: anchor)
            .opacity(on ? 1 : 0)
            .onAppear { withAnimation(MP.M.gated(MP.M.Hill.jelly.delay(delay))) { here = true } }
    }
}

// MARK: - Başlık

/// Tepe sayfasının başlığı: geri ve ad, göğün üstünde. Adı sahnenin altında yazan
/// sayfada (`title` yok) yalnız düğmeler; `trailing` sağdaki tek düğme.
struct HillPageHeader<Trailing: View>: View {
    let title: String?
    let isNight: Bool
    let onBack: () -> Void
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: MPSpacing.md) {
            MPCircleButton(systemImage: "chevron.left", accessibilityLabel: "Geri", action: onBack)
            if let title {
                Text(LocalizedStringKey(title)).mpText(.section).foregroundStyle(HomeInk(isNight: isNight).title)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 0)
            trailing
        }
    }
}

extension HillPageHeader where Trailing == EmptyView {
    init(title: String?, isNight: Bool, onBack: @escaping () -> Void) {
        self.init(title: title, isNight: isNight, onBack: onBack) { EmptyView() }
    }
}

// MARK: - Sahne

/// Sahnenin duran parçaları: ağaçlar ve gece hilal. Süs.
struct HillScenery: View {
    struct Tree {
        /// 282'lik tasarımda yatay yeri ve boyu.
        let x: CGFloat
        let scale: CGFloat
        var leaf = 0
    }

    let stage: RoomStage
    let isNight: Bool
    var trees: [Tree] = []
    /// Hilalin sahnenin tepesinden uzaklığı. Sağında arama düğmesi olan sayfada aşağı iner.
    var moonY: CGFloat = 12

    /// Hilalin ışığı sahnenin üstüne taşar; tuval o kadar yukarıdan başlar.
    private static let headroom: CGFloat = 16

    var body: some View {
        let u = stage.unit, room = Self.headroom * u
        Canvas { canvas, _ in
            var context = canvas
            context.translateBy(x: 0, y: room)
            if isNight {
                RoomArt.moon(context.placed(stage.middle + 99 * u, moonY * u, scaleX: 0.42 * u))
            }
            for tree in trees {
                let p = stage.spot(tree.x - 141)
                RoomArt.tree(context.placed(p.x, p.y + 3 * u, turn: Double(tree.x - 141) / 520, scaleX: tree.scale * u),
                             leaf: (isNight ? MP.C.Meadow.leavesNight : MP.C.World.leaves)[tree.leaf % 3],
                             trunk: isNight ? MP.C.World.trunkNight : MP.C.World.trunk)
            }
        }
        .frame(width: stage.width, height: stage.height + room)
        .offset(y: -room)
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension RoomStage {
    /// 282'lik tasarımdaki `x`'in tepenin üstündeki yeri.
    func at(_ x: CGFloat) -> CGPoint { spot(x - 141) }
    /// Tepenin `x`'teki eğimi, radyan.
    func slope(_ x: CGFloat) -> Double { Double(x - 141) / 520 }
}

/// Çizimin parçası olan kısa yazı: gün harfi, ad. Aynı bilgi büyük yazıda sahnenin altında
/// tam boyda durur, VoiceOver'da düğmenin etiketindedir.
struct SceneLabel: View {
    let text: String
    var isOn = false
    @Environment(\.pageInk) private var ink

    var body: some View {
        Text(verbatim: text).mpText(.footnote).fontWeight(isOn ? .heavy : .bold)
            .foregroundStyle(isOn ? ink.action : ink.muted)
            .lineLimit(1)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .fixedSize()
            .accessibilityIdentifier("roomScene.label")
            .accessibilityHidden(true)
    }
}

// MARK: - Balon

/// Dokunulan şeyin söylediği: kalın bir satır, altında isteğe bağlı küçük satır.
struct SceneTalk: Equatable {
    let title: String
    var note: String?
    /// Kuyruğun ucu, sahnenin içinde.
    let point: CGPoint
    /// Aynı şeye yeniden dokununca süre baştan başlar.
    var run = 0
}

/// Balon dokunulan şeyin üstünde açılır, bir süre sonra kapanır. Süs: aynı bilgi düğmenin
/// VoiceOver etiketinde.
struct SceneBalloonLayer: View {
    @Binding var talk: SceneTalk?
    let stage: RoomStage
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let talk {
                SceneBalloon(talk: talk, stage: stage)
                    .id(talk.title + (talk.note ?? "") + "\(talk.point.x)")
                    .transition(reduceMotion ? .opacity
                                : .scale(scale: 0.1, anchor: UnitPoint(x: talk.point.x / max(stage.width, 1),
                                                                       y: talk.point.y / max(stage.height, 1)))
                                    .combined(with: .opacity))
            }
        }
        .frame(width: stage.width, height: stage.height)
        .animation(MP.M.gated(MP.M.Hill.jelly), value: talk)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: talk) {
            guard talk != nil else { return }
            try? await Task.sleep(for: .seconds(MP.M.sceneTalk))
            if !Task.isCancelled { talk = nil }
        }
    }
}

private struct SceneBalloon: View {
    let talk: SceneTalk
    let stage: RoomStage
    @State private var width: CGFloat = 0

    var body: some View {
        // Balon ekranın içinde kalır, kuyruğu dokunulan şeyi gösterir.
        let half = width / 2
        let margin = MPSpacing.sm
        let x = min(max(talk.point.x, half + margin), max(half + margin, stage.width - half - margin))
        AtMostWide(limit: 210 * stage.unit) {
            VStack(spacing: 0) {
                Text(LocalizedStringKey(talk.title)).mpText(.supporting).fontWeight(.heavy).foregroundStyle(MP.C.Meadow.ink)
                if let note = talk.note {
                    Text(LocalizedStringKey(note)).mpText(.footnote).foregroundStyle(MP.C.Meadow.muted)
                }
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .accessibilityIdentifier("roomScene.label")
            .padding(.horizontal, MPSpacing.md)
            .padding(.vertical, MPSpacing.sm)
        }
        .background {
            BalloonShape(tail: talk.point.x - x).fill(MP.C.World.ground).offset(y: MP.E.width)
            BalloonShape(tail: talk.point.x - x).fill(MP.C.Meadow.bubble)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .opacity(width > 0 ? 1 : 0)
        .standing(at: CGPoint(x: x, y: talk.point.y - BalloonShape.tailHeight))
    }

    private struct BalloonShape: Shape {
        static let tailHeight: CGFloat = 12
        /// Kuyruğun balonun ortasından uzaklığı.
        let tail: CGFloat

        func path(in rect: CGRect) -> Path {
            let body = Path(roundedRect: rect, cornerRadius: MPRadius.md, style: .continuous)
            let reach = max(0, rect.width / 2 - MPRadius.md - 8)
            let x = rect.midX + min(max(tail, -reach), reach)
            var tip = Path()
            tip.move(to: CGPoint(x: x - 9, y: rect.maxY - 2))
            tip.addLine(to: CGPoint(x: rect.midX + tail, y: rect.maxY + Self.tailHeight))
            tip.addLine(to: CGPoint(x: x + 9, y: rect.maxY - 2))
            tip.closeSubpath()
            return body.union(tip)
        }
    }
}

/// İçeriği kendi genişliğinde durur; `limit`'i aşınca satıra kırılır.
struct AtMostWide: Layout {
    let limit: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let view = subviews.first else { return .zero }
        let ideal = view.sizeThatFits(.unspecified)
        return ideal.width <= limit ? ideal : view.sizeThatFits(ProposedViewSize(width: limit, height: nil))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}

// MARK: - Sahnenin altı

/// Sahnenin söylediği söz ve sayfanın tek ana düğmesi.
struct HillWords<Action: View>: View {
    var eyebrow: String?
    let title: String
    var note: String?
    @ViewBuilder var action: Action
    @Environment(\.pageInk) private var ink

    var body: some View {
        VStack(spacing: MPSpacing.lg) {
            VStack(spacing: MPSpacing.xxs) {
                if let eyebrow {
                    Text(LocalizedStringKey(eyebrow)).mpText(.footnote).fontWeight(.bold).foregroundStyle(ink.action)
                }
                Text(LocalizedStringKey(title)).mpText(.section).fontWeight(.bold).foregroundStyle(ink.title)
                    .accessibilityAddTraits(.isHeader)
                if let note {
                    Text(LocalizedStringKey(note)).mpText(.supporting).foregroundStyle(ink.muted)
                }
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            action
        }
        .frame(maxWidth: .infinity)
    }
}

extension HillWords where Action == EmptyView {
    init(eyebrow: String? = nil, title: String, note: String? = nil) {
        self.init(eyebrow: eyebrow, title: title, note: note) { EmptyView() }
    }
}

/// Sayfanın tek dolgun düğmesi: kabarık, tam genişlik; gece beyaz.
struct HillMainButton: View {
    let title: String
    let action: () -> Void
    @Environment(\.pageInk) private var ink

    var body: some View {
        MPButton(title: title, kind: ink.isNight ? .onColor : .primary, size: .hero, fullWidth: true,
                 chunky: true) {
            MPHaptics.tap()
            action()
        }
        .frame(maxWidth: 420)
        .padding(.bottom, MP.E.widthLG)
    }
}

/// Ana düğmenin altındaki ikinci, sessiz seçim: zeminsiz yazı.
struct HillTextButton: View {
    let title: String
    let action: () -> Void
    @Environment(\.pageInk) private var ink

    var body: some View {
        Button {
            MPHaptics.tap()
            action()
        } label: {
            Text(LocalizedStringKey(title)).mpText(.supporting).fontWeight(.bold)
                .foregroundStyle(ink.action)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, MPSpacing.lg)
                .frame(minHeight: MP.S.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
    }
}
