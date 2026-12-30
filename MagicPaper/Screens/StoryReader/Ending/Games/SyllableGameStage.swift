import SwiftUI

/// Heceden köprünün sahnesi: kelime ve anlamı üstte, su ortada, hece taşları altta. Arkadaş
/// kurulan köprüden taş taş geçer.
struct SyllableGameStage: View {
    let scene: StoryGameScene

    @EnvironmentObject private var host: StoryGameHost
    @State private var game: SyllableGame
    @State private var hold = GameHold<Int>()
    /// Arkadaşın durağı: 0 bu kıyı, sonra taşlar, sonra öbür kıyı.
    @State private var stop = 0
    /// Az önce yanlış taşa dokunuldu, sıradaki sallanır.
    @State private var hints = false
    @State private var busy = false
    @State private var hop = Hop()

    private static let hill = 330.0
    private static let waterY = 364.0
    private static let trayY = 482.0

    init(scene: StoryGameScene) {
        self.scene = scene
        _game = State(initialValue: SyllableGame(words: scene.tale.words.map(\.term), seed: scene.seed))
    }

    private var space: StoryGameSpace { scene.space }
    private var motion: Animation { scene.lively ? MP.M.spring : MP.M.base }
    private var meaning: String {
        let term = game.syllables.joined()
        return scene.tale.words.first { $0.term == term }?.meaning ?? ""
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillWorld(top: space.point(0, Self.hill).y, turn: scene.lively ? -0.6 * Double(game.index) : 0, sky: .clear,
                      hill: MP.C.World.hillPaper, plants: false, lively: scene.lively)
            water
            ForEach(game.syllables.indices, id: \.self) { stone($0) }.id(game.index)
            walker
            sign
        }
        .task { host.say(StoryGameCopy.bridgeStart) }
        .onGameHelp(host) {
            if hold.id == nil, !busy, let next = game.next { put(next) }
        }
    }

    // MARK: - Oyun

    private func put(_ stone: Int) {
        guard !busy else { return }
        host.touched()
        var fits: Bool?
        withAnimation(motion) { fits = game.put(stone) }
        guard let fits else { return }
        hints = !fits
        guard fits else {
            MPSound.play(.retry)
            return host.say(StoryGameCopy.bridgeOther, again: true)
        }
        host.settle(.earned)
        host.say(StoryGameCopy.spoken(game.syllables[stone]), again: true)
        guard game.isWordDone else { return }
        busy = true
        host.after(0.5) {
            host.say(StoryGameCopy.bridgeCross)
            host.after(0.3) { cross() }
        }
    }

    /// Arkadaş taştan taşa zıplar, sonunda kelimeyi söyler.
    private func cross() {
        Task {
            for i in 1...(game.syllables.count + 1) {
                guard !host.isClosed else { return }
                host.touched()
                hop.jump(space.length(22))
                withAnimation(scene.lively ? .easeInOut(duration: 0.45) : MP.M.slow) { stop = i }
                try? await Task.sleep(for: .seconds(0.6))
                host.settle(.page)
            }
            guard !host.isClosed else { return }
            let word = game.syllables.joined()
            MPSound.play(.twinkle)
            host.say(StoryGameCopy.spoken(word.prefix(1).uppercased(with: Locale(identifier: "tr_TR")) + word.dropFirst() + "!"))
            host.after(MP.M.StoryGameBeat.look) {
                guard !game.isLast else {
                    host.say(StoryGameCopy.bridgeDone)
                    return host.after(MP.M.StoryGameBeat.end) { host.finish() }
                }
                MPSound.play(.page)
                withAnimation(scene.lively ? MP.M.Hill.roll : MP.M.slow) {
                    game.nextWord()
                    stop = 0
                }
                busy = false
                host.say(StoryGameCopy.bridgeNext)
            }
        }
    }

    // MARK: - Yerler

    /// Suda `i`. yer.
    private func slotX(_ i: Int) -> Double {
        let n = game.syllables.count
        return 141 + (Double(i) - Double(n - 1) / 2) * (n > 3 ? 40 : 46)
    }

    private func trayX(_ stone: Int) -> Double {
        let n = game.syllables.count
        return 141 + (Double(game.tray.firstIndex(of: stone) ?? stone) - Double(n - 1) / 2) * (n > 3 ? 68 : 86)
    }

    // MARK: - Çizim

    private var walker: some View {
        let n = game.syllables.count, onStone = (1...n).contains(stop)
        let x = stop == 0 ? 34.0 : onStone ? slotX(stop - 1) : 246
        let y = onStone ? Self.waterY - 4 : space.units(space.rim(x, hill: Self.hill)).y + 8
        return StoryGameHero(scene: scene, x: x, hill: Self.hill, height: 82, line: host.line, hop: hop, y: y)
            .allowsHitTesting(false)
    }

    private var sign: some View {
        VStack(spacing: MP.S.x1) {
            HStack(spacing: MP.S.x1 / 2) {
                ForEach(Array(game.syllables.enumerated()), id: \.offset) { i, syllable in
                    let isOn = i < game.placed.count
                    Text(verbatim: syllable).mpText(.cover)
                        .foregroundStyle(isOn ? MP.C.introInk : MP.ReadTheme.cream.muted)
                        .overlay(alignment: .bottom) {
                            Capsule().fill(isOn ? MP.C.introPurple : MP.C.World.edgeLilac).frame(height: MP.E.widthLG).offset(y: MP.S.x1)
                        }
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            Text(LocalizedStringKey(meaning)).mpText(.supporting).foregroundStyle(MP.C.introInk)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .padding(.top, MP.S.x1)
        }
        .padding(.horizontal, MPSpacing.lg)
        .padding(.vertical, MPSpacing.sm)
        .frame(maxWidth: space.length(208))
        .background(MP.C.introPaper, in: RoundedRectangle(cornerRadius: MP.R.button, style: .continuous))
        .background { RoundedRectangle(cornerRadius: MP.R.button, style: .continuous).fill(MP.C.World.ground).offset(y: MP.E.width) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(game.syllables.joined()). \(meaning)"))
        .position(space.point(149, 100))
    }

    private var water: some View {
        ZStack(alignment: .topLeading) {
            Ellipse().fill(MPWorldTone.sky.deep).frame(width: space.length(178), height: space.length(68)).position(space.point(141, Self.waterY + 6))
            Ellipse().fill(MPWorldTone.sky.soft).frame(width: space.length(166), height: space.length(58)).position(space.point(141, Self.waterY + 3))
            ForEach(game.syllables.indices, id: \.self) { i in
                Ellipse().stroke(MP.C.introPaper, style: StrokeStyle(lineWidth: MP.E.width, dash: [MP.S.x1, MP.S.x1]))
                    .frame(width: space.length(38), height: space.length(24))
                    .opacity(i < game.placed.count ? 0 : 1)
                    .position(space.point(slotX(i), Self.waterY))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func stone(_ i: Int) -> some View {
        let slot = game.placed.firstIndex(of: i), isHeld = hold.id == i
        let start = slot.map { space.point(slotX($0), Self.waterY) } ?? space.point(trayX(i), Self.trayY)
        let size = CGSize(width: space.length(66), height: space.length(48))
        return Text(verbatim: game.syllables[i]).mpText(.cover).foregroundStyle(MP.C.introInk)
            .lineLimit(1).minimumScaleFactor(0.5)
            .padding(.horizontal, MP.S.x1)
            .frame(width: size.width, height: size.height)
            .background(isHeld ? MP.C.introPaper : MP.C.introLilac, in: Ellipse())
            .background { Ellipse().fill(MP.C.World.edgeOff).offset(y: space.length(6)) }
            .scaleEffect(slot == nil ? 1 : 0.62)
            .gameNudge(game.next == i && !busy && (hints || host.nudge != .none), lively: scene.lively)
            .frame(minWidth: MPSize.minTouchHero, minHeight: MPSize.minTouchHero)
            .gameDrag(i, hold: $hold, from: start, space: space, lift: { host.touched() }, tap: { put(i) }) { point in
                if point.y < 430, point.y > 250 { put(i) }
            }
            .allowsHitTesting(slot == nil && !busy)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: game.syllables[i]))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { put(i) }
            .accessibilityHidden(slot != nil || busy)
            .position(hold.at(start, i))
            .zIndex(isHeld ? 1 : 0)
    }
}
