import SwiftUI

/// Zil ezgisinin sahnesi: üç zil dalda asılı, arkadaş altında. Her ses zilin çevresinde
/// halka, altta nokta olarak da görünür; ses kapalıyken de oynanır.
struct BellsGameStage: View {
    let scene: StoryGameScene

    @EnvironmentObject private var host: StoryGameHost
    @State private var game: BellsGame
    @State private var art: [String: UIImage] = [:]
    /// Her zilin kaçıncı çalışı: halka ve sallanma bununla başlar.
    @State private var rung = [0, 0, 0]
    /// Arkadaşın çaldığı ezgide kaçıncı ses; çalmıyorken `nil`.
    @State private var demo: Int?
    /// Arkadaş konuşuyor ya da çalıyor.
    @State private var busy = true
    @State private var pressed: Set<Int> = []
    @State private var hop = Hop()

    private static let hill = 414.0
    private static let bell = "mp-story-spot-silver-bell-r1"
    private static let branch = "v4_bare_low_branch_r1"
    private static let spots = [CGPoint(x: 58, y: 98), CGPoint(x: 146, y: 90), CGPoint(x: 226, y: 78)]
    private static let widths = [84.0, 64.0, 46.0]
    private static let cues: [MPSound.Cue] = [.bellLow, .bellMid, .bellHigh]
    private static let names = ["Büyük zil, kalın sesli", "Orta zil", "Küçük zil, ince sesli"]
    /// Ezgide iki sesin arası.
    private static let beat = 0.62

    init(scene: StoryGameScene) {
        self.scene = scene
        _game = State(initialValue: BellsGame(seed: scene.seed))
    }

    private var space: StoryGameSpace { scene.space }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillWorld(top: space.point(0, Self.hill).y, turn: 0, sky: .clear, hill: MP.C.World.hillPaper, lively: scene.lively)
            GamePicture(image: art[Self.branch], width: 330, space: space)
                .position(space.point(141, 84))
                .allowsHitTesting(false).accessibilityHidden(true)
            ForEach(0..<BellsGame.bells, id: \.self) { bell($0) }
            StoryGameHero(scene: scene, x: 74, hill: Self.hill, height: 112, line: host.line, hop: hop)
            if !host.isDone { score }
        }
        .task {
            MPSound.warmUp(Self.cues)
            art = await StoryGameArt.load([Self.bell, Self.branch], side: 1000)
            host.say(StoryGameCopy.bellsStart)
            host.after(1.2) { listen(to: game.tune) }
        }
        .onGameHelp(host) {
            if game.phase == .own {
                if game.endOwn() { echo() }
            } else if let next = game.next {
                ring(next)
            }
        }
    }

    // MARK: - Oyun

    private func strike(_ bell: Int) {
        rung[bell] += 1
        MPSound.play(Self.cues[bell])
    }

    /// Arkadaş ezgiyi çalar, sonra sıra çocuğa geçer.
    private func listen(to tune: [Int], then after: (() -> Void)? = nil) {
        busy = true
        Task {
            for (i, bell) in tune.enumerated() {
                guard !host.isClosed else { return }
                host.touched()
                demo = i + 1
                strike(bell)
                try? await Task.sleep(for: .seconds(Self.beat))
            }
            guard !host.isClosed else { return }
            demo = nil
            busy = false
            host.touched()
            if let after { return after() }
            game.listened()
            host.say(StoryGameCopy.bellsTurn)
        }
    }

    private func ring(_ bell: Int) {
        guard demo == nil, !host.isDone else { return }
        host.touched()
        host.hush()
        strike(bell)
        // Arkadaş konuşurken de zil çalınır, ezgiye sayılmaz.
        guard !busy else { return }
        switch game.ring(bell) {
        case .ignored, .heard, .note: break
        case .again:
            busy = true
            host.after(0.7) {
                MPSound.play(.retry)
                host.say(StoryGameCopy.bellsAgain)
                host.after(0.9) { listen(to: game.tune) }
            }
        case .tuneDone:
            busy = true
            hop.jump(space.length(18))
            host.after(0.7) {
                guard game.phase != .own else {
                    busy = false
                    return host.say(StoryGameCopy.bellsOwn)
                }
                host.say(StoryGameCopy.bellsNext[game.round - 1])
                host.after(0.9) { listen(to: game.tune) }
            }
        case .ownDone: echo()
        }
    }

    /// Arkadaş çocuğun ezgisini geri çalar.
    private func echo() {
        busy = true
        host.after(0.7) {
            host.say(StoryGameCopy.bellsEcho)
            host.after(0.9) {
                hop.jump(space.length(14), steps: 3)
                listen(to: game.own) {
                    host.say(StoryGameCopy.bellsDone)
                    host.after(MP.M.StoryGameBeat.end) { host.finish() }
                }
            }
        }
    }

    // MARK: - Çizim

    private func bell(_ i: Int) -> some View {
        let isNext = !busy && game.next == i && (game.showsNext || host.nudge != .none)
        let top = space.point(Self.spots[i].x, Self.spots[i].y), width = space.length(Self.widths[i])
        return RingingBell(image: art[Self.bell], width: width, string: space.length(22), count: rung[i], lively: scene.lively)
            .gameNudge(isNext || (game.phase == .own && host.nudge != .none), lively: scene.lively)
            .background {
                if isNext { Circle().stroke(MP.C.introPaper, lineWidth: MP.E.width).padding(-MP.S.x2) }
            }
            .frame(minWidth: MPSize.minTouchHero, minHeight: MPSize.minTouchHero, alignment: .top)
            .contentShape(Rectangle())
            // Parmak değince çalar, kalkınca değil.
            .mpGesture(DragGesture(minimumDistance: 0).onChanged { _ in
                if pressed.insert(i).inserted { ring(i) }
            }, settled: { pressed.remove(i) })
            .gameButton(Self.names[i], hidden: host.isDone) { ring(i) }
            .fixedSize()
            .frame(width: 0, height: 0, alignment: .top)
            .position(top)
    }

    /// Sıradaki sesler: büyük zilin noktası büyük.
    private var score: some View {
        let isOwn = game.phase == .own || game.phase == .done
        let tune = isOwn ? game.own : game.tune
        let sizes = tune.map { [28.0, 21, 15][$0] } + Array(repeating: 16, count: BellsGame.ownLength)
        return VStack(spacing: MPSpacing.sm) {
            GameDots(count: isOwn && demo == nil ? BellsGame.ownLength : tune.count,
                     filled: demo ?? (isOwn ? game.own.count : game.heard), sizes: sizes, gap: 40, space: space)
                .frame(height: space.length(30))
            GameCaption(text: busy ? "Dinle" : isOwn ? "Senin ezgin" : "Sen çal")
        }
        .position(space.point(141, 500))
        .allowsHitTesting(false)
    }
}

/// İpinden sallanan zil; çalınca bir halka açılır.
private struct RingingBell: View {
    let image: UIImage?
    let width: CGFloat
    let string: CGFloat
    let count: Int
    let lively: Bool

    private struct Swing { var angle = 0.0, ring = 1.0 }

    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(MP.C.introPurple).frame(width: MP.E.width / 2, height: string)
            if let image {
                Image(uiImage: image).resizable().scaledToFit().frame(width: width)
            }
        }
        .keyframeAnimator(initialValue: Swing(), trigger: count) { view, swing in
            view
                .background(alignment: .bottom) {
                    if count > 0, swing.ring < 1 {
                        Circle().stroke(MP.C.introPaper, lineWidth: MP.E.width)
                            .frame(width: width * 1.25, height: width * 1.25)
                            .scaleEffect(lively ? 0.8 + 0.8 * swing.ring : 1.1)
                            .opacity(1 - swing.ring)
                    }
                }
                .rotationEffect(.radians(lively ? swing.angle : 0), anchor: .top)
        } keyframes: { _ in
            KeyframeTrack(\.angle) {
                CubicKeyframe(0.26, duration: 0.12)
                CubicKeyframe(-0.18, duration: 0.24)
                CubicKeyframe(0.09, duration: 0.24)
                CubicKeyframe(0, duration: 0.3)
            }
            KeyframeTrack(\.ring) {
                MoveKeyframe(0)
                CubicKeyframe(1, duration: 0.7)
            }
        }
    }
}
