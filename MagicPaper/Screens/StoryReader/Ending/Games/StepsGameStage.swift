import SwiftUI

/// Adım adımın sahnesi: arkadaş soldaki taşta durur, tepe altında kayar. Basılabilecek üç
/// taşın altında kaç taş uzakta olduğu yazar.
struct StepsGameStage: View {
    let scene: StoryGameScene

    @EnvironmentObject private var host: StoryGameHost
    @State private var game = StepsGame()
    @State private var art: [String: UIImage] = [:]
    /// Tepenin kaydığı yol, taş sayısıyla.
    @State private var walked = 0.0
    @State private var hopping = false
    @State private var hop = Hop()

    private static let hill = 384.0
    private static let hero = 56.0
    private static let stone = "v4_round_stopping_stone_r1"
    private static let tree = "v4_a1_toprak_siniri_r1"

    private var space: StoryGameSpace { scene.space }
    /// İki taşın arası: dokunma alanları üst üste gelmez.
    private var pitch: CGFloat { max(space.length(60), MPSize.minTouchHero) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillWorld(top: space.point(0, Self.hill).y, turn: scene.lively ? Double(walked * pitch / HillGeometry(size: space.size).radius) : 0,
                      sky: .clear, hill: MP.C.World.hillPaper, plants: false, lively: scene.lively)
            GamePicture(image: art[Self.tree], width: 230, space: space)
                .standing(at: on(Double(StepsGame.stones) + 1.4, below: 20))
                .allowsHitTesting(false).accessibilityHidden(true)
            ForEach(0...StepsGame.stones, id: \.self) { stone($0) }
            StoryGameHero(scene: scene, x: Self.hero, hill: Self.hill, height: 96, line: host.line, hop: hop)
            if !host.isDone { count }
        }
        .task {
            art = await StoryGameArt.load([Self.stone, Self.tree], side: 1000)
            host.say(StoryGameCopy.stepsStart)
        }
        .onGameHelp(host) { go(to: game.at + 1) }
    }

    /// `n`. taşın tepedeki yeri.
    private func on(_ n: Double, below: Double) -> CGPoint {
        let x = space.point(Self.hero, 0).x + CGFloat(n - walked) * pitch, top = space.point(0, Self.hill).y
        return CGPoint(x: x, y: HillGeometry(size: space.size).rimY(x: x, top: top) + space.length(below))
    }

    private func go(to stone: Int) {
        guard !hopping else { return }
        host.touched()
        guard let long = game.step(to: stone) else { return }
        hopping = true
        hop.jump(space.length(16 + 14 * Double(long)))
        withAnimation(scene.lively ? .easeInOut(duration: 0.5) : MP.M.slow) { walked = Double(stone) }
        MPSound.play(.page)
        Task {
            try? await Task.sleep(for: .seconds(0.5))
            hopping = false
            host.settle(.earned)
            guard game.isDone else { return host.say(StoryGameCopy.stepsTook[long - 1], again: true) }
            host.say(StoryGameCopy.stepsDone[game.steps - 3])
            host.after(MP.M.StoryGameBeat.end) { host.finish() }
        }
    }

    @ViewBuilder
    private func stone(_ n: Int) -> some View {
        let foot = on(Double(n), below: 24), isNext = !hopping && (game.choices?.contains(n) ?? false), long = n - game.at
        if foot.x > -pitch, foot.x < space.size.width + pitch {
            VStack(spacing: MPSpacing.xs) {
                GamePicture(image: art[Self.stone], width: 50, space: space)
                    .overlay {
                        // Basılan taşta ayak izi kalır.
                        if n == 0 || game.path.contains(n) {
                            HStack(spacing: MP.S.x1) {
                                ForEach(0..<2, id: \.self) { _ in Ellipse().frame(width: space.length(6), height: space.length(9)) }
                            }
                            .foregroundStyle(MP.C.introPurple.opacity(0.6))
                        }
                    }
                Text(verbatim: "\(max(1, long))").mpText(.section).foregroundStyle(MP.C.introPaper)
                    .frame(width: space.length(30), height: space.length(30))
                    .background(MP.C.introPurple, in: Circle())
                    .opacity(isNext ? 1 : 0)
            }
            .gameNudge(isNext && long == 1 && host.nudge != .none, lively: scene.lively)
            .frame(width: pitch, alignment: .top)
            .frame(minHeight: MPSize.minTouchHero, alignment: .top)
            .contentShape(Rectangle())
            .onTapGesture { go(to: n) }
            .allowsHitTesting(isNext)
            .gameButton(["Yakın taşa bas", "Orta taşa bas", "Uzak taşa bas"][min(2, max(0, long - 1))], hidden: !isNext) { go(to: n) }
            .fixedSize()
            .frame(width: 0, height: 0, alignment: .top)
            .position(x: foot.x, y: foot.y - space.length(24))
        }
    }

    private var count: some View {
        VStack(spacing: MPSpacing.sm) {
            GameDots(count: StepsGame.stones, filled: game.at, space: space)
            GameCaption(text: game.steps == 0 ? "Bir taş seç" : MPAppLanguage.interfaceFormat("%@ adım", locale: host.locale, "\(game.steps)"))
        }
        .position(space.point(141, 524))
        .allowsHitTesting(false)
    }
}
