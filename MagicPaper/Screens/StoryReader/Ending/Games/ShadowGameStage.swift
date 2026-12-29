import SwiftUI

/// Gölgenin sahnesi: masada kâğıt kukla, önünde fener. Fener ileri geri sürülür, duvardaki
/// gölge büyür ve küçülür. Kukla anlatan arkadaş değildir.
struct ShadowGameStage: View {
    let scene: StoryGameScene

    @EnvironmentObject private var host: StoryGameHost
    @State private var game: ShadowGame
    @State private var lamp: UIImage?
    @State private var puppet: Puppet?
    @State private var dragging = false
    @State private var hop = Hop()
    @State private var heroHop = Hop()

    private struct Puppet { let cut, shade, line: UIImage }

    private static let hill = 342.0
    private static let lantern = "mp-story-spot-old-lantern-r1"
    private static let kite = "mp-story-spot-paper-kite-r1"
    /// Kuklanın boyu, birimle; gölge bunun katıdır.
    private static let tall = 62.0
    private static let ground = 346.0
    /// Fenerin yolu: 0 altta, 1 kuklanın dibinde.
    private static let track = (far: 512.0, near: 432.0)

    init(scene: StoryGameScene) {
        self.scene = scene
        _game = State(initialValue: ShadowGame(seed: scene.seed))
    }

    private var space: StoryGameSpace { scene.space }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillWorld(top: space.point(0, Self.hill).y, turn: 0, sky: .clear, hill: MP.C.World.hillPaper, plants: false,
                      lively: scene.lively)
            wall.allowsHitTesting(false).accessibilityHidden(true)
            table.allowsHitTesting(false).accessibilityHidden(true)
            StoryGameHero(scene: scene, x: 240, hill: Self.hill, height: 74, line: host.line, hop: heroHop, bubbleBottom: 172,
                          bubbleLead: 150, y: Self.ground + 62)
            if !host.isDone { lantern }
        }
        .task {
            lamp = await StoryGameArt.load([Self.lantern], side: 400)[Self.lantern]
            puppet = await Self.makePuppet(for: scene.cast.hero, edge: 10)
            host.say(line)
        }
        .onGameHelp(host) {
            guard !dragging, !game.isSettled else { return }
            withAnimation(motion) { game.help() }
            settled()
        }
    }

    private static func makePuppet(for hero: EndingHero, edge: CGFloat) async -> Puppet? {
        // Beşli ile Ragi aynı karede durmaz: Ragi anlatırken kukla uçurtmadır.
        let friend: WorldFriend? = hero.friend.map { $0 == .tarcin ? .kestane : .tarcin }
        let asset = friend.flatMap { UIImage(named: $0.assetName) }
        let kite = friend == nil ? await StoryGameArt.load([Self.kite], side: 500)[Self.kite] : nil
        guard let source = asset ?? kite else { return nil }
        return await Task.detached(priority: .userInitiated) {
            let art = StoryGameArt.trimmed(source, side: 500)
            let ink = UIColor(MP.C.introNight)
            return Puppet(cut: StoryGameArt.cutOut(art, edge: edge), shade: StoryGameArt.silhouette(art, color: ink),
                          line: StoryGameArt.outline(art, edge: edge, color: ink))
        }.value
    }

    // MARK: - Oyun

    private var line: MPVoiceLine { game.wantsBig ? StoryGameCopy.shadowBig : StoryGameCopy.shadowSmall }
    private var motion: Animation { scene.lively ? MP.M.spring : MP.M.base }

    private func settled() {
        host.settle(.earned)
        hop.jump(space.length(14))
        heroHop.jump(space.length(12))
        host.say(game.wantsBig ? StoryGameCopy.shadowIsBig : StoryGameCopy.shadowIsSmall)
        host.after(MP.M.StoryGameBeat.look) {
            withAnimation(MP.M.slow) { game.advance() }
            guard game.isDone else { return host.say(line) }
            host.say(StoryGameCopy.shadowDone)
            host.after(MP.M.StoryGameBeat.end) { host.finish() }
        }
    }

    private func release() {
        guard dragging else { return }
        dragging = false
        host.touched()
        let isOn = withAnimation(motion) { game.release() }
        if isOn { settled() }
    }

    private func step(_ by: Double) {
        host.touched()
        let isOn = withAnimation(motion) { game.step(by) }
        if isOn { settled() }
    }

    // MARK: - Duvar

    private func size(of image: UIImage, tall: Double) -> CGSize {
        let height = space.length(tall)
        return CGSize(width: height * image.size.width / image.size.height, height: height)
    }

    private var wall: some View {
        ZStack(alignment: .topLeading) {
            ForEach(1..<4, id: \.self) { i in
                let side = space.length((110 + 52 * Double(i)) * (0.86 + 0.2 * game.lamp) * 1.5)
                Circle().fill(MP.C.introMoon.opacity(0.22)).frame(width: side, height: side).position(space.point(141, 254))
            }
            if let puppet {
                let line = size(of: puppet.line, tall: Self.tall * game.target), shade = size(of: puppet.shade, tall: Self.tall * game.size)
                Image(uiImage: puppet.line).resizable().frame(width: line.width, height: line.height)
                    .opacity(game.isSettled || game.isDone ? 0 : 0.75)
                    .standing(at: space.point(141, Self.ground))
                Image(uiImage: puppet.shade).resizable().frame(width: shade.width, height: shade.height)
                    .opacity(0.6)
                    .hops(hop)
                    .standing(at: space.point(141, Self.ground))
            }
        }
        .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
    }

    // MARK: - Masa

    private var table: some View {
        ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: space.point(66, 398))
                path.addLine(to: space.point(212, 398))
                path.addLine(to: space.point(248, 546))
                path.addLine(to: space.point(30, 546))
                path.closeSubpath()
            }
            .fill(MP.C.World.stem)
            Path { path in
                path.move(to: space.point(141, 540))
                path.addLine(to: space.point(141, 424))
            }
            .stroke(MP.C.World.trunk.opacity(0.5), style: StrokeStyle(lineWidth: space.length(4), lineCap: .round, dash: [0.1, space.length(11)]))
            GroundShadow(width: space.length(60)).position(space.point(141, 408))
            if let puppet {
                let cut = size(of: puppet.cut, tall: Self.tall * 1.1)
                Image(uiImage: puppet.cut).resizable().frame(width: cut.width, height: cut.height)
                    .standing(at: space.point(141, 408))
            }
        }
        .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
    }

    private var lantern: some View {
        let y = Self.track.far + (Self.track.near - Self.track.far) * game.lamp + 26, width = 58 - 16 * game.lamp
        let foot = space.point(141, y), top = space.point(0, 400).y, bottom = space.point(0, 562).y
        return ZStack(alignment: .topLeading) {
            Group {
                Circle().fill(MP.C.introMoon.opacity(0.28))
                    .frame(width: space.length(width * 1.7), height: space.length(width * 1.7))
                    .position(x: foot.x, y: foot.y - space.length(width * 0.7))
                GamePicture(image: lamp, width: width, space: space)
                    .gameNudge(host.nudge != .none && !game.isSettled, lively: scene.lively)
                    .standing(at: foot)
            }
            .allowsHitTesting(false)
            // Yolun tamamı tutulur: fener parmağın olduğu yere gelir.
            Color.clear
                .frame(width: space.length(210), height: bottom - top)
                .contentShape(Rectangle())
                .mpGesture(DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard !game.isSettled else { return }
                        host.touched()
                        let place = (space.units(CGPoint(x: 0, y: top + value.location.y)).y - Self.track.far) / (Self.track.near - Self.track.far)
                        withAnimation(dragging ? nil : motion) { game.move(to: place) }
                        dragging = true
                    }
                    .onEnded { _ in release() },
                    settled: release)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Fener")
                .accessibilityValue(LocalizedStringKey(game.lamp > 0.66 ? "Yakın, gölge büyük" : game.lamp < 0.33 ? "Uzak, gölge küçük" : "Ortada"))
                .accessibilityAdjustableAction { step($0 == .increment ? 0.2 : -0.2) }
                .position(x: foot.x, y: (top + bottom) / 2)
        }
        .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
    }
}
