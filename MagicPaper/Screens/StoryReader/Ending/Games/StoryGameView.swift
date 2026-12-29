import SwiftUI

/// Oyunun çiziminin bildiği her şey.
struct StoryGameScene {
    var cast: EndingCast
    /// Tekrar okumada başlangıç düzenini değiştirir.
    let seed: Int
    let settingID: String?
    /// Okuyan çocuğun yaşı; bilinmiyorsa `nil`.
    let age: Int?
    /// Masalın resimleri ve yeni kelimeleri.
    let tale: StoryGameTale
    let space: StoryGameSpace
    let safe: EdgeInsets
    /// Hareketi Azalt kapalı mı.
    let lively: Bool

    /// Aynı sahne, başka bir arkadaşla.
    func with(_ friend: WorldFriend) -> StoryGameScene {
        var scene = self
        scene.cast = EndingCast(hero: .friend(friend), mode: cast.mode, childName: "")
        return scene
    }
}

/// Gündüz oyunu: kazanılanların üstünde ayrı bir katman, aynı tepe dünyası. Biten oyun
/// ikincisini önermez; altta yalnızca ana sayfaya dönüş kalır.
struct StoryGameView: View {
    let game: StoryGame
    let cast: EndingCast
    let seed: Int
    let settingID: String?
    var age: Int?
    var tale = StoryGameTale()
    /// Yaprak güvenli alanı bulamazsa okuyucununki geçerli.
    var readerSafeTop: CGFloat = 0
    let homeTitle: String
    let homeIcon: String
    let onFinish: () -> Void
    let onHome: () -> Void

    @StateObject private var host = StoryGameHost()
    @State private var showsHome = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.locale) private var locale

    var body: some View {
        GeometryReader { outer in
            let safe = insets(outer)
            let size = CGSize(width: outer.size.width,
                              height: outer.size.height + outer.safeAreaInsets.top + outer.safeAreaInsets.bottom)
            let scene = StoryGameScene(cast: cast, seed: seed, settingID: settingID, age: age, tale: tale,
                                       space: StoryGameSpace(size: size), safe: safe, lively: !reduceMotion && !holdsStill)
            ZStack(alignment: .topLeading) {
                // Boş yere dokunmak ya da sürüklemek sayfayı çevirmez.
                cast.earnedSky
                    .contentShape(Rectangle())
                    .onTapGesture {}
                    .accessibilityHidden(true)
                stage(scene)
                    .frame(width: size.width, height: size.height, alignment: .topLeading)
                if host.isDone, scene.lively {
                    // Kendi sabit çerçevesi ekrandan geniş; `position` katmanı büyütmesini önler.
                    PaperBurst()
                        .position(x: size.width / 2, y: size.height * 0.4)
                        .accessibilityHidden(true)
                }
                if showsHome {
                    MPButton(title: homeTitle, systemImage: homeIcon, size: .hero, fullWidth: true, action: onHome)
                        .frame(maxWidth: 560)
                        .padding(.horizontal, StoryPageView.gutter)
                        .padding(.bottom, max(safe.bottom, MPSpacing.md) + MPSpacing.sm)
                        .frame(width: size.width, height: size.height, alignment: .bottom)
                        .transition(scene.lively ? .move(edge: .bottom).combined(with: .opacity) : .opacity)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipped()
            .gesture(DragGesture(minimumDistance: 5))
            .offset(y: -outer.safeAreaInsets.top)
        }
        // Söz balonu sahnenin üstüne sığmalı; aynı söz sesli de okunur.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("story-game")
        .environmentObject(host)
        .task(id: scenePhase) {
            // Damlada beklemek işin kendisi; kelebeğin ve Kâğıt sahnenin doğrusu yok.
            host.helps = ![.drop, .butterfly, .paperStage].contains(game)
            if scenePhase == .active { await host.watch() }
        }
        .onChange(of: host.isDone) { _, done in
            guard done else { return }
            onFinish()
            Task {
                try? await Task.sleep(for: .seconds(MP.M.StoryGameBeat.home))
                withAnimation(MP.M.gated(MP.M.spring)) { showsHome = true }
                // Oyunun parçaları gitti: VoiceOver sayfayı yeniden okur, dönüş düğmesini bulur.
                UIAccessibility.post(notification: .screenChanged, argument: nil)
            }
        }
        .onAppear { host.locale = locale }
        .onDisappear { host.close() }
    }

    private func insets(_ outer: GeometryProxy) -> EdgeInsets {
        var safe = outer.safeAreaInsets
        safe.top = max(safe.top, readerSafeTop)
        return safe
    }

    @ViewBuilder
    private func stage(_ scene: StoryGameScene) -> some View {
        switch game {
        case .sign: SignGameStage(scene: scene)
        case .drop: DropGameStage(scene: scene)
        case .twoSides: TwoSidesGameStage(scene: scene)
        case .steps: StepsGameStage(scene: scene)
        case .retrace: RetraceGameStage(scene: scene)
        case .bells: BellsGameStage(scene: scene)
        case .shadow: ShadowGameStage(scene: scene)
        case .butterfly: ButterflyGameStage(scene: scene)
        case .sharing: SharingGameStage(scene: scene)
        case .order: OrderGameStage(scene: scene)
        case .syllables: SyllableGameStage(scene: scene)
        // Uyku oyunları gece yaprağında oynanır, buraya gelmez.
        case .paperStage, .blanket, .stars: PaperStageStage(scene: scene)
        }
    }
}

/// Masalın arkadaşı tepede, balonu üstünde. Dokununca kendi hareketini oynar.
struct StoryGameHero: View {
    let scene: StoryGameScene
    /// Ayağının yeri, birimle; `hill` tepenin en üstü.
    let x: Double
    let hill: Double
    /// Boyu, birimle.
    let height: Double
    var line: MPVoiceLine?
    var hop = Hop()
    /// Balonun alt kenarı, birimle; verilmezse kahramanın başının üstü. Verilince araya
    /// başka bir çizim girer: balonun ucu olmaz, yanlış şeyi göstermez.
    var bubbleBottom: Double?
    /// Balonun solu ayağın bu kadar solunda başlar, birimle.
    var bubbleLead = 90.0
    /// Ayağı tepede değilse, birimle: dalda ya da yolda.
    var y: Double?

    @EnvironmentObject private var host: StoryGameHost
    @Environment(\.locale) private var locale

    /// Arkadaşların boyları birbirine göre kalır; en uzunu `height` olur.
    private var tall: CGFloat { scene.space.length(height * scene.cast.hero.height / 142) }

    var body: some View {
        let foot = y.map { scene.space.point(x, $0) } ?? scene.space.rim(x, hill: hill)
        ZStack(alignment: .topLeading) {
            EndingHeroFigure(hero: scene.cast.hero, height: tall, move: host.cheer, lively: scene.lively)
                .contentShape(Rectangle())
                .onTapGesture { host.cheer += 1 }
                .hops(hop)
                .standing(at: CGPoint(x: foot.x, y: foot.y + 3 * scene.space.unit))
            if let line {
                // Geniş ekranda balon kahramanla birlikte ortaya gelir.
                let lead = max(StoryPageView.gutter, foot.x - bubbleLead * scene.space.unit)
                WorldBubble(text: MPAppLanguage.interfaceText(line.text, locale: locale), tail: bubbleBottom == nil ? max(MP.S.x6, foot.x - lead) : nil,
                            animated: scene.lively)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(LocalizedStringKey(line.text))
                    .frame(maxWidth: 420, alignment: .leading)
                    .padding(.leading, lead)
                    .padding(.trailing, StoryPageView.gutter)
                    .frame(width: scene.space.size.width,
                           height: max(0, bubbleBottom.map { scene.space.point(0, $0).y } ?? foot.y - tall - 6 * scene.space.unit),
                           alignment: .bottomLeading)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: scene.space.size.width, height: scene.space.size.height, alignment: .topLeading)
    }
}

extension View {
    /// Bekleyen çocuğa sıradaki parçayı gösterir: hafifçe sallanır, büyür.
    func gameNudge(_ on: Bool, lively: Bool) -> some View { modifier(GameNudgeEffect(on: on, lively: lively)) }
}

private struct GameNudgeEffect: ViewModifier {
    let on: Bool
    let lively: Bool

    func body(content: Content) -> some View {
        TimelineView(.animation(paused: !on || !lively)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            content
                .rotationEffect(.radians(on && lively ? 0.05 * sin(t * 7) : 0))
                .scaleEffect(on ? 1.06 : 1)
        }
        .animation(MP.M.gated(MP.M.base), value: on)
    }
}
