import SwiftUI

/// Damlanın sahnesi: yaprağın ucunda damla büyür, çocuk taşta bekler. Damlalar
/// düştükçe toprakta filiz, sonunda çiçek açar.
struct DropGameStage: View {
    let scene: StoryGameScene

    @EnvironmentObject private var host: StoryGameHost
    @State private var game: DropGame
    @State private var art: [String: UIImage] = [:]
    @State private var last: Date?
    /// Son damlanın yapraktan koptuğu ve toprağa değdiği an.
    @State private var fellAt: Date?
    @State private var landedAt: Date?
    @State private var landed = 0
    @State private var sawDrop = false
    @State private var pressing = false

    private static let hill = 368.0
    private static let tip = CGPoint(x: 212, y: 240)
    private static let pivot = CGPoint(x: -44, y: 132)
    private static let leaf = "v4_green_leaf_r1"
    private static let stone = "v4_round_stopping_stone_r1"

    init(scene: StoryGameScene) {
        self.scene = scene
        _game = State(initialValue: DropGame(seed: scene.seed))
    }

    private var space: StoryGameSpace { scene.space }
    private var soil: CGPoint {
        let at = space.units(space.rim(Self.tip.x, hill: Self.hill))
        return CGPoint(x: at.x, y: at.y + 2)
    }

    var body: some View {
        TimelineView(.animation(paused: host.isDone)) { timeline in
            ZStack(alignment: .topLeading) {
                HillWorld(top: space.point(0, Self.hill).y, turn: 0, sky: .clear, hill: MP.C.World.hillPaper, lively: scene.lively)
                leafPicture(sway: sway(at: timeline.date))
                drawing(at: timeline.date).allowsHitTesting(false).accessibilityHidden(true)
                StoryGameHero(scene: scene, x: 76, hill: Self.hill, height: 128, line: host.line, bubbleBottom: 146)
                stonePicture(at: timeline.date)
            }
            .onChange(of: timeline.date) { _, now in tick(now) }
        }
        .task {
            art = await StoryGameArt.load([Self.leaf, Self.stone], side: 1000)
            host.say(StoryGameCopy.dropStart)
        }
    }

    // MARK: - Oyun

    private func tick(_ now: Date) {
        // Arka plandan dönünce geçen süre damlayı büyütmez.
        let dt = min(0.25, max(0, now.timeIntervalSince(last ?? now)))
        last = now
        guard game.isWaiting else { return }
        host.touched()
        let fell = game.advance(dt)
        if !sawDrop, game.growth > 0.12 {
            sawDrop = true
            host.say(StoryGameCopy.dropSeen)
        }
        if fell { fall(game.fallen, at: now) }
    }

    private func fall(_ count: Int, at now: Date) {
        fellAt = now
        Task {
            try? await Task.sleep(for: .seconds(MP.M.StoryGameBeat.fall))
            landed = count
            landedAt = Date()
            host.settle(.earned)
            host.say(StoryGameCopy.dropFell[count - 1])
            guard !host.isClosed, count == game.waits.count else { return }
            try? await Task.sleep(for: .seconds(MP.M.StoryGameBeat.end))
            host.finish()
        }
    }

    private func release() {
        pressing = false
        game.release(at: Date().timeIntervalSinceReferenceDate)
        host.touched()
        paused()
    }

    private func paused() {
        if !game.isWaiting, !game.isDone, game.growth > 0.05 { host.say(StoryGameCopy.dropPaused) }
    }

    // MARK: - Yaprak ve damla

    /// Yaprağın açısı: damla ağırlaştıkça uç iner, kopunca silkinir.
    private func sway(at now: Date) -> Double {
        guard scene.lively else { return 0 }
        let t = now.timeIntervalSinceReferenceDate
        let since = fellAt.map { now.timeIntervalSince($0) } ?? 9
        let shake = since < 1.4 ? -0.08 * exp(-3.2 * since) * sin(13 * since) : 0
        return shake + 0.05 * EndingMotion.seg(game.growth, 0.3, 0.7) + 0.012 * sin(t * 1.3) * (game.isWaiting ? 0.3 : 1)
    }

    private func leafPicture(sway: Double) -> some View {
        let pivot = space.point(Self.pivot.x, Self.pivot.y)
        return Group {
            if let image = art[Self.leaf] {
                Image(uiImage: image).resizable().scaledToFit()
                    .frame(width: space.length(238))
                    .scaleEffect(y: -1)
                    .rotationEffect(.radians(-0.17 + sway), anchor: .topLeading)
                    .offset(x: pivot.x, y: pivot.y)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Yaprağın ucu, birimle.
    private func hanging(_ sway: Double) -> CGPoint {
        let dx = Self.tip.x - Self.pivot.x, dy = Self.tip.y - Self.pivot.y
        return CGPoint(x: Self.pivot.x + dx * cos(sway) - dy * sin(sway), y: Self.pivot.y + dx * sin(sway) + dy * cos(sway))
    }

    private func drawing(at now: Date) -> some View {
        let sway = sway(at: now), tip = hanging(sway), soil = soil
        let sinceFall = fellAt.map { now.timeIntervalSince($0) } ?? 99
        let sinceLanding = landedAt.map { now.timeIntervalSince($0) } ?? 99
        return Canvas { context, _ in
            var c = context
            c.translateBy(x: space.origin.x, y: space.origin.y)
            c.scaleBy(x: space.unit, y: space.unit)
            let wet = grown(1, sinceLanding)
            c.fill(Path(ellipseIn: CGRect(x: soil.x - 24 * wet, y: soil.y + 2, width: 48 * wet, height: 10 * wet)),
                   with: .color(MP.C.World.ground))
            sprout(at: CGPoint(x: soil.x + 1, y: soil.y + 6), height: grown(2, sinceLanding) * 0.55 + grown(3, sinceLanding) * 0.45,
                   flower: grown(3, sinceLanding), in: c)
            if game.growth > 0 {
                let u = game.growth
                drop(at: CGPoint(x: tip.x - 1, y: tip.y - 3), radius: 1.5 + 8 * MPCurve.easeOut(min(1, u * 1.25)),
                     stretch: u < 0.7 ? 0.15 + 0.3 * u / 0.7 : 0.45 + 1.1 * MPCurve.easeIn((u - 0.7) / 0.3), in: c)
            }
            let fall = MP.M.StoryGameBeat.fall
            if sinceFall < fall {
                let u = sinceFall / fall
                drop(at: CGPoint(x: tip.x, y: tip.y + (soil.y - 20 - tip.y) * u * u), radius: 9, stretch: 0.7, in: c)
            }
            if scene.lively, sinceLanding < 0.5 {
                let u = sinceLanding / 0.5, r = 8 + 34 * MPCurve.easeOut(u)
                c.opacity = 1 - u
                c.stroke(Path(ellipseIn: CGRect(x: soil.x - r, y: soil.y + 4 - r * 0.3, width: r * 2, height: r * 0.6)),
                         with: .color(MPWorldTone.sky.deep), lineWidth: 2.5)
                c.opacity = 1
            }
            // Düşen damlalar tepede birikir.
            for i in 0..<game.waits.count {
                let at = CGPoint(x: 141 + Double(i - 1) * 26, y: Self.hill + 22)
                var pale = c
                pale.opacity = 0.25
                drop(at: at, radius: 6, stretch: 1, in: pale)
                let full = i < game.fallen ? 1 : i == game.fallen ? game.growth : 0
                if full > 0 {
                    var inside = c
                    inside.clip(to: Path(CGRect(x: at.x - 9, y: at.y + 19 - 19 * full, width: 18, height: 24)))
                    drop(at: at, radius: 6, stretch: 1, in: inside)
                }
            }
        }
        .frame(width: space.size.width, height: space.size.height)
    }

    /// `count`. damlanın büyüttüğü şey, 0...1.
    private func grown(_ count: Int, _ since: Double) -> Double {
        if landed > count { return 1 }
        guard landed == count else { return 0 }
        return scene.lively ? MPCurve.easeOut(min(1, since / 0.6)) : 1
    }

    /// Damlanın üst ucu `at`'te; `stretch` boyunun uzaması.
    private func drop(at: CGPoint, radius r: Double, stretch: Double, in context: GraphicsContext) {
        guard r > 0.3 else { return }
        var c = context
        c.translateBy(x: at.x, y: at.y)
        let h = r * (1 + stretch)
        var path = Path()
        path.move(to: .zero)
        path.addCurve(to: CGPoint(x: r, y: h), control1: CGPoint(x: r * 0.25, y: h * 0.35), control2: CGPoint(x: r, y: h - r * 0.75))
        path.addArc(center: CGPoint(x: 0, y: h), radius: r, startAngle: .zero, endAngle: .radians(.pi), clockwise: false)
        path.addCurve(to: .zero, control1: CGPoint(x: -r, y: h - r * 0.75), control2: CGPoint(x: -r * 0.25, y: h * 0.35))
        c.fill(path, with: .linearGradient(Gradient(colors: [MPWorldTone.sky.soft, MPWorldTone.sky.deep]),
                                           startPoint: CGPoint(x: -r, y: 0), endPoint: CGPoint(x: r, y: h + r)))
        c.fill(Path(ellipseIn: CGRect(x: -r * 0.55, y: h - r * 0.45, width: r * 0.34, height: r * 0.7)), with: .color(MP.C.introPaper))
    }

    private func sprout(at: CGPoint, height k: Double, flower: Double, in context: GraphicsContext) {
        guard k > 0.02 else { return }
        var c = context
        c.translateBy(x: at.x, y: at.y)
        var stem = Path()
        stem.move(to: .zero)
        stem.addQuadCurve(to: CGPoint(x: 0, y: -46 * k), control: CGPoint(x: -4, y: -24))
        c.stroke(stem, with: .color(MP.C.Creation.sproutStem), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
        for (part, side) in [(0.45, -1.0), (0.7, 1.0)] {
            var leaf = c
            leaf.translateBy(x: -1, y: -46 * k * part)
            leaf.scaleBy(x: side * min(1, k * 1.3), y: min(1, k * 1.3))
            var path = Path()
            path.move(to: .zero)
            path.addQuadCurve(to: CGPoint(x: 22, y: -9), control: CGPoint(x: 8, y: -13))
            path.addQuadCurve(to: .zero, control: CGPoint(x: 15, y: 4))
            leaf.fill(path, with: .color(MP.C.Creation.sproutLeaf))
        }
        guard flower > 0 else { return }
        c.translateBy(x: 0, y: -46 * k)
        c.scaleBy(x: flower, y: flower)
        for i in 0..<6 {
            var petal = c
            petal.rotate(by: .radians(Double(i) * .pi / 3 + 0.2))
            petal.fill(Path(ellipseIn: CGRect(x: -5, y: -16, width: 10, height: 15)), with: .color(MP.C.World.candle))
        }
        c.fill(Path(ellipseIn: CGRect(x: -5, y: -5, width: 10, height: 10)), with: .color(MP.C.introStar))
    }

    // MARK: - Taş

    @ViewBuilder
    private func stonePicture(at now: Date) -> some View {
        if let image = art[Self.stone], !host.isDone {
            let width = space.length(196), height = width * image.size.height / image.size.width
            let foot = space.point(141, 538)
            let pulse = (now.timeIntervalSinceReferenceDate * 0.4).truncatingRemainder(dividingBy: 1)
            Image(uiImage: image).resizable()
                .frame(width: width, height: height)
                .scaleEffect(x: game.isWaiting ? 1.03 : 1, y: game.isWaiting ? 0.94 : 1, anchor: .bottom)
                .animation(MP.M.gated(MP.M.spring), value: game.isWaiting)
                .background {
                    // Beklerken taşın çevresinde ağır bir halka.
                    if game.isWaiting {
                        Ellipse().stroke(MP.C.introPurple, lineWidth: MP.E.width * 2)
                            .scaleEffect(scene.lively ? 0.95 + 0.3 * pulse : 1.08)
                            .opacity(scene.lively ? 0.4 * (1 - pulse) : 0.4)
                    }
                }
                .gameNudge(host.nudge != .none, lively: scene.lively)
                .contentShape(Rectangle())
                .mpGesture(DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !pressing else { return }
                        pressing = true
                        host.touched()
                        if host.line == StoryGameCopy.dropPaused { host.say(StoryGameCopy.dropSeen) }
                        game.press(at: Date().timeIntervalSinceReferenceDate)
                    }
                    .onEnded { _ in release() },
                    settled: { if pressing { release() } })
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(game.isWaiting ? "Beklemeyi bırak" : "Bekle")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction {
                    game.toggle()
                    paused()
                }
                .accessibilityHidden(game.isDone)
                .position(x: foot.x, y: foot.y - height / 2)
        }
    }
}
