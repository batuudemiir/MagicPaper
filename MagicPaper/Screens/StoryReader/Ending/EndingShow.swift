import SwiftUI

// Sahnelerin sırası ve ortak çerçevesi: saat (`EndingPlayer`), gök, tepe, çekilen
// sayfa ve tepeyle dönen yazılar (`EndingShow`).

/// Bir sahneyi başlatır, ses ve yazı anlarını sırayla verir, dokununca sona atlar.
@MainActor
final class EndingPlayer: ObservableObject {
    struct Cue {
        let at: Double
        /// Yazıların kaçıncı adımı açılır.
        var step: Int?
        /// Vuruş: geçilse de, hareketsizken de bir kez verilir.
        var always = false
        var action: () -> Void = {}
    }

    @Published private(set) var scene: EndingScene
    @Published private(set) var previous: EndingScene?
    /// Tepenin bu sahneden önce döndüğü açı.
    @Published private(set) var base = 0.0
    /// Oynayan sahnenin sırası: yazılar buna göre döner.
    @Published private(set) var run = 0
    @Published private(set) var start: Date?
    @Published private(set) var settled = false
    @Published private(set) var step = 0
    @Published private(set) var struck = false
    /// Son sayfanın çekilmeye başladığı an.
    @Published var pull: Date?

    private var waiting: [Cue] = []
    private var then: () -> Void = {}
    private var task: Task<Void, Never>?

    init(_ scene: EndingScene) { self.scene = scene }

    deinit { task?.cancel() }

    /// `rolls`: tepe döner, önceki sahneyi götürür. `pulls`: son sayfa sahneyle birlikte çekilir.
    /// `still`: hareketsizken son karede kalma süresi.
    func play(_ next: EndingScene, rolls: Bool, pulls: Bool = false, animated: Bool = true, base angle: Double? = nil, cues: [Cue],
              still: Double = 0, then: @escaping () -> Void = {}) {
        task?.cancel()
        waiting = cues.sorted { $0.at < $1.at }
        self.then = then
        if rolls { base = turnAfterScene } else if let angle { base = angle }
        withAnimation(animated ? MP.M.Hill.roll : MP.M.slow) {
            previous = rolls ? scene : nil
            scene = next
            run += 1
            step = 0
        }
        struck = false
        settled = !animated
        pull = nil
        // Saat ilk kare çizilince başlar: sahnenin kurulması uzarsa hareket atlanmaz.
        start = animated ? nil : Date()
        guard animated else {
            flush()
            task = Task { [weak self] in
                try? await Task.sleep(for: .seconds(still))
                if !Task.isCancelled { self?.finish() }
            }
            return
        }
        task = Task { [weak self] in
            await Self.firstFrame()
            guard !Task.isCancelled else { return }
            let start = Date()
            self?.start = start
            if pulls { self?.pull = start }
            var now = 0.0
            for cue in cues.sorted(by: { $0.at < $1.at }) {
                try? await Task.sleep(for: .seconds(max(0, cue.at - now)))
                guard !Task.isCancelled, let self else { return }
                now = cue.at
                self.waiting.removeFirst()
                self.give(cue)
            }
            try? await Task.sleep(for: .seconds(max(0, next.seconds - now)))
            if !Task.isCancelled { self?.finish() }
        }
    }

    /// Son kareye atlar; bekleyen vuruş yine verilir.
    func skip() {
        guard !settled else { return }
        task?.cancel()
        flush()
        finish()
    }

    func stop() { task?.cancel() }

    /// Dönen her sahne tepeyi bir adım ilerletir; ellinci masalda beş kitaplık yol da eklenir.
    private var turnAfterScene: Double {
        var turn = base + (previous == nil ? 0 : HillGeometry.step)
        if case .fiftieth = scene { turn += EndingMotion.passed(scene.seconds) * EndingMotion.fiftyStep }
        return turn
    }

    /// Son karenin tepe açısı.
    var turn: Double { turnAfterScene }

    private func give(_ cue: Cue) {
        if let next = cue.step { withAnimation(MP.M.base) { step = max(step, next) } }
        if cue.always { struck = true }
        cue.action()
    }

    private func flush() {
        let last = waiting.compactMap(\.step).max() ?? step
        withAnimation(MP.M.slow) { step = max(step, last) }
        for cue in waiting where cue.always { struck = true; cue.action() }
        waiting = []
    }

    /// Ana iş parçacığı çizerken bekleyen iki kısa uyku: ikincisi çizimden sonra döner.
    private static func firstFrame() async {
        for _ in 0..<2 { try? await Task.sleep(for: .milliseconds(16)) }
    }

    private func finish() {
        settled = true
        // Gece sahne bitince de nefes alır: saat başlamadan geçildiyse burada başlar.
        if start == nil { start = Date() }
        let next = then
        then = {}
        next()
    }
}

/// Gök, tepe, sahne ve çekilen sayfa; üstünde sahnenin yazıları. Yazılar tepeyle döner.
struct EndingShow<Panel: View>: View {
    @ObservedObject var player: EndingPlayer
    let cast: EndingCast
    /// Okuyucunun son sayfası; yoksa sahne açık kitapla başlar.
    var page: StoryPageView?
    var theme: MP.ReadTheme = .cream
    var readerSafeTop: CGFloat = 0
    /// Uyku yaprağı: gök sahne başlamadan da gecedir.
    var night = false
    /// Tepenin yeri (`EndingGeometry.usualTop`); altına çok satır girecekse küçülür.
    var top = EndingGeometry.usualTop
    var move = 0
    /// Yorganı çocuk çekiyor; `nil` ise kendiliğinden örtülür.
    var cover: EndingCover?
    @ViewBuilder let panel: (EndingGeometry, EdgeInsets) -> Panel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.dynamicTypeSize) private var typeSize

    private var lively: Bool { !reduceMotion && !holdsStill }

    var body: some View {
        GeometryReader { outer in
            let safe = insets(outer)
            let size = CGSize(width: outer.size.width,
                              height: outer.size.height + outer.safeAreaInsets.top + outer.safeAreaInsets.bottom)
            let geometry = EndingGeometry(size: size, large: typeSize.isAccessibilitySize, top: top)
            ZStack(alignment: .topLeading) {
                SpreadingSky(color: sky)
                EndingStage(cast: cast, geometry: geometry, scene: player.scene, previous: player.previous,
                            base: player.base, start: player.start, settled: player.settled, move: move, lively: lively, cover: cover)
                    // Sahnenin kendi saati var: yazıların animasyonu ona karışmaz.
                    .transaction { $0.animation = nil }
                if let page, player.run <= 1, !player.settled {
                    PulledPage(start: player.pull, seconds: pullSeconds, paper: theme.paper, theme: theme,
                               mouth: geometry.point(EndingSpot(x: 0, y: EndingMotion.mouth), top: geometry.highTop),
                               unit: geometry.unit, calm: !player.scene.isClosing) {
                        page
                    }
                }
                panel(geometry, safe)
                    .frame(width: size.width, height: size.height, alignment: .topLeading)
                    .id(player.run)
                    .transition(.hillRoll(top: geometry.highTop, geometry: HillGeometry(size: size), reduceMotion: !lively))
            }
            .frame(width: size.width, height: size.height)
            .clipped()
            .offset(y: -outer.safeAreaInsets.top)
        }
    }

    /// Yaprak güvenli alanı bulamazsa okuyucununki geçerli.
    private func insets(_ outer: GeometryProxy) -> EdgeInsets {
        var safe = outer.safeAreaInsets
        safe.top = max(safe.top, readerSafeTop)
        return safe
    }

    private var pullSeconds: Double {
        switch player.scene {
        case .night: MP.M.EndingNightBeat.pull
        case .timeUp: MP.M.EndingTimeUpBeat.pullFor
        default: MP.M.EndingCloseBeat.pull
        }
    }

    /// Vuruşta değişen gökler vuruşu bekler.
    private var sky: Color {
        switch player.scene {
        case .closing: night ? MP.C.introNight : cast.sky
        case .badge(let badge): player.struck ? badge.family.tone.sky : cast.sky
        case .placing(let badge, _, _): badge.family.tone.sky
        case .series: MP.C.World.bearSky
        case .fiftieth: player.struck ? MP.C.introStar : MP.C.World.hedgehogSky
        case .level: MP.C.introPurple
        case .earned, .home: cast.earnedSky
        case .night: MP.C.introNight
        case .timeUp: MP.C.World.lilac
        }
    }
}

// MARK: - Yazılar

/// Tepenin altındaki yazılar ve en altta tek düğme. Sığmazsa yazı kayar, düğme yerinde kalır.
struct EndingPanel<Words: View, Action: View>: View {
    let top: CGFloat
    let safe: EdgeInsets
    @ViewBuilder let words: Words
    @ViewBuilder let action: Action

    var body: some View {
        VStack(spacing: MPSpacing.md) {
            ViewThatFits(in: .vertical) {
                column
                ScrollView(showsIndicators: false) { column.padding(.bottom, MPSpacing.xl) }
                    // Sığmayan satır düğmenin üstünde bıçakla kesilmez, solar; kaydırınca tamamı okunur.
                    .mask {
                        VStack(spacing: 0) {
                            Rectangle()
                            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                                .frame(height: MPSpacing.xl)
                        }
                    }
            }
            .frame(maxHeight: .infinity, alignment: .top)
            action
        }
        .frame(maxWidth: 560)
        .padding(.horizontal, StoryPageView.gutter)
        .padding(.top, top + MPSpacing.xl)
        .padding(.bottom, max(safe.bottom, MPSpacing.md) + MPSpacing.sm)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var column: some View {
        VStack(spacing: MPSpacing.lg) { words }.frame(maxWidth: .infinity)
    }
}

/// Zıplayan başlık; gelmeden önce yeri boş durur, satırlar kaymaz.
struct EndingTitle: View {
    let text: String
    let shown: Bool
    var color: Color = MP.C.introInk

    var body: some View {
        ZStack {
            WorldTitle(text: text, color: color).hidden()
            if shown { WorldTitle(text: text, color: color) }
        }
        .frame(maxWidth: .infinity)
    }
}

/// Rozet, seri, ellinci masal ve yıldız katının yazıları: başlık, tek satır, Devam.
struct EndingBigPanel: View {
    let title: String
    let detail: String?
    /// Aynı anda gelen öbür rozetler.
    var others: [MPBadge] = []
    let geometry: EndingGeometry
    let safe: EdgeInsets
    /// 1 başlık, 2 düğme.
    let step: Int
    var button = "Devam"
    let onContinue: () -> Void

    var body: some View {
        EndingPanel(top: geometry.highTop, safe: safe) {
            EndingTitle(text: title, shown: step >= 1)
            VStack(spacing: MPSpacing.sm) {
                if let detail {
                    Text(detail).mpText(.body).foregroundStyle(MP.ReadTheme.cream.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !others.isEmpty { more }
            }
            .opacity(step >= 1 ? 1 : 0)
        } action: {
            MPButton(title: button, size: .hero, fullWidth: true, action: onContinue)
                .opacity(step >= 2 ? 1 : 0)
                .offset(y: step >= 2 ? 0 : MP.S.x5)
                .disabled(step < 2)
        }
    }

    private var more: some View {
        HStack(spacing: MPSpacing.sm) {
            ForEach(others.prefix(4)) { MPBadgeArt(badge: $0, unlocked: true, size: 40) }
            Text(others.count == 1 ? "ve 1 rozet daha" : "ve \(others.count) rozet daha")
                .mpText(.footnote).foregroundStyle(MP.ReadTheme.cream.foreground)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(others.map(\.title).joined(separator: ", "))
    }
}

/// Bir masalın sonundaki tek büyük an: seri, sonra ellinci masal, sonra kat ya da rozet.
enum EndingBigMoment {
    case milestone(MPMilestone)
    case awards(badges: [MPBadge], level: MPStarLevel?)

    var scene: EndingScene? {
        switch self {
        case .milestone(.series(_, let covers)): .series(covers)
        case .milestone(.fiftieth(let covers)): .fiftieth(covers)
        case .awards(let badges, let level):
            if level != nil { .level } else if let badge = badges.first { .badge(badge) } else { nil }
        }
    }

    var others: [MPBadge] {
        guard case .awards(let badges, _) = self else { return [] }
        return Array(badges.dropFirst())
    }

    func title(_ locale: Locale) -> String {
        switch self {
        case .milestone(.series): MPAppLanguage.interfaceText("Beş bölüm tek kitap oldu!", locale: locale)
        case .milestone(.fiftieth): MPAppLanguage.interfaceText("Ellinci masal!", locale: locale)
        case .awards(let badges, let level): MPBadgeCopy.momentHeadline(badge: badges.first, level: level, locale: locale)
        }
    }

    func detail(_ locale: Locale, childName: String) -> String? {
        switch self {
        case .milestone(.series(let title, _)): MPAppLanguage.interfaceFormat("%@ artık tek ciltte.", locale: locale, title)
        case .milestone(.fiftieth): MPAppLanguage.interfaceFormat("%@ tam elli masal okudu.", locale: locale, childName)
        case .awards(let badges, let level): MPBadgeCopy.momentDetail(badge: badges.first, level: level, locale: locale)
        }
    }

    /// Vuruşta tek ses ve tek titreşim; yazı ve düğme ardından.
    @MainActor var cues: [EndingPlayer.Cue] {
        func beats(hit: Double, title: Double, button: Double) -> [EndingPlayer.Cue] {
            [.init(at: 0.05) { MPSound.play(.page) },
             .init(at: hit, always: true) { MPHaptics.storyEnding(); MPSound.play(.ending) },
             .init(at: title, step: 1), .init(at: button, step: 2)]
        }
        switch scene {
        case .series: return beats(hit: MP.M.EndingSeriesBeat.hit, title: MP.M.EndingSeriesBeat.title, button: MP.M.EndingSeriesBeat.button)
        case .fiftieth: return beats(hit: MP.M.EndingFiftyBeat.hit, title: MP.M.EndingFiftyBeat.title, button: MP.M.EndingFiftyBeat.button)
        case .level:
            return beats(hit: MP.M.EndingStarBeat.hit, title: MP.M.EndingStarBeat.title, button: MP.M.EndingStarBeat.button)
                + [.init(at: MP.M.EndingStarBeat.big) { MPSound.play(.twinkle) }]
        default:
            return beats(hit: MP.M.EndingBadgeBeat.hit, title: MP.M.EndingBadgeBeat.title, button: MP.M.EndingBadgeBeat.button)
                + [.init(at: MP.M.EndingBadgeBeat.sew) { MPSound.play(.twinkle) }]
        }
    }

    /// Rozetin yerine konması: `earned` bu rozet dahil kazanılanların hepsi.
    static func placing(_ badge: MPBadge, earned: Set<String>) -> EndingScene {
        let after = earned.union([badge.id])
        return .placing(badge, before: badge.family.growth(earned: after.subtracting([badge.id])),
                        after: badge.family.growth(earned: after))
    }

    @MainActor static var placingCues: [EndingPlayer.Cue] {
        typealias Beat = MP.M.EndingPlacingBeat
        return [.init(at: 0.1) { MPSound.play(.page) },
                .init(at: Beat.hit, always: true) { MPHaptics.success(); MPSound.play(.earned) },
                .init(at: Beat.title, step: 1), .init(at: Beat.button, step: 2)]
    }
}

#if DEBUG
/// Katalogda tek başına oynayan büyük an.
struct EndingBigMomentSample: View {
    let moment: EndingBigMoment
    let cast: EndingCast
    let onDone: () -> Void

    @StateObject private var player = EndingPlayer(.closing)
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        EndingShow(player: player, cast: cast) { geometry, safe in
            if case .placing(let badge, _, _) = player.scene {
                EndingBigPanel(title: badge.family.grownTitle, detail: nil, geometry: geometry, safe: safe, step: player.step, onContinue: next)
            } else {
                EndingBigPanel(title: moment.title(locale), detail: moment.detail(locale, childName: "Ela"), others: moment.others,
                               geometry: geometry, safe: safe, step: player.step, button: badge?.family.putTitle ?? "Devam", onContinue: next)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { if player.settled { next() } else { player.skip() } }
        .task {
            guard let scene = moment.scene else { return }
            player.play(scene, rolls: true, animated: !reduceMotion, cues: moment.cues)
        }
    }

    private var badge: MPBadge? { if case .badge(let badge) = player.scene { badge } else { nil } }

    private func next() {
        guard let badge else { return onDone() }
        player.play(EndingBigMoment.placing(badge, earned: ["firstStory", "threeStories", "fiveStories"]), rolls: true,
                    animated: !reduceMotion, cues: EndingBigMoment.placingCues)
    }
}
#endif
