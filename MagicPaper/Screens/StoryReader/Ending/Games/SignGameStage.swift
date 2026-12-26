import SwiftUI

/// Yol işaretinin sahnesi: kütük tepede, iki tahta altta. Tahta sürüklenir ya da
/// dokunulur; ok yuvasında dokununca döner. İşaret tamamlanınca tepe döner, masalın
/// arkadaşı okun gösterdiği yere koşar.
struct SignGameStage: View {
    let scene: StoryGameScene

    @EnvironmentObject private var host: StoryGameHost
    @State private var game: SignGame
    @State private var art: [String: UIImage] = [:]
    @State private var arrived = false
    @State private var held: SignGame.Part?
    @State private var pulled = CGSize.zero
    /// İşaret tamam: çizgiler birleşir.
    @State private var glows = false
    /// Tepe döndü.
    @State private var turned = false
    @State private var hop = Hop()

    private static let hill = 262.0
    private static let artNames = ["game_stump_r1", "game_stump_done_r1", "game_plank_line_r1", "game_plank_arrow_r1"]
    private static let sign = "v4_a2_tamamlanmis_isaret_r1"

    init(scene: StoryGameScene) {
        self.scene = scene
        _game = State(initialValue: SignGame(seed: scene.seed))
    }

    private var space: StoryGameSpace { scene.space }
    private var wheel: UnitPoint { HillGeometry(size: space.size).anchor(top: space.point(0, Self.hill).y) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillWorld(top: space.point(0, Self.hill).y, turn: turned && scene.lively ? HillGeometry.step : 0,
                      sky: .clear, hill: MP.C.World.hillPaper, lively: scene.lively)
            stump
                .rotationEffect(.radians(turned && scene.lively ? -HillGeometry.step : 0), anchor: wheel)
                .opacity(turned && !scene.lively ? 0 : 1)
            finishedSign
                .rotationEffect(.radians(turned || !scene.lively ? 0 : HillGeometry.step), anchor: wheel)
                .opacity(turned || scene.lively ? 1 : 0)
            StoryGameHero(scene: scene, x: turned ? 104 : 66, hill: Self.hill, height: 122, line: host.line, hop: hop)
            if !turned {
                ForEach(SignGame.Part.allCases, id: \.self) { plank($0) }
            }
        }
        .task {
            art = await StoryGameArt.load(Self.artNames, trims: false)
            art.merge(await StoryGameArt.load([Self.sign])) { $1 }
            withAnimation(scene.lively ? MP.M.Hill.settle : MP.M.slow) { arrived = true }
            host.say(line)
        }
        .onChange(of: host.nudge) { _, nudge in
            guard nudge == .help, held == nil else { return }
            change { $0.help() }
        }
    }

    // MARK: - Oyun

    private var line: MPVoiceLine {
        guard game.next == .arrow else { return StoryGameCopy.signLine }
        return game.placed.contains(.arrow) ? StoryGameCopy.signTurn : StoryGameCopy.signArrow
    }

    private func change(_ step: (inout SignGame) -> Void) {
        guard !game.isDone else { return }
        host.touched()
        let before = game
        withAnimation(scene.lively ? MP.M.spring : MP.M.base) {
            held = nil
            pulled = .zero
            step(&game)
        }
        guard game != before else { return }
        host.settle(.page)
        if game.isDone { finish() } else { host.say(line) }
    }

    private func finish() {
        host.helps = false
        withAnimation(MP.M.slow) { glows = true }
        MPSound.play(.twinkle)
        Task {
            try? await Task.sleep(for: .seconds(MP.M.StoryGameBeat.look))
            guard !host.isClosed else { return }
            withAnimation(scene.lively ? MP.M.Hill.roll : MP.M.slow) { turned = true }
            hop.jump(space.length(18), steps: 3)
            host.say(StoryGameCopy.signDone)
            try? await Task.sleep(for: .seconds(MP.M.StoryGameBeat.arrive))
            host.finish()
        }
    }

    // MARK: - Çizim

    private var stump: some View {
        ZStack(alignment: .topLeading) {
            GroundShadow(width: space.length(264)).position(space.point(141, 444))
            picture("game_stump_r1", width: 300).standing(at: space.point(141, 446))
            picture("game_stump_done_r1", width: 300).standing(at: space.point(141, 446)).opacity(glows ? 1 : 0)
        }
        .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
        .accessibilityHidden(true)
    }

    private var finishedSign: some View {
        ZStack(alignment: .topLeading) {
            GroundShadow(width: space.length(96)).position(space.rim(204, hill: Self.hill + 10))
            picture(Self.sign, width: 128).standing(at: space.rim(204, hill: Self.hill + 14))
        }
        .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func picture(_ name: String, width: Double) -> some View {
        if let image = art[name] {
            Image(uiImage: image).resizable().scaledToFit().frame(width: space.length(width))
        }
    }

    private func home(_ part: SignGame.Part) -> CGPoint {
        CGPoint(x: game.trayOrder.first == part ? 82 : 200, y: arrived ? 508 : 660)
    }

    private func plank(_ part: SignGame.Part) -> some View {
        let isIn = game.placed.contains(part), isHeld = held == part
        let spot = isIn ? SignGame.slot(part) : home(part)
        let at = space.point(spot.x, spot.y)
        return picture(part == .line ? "game_plank_line_r1" : "game_plank_arrow_r1", width: isIn ? 82 : 104)
            .rotation3DEffect(.degrees(part == .arrow && game.arrowFacesRight ? 180 : 0), axis: (x: 0, y: 1, z: 0),
                              perspective: 0.3)
            .background(alignment: .bottom) {
                if !isIn { GroundShadow(width: space.length(92)).offset(y: space.length(isHeld ? 12 : 5)) }
            }
            .gameNudge(host.nudge != .none && game.next == part, lively: scene.lively)
            .frame(minWidth: MPSize.minTouchHero, minHeight: MPSize.minTouchHero)
            .contentShape(Rectangle())
            .opacity(glows ? 0 : 1)
            .mpGesture(drag(part, from: at), settled: { letGo(part) })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(LocalizedStringKey(label(part)))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { change { $0.tap(part) } }
            .accessibilityHidden(isIn && part == .line || game.isDone)
            .position(x: at.x + (isHeld ? pulled.width : 0), y: at.y + (isHeld ? pulled.height : 0))
            .zIndex(isHeld ? 1 : 0)
    }

    private func label(_ part: SignGame.Part) -> String {
        if part == .line { return "Çizgili tahtayı soldaki yuvaya koy" }
        return game.placed.contains(.arrow) ? "Ok uçlu tahtayı çevir" : "Ok uçlu tahtayı sağdaki yuvaya koy"
    }

    private func drag(_ part: SignGame.Part, from start: CGPoint) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                guard !game.isDone, !game.placed.contains(part), held == nil || held == part else { return }
                host.touched()
                held = part
                pulled = value.translation
            }
            .onEnded { value in
                if hypot(value.translation.width, value.translation.height) < StoryGameSpace.tapSlop {
                    return change { $0.tap(part) }
                }
                let at = space.units(CGPoint(x: start.x + value.translation.width, y: start.y + value.translation.height))
                change { _ = $0.drop(part, x: at.x, y: at.y) }
            }
    }

    /// Jest yarıda kesildi: tahta tepsiye döner.
    private func letGo(_ part: SignGame.Part) {
        guard held == part else { return }
        withAnimation(MP.M.gated(MP.M.spring)) {
            held = nil
            pulled = .zero
        }
    }
}
