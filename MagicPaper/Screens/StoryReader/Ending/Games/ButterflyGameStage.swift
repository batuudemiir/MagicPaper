import SwiftUI

/// Kelebeğin kanadının sahnesi: kâğıt kelebek ortada, dört boya altında. "Katla" boyayı
/// öbür kanada basar, "Uçur" kelebeği arkadaşın başına kondurur.
struct ButterflyGameStage: View {
    let scene: StoryGameScene

    @EnvironmentObject private var host: StoryGameHost
    @State private var game = ButterflyGame()
    /// Sağ kanat: 1 açık, -1 öbürünün üstünde.
    @State private var fold = 1.0
    @State private var folding = false
    @State private var flownAt: Date?

    private static let hill = 412.0
    private static let hero = 66.0
    private static let heroHeight = 112.0
    private static let middle = CGPoint(x: 141, y: 236)
    private static let flight = 3.2
    static let paints = [MP.C.introPurple, MP.C.World.caps[0], MP.C.introStar, MP.C.World.leaves[1]]
    private static let names = ["Mor benek koy", "Turuncu benek koy", "Sarı benek koy", "Yeşil benek koy"]

    private var space: StoryGameSpace { scene.space }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillWorld(top: space.point(0, Self.hill).y, turn: 0, sky: .clear, hill: MP.C.World.hillPaper, plants: false, lively: scene.lively)
            StoryGameHero(scene: scene, x: Self.hero, hill: Self.hill, height: Self.heroHeight, line: host.line,
                          // Uçunca balon, kelebeğin konacağı yerin üstünde durur.
                          bubbleBottom: flownAt == nil ? 116 : perch.y - 42)
            TimelineView(.animation(paused: flownAt == nil || host.isDone || !scene.lively)) { timeline in
                butterfly(at: timeline.date)
            }
            if flownAt == nil {
                wings
                palette.transition(.opacity)
                if !game.strokes.isEmpty { button.transition(.opacity) }
            }
        }
        .task { host.say(StoryGameCopy.wingStart) }
    }

    // MARK: - Oyun

    private func press() {
        host.touched()
        if game.hasFreshPaint { foldWings() } else { fly() }
    }

    private func foldWings() {
        guard !folding else { return }
        folding = true
        MPSound.play(.page)
        let half = 0.55
        withAnimation(scene.lively ? .easeInOut(duration: half) : nil) { fold = -1 }
        Task {
            try? await Task.sleep(for: .seconds(scene.lively ? half + 0.15 : 0.1))
            guard !host.isClosed else { return }
            game.fold()
            withAnimation(scene.lively ? .easeInOut(duration: half) : nil) { fold = 1 }
            try? await Task.sleep(for: .seconds(scene.lively ? half : 0.1))
            guard !host.isClosed else { return }
            folding = false
            host.settle(.earned)
            host.say(StoryGameCopy.wingSame)
        }
    }

    private func fly() {
        guard game.canFly, !folding else { return }
        withAnimation(scene.lively ? MP.M.base : MP.M.slow) {
            game.fly()
            flownAt = Date()
        }
        MPSound.play(.twinkle)
        host.say(StoryGameCopy.wingFlies)
        host.after(scene.lively ? Self.flight : MP.M.StoryGameBeat.look) {
            host.settle(.earned)
            host.say(StoryGameCopy.wingDone)
            host.after(MP.M.StoryGameBeat.end) { host.finish() }
        }
    }

    // MARK: - Kelebek

    /// Kelebeğin konduğu yer: arkadaşın başı.
    private var perch: CGPoint {
        let foot = space.units(space.rim(Self.hero, hill: Self.hill))
        return CGPoint(x: foot.x + 4, y: foot.y - Self.heroHeight * scene.cast.hero.height / 142 - 4)
    }

    private func butterfly(at now: Date) -> some View {
        let u = flownAt.map { scene.lively ? min(1, max(0, now.timeIntervalSince($0) / Self.flight)) : 1 } ?? 0
        let e = u * u * (3 - 2 * u), t = now.timeIntervalSinceReferenceDate, start = Self.middle, end = perch
        let x = start.x + (end.x - start.x) * e + 64 * sin(u * 2 * .pi) * (1 - u * 0.4)
        let y = start.y + (end.y - start.y) * e - 50 * sin(u * .pi)
        let flaps = flownAt != nil && scene.lively && !host.isDone
        return PaperButterfly(strokes: game.strokes, unit: space.unit, fold: fold,
                              flap: flaps ? 0.4 + 0.6 * abs(cos(t * (u < 1 ? 9 : 2.2))) : 1)
            .scaleEffect(1 - 0.72 * MPCurve.easeOut(u))
            .rotationEffect(.radians(flaps ? 0.28 * sin(u * 2 * .pi) : 0))
            .position(space.point(x, y))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// Parmağın değdiği yer: iki kanadın üstü.
    private var wings: some View {
        let size = CGSize(width: space.length(PaperButterfly.size.width), height: space.length(PaperButterfly.size.height))
        return Color.clear
            .frame(width: size.width, height: size.height)
            .contentShape(Rectangle())
            .mpGesture(DragGesture(minimumDistance: 0)
                .onChanged { value in
                    guard !folding else { return }
                    host.touched()
                    if game.strokes.isEmpty || value.translation == .zero { MPSound.play(.page) }
                    withAnimation(nil) {
                        game.draw(at: CGPoint(x: (value.location.x - size.width / 2) / space.unit, y: (value.location.y - size.height / 2) / space.unit))
                    }
                },
                settled: { game.lift() })
            .gameNudge(game.strokes.isEmpty && host.nudge != .none, lively: scene.lively)
            .accessibilityHidden(true)
            .position(space.point(Self.middle.x, Self.middle.y))
    }

    // MARK: - Boyalar

    private var palette: some View {
        HStack(spacing: 0) {
            ForEach(0..<ButterflyGame.paints, id: \.self) { i in
                let isOn = game.paint == i
                Circle().fill(Self.paints[i])
                    .frame(width: space.length(40), height: space.length(40))
                    .padding(MP.S.x1)
                    .background(isOn ? MP.C.introInk : MP.C.introPaper, in: Circle())
                    .scaleEffect(isOn ? 1.12 : 0.92)
                    .animation(MP.M.gated(MP.M.spring), value: game.paint)
                    .frame(width: max(space.length(58), MPSize.minTouchHero), height: MPSize.minTouchHero)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        host.touched()
                        MPHaptics.selection()
                        game.paint = i
                    }
                    .gameButton(Self.names[i]) {
                        guard !folding else { return }
                        host.touched()
                        game.dab(i)
                    }
                    .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .position(space.point(141, 468))
    }

    private var button: some View {
        MPButton(title: game.hasFreshPaint || folding ? "Katla" : "Uçur", size: .hero, action: press)
            .disabled(folding)
            .gameNudge(host.nudge != .none, lively: scene.lively)
            .position(space.point(141, 536))
    }
}

/// Kâğıt kelebek. `fold` sağ kanadı öbürünün üstüne kapatır, `flap` iki kanadı kısar.
struct PaperButterfly: View, Animatable {
    let strokes: [ButterflyGame.Stroke]
    let unit: CGFloat
    var fold: Double
    var flap: Double

    static let size = CGSize(width: 244, height: 240)
    static let brush = 21.0

    var animatableData: Double {
        get { fold }
        set { fold = newValue }
    }

    /// Sağ kanat, kelebeğin ortasına göre.
    static let wing: Path = {
        var path = Path()
        path.move(to: CGPoint(x: 2, y: -10))
        path.addCurve(to: CGPoint(x: 112, y: -94), control1: CGPoint(x: 14, y: -92), control2: CGPoint(x: 84, y: -128))
        path.addCurve(to: CGPoint(x: 5, y: 2), control1: CGPoint(x: 132, y: -60), control2: CGPoint(x: 96, y: -8))
        path.closeSubpath()
        path.move(to: CGPoint(x: 4, y: 2))
        path.addCurve(to: CGPoint(x: 90, y: 68), control1: CGPoint(x: 58, y: -2), control2: CGPoint(x: 102, y: 28))
        path.addCurve(to: CGPoint(x: 2, y: 22), control1: CGPoint(x: 78, y: 104), control2: CGPoint(x: 28, y: 86))
        path.closeSubpath()
        return path
    }()

    var body: some View {
        Canvas { context, size in
            var c = context
            c.translateBy(x: size.width / 2, y: size.height / 2)
            c.scaleBy(x: unit, y: unit)
            wing(-1, scale: flap, showsPaint: true, in: c)
            wing(1, scale: flap * fold, showsPaint: fold > 0, in: c)
            let ink = GraphicsContext.Shading.color(MP.C.introInk)
            for side in [-1.0, 1.0] {
                var feeler = Path()
                feeler.move(to: CGPoint(x: 0, y: -34))
                feeler.addQuadCurve(to: CGPoint(x: side * 20, y: -68), control: CGPoint(x: side * 6, y: -62))
                c.stroke(feeler, with: ink, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                c.fill(Path(ellipseIn: CGRect(x: side * 20 - 3.6, y: -71.6, width: 7.2, height: 7.2)), with: ink)
            }
            c.fill(Path(roundedRect: CGRect(x: -6, y: -38, width: 12, height: 84), cornerRadius: 6), with: ink)
            c.fill(Path(ellipseIn: CGRect(x: -9, y: -47, width: 18, height: 18)), with: ink)
            for x in [-3.0, 3.0] {
                c.fill(Path(ellipseIn: CGRect(x: x - 1.7, y: -41.7, width: 3.4, height: 3.4)), with: .color(MP.C.introPaper))
            }
        }
        .frame(width: Self.size.width * unit, height: Self.size.height * unit)
    }

    private func wing(_ side: Double, scale: Double, showsPaint: Bool, in context: GraphicsContext) {
        guard abs(scale) > 0.02 else { return }
        var c = context
        c.scaleBy(x: scale, y: 1)
        let shape = side < 0 ? Self.wing.applying(CGAffineTransform(scaleX: -1, y: 1)) : Self.wing
        c.fill(shape.offsetBy(dx: 0, dy: 4), with: .color(MP.C.World.ground))
        c.fill(shape, with: .color(showsPaint ? MP.C.introPaper : MP.C.World.hillPaper))
        if showsPaint {
            var inside = c
            inside.clip(to: shape)
            for stroke in strokes {
                var path = Path()
                path.move(to: stroke.points[0])
                // Tek nokta da yuvarlak benek olur.
                path.addLine(to: CGPoint(x: stroke.points[0].x + 0.1, y: stroke.points[0].y))
                for point in stroke.points.dropFirst() { path.addLine(to: point) }
                inside.stroke(path, with: .color(ButterflyGameStage.paints[stroke.paint]),
                              style: StrokeStyle(lineWidth: Self.brush, lineCap: .round, lineJoin: .round))
            }
        }
        c.stroke(shape, with: .color(MP.C.World.edgeLilac), lineWidth: 2.5)
    }
}
