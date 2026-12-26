import SwiftUI

/// Böğürtlen sofrasının sahnesi: arkadaşlar tepede, tabakları önlerinde, kâse altta. Tabağa
/// dokunmak bir tane koyar; kâse boşsa bir tane geri alır.
struct SharingGameStage: View {
    let scene: StoryGameScene

    @EnvironmentObject private var host: StoryGameHost
    @State private var game = SharingGame()
    @State private var art: [String: UIImage] = [:]
    @State private var hold = GameHold<Int>()
    /// Kâseye dokununca sıradaki tabak.
    @State private var turn = 0
    @State private var hops = Array(repeating: Hop(), count: 4)
    /// Azı olan tabak, eşit çıkmayınca.
    @State private var least: Int?
    @State private var eaten = false
    /// Son arkadaş yerine geldi.
    @State private var guestIsHere = false
    private let guests: [WorldFriend]

    private static let hill = 306.0
    private static let plateY = 376.0
    private static let bowl = CGPoint(x: 141, y: 484)
    private static let berry = "v4_blackberry_fruit_r1"
    /// Ev sahibi Böğürtlen'in yeri.
    private static let hostSeat = 1

    init(scene: StoryGameScene) {
        self.scene = scene
        // Masalın arkadaşı sofrada; Ragi beşliyle aynı karede durmaz, o yüzden gelmez.
        var others = WorldFriend.allCases.filter { $0 != .bogurtlen }
        if let friend = scene.cast.hero.friend, let i = others.firstIndex(of: friend) { others.swapAt(0, i) }
        guests = [others[0], .bogurtlen, others[1], others[2]]
    }

    private var space: StoryGameSpace { scene.space }
    private var motion: Animation { scene.lively ? MP.M.spring : MP.M.base }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillWorld(top: space.point(0, Self.hill).y, turn: 0, sky: .clear, hill: MP.C.World.hillPaper, plants: false, lively: scene.lively)
            ForEach(0..<game.seats, id: \.self) { guest($0) }
            ForEach(0..<game.seats, id: \.self) { plate($0) }
            if !host.isDone { bowl.transition(.opacity) }
            ForEach(game.berries.indices, id: \.self) { berry($0) }
            if !game.isEqual { ForEach(0..<game.seats, id: \.self) { zone($0) }; bowlZone }
        }
        .task {
            art = await StoryGameArt.load([Self.berry], side: 160)
            host.say(StoryGameCopy.shareStart)
        }
        .onGameHelp(host) {
            guard hold.id == nil else { return }
            var outcome: SharingGame.Outcome?
            withAnimation(motion) { outcome = game.help() }
            answer(outcome)
        }
    }

    // MARK: - Oyun

    private func put(_ berry: Int, on seat: Int) {
        host.touched()
        var outcome: SharingGame.Outcome?
        withAnimation(motion) { outcome = game.put(berry, on: seat) }
        answer(outcome)
    }

    private func answer(_ outcome: SharingGame.Outcome?) {
        guard let outcome else { return }
        host.settle(.earned)
        least = nil
        switch outcome {
        case .placed(let count): host.say(StoryGameCopy.counts[count - 1], again: true)
        case .uneven(let seat):
            least = seat
            host.say(StoryGameCopy.shareUneven, again: true)
        case .equal: enjoy()
        }
    }

    private func enjoy() {
        host.say(game.isLast ? StoryGameCopy.shareOneEach : StoryGameCopy.shareTwoEach)
        for i in 0..<game.seats { hops[i].jump(space.length(14)) }
        host.after(0.6) {
            withAnimation(motion) { eaten = true }
            host.after(MP.M.StoryGameBeat.end) {
                guard !game.isLast else {
                    host.say(StoryGameCopy.shareDone)
                    return host.after(MP.M.StoryGameBeat.end) { host.finish() }
                }
                eaten = false
                turn = 0
                game.nextRound()
                MPSound.play(.page)
                withAnimation(scene.lively ? .easeOut(duration: 0.8) : MP.M.slow) { guestIsHere = true }
                hops[3].jump(space.length(12), steps: 3)
                host.say(StoryGameCopy.shareGuest)
            }
        }
    }

    /// Tabağa dokunuldu.
    private func tap(_ seat: Int) {
        if let berry = game.top { return put(berry, on: seat) }
        guard let berry = game.top(of: seat) else { return }
        takeBack(berry)
    }

    private func takeBack(_ berry: Int) {
        host.touched()
        least = nil
        withAnimation(motion) { _ = game.takeBack(berry) }
        MPSound.play(.page)
    }

    private func drop(_ berry: Int, at point: CGPoint) {
        if point.y > 430 { return takeBack(berry) }
        let seat = (0..<game.seats).min { abs(seatX($0) - point.x) < abs(seatX($1) - point.x) } ?? 0
        if point.y > 190 { put(berry, on: seat) }
    }

    // MARK: - Yerler

    private func seatX(_ seat: Int) -> Double { 141 + (Double(seat) - Double(game.seats - 1) / 2) * (game.seats > 3 ? 68 : 86) }

    private func place(of berry: Int) -> CGPoint {
        guard let seat = game.berries[berry] else {
            let bowl = game.berries.indices.filter { game.berries[$0] == nil }
            let i = bowl.firstIndex(of: berry) ?? 0, row = i / 3, inRow = min(3, bowl.count - row * 3)
            return CGPoint(x: Self.bowl.x + (Double(i % 3) - Double(inRow - 1) / 2) * 25, y: Self.bowl.y - 10 - Double(row) * 17)
        }
        let plate = game.berries.indices.filter { game.berries[$0] == seat }, i = plate.firstIndex(of: berry) ?? 0
        let spots = [(-11.0, -8.0), (11, -8), (0, -20), (-22, -6), (22, -6), (0, -4)]
        return CGPoint(x: seatX(seat) + (plate.count == 1 ? 0 : spots[i].0), y: Self.plateY + spots[i].1)
    }

    // MARK: - Çizim

    private func guest(_ seat: Int) -> some View {
        let waits = seat == 3 && !guestIsHere
        return StoryGameHero(scene: scene.with(guests[seat]), x: seatX(seat) + (waits ? 130 : 0), hill: Self.hill,
                             height: game.seats > 3 ? 84 : 100, line: seat == Self.hostSeat ? host.line : nil, hop: hops[seat],
                             bubbleBottom: game.seats > 3 ? 212 : 196)
            .accessibilityElement(children: seat == Self.hostSeat ? .contain : .ignore)
            .accessibilityHidden(seat != Self.hostSeat)
    }

    private func plate(_ seat: Int) -> some View {
        VStack(spacing: MP.S.x1) {
            ZStack {
                Ellipse().fill(MP.C.World.ground).frame(width: space.length(62), height: space.length(22)).offset(y: space.length(4))
                Ellipse().fill(MP.C.introPaper).frame(width: space.length(62), height: space.length(20))
                Ellipse().fill(MP.C.introLilac).frame(width: space.length(44), height: space.length(13))
            }
            Text(verbatim: "\(game.count(seat))").mpText(.section).foregroundStyle(MP.C.introInk)
                .contentTransition(.numericText())
                .opacity(game.count(seat) == 0 || eaten ? 0 : 1)
        }
        .gameNudge(least == seat || (host.nudge != .none && game.top == nil && !game.isEqual && game.count(seat) == 0), lively: scene.lively)
        .fixedSize()
        .frame(width: 0, height: 0, alignment: .top)
        .position(space.point(seatX(seat), Self.plateY - 11))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var bowl: some View {
        ZStack(alignment: .top) {
            Ellipse().fill(MP.C.introInk).frame(width: space.length(128), height: space.length(30))
            BowlShape().fill(MP.C.introPurple).frame(width: space.length(128), height: space.length(46)).offset(y: space.length(15))
        }
        .gameNudge(host.nudge != .none && game.top != nil, lively: scene.lively)
        .fixedSize()
        .frame(width: 0, height: 0, alignment: .top)
        .position(space.point(Self.bowl.x, Self.bowl.y - 15))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func berry(_ i: Int) -> some View {
        let spot = place(of: i), start = space.point(spot.x, spot.y), isHeld = hold.id == i
        return GamePicture(image: art[Self.berry], width: isHeld ? 30 : 23, space: space)
            .scaleEffect(eaten ? 0.1 : 1)
            .opacity(eaten ? 0 : 1)
            .position(hold.at(start, i))
            .offset(y: eaten ? -space.length(46) : 0)
            .zIndex(isHeld ? 1 : 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    // MARK: - Dokunma

    private func zone(_ seat: Int) -> some View {
        let berry = game.top(of: seat), width = space.length(game.seats > 3 ? 66 : 84)
        let label = MPAppLanguage.interfaceFormat("%@, %@ böğürtlen", locale: host.locale, guests[seat].name, "\(game.count(seat))")
        return Color.clear
            .frame(width: width, height: space.length(190))
            .gameDrag(berry ?? -1 - seat, hold: $hold, from: start(berry), space: space, lift: { host.touched() }, tap: { tap(seat) }) { point in
                if let berry { drop(berry, at: point) }
            }
            .gameButton(label) { tap(seat) }
            .accessibilityHint(game.top == nil ? "Bir tane geri al" : "Bir tane ver")
            .position(space.point(seatX(seat), 316))
    }

    private var bowlZone: some View {
        let berry = game.top
        return Color.clear
            .frame(width: space.length(150), height: space.length(100))
            .gameDrag(berry ?? -9, hold: $hold, from: start(berry), space: space, lift: { host.touched() }, tap: {
                guard let berry else { return }
                put(berry, on: turn % game.seats)
                turn += 1
            }) { point in
                if let berry, point.y <= 430 { drop(berry, at: point) }
            }
            .accessibilityHidden(true)
            .position(space.point(Self.bowl.x, Self.bowl.y))
    }

    private func start(_ berry: Int?) -> CGPoint {
        guard let berry else { return .zero }
        let spot = place(of: berry)
        return space.point(spot.x, spot.y)
    }
}

private struct BowlShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addCurve(to: CGPoint(x: rect.midX, y: rect.maxY), control1: CGPoint(x: rect.minX + rect.width * 0.02, y: rect.maxY * 0.83),
                      control2: CGPoint(x: rect.minX + rect.width * 0.21, y: rect.maxY))
        path.addCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control1: CGPoint(x: rect.maxX - rect.width * 0.21, y: rect.maxY),
                      control2: CGPoint(x: rect.maxX - rect.width * 0.02, y: rect.maxY * 0.83))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.minY), control: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.66))
        return path
    }
}
