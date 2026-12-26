import SwiftUI

/// İki yandan bakın sahnesi: dalın altındaki yaprak bir yandan ince uç, öbür yandan kıvrım
/// gösterir. Sahne parmakla ya da iki okla çevrilir; iki görüntü birleşince tek yaprak olur.
struct TwoSidesGameStage: View {
    let scene: StoryGameScene

    @EnvironmentObject private var host: StoryGameHost
    @State private var game = TwoSidesGame()
    @State private var art: [String: UIImage] = [:]
    @State private var hold = GameHold<TwoSidesGame.Side>()
    @State private var startTurn: Double?
    /// İki resim birleşti, tek kart duruyor.
    @State private var isWhole = false
    @State private var hop = Hop()

    private static let hill = 348.0
    private static let ground = 380.0
    private static let log = "v4_l2_dal_yaprak_ucu_r1"
    private static let leaf = "v4_l2_kivrik_yaprak_arka_r1"

    private var space: StoryGameSpace { scene.space }
    private var motion: Animation { scene.lively ? MP.M.spring : MP.M.base }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillWorld(top: space.point(0, Self.hill).y, turn: scene.lively ? game.turn * 0.04 : 0, sky: .clear,
                      hill: MP.C.World.hillPaper, lively: scene.lively)
            find
            if !game.isPairing, !game.hasBoth { turner }
            ForEach(TwoSidesGame.Side.allCases, id: \.self) { side in
                if game.seen.contains(side), !isWhole { card(side) }
            }
            if isWhole { whole.transition(scene.lively ? .scale(scale: 0.86).combined(with: .opacity) : .opacity) }
        }
        .task {
            art = await StoryGameArt.load([Self.log, Self.leaf], side: 1000)
            host.say(StoryGameCopy.sidesStart)
        }
        .onGameHelp(host) {
            guard startTurn == nil, hold.id == nil else { return }
            if game.isPairing { join() } else { look(game.next) }
        }
    }

    // MARK: - Oyun

    private func saw(_ side: TwoSidesGame.Side) {
        host.settle(.earned)
        host.say(side == .left ? StoryGameCopy.sidesLeft : StoryGameCopy.sidesRight)
        guard game.hasBoth else { return }
        startTurn = nil
        host.after(MP.M.StoryGameBeat.look) {
            withAnimation(scene.lively ? MP.M.Hill.settle : MP.M.slow) { game.pair() }
            host.say(StoryGameCopy.sidesPair)
        }
    }

    private func look(_ side: TwoSidesGame.Side) {
        host.touched()
        var found: TwoSidesGame.Side?
        withAnimation(scene.lively ? MP.M.Hill.settle : MP.M.slow) { found = game.look(side) }
        if let found { saw(found) }
    }

    private func join() {
        guard game.isPairing, !game.isDone else { return }
        host.touched()
        withAnimation(motion) { game.join() }
        host.settle(.page)
        host.after(0.35) {
            withAnimation(motion) { isWhole = true }
            MPSound.play(.twinkle)
            hop.jump(space.length(18))
            host.say(StoryGameCopy.sidesDone)
            host.after(MP.M.StoryGameBeat.end) { host.finish() }
        }
    }

    // MARK: - Dal ve yaprak

    private var find: some View {
        let turn = game.turn, away = abs(turn)
        let log = CGPoint(x: 141 + turn * 13, y: Self.ground), leaf = CGPoint(x: 141 - turn * 62, y: Self.ground + 34 * max(0, 1 - away * 1.3))
        return ZStack(alignment: .topLeading) {
            GroundShadow(width: space.length(224)).position(space.point(141, Self.ground + 2))
            GamePicture(image: art[Self.leaf], width: 128, space: space)
                .standing(at: space.point(leaf.x, leaf.y))
                .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
                // Dalın altında kalan kısmı görünmez.
                .mask(alignment: .top) { Rectangle().frame(height: space.point(0, Self.ground + 4).y) }
            StoryGameHero(scene: scene, x: log.x - 18 - turn * 4, hill: Self.hill, height: 90, line: host.line, hop: hop,
                          y: Self.ground - 42)
            GamePicture(image: art[Self.log], width: 196, space: space)
                .standing(at: space.point(log.x, log.y + 8))
                .allowsHitTesting(false)
        }
        .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
    }

    /// Sahnenin altı parmakla çevrilir; iki ok aynı işi dokunarak yapar.
    private var turner: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
                .frame(width: space.size.width, height: space.length(210))
                .contentShape(Rectangle())
                .mpGesture(DragGesture(minimumDistance: StoryGameSpace.tapSlop)
                    .onChanged { value in
                        guard !game.hasBoth else { return }
                        host.touched()
                        let start = startTurn ?? game.turn
                        startTurn = start
                        if let side = game.turn(to: start + Double(value.translation.width / space.length(80))) { saw(side) }
                    },
                    settled: { startTurn = nil })
                .accessibilityHidden(true)
                .position(space.point(141, 345))
            ForEach([TwoSidesGame.Side.left, .right], id: \.self) { side in
                let isSeen = game.seen.contains(side)
                Button { look(side) } label: {
                    MPIcon(side == .left ? "arrow.left" : "arrow.right", size: MP.G.md, weight: .bold)
                        .foregroundStyle(MP.C.introPaper)
                        .frame(width: MPSize.minTouchHero, height: MPSize.minTouchHero)
                        .background(MP.C.introPurple.opacity(isSeen ? 0.35 : 1), in: Circle())
                        .gameNudge(host.nudge != .none && game.next == side, lively: scene.lively)
                }
                .buttonStyle(MPPressStyle())
                .accessibilityLabel(side == .left ? "Soldan bak" : "Sağdan bak")
                .position(space.point(side == .left ? 43 : 239, 470))
            }
            GameCaption(text: "Çevir")
                .position(space.point(141, 470))
                .allowsHitTesting(false)
        }
        .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
        .transition(.opacity)
    }

    // MARK: - Kartlar

    private func card(_ side: TwoSidesGame.Side) -> some View {
        let isLeft = side == .left
        let small = !game.isPairing
        let spot = small ? CGPoint(x: isLeft ? 47 : 235, y: 548) : CGPoint(x: game.isDone ? (isLeft ? 96 : 186) : isLeft ? 76 : 206, y: 462)
        let start = space.point(spot.x, spot.y), at = hold.at(start, side)
        let picture = space.length(176), size = CGSize(width: space.length(92), height: space.length(68)), edge = space.length(4)
        let inside = size.width - edge * 2
        return GamePaperCard(size: size, edge: edge) {
            if let image = art[Self.leaf] {
                Image(uiImage: image).resizable().scaledToFit().frame(width: picture)
                    // Soldaki kart yaprağın sol yarısı, sağdaki sağ yarısı.
                    .frame(width: inside, alignment: isLeft ? .leading : .trailing)
            } else {
                Color.clear
            }
        }
        .scaleEffect(small ? 0.6 : 1)
        .gameNudge(game.isPairing && !game.isDone && host.nudge != .none, lively: scene.lively)
        .gameDrag(side, hold: $hold, from: start, space: space, lift: { host.touched() }, tap: join) { point in
            let other = isLeft ? 206.0 : 76.0
            if abs(point.x - other) < 84, abs(point.y - 462) < 90 { join() }
        }
        .allowsHitTesting(game.isPairing && !game.isDone)
        .gameButton("İki resmi birleştir", hidden: !game.isPairing || !isLeft || game.isDone, action: join)
        .position(at)
        .zIndex(hold.id == side ? 1 : 0)
        .transition(scene.lively ? .scale(scale: 0.2).combined(with: .opacity) : .opacity)
    }

    private var whole: some View {
        GamePaperCard(size: CGSize(width: space.length(188), height: space.length(100)), edge: space.length(6)) {
            GamePicture(image: art[Self.leaf], width: 150, space: space)
        }
        .position(space.point(141, 462))
        .accessibilityHidden(true)
    }
}
