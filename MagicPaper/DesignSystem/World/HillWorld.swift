import SwiftUI

// Tepe dünyası (karar: 23 Aralık 2026, Batuhan: onboarding v2, "bayıldım"). Sayfa
// değişmez: büyük bir daire olan tek tepe tekerlek gibi döner, eski soruyu götürür,
// yenisini getirir. Beş şekil: tepe, kitap, kabarık düğme, balon, yıldız.
// İlk açılış ve masal yazma akışı kullanır.

/// Tepenin ölçüleri. Saf hesap: test edilir, görünümden bağımsız.
struct HillGeometry: Equatable {
    let size: CGSize

    /// Bir soru, tepenin 72 derecelik bir dönüşüdür.
    static let step: Double = 2 * .pi / 5

    /// Tepenin yarıçapı: ekranın 1,84 katı. Ekranda yalnızca üst yayı görünür.
    var radius: CGFloat { max(size.width, 1) * 1.844 }

    /// `x`'te tepenin yüzeyi (tepenin en üst noktası `top`).
    func rimY(x: CGFloat, top: CGFloat) -> CGFloat {
        let dx = min(abs(x - size.width / 2), radius)
        return top + radius - (radius * radius - dx * dx).squareRoot()
    }

    /// Tepenin yüzeyinde `angle` (radyan, saat yönü artı) açısındaki nokta.
    func rimPoint(angle: Double, top: CGFloat) -> CGPoint {
        CGPoint(x: size.width / 2 + radius * CGFloat(sin(angle)),
                y: top + radius - radius * CGFloat(cos(angle)))
    }

    /// Tam ekran bir panelin tepenin merkezi etrafında dönmesi için sabit nokta.
    func anchor(top: CGFloat) -> UnitPoint {
        UnitPoint(x: 0.5, y: (top + radius) / max(size.height, 1))
    }

    /// Açıyı -π...π aralığına getirir.
    static func wrap(_ angle: Double) -> Double {
        let full = 2 * Double.pi
        var a = (angle + .pi).truncatingRemainder(dividingBy: full)
        if a < 0 { a += full }
        return a - .pi
    }
}

/// Gök, tepe ve üstündeki şekiller. `top`, `turn` ve renkler `withAnimation` ile
/// akar; `turn` radyan, artınca tepe sola döner.
struct HillWorld: View {
    let top: CGFloat
    let turn: Double
    let sky: Color
    let hill: Color
    var night = false
    var plants = true
    /// Alçak bantta bulutlar tepeye yaklaşır, üst kenarda kesilmez.
    var lowSky = false
    /// Yapraklar ve yıldızlar kendi kendine kıpırdar. Reduce Motion ve görüntü testinde kapalı.
    var lively = true

    var body: some View {
        GeometryReader { proxy in
            let geometry = HillGeometry(size: proxy.size)
            ZStack(alignment: .topLeading) {
                Rectangle().fill(sky)
                HillSky(top: top, turn: turn, geometry: geometry, night: night, lively: lively, lowSky: lowSky)
                if plants {
                    HillPlants(top: top, turn: turn, geometry: geometry, night: night, lively: lively)
                        .transition(.opacity)
                }
                Circle()
                    .fill(hill)
                    .frame(width: geometry.radius * 2, height: geometry.radius * 2)
                    .position(x: proxy.size.width / 2, y: top + geometry.radius)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Bulutlar ya da yıldızlar: tepeden yavaş döner, derinlik oradan gelir.
private struct HillSky: View, Animatable {
    var top: CGFloat
    var turn: Double
    let geometry: HillGeometry
    let night: Bool
    let lively: Bool
    let lowSky: Bool

    var animatableData: AnimatablePair<CGFloat, Double> {
        get { AnimatablePair(top, turn) }
        set { top = newValue.first; turn = newValue.second }
    }

    private static let heights: [CGFloat] = [95, 190, 140, 215, 110, 170, 205, 120, 180]

    var body: some View {
        TimelineView(.animation(minimumInterval: MP.M.RagiBeat.frame, paused: !lively)) { timeline in
            let t = lively ? timeline.date.timeIntervalSinceReferenceDate : 0
            Canvas { context, size in
                let unit = PageWidth.worldUnit(size)
                let base = max(top, size.height * 0.5)
                let lift = lowSky ? PageWidth.cloudLift(room: base, unit: unit) : 1
                // Hareket azaltıldığında tepe dönmez; bulut ortada, balonun arkasında kalmasın.
                let aside = !lively && turn == 0 ? 0.175 : 0
                for (i, height) in Self.heights.enumerated() {
                    let q = HillGeometry.wrap(Double(i) * 2 * .pi / 9 - turn * 0.42 + aside)
                    guard abs(q) < 0.8 else { continue }
                    let r = geometry.radius + (70 + height) * unit * lift
                    let x = size.width / 2 + r * CGFloat(sin(q)) + 5 * CGFloat(sin(t * 0.7 + Double(i)))
                    let y = base + geometry.radius - r * CGFloat(cos(q))
                    if night {
                        stars(at: CGPoint(x: x, y: y), index: i, t: t, unit: unit, in: &context)
                    } else {
                        cloud(at: CGPoint(x: x, y: y), scale: unit * (0.75 + 0.12 * CGFloat(i % 3)), in: &context)
                    }
                }
            }
        }
    }

    private func cloud(at p: CGPoint, scale s: CGFloat, in context: inout GraphicsContext) {
        var path = Path()
        for (dx, dy, r) in [(-18.0, 0.0, 13.0), (0, -8, 18), (19, -1, 14)] {
            path = path.union(Path(ellipseIn: CGRect(x: p.x + (dx - r) * s, y: p.y + (dy - r) * s,
                                                     width: 2 * r * s, height: 2 * r * s)))
        }
        path = path.union(Path(roundedRect: CGRect(x: p.x - 31 * s, y: p.y - 2 * s, width: 64 * s, height: 15 * s),
                               cornerRadius: 7.5 * s))
        context.fill(path, with: .color(MP.C.World.cloud))
    }

    private func stars(at p: CGPoint, index i: Int, t: Double, unit: CGFloat, in context: inout GraphicsContext) {
        let twinkle = 1 + 0.18 * CGFloat(sin(t * 1.4 + Double(i) * 2))
        let spots: [(CGFloat, CGFloat, CGFloat, Bool)] = [
            (0, 0, CGFloat(7 + i % 3 * 2), i % 3 == 0), (44, 26, 4, false),
            (-38, -46, 5, i % 2 == 1), (18, 96, 4, false)
        ]
        for (dx, dy, r, yellow) in spots {
            let d = r * 2 * unit * twinkle
            let box = CGRect(x: p.x + dx * unit - d / 2, y: p.y + dy * unit - d / 2, width: d, height: d)
            context.fill(IntroSparkle().path(in: box), with: .color(yellow ? MP.C.introStar : MP.C.introPaper))
        }
    }
}

/// Tepenin sırtındaki ağaç, mantar, ot ve taşlar: basit şekiller, tepe döndükçe gelip geçer.
private struct HillPlants: View, Animatable {
    var top: CGFloat
    var turn: Double
    let geometry: HillGeometry
    let night: Bool
    let lively: Bool

    var animatableData: AnimatablePair<CGFloat, Double> {
        get { AnimatablePair(top, turn) }
        set { top = newValue.first; turn = newValue.second }
    }

    private enum Kind { case tree, mushroom, grass, stone }
    private struct Item { let angle: Double, kind: Kind, scale: CGFloat, index: Int }

    /// Beş turluk aynı dizi: hangi soruda durulsa kenarlarda bir şeyler olur, ortası boştur.
    private static let items: [Item] = (0..<5).flatMap { k -> [Item] in
        let odd = k % 2 == 1
        let row: [(Double, Kind, CGFloat)] = [
            (-0.262, .tree, 1), (-0.2, .grass, 0.9), (0.262, odd ? .mushroom : .tree, odd ? 1.15 : 0.8),
            (0.205, .stone, 0.9), (0.4, .mushroom, 1), (0.5, .tree, 1.2), (0.62, .grass, 1.1),
            (0.74, .tree, 0.9), (0.86, .mushroom, 0.9)
        ]
        return row.enumerated().map { j, item in
            Item(angle: Double(k) * HillGeometry.step + item.0, kind: item.1, scale: item.2, index: j + k * 9)
        }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: MP.M.RagiBeat.frame, paused: !lively)) { timeline in
            let t = lively ? timeline.date.timeIntervalSinceReferenceDate : 0
            Canvas { context, size in
                let unit = PageWidth.worldUnit(size)
                for item in Self.items {
                    let q = HillGeometry.wrap(item.angle - turn)
                    guard abs(q) < 0.42 else { continue }
                    let p = geometry.rimPoint(angle: q, top: top)
                    var layer = context
                    layer.translateBy(x: p.x, y: p.y + 2 * unit)
                    layer.rotate(by: .radians(q + 0.03 * sin(t * 1.5 + Double(item.index))))
                    let s = item.scale * unit
                    layer.scaleBy(x: s, y: s)
                    draw(item, in: &layer)
                }
            }
        }
    }

    private func draw(_ item: Item, in context: inout GraphicsContext) {
        typealias W = MP.C.World
        let leaves = night ? W.leavesNight : W.leaves
        let i = item.index
        switch item.kind {
        case .tree:
            context.fill(Path(roundedRect: CGRect(x: -3, y: -22, width: 6, height: 24), cornerRadius: 2),
                         with: .color(night ? W.trunkNight : W.trunk))
            context.fill(Path(ellipseIn: CGRect(x: -16, y: -56, width: 32, height: 40)), with: .color(leaves[i % 3]))
            context.fill(Path(ellipseIn: CGRect(x: -10, y: -49, width: 10, height: 14)), with: .color(W.shine))
        case .mushroom:
            context.fill(Path(roundedRect: CGRect(x: -5, y: -14, width: 10, height: 16), cornerRadius: 4), with: .color(W.stem))
            var cap = Path()
            cap.addArc(center: CGPoint(x: 0, y: -12), radius: 15, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            cap.addQuadCurve(to: CGPoint(x: 0, y: -7), control: CGPoint(x: 15, y: -7))
            cap.addQuadCurve(to: CGPoint(x: -15, y: -12), control: CGPoint(x: -15, y: -7))
            context.fill(cap, with: .color(W.caps[i % 2]))
            context.fill(Path(ellipseIn: CGRect(x: -9, y: -21, width: 6, height: 6)), with: .color(MP.C.introPaper))
            context.fill(Path(ellipseIn: CGRect(x: 3, y: -22, width: 5, height: 5)), with: .color(MP.C.introPaper))
        case .grass:
            for angle in [-0.45, 0, 0.45] {
                var blade = context
                blade.rotate(by: .radians(angle))
                blade.fill(Path(ellipseIn: CGRect(x: -3.4, y: -20, width: 6.8, height: 22)), with: .color(leaves[(i + 1) % 3]))
            }
        case .stone:
            var stone = Path()
            stone.addArc(center: CGPoint(x: 0, y: 1), radius: 11, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            stone.closeSubpath()
            context.fill(stone, with: .color(night ? W.stoneNight : W.stone))
        }
    }
}

/// Tam ekran bir paneli tepeyle birlikte döndürür: `offset` 0 iken önde, +1 sırada
/// (sağda, ufkun altında), -1 geçti. Hareketi Azalt'ta yerinde solar.
private struct HillWheel: ViewModifier {
    let offset: Int
    let top: CGFloat
    let geometry: HillGeometry
    let reduceMotion: Bool

    func body(content: Content) -> some View {
        content
            .rotationEffect(.radians(reduceMotion ? 0 : HillGeometry.step * Double(max(-2, min(2, offset)))),
                            anchor: geometry.anchor(top: top))
            .opacity(offset == 0 || !reduceMotion ? 1 : 0)
            .allowsHitTesting(offset == 0)
            .accessibilityHidden(offset != 0)
    }
}

extension View {
    func onHillWheel(offset: Int, top: CGFloat, geometry: HillGeometry, reduceMotion: Bool) -> some View {
        modifier(HillWheel(offset: offset, top: top, geometry: geometry, reduceMotion: reduceMotion))
    }
}

extension AnyTransition {
    /// Panel tepenin sağından döner gelir, solundan gider. `MP.M.Hill.roll` ile kullanılır.
    static func hillRoll(top: CGFloat, geometry: HillGeometry, reduceMotion: Bool) -> AnyTransition {
        guard !reduceMotion else { return .opacity }
        func wheel(_ offset: Int) -> HillWheel {
            HillWheel(offset: offset, top: top, geometry: geometry, reduceMotion: false)
        }
        return .asymmetric(insertion: .modifier(active: wheel(1), identity: wheel(0)),
                           removal: .modifier(active: wheel(-1), identity: wheel(0)))
    }
}

/// Bir sıçrayış isteği. `id` değişince oynar: çömelir, sıçrar, ezilerek konar.
struct Hop: Equatable {
    var id = 0
    var height: CGFloat = 0
    /// 1 ya da 3: yerinde bir zıplama ya da seke seke yürüyüş.
    var steps = 1

    mutating func jump(_ height: CGFloat, steps: Int = 1) {
        self = Hop(id: id + 1, height: height, steps: steps)
    }
}

private struct HopPose {
    var y: CGFloat = 0
    /// Artı uzar, eksi basılır.
    var stretch: CGFloat = 0
}

private struct HopEffect: ViewModifier {
    let hop: Hop
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let h = reduceMotion ? 0 : hop.height
        let many: CGFloat = hop.steps > 1 ? 1 : 0
        let give: CGFloat = reduceMotion ? 0 : min(1, 0.45 + h / 120)
        content.keyframeAnimator(initialValue: HopPose(), trigger: hop) { view, pose in
            view
                .scaleEffect(x: 1 - pose.stretch * 0.7, y: 1 + pose.stretch, anchor: .bottom)
                .offset(y: -pose.y)
        } keyframes: { _ in
            KeyframeTrack(\.y) {
                LinearKeyframe(0, duration: 0.09)
                CubicKeyframe(h, duration: 0.15)
                CubicKeyframe(0, duration: 0.15)
                CubicKeyframe(h * 0.8 * many, duration: 0.13)
                CubicKeyframe(0, duration: 0.13)
                CubicKeyframe(h * 0.6 * many, duration: 0.12)
                CubicKeyframe(0, duration: 0.12)
            }
            KeyframeTrack(\.stretch) {
                CubicKeyframe(-0.1 * give, duration: 0.09)
                CubicKeyframe(0.09 * give, duration: 0.14)
                LinearKeyframe(0.04 * give, duration: 0.14)
                CubicKeyframe(-0.13 * give, duration: 0.06)
                SpringKeyframe(0, duration: 0.6, spring: Spring(response: 0.3, dampingRatio: 0.38))
            }
        }
    }
}

extension View {
    func hops(_ hop: Hop) -> some View { modifier(HopEffect(hop: hop)) }
}

/// Ayağın altındaki yumuşak gölge.
struct GroundShadow: View {
    let width: CGFloat
    var body: some View {
        Ellipse()
            .fill(MP.C.World.ground)
            .frame(width: width, height: width * 0.14)
            .accessibilityHidden(true)
    }
}
