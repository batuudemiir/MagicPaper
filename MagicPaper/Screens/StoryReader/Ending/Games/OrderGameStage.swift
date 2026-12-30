import SwiftUI

/// Önce ne oldu? sahnesi: yukarıda ip, altta masalın karışmış üç resmi. Sıra doğruysa her
/// resim öne çıkar ve o sayfanın ilk cümlesi okunur.
struct OrderGameStage: View {
    let scene: StoryGameScene

    @EnvironmentObject private var host: StoryGameHost
    @State private var game: OrderGame
    @State private var art: [Int: UIImage] = [:]
    @State private var hold = GameHold<Int>()
    /// Cümlesi okunan resim.
    @State private var told: Int?
    @State private var hop = Hop()

    private static let hill = 396.0
    private static let lineY = 140.0
    private static let trayY = 484.0
    private static let columns = [50.0, 141, 232]

    init(scene: StoryGameScene) {
        self.scene = scene
        _game = State(initialValue: OrderGame(seed: scene.seed))
    }

    private var space: StoryGameSpace { scene.space }
    private var motion: Animation { scene.lively ? MP.M.spring : MP.M.base }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillWorld(top: space.point(0, Self.hill).y, turn: 0, sky: .clear, hill: MP.C.World.hillPaper, plants: false, lively: scene.lively)
            string
            StoryGameHero(scene: scene, x: 66, hill: Self.hill, height: 104, line: host.line, hop: hop)
            ForEach(0..<OrderGame.count, id: \.self) { card($0) }
        }
        .task {
            for (i, picture) in scene.tale.pictures.enumerated() { art[i] = await picture.load(width: 480) }
            host.say(StoryGameCopy.orderStart)
        }
        .onGameHelp(host) {
            guard hold.id == nil else { return }
            var outcome: OrderGame.Outcome?
            withAnimation(motion) { outcome = game.help() }
            answer(outcome)
        }
    }

    // MARK: - Oyun

    private func hang(_ card: Int, at slot: Int) {
        host.touched()
        var outcome: OrderGame.Outcome?
        withAnimation(motion) { outcome = game.hang(card, at: slot) }
        answer(outcome)
    }

    private func answer(_ outcome: OrderGame.Outcome?) {
        guard let outcome else { return }
        host.settle(.earned)
        switch outcome {
        case .hung: host.say(game.line.filter { $0 != nil }.count == 1 ? StoryGameCopy.orderThen : StoryGameCopy.orderLast)
        case .mixed:
            host.say(StoryGameCopy.orderMixed)
            host.after(MP.M.StoryGameBeat.look) {
                withAnimation(motion) { game.dropMisplaced() }
                MPSound.play(.retry)
            }
        case .done:
            hop.jump(space.length(16))
            host.after(0.5) { tell(0) }
        }
    }

    /// Resimler sırayla kendi cümlesini söyler.
    private func tell(_ card: Int) {
        guard scene.tale.pictures.indices.contains(card) else {
            withAnimation(motion) { told = nil }
            host.say(StoryGameCopy.orderDone)
            return host.after(MP.M.StoryGameBeat.end) { host.finish() }
        }
        withAnimation(motion) { told = card }
        MPSound.play(.page)
        host.say(StoryGameCopy.fromStory(scene.tale.pictures[card].sentence), again: true)
        host.after(2.4) { tell(card + 1) }
    }

    private func tap(_ card: Int) {
        host.touched()
        if game.slot(of: card) != nil {
            withAnimation(motion) { game.takeDown(card) }
        } else if let free = game.free {
            hang(card, at: free)
        }
    }

    private func drop(_ card: Int, at point: CGPoint) {
        guard point.y < 300 else { return withAnimation(motion) { game.takeDown(card) } }
        hang(card, at: Self.columns.indices.min { abs(Self.columns[$0] - point.x) < abs(Self.columns[$1] - point.x) } ?? 0)
    }

    // MARK: - Çizim

    private var string: some View {
        ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: CGPoint(x: 0, y: space.point(0, 84).y))
                path.addQuadCurve(to: CGPoint(x: space.size.width, y: space.point(0, 84).y), control: CGPoint(x: space.size.width / 2, y: space.point(0, 108).y))
            }
            .stroke(MP.C.World.trunk, style: StrokeStyle(lineWidth: space.length(3.5), lineCap: .round))
            ForEach(0..<OrderGame.count, id: \.self) { slot in
                RoundedRectangle(cornerRadius: MP.R.button, style: .continuous)
                    .stroke(MP.C.introPaper, style: StrokeStyle(lineWidth: MP.E.width, dash: [MP.S.x2, MP.S.x2]))
                    .overlay { Text(verbatim: "\(slot + 1)").mpText(.cover).foregroundStyle(MP.C.introPaper) }
                    .frame(width: space.length(80), height: space.length(76))
                    .opacity(game.line[slot] == nil ? 1 : 0)
                    .position(space.point(Self.columns[slot], Self.lineY))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func card(_ i: Int) -> some View {
        let slot = game.slot(of: i), isHeld = hold.id == i
        let start = space.point(Self.columns[slot ?? game.tray[i]], slot == nil ? Self.trayY : Self.lineY)
        let isNext = host.nudge != .none && game.next == i && slot == nil
        let sentence = scene.tale.pictures.indices.contains(i) ? scene.tale.pictures[i].sentence : ""
        let place = slot.map { "\($0 + 1). sırada" }
        return GamePaperCard(size: CGSize(width: space.length(84), height: space.length(80)), edge: space.length(4)) {
            if let image = art[i] {
                Image(uiImage: image).resizable()
                    .aspectRatio(contentMode: scene.tale.pictures[i].isSpot ? .fit : .fill)
                    .padding(scene.tale.pictures[i].isSpot ? MP.S.x1 : 0)
            } else {
                Color.clear
            }
        }
        .overlay(alignment: .top) {
            // Mandal
            if slot != nil {
                Capsule().fill(MP.C.World.caps[0]).frame(width: space.length(9), height: space.length(20)).offset(y: -space.length(11))
            }
        }
        .overlay(alignment: .bottom) {
            if let slot {
                Text(verbatim: "\(slot + 1)").mpText(.supporting).foregroundStyle(MP.C.introPaper)
                    .frame(width: space.length(22), height: space.length(22))
                    .background(MP.C.introPurple, in: Circle())
                    .offset(y: space.length(9))
            }
        }
        .scaleEffect(told == i ? 1.14 : isHeld ? 1.08 : 1)
        .gameNudge(isNext, lively: scene.lively)
        .frame(minWidth: MPSize.minTouchHero, minHeight: MPSize.minTouchHero)
        .gameDrag(i, hold: $hold, from: start, space: space, lift: { host.touched() }, tap: { tap(i) }) { drop(i, at: $0) }
        .allowsHitTesting(!game.isFull)
        .accessibilityElement(children: .ignore)
        // Ekran okuyucuda resmin yerine sayfanın cümlesi; sıralama ondan yapılır.
        .accessibilityLabel(Text(verbatim: sentence))
        .accessibilityValue(place.map { Text(LocalizedStringKey($0)) } ?? Text("Henüz asılmadı"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { if !game.isFull { tap(i) } }
        .accessibilityHidden(host.isDone)
        .position(hold.at(start, i))
        .zIndex(isHeld || told == i ? 1 : 0)
    }
}
