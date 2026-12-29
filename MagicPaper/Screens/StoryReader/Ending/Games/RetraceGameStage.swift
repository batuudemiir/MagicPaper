import SwiftUI

/// Geldiğin yolun sahnesi: giderken işaretler tek tek gelir, mendil ilkinin yanına düşer.
/// Dönüşte yol ikiye ayrılır, çocuk gelirken gördüğü işareti seçer.
struct RetraceGameStage: View {
    let scene: StoryGameScene

    @EnvironmentObject private var host: StoryGameHost
    @State private var game: RetraceGame
    @State private var art: [String: UIImage] = [:]
    /// Gidişte geçilen işaret sayısı; tepe bununla kayar.
    @State private var walked = 0.0
    @State private var turns = 0.0
    @State private var busy = false
    @State private var dropped = false
    @State private var found = false
    /// Ayrımda sapılan yol: -1 sol, 1 sağ.
    @State private var lean = 0.0
    @State private var hop = Hop()

    private static let hill = 384.0
    private static let spacing = 100.0
    private static let scarf = "v4_leaflike_handkerchief_r1"

    init(scene: StoryGameScene) {
        self.scene = scene
        _game = State(initialValue: RetraceGame(seed: scene.seed, age: scene.age))
    }

    private var space: StoryGameSpace { scene.space }
    private var isBack: Bool { game.phase == .choosing || game.phase == .done }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillWorld(top: space.point(0, Self.hill).y, turn: scene.lively ? walked * 0.19 + turns : 0, sky: .clear,
                      hill: MP.C.World.hillPaper, plants: false, lively: scene.lively)
            if isBack { crossing.id(game.fork).transition(.opacity) } else { wayOut.transition(.opacity) }
            walker
        }
        .task {
            art = await StoryGameArt.load(RetraceGame.Mark.allCases.compactMap(\.art) + [Self.scarf], side: 420)
            host.say(StoryGameCopy.wayStart)
        }
        .onGameHelp(host) {
            if game.phase == .walking { walk() } else if let mark = game.right { choose(mark) }
        }
    }

    // MARK: - Oyun

    private func walk() {
        guard !busy, let mark = game.walk() else { return }
        host.touched()
        busy = true
        hop.jump(space.length(12), steps: 3)
        MPSound.play(.page)
        withAnimation(scene.lively ? .easeInOut(duration: 0.9) : MP.M.slow) { walked = Double(game.at + 1) }
        Task {
            try? await Task.sleep(for: .seconds(0.9))
            guard !host.isClosed else { return }
            host.settle(.earned)
            switch mark {
            case .root: host.say(StoryGameCopy.wayRoot)
            case .stone:
                // Mendil arkadaşın arkasında, kökün yanında düşer; söylenmez.
                withAnimation(scene.lively ? .easeIn(duration: 0.6) : MP.M.slow) { dropped = true }
                host.say(StoryGameCopy.wayStone)
            default: host.say(StoryGameCopy.wayNest)
            }
            busy = false
            guard game.phase == .noticing else { return }
            host.after(0.8) {
                host.say(StoryGameCopy.wayLost)
                host.after(0.8) {
                    withAnimation(scene.lively ? MP.M.Hill.roll : MP.M.slow) {
                        game.turnBack()
                        turns -= 0.6
                    }
                    host.say(StoryGameCopy.wayFork)
                }
            }
        }
    }

    private func choose(_ mark: RetraceGame.Mark) {
        guard !busy, game.phase == .choosing else { return }
        let side = game.forks[game.fork].firstIndex(of: mark) == 0 ? -1.0 : 1.0
        // Sahne yürüyüş bitene kadar aynı ayrımda kalır.
        var after = game
        guard let isRight = after.choose(mark) else { return }
        host.touched()
        busy = true
        hop.jump(space.length(10), steps: 3)
        withAnimation(scene.lively ? .easeInOut(duration: 0.7) : MP.M.slow) { lean = side }
        host.after(0.8) {
            guard isRight else {
                game = after
                host.say(StoryGameCopy.wayOther)
                withAnimation(scene.lively ? .easeInOut(duration: 0.7) : MP.M.slow) { lean = 0 }
                busy = false
                return
            }
            host.settle(.earned)
            guard after.isDone else {
                host.say(StoryGameCopy.wayRight)
                host.after(0.4) {
                    withAnimation(scene.lively ? MP.M.Hill.roll : MP.M.slow) {
                        game = after
                        turns -= 0.6
                        lean = 0
                    }
                    host.say(StoryGameCopy.wayAgain)
                    busy = false
                }
                return
            }
            game = after
            withAnimation(scene.lively ? MP.M.spring : MP.M.base) { found = true }
            hop.jump(space.length(18))
            MPSound.play(.twinkle)
            host.say(StoryGameCopy.wayDone)
            host.after(MP.M.StoryGameBeat.end) { host.finish() }
        }
    }

    // MARK: - Arkadaş

    private var walker: some View {
        let x = isBack ? 141 + lean * 63 : 76, y = isBack ? 462 - abs(lean) * 30 : nil as Double?
        let foot = y.map { space.point(x, $0) } ?? space.rim(x, hill: Self.hill)
        let hasScarf = !dropped || found
        return ZStack(alignment: .topLeading) {
            StoryGameHero(scene: scene, x: x, hill: Self.hill, height: isBack ? 92 : 110, line: host.line, hop: hop,
                          bubbleBottom: isBack ? 292 : nil, y: y)
            GamePicture(image: art[Self.scarf], width: found ? 44 : 26, space: space)
                .opacity(hasScarf ? 1 : 0)
                .position(x: foot.x + space.length(found ? 40 : 34), y: foot.y - space.length(found ? 60 : 46))
                .allowsHitTesting(false).accessibilityHidden(true)
        }
    }

    // MARK: - Gidiş

    private var wayOut: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(RetraceGame.seen.enumerated()), id: \.offset) { i, mark in
                let foot = space.rim(141 + Self.spacing * (Double(i + 1) - walked), hill: Self.hill), isNext = !busy && game.next == mark
                RetraceMark(mark: mark, image: mark.art.flatMap { art[$0] }, space: space)
                    .gameNudge(isNext && host.nudge != .none, lively: scene.lively)
                    .frame(minWidth: space.length(96), minHeight: space.length(96), alignment: .bottom)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: walk)
                    .allowsHitTesting(isNext)
                    .gameButton("Sıradaki işarete yürü", hidden: !isNext, action: walk)
                    .standing(at: CGPoint(x: foot.x, y: foot.y + space.length(14)))
                if mark == .root {
                    GamePicture(image: art[Self.scarf], width: 34, space: space)
                        .opacity(dropped ? 1 : 0)
                        .position(x: foot.x + space.length(30), y: foot.y + space.length(dropped ? 16 : -46))
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            GameDots(count: RetraceGame.seen.count, filled: game.at + 1, space: space)
                .position(space.point(141, 520))
                .allowsHitTesting(false)
        }
        .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
    }

    // MARK: - Dönüş

    private var crossing: some View {
        let marks = game.forks[min(game.fork, game.forks.count - 1)]
        return ZStack(alignment: .topLeading) {
            Path { path in
                for side in [-1.0, 1.0] {
                    path.move(to: space.point(141, 560))
                    path.addQuadCurve(to: space.point(141 + side * 72, Self.hill + 26), control: space.point(141, 462))
                }
            }
            .stroke(MP.C.World.stem, style: StrokeStyle(lineWidth: space.length(26), lineCap: .round))
            .accessibilityHidden(true)
            ForEach(Array(marks.enumerated()), id: \.element) { i, mark in
                let foot = space.rim(i == 0 ? 60 : 222, hill: Self.hill), isOut = game.tried == mark
                RetraceMark(mark: mark, image: mark.art.flatMap { art[$0] }, space: space)
                    .gameNudge(!busy && game.right == mark && (host.nudge == .say || host.nudge == .help), lively: scene.lively)
                    .opacity(isOut ? 0.4 : 1)
                    .frame(minWidth: space.length(110), minHeight: space.length(100), alignment: .bottom)
                    .contentShape(Rectangle())
                    .onTapGesture { choose(mark) }
                    .allowsHitTesting(!busy && !isOut)
                    .gameButton(mark.label, hidden: isOut || game.isDone) { choose(mark) }
                    .standing(at: CGPoint(x: foot.x, y: foot.y + space.length(16)))
            }
        }
        .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
    }
}

private extension RetraceGame.Mark {
    /// Mantar kodda çizilir.
    var art: String? {
        switch self {
        case .root: "v4_forked_root_r1"
        case .stone: "v4_round_stopping_stone_r1"
        case .nest: "mp-story-spot-fallen-nest-r1"
        case .sign: "v4_a2_tamamlanmis_isaret_r1"
        case .mushroom: nil
        }
    }

    var width: Double {
        switch self {
        case .root: 96
        case .stone, .nest: 82
        case .sign: 74
        case .mushroom: 66
        }
    }

    var label: String {
        switch self {
        case .root: "Çatallı kökün yolu"
        case .stone: "Yuvarlak taşın yolu"
        case .nest: "Kuş yuvasının yolu"
        case .sign: "Tabelanın yolu"
        case .mushroom: "Mantarın yolu"
        }
    }
}

private struct RetraceMark: View {
    let mark: RetraceGame.Mark
    let image: UIImage?
    let space: StoryGameSpace

    var body: some View {
        Group {
            if mark == .mushroom {
                PaperMushroom().frame(width: space.length(mark.width), height: space.length(mark.width * 0.96))
            } else {
                GamePicture(image: image, width: mark.width, space: space)
            }
        }
        .background(alignment: .bottom) { GroundShadow(width: space.length(mark.width * 0.9)) }
    }
}

/// Tepenin mantarı, tek başına.
private struct PaperMushroom: View {
    var body: some View {
        Canvas { context, size in
            let s = size.width / 34
            context.translateBy(x: size.width / 2, y: size.height)
            context.scaleBy(x: s, y: s)
            context.fill(Path(roundedRect: CGRect(x: -5, y: -16, width: 10, height: 16), cornerRadius: 4), with: .color(MP.C.World.stem))
            var cap = Path()
            cap.addArc(center: CGPoint(x: 0, y: -14), radius: 16, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            cap.addQuadCurve(to: CGPoint(x: 0, y: -8), control: CGPoint(x: 16, y: -8))
            cap.addQuadCurve(to: CGPoint(x: -16, y: -14), control: CGPoint(x: -16, y: -8))
            context.fill(cap, with: .color(MP.C.World.caps[0]))
            for dot in [CGRect(x: -10, y: -24, width: 6, height: 6), CGRect(x: 3, y: -25, width: 5, height: 5)] {
                context.fill(Path(ellipseIn: dot), with: .color(MP.C.introPaper))
            }
        }
    }
}
