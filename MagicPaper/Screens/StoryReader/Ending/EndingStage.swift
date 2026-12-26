import SwiftUI

/// Tepede oynayan sahne. Her biri kendi saatiyle başlar (`EndingMotion`).
enum EndingScene {
    case closing
    /// Yıldız rozeti diker.
    case badge(MPBadge)
    /// Rozet kendi yerine uçar; yer önceki hâlinden büyür.
    case placing(MPBadge, before: BadgeGrowth, after: BadgeGrowth)
    case series([MPBookCover.Art])
    case fiftieth([MPBookCover.Art])
    case level
    /// Kazanılanların sayısı.
    case earned(Int)
    /// Kahraman kitaba atlar; gerisi `EndingFlightView`'da.
    case home
    case night
    case timeUp

    var seconds: Double {
        switch self {
        case .closing: MP.M.EndingCloseBeat.total
        case .badge: MP.M.EndingBadgeBeat.total
        case .placing: MP.M.EndingPlacingBeat.total
        case .series: MP.M.EndingSeriesBeat.total
        case .fiftieth: MP.M.EndingFiftyBeat.total
        case .level: MP.M.EndingStarBeat.total
        case .earned(let count): EndingMotion.allLanded(count) + MP.M.EndingEarnedBeat.button + MP.M.EndingEarnedBeat.rest
        case .home: MP.M.EndingHomeBeat.fly
        case .night: MP.M.EndingNightBeat.total
        case .timeUp: MP.M.EndingTimeUpBeat.total
        }
    }

    /// Sahne bitince kahramanın durduğu yer; sonraki sahne oradan başlar.
    var end: EndingSpot {
        switch self {
        case .badge: EndingMotion.underBadge
        case .placing: EndingMotion.besidePlace
        case .series: EndingMotion.onVolume
        case .fiftieth: EndingMotion.onFifty
        case .level: EndingSpot(x: 0, y: 4)
        default: EndingMotion.onBook
        }
    }

    /// Kahramanın sahne sonundaki boyu; sonraki sahne o boydan başlar.
    var endSize: Double {
        if case .placing = self { EndingMotion.placingSize } else { 1 }
    }

    var isClosing: Bool { if case .closing = self { true } else { false } }
    var isNight: Bool { if case .night = self { true } else { false } }
}

/// Masal sonunun ölçüleri: prototip biriminden ekran noktasına.
struct EndingGeometry: Equatable {
    let size: CGSize
    /// Büyük sahnelerin ve kazanılanların tepesi.
    let highTop: CGFloat
    let earnedTop: CGFloat
    let unit: CGFloat

    /// Tepenin olağan yeri, ekran boyunun oranı.
    static let usualTop: CGFloat = 0.68

    /// `top`: altına çok satır ya da iki düğme girecekse daha küçük, tepe yükselir.
    init(size: CGSize, large: Bool, top: CGFloat = EndingGeometry.usualTop) {
        self.size = size
        // Yazıya yer: en büyük yazı boyunda tepe yükselir.
        highTop = size.height * (large ? min(top, 0.46) : top)
        earnedTop = size.height * (large ? 0.34 : 0.45)
        unit = max(0.1, min(size.width / 282, size.height / 582, highTop / 396))
    }

    /// `rise`: çöken tepenin aşağı kayması değil, tepenin ekrandaki yeri.
    func point(_ spot: EndingSpot, top: CGFloat) -> CGPoint {
        CGPoint(x: size.width / 2 + CGFloat(spot.x) * unit, y: top + CGFloat(spot.y) * unit)
    }
}

/// Sahnenin zamana bağlı bütün parçaları. Değerler saf fonksiyonlardan gelir, burada
/// yerlerine çizilir. Yazılar ve düğmeler sahnenin dışında.
struct EndingStage: View {
    let cast: EndingCast
    let geometry: EndingGeometry
    let scene: EndingScene
    /// Önceki sahne: kitabı tepeyle birlikte döner gider.
    var previous: EndingScene?
    /// Bu sahneden önce tepenin döndüğü açı, radyan.
    var base = 0.0
    let start: Date?
    /// Oynadı ya da dokunup geçildi: son kare.
    var settled = false
    /// Kahraman kendi hareketini oynasın.
    var move = 0
    var lively = true
    /// Yorganı çocuk çekiyor; `nil` ise kendiliğinden örtülür.
    var cover: EndingCover?

    private typealias Motion = EndingMotion
    private var unit: CGFloat { geometry.unit }
    private var size: CGSize { geometry.size }
    private var middle: CGFloat { size.width / 2 }

    var body: some View {
        // Gece uyuyan nefes alır: sahne bitince de saat yürür.
        TimelineView(.animation(paused: !lively || start == nil || (settled && !scene.isNight))) { timeline in
            let real = start.map { max(0, timeline.date.timeIntervalSince($0)) } ?? 0
            drawing(at: settled || !lively ? scene.seconds : min(real, scene.seconds), clock: lively ? real : 0,
                    covered: cover.map { covered($0, at: timeline.date, clock: real) })
        }
        .frame(width: size.width, height: size.height)
        .dynamicTypeSize(.large)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - Dünya

    private var rolls: Bool { previous != nil }

    private func roll(_ t: Double) -> Double { rolls ? Motion.roll(t) : 1 }

    private func top(of scene: EndingScene) -> CGFloat {
        switch scene {
        case .earned, .home: geometry.earnedTop
        default: geometry.highTop
        }
    }

    private func hillTop(_ t: Double) -> CGFloat {
        guard let previous else { return top(of: scene) }
        return top(of: previous) + (top(of: scene) - top(of: previous)) * CGFloat(Motion.roll(t))
    }

    private func turn(_ t: Double) -> Double {
        if rolls { return base + HillGeometry.step * Motion.roll(t) + extraTurn(t) }
        // Kitap sayfayı çekerken tepe hafifçe döner.
        let ease: Double = switch scene {
        case .closing: 1 - MPCurve.easeInOut(Motion.seg(t, 0, 0.7))
        case .night: 1 - MPCurve.easeInOut(Motion.seg(t, 0, 1.6))
        case .timeUp: 1 - MPCurve.easeInOut(Motion.seg(t, 0.4, 1.4))
        default: 0
        }
        return base - 0.1 * ease
    }

    private func extraTurn(_ t: Double) -> Double {
        if case .fiftieth = scene { return Motion.passed(t) * Motion.fiftyStep }
        return 0
    }

    /// Çekilmeyi bekleyen yorganın ucu hafifçe kalkıp iner: çocuk nereden tutacağını görür.
    private func covered(_ cover: EndingCover, at now: Date, clock: Double) -> Double {
        let rest = Motion.seg(clock, MP.M.EndingNightBeat.blanket, 0.6) * (0.09 + (lively ? 0.05 * sin(clock * 2.2) : 0))
        return max(cover.value(at: now, lively: lively), rest)
    }

    private func drawing(at t: Double, clock: Double, covered: Double?) -> some View {
        let top = hillTop(t)
        let night = scene.isNight
        return ZStack(alignment: .topLeading) {
            behindHill(t, clock, top: top)
            HillWorld(top: top, turn: turn(t), sky: .clear,
                      hill: night ? MP.C.World.hillNight : MP.C.World.hillPaper,
                      night: night || isLevel || isNightPlace(t), lively: lively)
            leavingBook(t, top: top)
            props(t, clock, top: top)
            hero(t, clock, top: top, covered: covered)
            inFront(t, clock, top: top, covered: covered)
            sparks(t, top: top)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .scaleEffect(punch(t))
    }

    private var isLevel: Bool { if case .level = scene { true } else { false } }

    /// Ay, Gizli ağaç ve Özel günler gece göğünde durur.
    private func isNightPlace(_ t: Double) -> Bool {
        switch scene {
        case .badge(let badge): badge.family.isNightPlace && t > MP.M.EndingBadgeBeat.hit
        case .placing(let badge, _, _): badge.family.isNightPlace
        default: false
        }
    }

    /// Tek güçlü vuruşun anı.
    private var hit: Double? {
        switch scene {
        case .closing: MP.M.EndingCloseBeat.shut
        case .badge: MP.M.EndingBadgeBeat.hit
        case .placing: MP.M.EndingPlacingBeat.hit
        case .series: MP.M.EndingSeriesBeat.hit
        case .fiftieth: MP.M.EndingFiftyBeat.hit
        case .level: MP.M.EndingStarBeat.hit
        default: nil
        }
    }

    private func punch(_ t: Double) -> CGFloat {
        guard let hit, t > hit else { return 1 }
        return 1 + 0.045 * CGFloat(exp(-9 * (t - hit)))
    }

    // MARK: - Tepenin arkası

    @ViewBuilder
    private func behindHill(_ t: Double, _ clock: Double, top: CGFloat) -> some View {
        switch scene {
        case .night:
            WorldMoon(size: 42 * unit)
                .position(x: size.width * 0.8, y: top - (226 + 30 * CGFloat(MPCurve.easeInOut(Motion.seg(t, 0.3, 2)))) * unit)
            ForEach(1..<4, id: \.self) { i in
                Circle().fill(MP.C.introMoon.opacity(0.07))
                    .frame(width: CGFloat(92 * i) * unit, height: CGFloat(92 * i) * unit)
                    .position(x: middle, y: top - 34 * unit)
            }
        case .closing: rays(t, from: MP.M.EndingCloseBeat.shut, at: CGPoint(x: middle, y: top - 146 * unit), reach: 330)
        case .badge: rays(t, from: MP.M.EndingBadgeBeat.hit, at: CGPoint(x: middle, y: top + CGFloat(Motion.badgeSky) * unit), reach: 300)
        case .fiftieth: rays(t, from: MP.M.EndingFiftyBeat.hit, at: CGPoint(x: middle, y: top - 216 * unit), reach: 330)
        case .level:
            let star = Motion.bigStar(t, heroHeight: cast.hero.height)
            rays(t, from: MP.M.EndingStarBeat.big, at: geometry.point(star.spot, top: top), reach: 190)
        default: EmptyView()
        }
    }

    @ViewBuilder
    private func rays(_ t: Double, from: Double, at center: CGPoint, reach: CGFloat) -> some View {
        if t > from {
            WorldRays()
                .fill(MP.C.Creation.ray)
                .frame(width: reach * 2 * unit, height: reach * 2 * unit)
                .scaleEffect(max(0.001, CGFloat(MPCurve.easeOut(Motion.seg(t, from, 0.4)))))
                .rotationEffect(.radians(t * 0.22))
                .position(center)
        }
    }

    // MARK: - Kitaplar

    private func book(width: CGFloat, thickness: CGFloat) -> some View {
        CreationBook(label: cast.label, actor: cast.hero.friend.map(WorldActor.friend), mode: cast.mode, sticker: nil,
                     width: width * unit, thickness: thickness)
    }

    /// `pose`daki şeyi ayağından yerine koyar.
    private func place<Thing: View>(_ thing: Thing, _ pose: EndingPose, top: CGFloat, turn: Double = 1) -> some View {
        thing
            .scaleEffect(x: CGFloat(pose.size * pose.wide * turn), y: CGFloat(pose.size * pose.stretch), anchor: .bottom)
            .rotationEffect(.radians(pose.spin), anchor: .bottom)
            .standing(at: geometry.point(pose.spot, top: top))
            .opacity(pose.shown ? 1 : 0)
    }

    /// Önceki sahnenin kitabı tepeyle birlikte döner gider.
    @ViewBuilder
    private func leavingBook(_ t: Double, top: CGFloat) -> some View {
        if let previous, t < 0.9, !carriesBook {
            ZStack(alignment: .topLeading) {
                switch previous {
                case .closing: place(book(width: 110, thickness: 1.5), EndingPose(), top: top)
                case .placing(let badge, _, let after):
                    BadgePlaceFigure(family: badge.family, before: after, after: after, part: 1, squash: 0, unit: unit, t: 0)
                        .standing(at: CGPoint(x: middle, y: top))
                case .series(let covers):
                    place(EndingVolume(art: covers.first, bands: covers.count, width: 104 * unit), EndingPose(), top: top)
                case .fiftieth(let covers):
                    if let last = covers.last {
                        place(EndingSmallBook(art: last, number: 50, width: 88 * unit), EndingPose(), top: top)
                    }
                default: EmptyView()
                }
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .rotationEffect(.radians(-HillGeometry.step * Motion.roll(t)),
                            anchor: HillGeometry(size: size).anchor(top: top))
        }
    }

    /// Kapanan kitap kazanılanlara dönmeden geçer: aynı kitap sağa uçar.
    private var carriesBook: Bool {
        if case .earned = scene, let previous, previous.isClosing { return true }
        return false
    }

    @ViewBuilder
    private func props(_ t: Double, _ clock: Double, top: CGFloat) -> some View {
        switch scene {
        case .closing: closingBook(t, top: top)
        case .badge(let badge):
            SewnBadge(badge: badge, sewing: Motion.sewing(t), t: t, unit: unit)
                .position(x: middle, y: top + CGFloat(Motion.badgeSky) * unit)
        case .placing(let badge, let before, let after): placing(badge, before, after, t, top: top)
        case .series(let covers): series(covers, t, top: top)
        case .fiftieth(let covers): fiftieth(covers, t, top: top)
        case .level: stars(t, top: top)
        case .earned(let count):
            place(book(width: 66, thickness: 1), Motion.earnedBook(t, flies: carriesBook, count: count), top: top)
        case .home: place(book(width: 66, thickness: 1), Motion.homeBook(t), top: top)
        case .night: openBook(top: top)
        case .timeUp: timeUpBook(t, clock, top: top)
        }
    }

    /// Yer tepeyle birlikte döner gelir, rozet üstüne uçar ve parçası olur.
    private func placing(_ badge: MPBadge, _ before: BadgeGrowth, _ after: BadgeGrowth, _ t: Double, top: CGFloat) -> some View {
        let grow = Motion.growing(t)
        let flying = Motion.flyingBadge(t, target: -Double(BadgePlaceFigure.top(badge.family, after)))
        return ZStack(alignment: .topLeading) {
            BadgePlaceFigure(family: badge.family, before: before, after: after, part: grow.part, squash: grow.squash, unit: unit, t: t)
                .standing(at: CGPoint(x: middle, y: top))
                .frame(width: size.width, height: size.height, alignment: .topLeading)
                .rotationEffect(.radians(HillGeometry.step * (1 - roll(t))), anchor: HillGeometry(size: size).anchor(top: top))
            if flying.shown {
                Canvas { context, canvas in
                    var medal = BadgeMedal(badge: badge)
                    medal.turn = flying.spin
                    medal.draw(in: context.placed(canvas.width / 2, canvas.height / 2, scaleX: CGFloat(flying.size) * unit), at: t)
                }
                .frame(width: 160 * unit, height: 160 * unit)
                .position(geometry.point(flying.spot, top: top))
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    private func openBook(top: CGFloat, scaleX: Double = 1, lift: Double = 0) -> some View {
        OpenBookArt(color: cast.hero.color, lift: CGFloat(lift))
            .frame(width: 236 * unit, height: 170 * unit)
            .scaleEffect(x: CGFloat(max(0.02, scaleX)), y: 1, anchor: .bottom)
            .standing(at: CGPoint(x: middle, y: top + 18 * unit))
    }

    @ViewBuilder
    private func closingBook(_ t: Double, top: CGFloat) -> some View {
        let pose = Motion.closingBook(t)
        if pose.isShut {
            GroundShadow(width: 140 * unit).position(x: middle, y: top + unit)
            book(width: 110, thickness: 1.5)
                .scaleEffect(x: CGFloat(pose.scaleX), y: CGFloat(pose.scaleY), anchor: .bottom)
                .standing(at: CGPoint(x: middle, y: top))
        } else {
            openBook(top: top, scaleX: pose.scaleX, lift: pose.lift)
        }
    }

    private func series(_ covers: [MPBookCover.Art], _ t: Double, top: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(covers.enumerated()), id: \.offset) { i, art in
                place(EndingSmallBook(art: art, number: i + 1, width: 42 * unit), Motion.episode(i, of: covers.count, at: t), top: top)
            }
            .rotationEffect(.radians(HillGeometry.step * (1 - roll(t))), anchor: HillGeometry(size: size).anchor(top: top))
            place(EndingVolume(art: covers.first, bands: covers.count, width: 104 * unit), Motion.volume(t), top: top)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    private func fiftieth(_ covers: [MPBookCover.Art], _ t: Double, top: CGFloat) -> some View {
        let hill = HillGeometry(size: size), way = Motion.passed(t)
        let count = Motion.counter(t), row = 70 * unit
        return ZStack(alignment: .topLeading) {
            ForEach(Array(covers.enumerated()), id: \.offset) { i, art in
                let number = 5 - covers.count + i + 1
                let angle = (Double(number) - way) * Motion.fiftyStep + HillGeometry.step * 0.8 * (1 - roll(t))
                if abs(angle) < 0.5 {
                    EndingSmallBook(art: art, number: 45 + number, width: CGFloat(Motion.fiftyBookWidth(number, at: t)) * unit)
                        .standing(at: CGPoint(x: middle, y: top + 3 * unit))
                        .frame(width: size.width, height: size.height, alignment: .topLeading)
                        .rotationEffect(.radians(angle), anchor: hill.anchor(top: top))
                }
            }
            ZStack {
                Text(verbatim: "\(count.number)")
                    .offset(y: -CGFloat(count.slide) * row)
                    .opacity(1 - count.slide)
                if count.number < 50 {
                    Text(verbatim: "\(count.number + 1)")
                        .offset(y: (1 - CGFloat(count.slide)) * row)
                        .opacity(count.slide)
                }
            }
            .font(MP.F.displayHeavy(78 * unit))
            .monospacedDigit()
            .foregroundStyle(MP.C.introInk)
            .fixedSize()
            .scaleEffect(max(0.001, CGFloat(Motion.counterScale(t))))
            .position(x: middle, y: top - 276 * unit)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    private func stars(_ t: Double, top: CGFloat) -> some View {
        let poses = (0..<5).map { Motion.smallStar($0, at: t) }
        let line = Motion.starLine(t), big = Motion.bigStar(t, heroHeight: cast.hero.height)
        let radius = 44 * unit * CGFloat(big.size)
        return ZStack(alignment: .topLeading) {
            Path { path in
                path.addLines((0...5).map { geometry.point(poses[$0 % 5].spot, top: top) })
            }
            .trimmedPath(from: 0, to: line.drawn)
            .stroke(MP.C.introPaper, style: StrokeStyle(lineWidth: 3 * unit, lineCap: .round, lineJoin: .round))
            .opacity(line.opacity)
            ForEach(0..<5, id: \.self) { i in
                let side = 34 * unit * CGFloat(poses[i].size)
                StarShape().fill(MP.C.introStar)
                    .frame(width: side, height: side)
                    .rotationEffect(.radians(poses[i].spin))
                    .position(geometry.point(poses[i].spot, top: top))
                    .opacity(poses[i].shown ? 1 : 0)
            }
            StarShape().fill(MP.C.introStar)
                .background { StarShape().fill(MP.C.World.edgeYellow).offset(y: 3 * unit) }
                .frame(width: radius * 2, height: radius * 2)
                .rotationEffect(.radians(big.spin), anchor: .bottom)
                .position(geometry.point(big.spot, top: top))
                .opacity(big.shown ? 1 : 0)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    @ViewBuilder
    private func timeUpBook(_ t: Double, _ clock: Double, top: CGFloat) -> some View {
        let shut = Motion.timeUpClose(t), down = Motion.ribbon(t)
        if shut < 0.5 {
            openBook(top: top, scaleX: 1 - shut * 1.1, lift: shut * 0.9)
            if down > 0 {
                let height = CGFloat(Motion.mix(90, 64, down)) * unit * CGFloat(1 - shut)
                EndingRibbon().fill(MP.C.World.candle)
                    .frame(width: 16 * unit, height: height)
                    .rotationEffect(.radians(0.05 * sin(clock * 1.8)), anchor: .top)
                    .standing(at: CGPoint(x: middle, y: (top - 18 * unit) * CGFloat(down)))
            }
        } else {
            let k = (shut - 0.5) * 2
            let x = middle + CGFloat(Motion.mix(9, Motion.timeUpBook.x, k)) * unit
            GroundShadow(width: 120 * unit).position(x: x, y: top + 2 * unit)
            book(width: 92, thickness: 1.2)
                // Yukarıdan inen ayracın ucu sayfaların üstünde kalır: kalınan yer. Altta başlığa yer yok.
                .background(alignment: .top) {
                    EndingRibbon().fill(MP.C.World.candle)
                        .frame(width: 16 * unit, height: 48 * unit)
                        .rotationEffect(.degrees(180))
                        .offset(x: 22 * unit, y: -20 * unit)
                        .opacity(k)
                }
                .scaleEffect(x: CGFloat(Motion.mix(0.35, 1, k)), y: CGFloat(Motion.mix(0.8, 1, k)), anchor: .bottom)
                .rotationEffect(.radians(0.03 * k), anchor: .bottom)
                .standing(at: CGPoint(x: x, y: top + 2 * unit))
        }
    }

    // MARK: - Kahraman

    private func pose(_ t: Double, covered: Double?) -> EndingPose {
        switch scene {
        case .closing: Motion.closingHero(t)
        case .badge: Motion.badgeHero(t)
        case .placing: Motion.placingHero(t)
        case .series(let covers): Motion.seriesHero(t, of: covers.count)
        case .fiftieth: Motion.fiftyHero(t)
        case .level: Motion.starHero(t)
        case .earned: earnedPose(t)
        case .home:
            homePose(t)
        case .night: Motion.nightHero(t, height: cast.hero.asleepHeight, covered: covered)
        case .timeUp: Motion.timeUpHeroPose(t)
        }
    }

    /// Kazanılanlarda kahraman biraz küçülür: soruya ve karolara yer kalsın.
    private static let earnedSize = 0.82

    private func earnedPose(_ t: Double) -> EndingPose {
        var pose = Motion.earnedHero(t, from: previous?.end ?? Motion.onBook)
        pose.size = Motion.mix(previous?.endSize ?? 1, Self.earnedSize, Motion.seg(t, 0.16, 0.5))
        return pose
    }

    private func homePose(_ t: Double) -> EndingPose {
        var pose = Motion.homeHero(t)
        pose.size *= Self.earnedSize
        return pose
    }

    private var mood: EndingHeroFigure.Mood {
        switch scene {
        case .night: .asleep
        case .timeUp: .sleepy
        default: .awake
        }
    }

    private func hero(_ t: Double, _ clock: Double, top: CGFloat, covered: Double?) -> some View {
        let pose = pose(t, covered: covered)
        let breath = scene.isNight ? 1 + 0.018 * sin(clock * 1.5) : 1
        return EndingHeroFigure(hero: cast.hero, height: CGFloat(scene.isNight ? cast.hero.asleepHeight : cast.hero.height) * unit, mood: mood, move: move, lively: lively)
            .rotationEffect(.radians(pose.spin))
            .scaleEffect(x: CGFloat(pose.size * pose.wide), y: CGFloat(pose.size * pose.stretch * breath), anchor: .bottom)
            .standing(at: geometry.point(pose.spot, top: top))
            .opacity(pose.shown ? 1 : 0)
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            // Kitaptan çıkarken ağzın altı görünmez.
            .mask(alignment: .top) {
                Rectangle().frame(width: size.width, height: pose.inBook ? max(0, top - 14 * unit) : size.height)
            }
    }

    // MARK: - Önde duranlar

    @ViewBuilder
    private func inFront(_ t: Double, _ clock: Double, top: CGFloat, covered: Double?) -> some View {
        if case .night = scene {
            EndingBlanket(covered: covered ?? Motion.blanket(t), heroHeight: cast.hero.asleepHeight, breath: 1 + 0.018 * sin(clock * 1.5),
                          tuck: cover == nil ? nil : EndingTuck.of(cast.hero))
                .frame(width: 260 * unit, height: 200 * unit)
                .standing(at: CGPoint(x: middle, y: top + 20 * unit))
            if t >= MP.M.EndingNightBeat.title {
                ForEach(0..<3, id: \.self) { i in
                    let u = (clock * 0.28 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                    Text(verbatim: "z")
                        .font(MP.F.displayHeavy(CGFloat(12 + u * 9) * unit))
                        .foregroundStyle(MP.C.introPaper)
                        .opacity(Motion.arc(u) * 0.8)
                        .position(x: middle + CGFloat(47 + u * 18 + 4 * sin(u * 9)) * unit,
                                  y: top - CGFloat(cast.hero.asleepHeight * 0.86 + u * 46) * unit)
                }
            }
        }
    }

    // MARK: - Saçılanlar

    private struct Burst {
        let at: Double
        let spot: EndingSpot
        var count = 14
        var speed = 300.0
        var spread = 2.4
        var life = 0.8
        var paperOnly = false
    }

    private var bursts: [Burst] {
        switch scene {
        case .closing: [Burst(at: MP.M.EndingCloseBeat.swallow, spot: EndingSpot(x: 0, y: Motion.mouth), count: 12)]
        case .badge: [Burst(at: MP.M.EndingBadgeBeat.hit, spot: EndingSpot(x: 0, y: Motion.badgeSky), count: 30, speed: 620, spread: 6.3, life: 1.4)]
        case .placing(let badge, _, let after):
            [Burst(at: MP.M.EndingPlacingBeat.hit, spot: EndingSpot(x: 0, y: -Double(BadgePlaceFigure.top(badge.family, after))),
                   count: 14, speed: 380, life: 0.9)]
        case .series(let covers):
            covers.indices.map { i in
                Burst(at: MP.M.EndingSeriesBeat.first + Double(i) * MP.M.EndingSeriesBeat.gap,
                      spot: EndingSpot(x: Motion.episodeX(i, of: covers.count), y: -50), count: 5, speed: 200, life: 0.5, paperOnly: true)
            }
        case .level: [Burst(at: MP.M.EndingStarBeat.hit, spot: EndingSpot(x: 0, y: -196), count: 30, speed: 560, spread: 6.3, life: 1.6)]
        case .earned(let count):
            (0..<count).map { Burst(at: Motion.leaves($0), spot: EndingSpot(x: Motion.earnedBook.x, y: -84), count: 7, speed: 240, life: 0.5, paperOnly: true) }
        default: []
        }
    }

    /// Küçük şekiller sahnenin saatiyle; büyük vuruşlarda moda göre kâğıt.
    @ViewBuilder
    private func sparks(_ t: Double, top: CGFloat) -> some View {
        if lively, !settled {
            Canvas { context, _ in
                for (seed, burst) in bursts.enumerated() {
                    for spark in EndingSpark.burst(count: burst.count, speed: burst.speed, spread: burst.spread, fall: 120,
                                                   life: burst.life, seed: seed, at: t - burst.at) {
                        draw(spark, paperOnly: burst.paperOnly,
                             at: geometry.point(EndingSpot(x: burst.spot.x + spark.spot.x, y: burst.spot.y + spark.spot.y), top: top), in: context)
                    }
                }
            }
        }
        if let hit, t > hit, lively, throwsPaper {
            PaperBurst(kind: PaperKind(mode: cast.mode)).position(x: middle, y: top - 90 * unit)
        }
    }

    private var throwsPaper: Bool {
        switch scene {
        case .closing, .series, .fiftieth: true
        default: false
        }
    }

    private func draw(_ spark: EndingSpark, paperOnly: Bool, at point: CGPoint, in context: GraphicsContext) {
        var c = context
        c.opacity = spark.opacity
        c.translateBy(x: point.x, y: point.y)
        c.rotate(by: .radians(spark.spin))
        let r = CGFloat(spark.size) * unit * 0.8
        let box = CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)
        let colors = [MP.C.introPaper, MP.C.introStar, MP.C.introPurple]
        let color = GraphicsContext.Shading.color(paperOnly ? MP.C.introPaper : colors[spark.index % colors.count])
        if paperOnly || spark.index % 3 == 1 {
            c.fill(Path(ellipseIn: box.insetBy(dx: r * 0.35, dy: r * 0.35)), with: color)
        } else {
            c.fill(StarShape().path(in: box), with: color)
        }
    }
}
