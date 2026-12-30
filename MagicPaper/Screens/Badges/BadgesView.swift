import SwiftUI

/// Rozetlerim (rozet planı 4.3; tepe dünyasında 25 Aralık 2026, Batuhan). Her rozet
/// ailesi beş tepeden birinde bir yerdir ve rozet kazandıkça büyür. Kaydırınca gündüzden
/// geceye inilir; en altta Masal anıların durur.
///
/// Yer, rozet ve Yıldız katları aynı sayfanın içinde, dokunulan yerden daire gibi açılır.
/// İlerleme çubuğu, kalan sayı ve "az kaldı" yok (ilke 7).
struct BadgesView: View {
    let profile: UserProfile

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @Environment(\.locale) private var interfaceLocale
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    @State private var ledger = MPBadgeLedger()
    @State private var memories: [MPBadgeMemory] = []
    @State private var place: MPBadgeFamily?
    @State private var card: MPBadge?
    @State private var showsStars = false
    /// Açılan ekranın büyüdüğü nokta.
    @State private var placeOrigin = CGPoint.zero
    @State private var cardOrigin = CGPoint.zero
    @State private var pastSky = false
    @State private var cheers = 0

    private typealias B = MP.C.Badge

    private var earned: Set<String> { ledger.earnedIDs }
    private var score: Int { MPStars.score(for: profile, stories: storyManager.stories) }
    private var still: Bool { reduceMotion || holdsStill }
    private var covered: Bool { place != nil || card != nil || showsStars }

    /// En son kazanılan rozet; aynı anda gelenlerde katalogdaki sonuncu.
    private var newest: MPBadge? {
        MPBadgeCatalog.all.filter { ledger.earned[$0.id] != nil }
            .max { (ledger.earned[$0.id] ?? .distantPast) < (ledger.earned[$1.id] ?? .distantPast) }
    }

    var body: some View {
        ZStack {
            page
                .accessibilityHidden(covered)
            if let place {
                BadgePlaceView(family: place, ledger: ledger, covered: card != nil) {
                    show { self.place = nil }
                } onOpen: { badge, point in
                    cardOrigin = point
                    show { card = badge }
                }
                .accessibilityHidden(card != nil)
                .transition(.opening(from: placeOrigin, still: still))
                .zIndex(1)
            }
            if showsStars {
                BadgeStarSkyView(score: score, ledger: ledger) { show { showsStars = false } }
                    .transition(.opening(from: placeOrigin, still: still))
                    .zIndex(1)
            }
            if let card {
                BadgeCardView(badge: card, date: ledger.earned[card.id], story: story(of: card)) { show { self.card = nil } }
                    .transition(.opening(from: cardOrigin, still: still))
                    .zIndex(2)
            }
        }
        .onAppear {
            refresh()
            #if DEBUG
            guard let screen = MPDebugLaunch.badgeScreen, !covered else { return }
            place = MPBadgeFamily(rawValue: screen)
            card = MPBadgeCatalog.all.first { $0.id == screen }
            showsStars = screen == "stars"
            #endif
        }
        .onChange(of: storyManager.stories) { _, _ in refresh() }
    }

    private func show(_ change: () -> Void) {
        withAnimation(still ? MP.M.base : MP.M.Hill.rise, change)
    }

    private func refresh() {
        ledger = MPBadgeStore().ledger(for: profile, stories: storyManager.stories)
        #if DEBUG
        if let sample = MPDebugLaunch.badgeSample(stories: storyManager.stories) { ledger = sample }
        #endif
        let service = OfflineStoryService.shared
        let names = Dictionary(service.allPlaces().map { ($0.id, $0.place.name) }, uniquingKeysWith: { a, _ in a })
        memories = MPBadgeMemories.build(ledger: ledger,
                                         stories: storyManager.stories.filter { $0.belongs(to: profile) },
                                         placeName: { names[$0] },
                                         companionName: { service.companionName(id: $0) })
    }

    /// Rozeti kazandıran masal. Eski rozetlerde kayıt yok: o gün tek masal bittiyse odur.
    private func story(of badge: MPBadge) -> String {
        guard let id = ledger.storyID(for: badge.id) else { return "" }
        return storyManager.stories.first { $0.id.uuidString == id }?.title ?? ""
    }

    // MARK: - Sayfa

    private var page: some View {
        GeometryReader { outer in
            let safe = outer.safeAreaInsets
            let width = outer.size.width + safe.leading + safe.trailing
            let unit = min(width / 282, 1.9)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    VStack(spacing: 0) {
                        header.padding(.top, safe.top + MPSpacing.sm)
                        greeting(unit, width: width)
                    }
                    // Büyük yazıda selam ekranın yarısını aşar; tepenin yanlarında gece görünmesin.
                    .background(B.sky)
                    .mpTracksScene($pastSky)
                    .zIndex(1)
                    ForEach(BadgeHill.allCases) { hill in
                        BadgeHillSection(hill: hill, earned: earned, width: width, unit: unit,
                                         lively: !still && !covered) { family, point in
                            placeOrigin = point
                            MPSound.play(.page)
                            show { place = family }
                        }
                        .zIndex(Double(hill.rawValue) + 2)
                    }
                    memoriesSection
                        .padding(.bottom, safe.bottom + MPSpacing.xxxl)
                        .frame(maxWidth: .infinity)
                        .background(BadgeHill.night.color)
                        .zIndex(10)
                }
            }
            .ignoresSafeArea()
            .overlay(alignment: .top) { MPStatusBarBackdrop(visible: pastSky) }
        }
        // Yukarı çekince gök, aşağı çekince gece görünür.
        .background {
            VStack(spacing: 0) {
                B.sky
                BadgeHill.night.color
            }
            .ignoresSafeArea()
        }
    }

    private var header: some View {
        HStack(spacing: MPSpacing.md) {
            MPCircleButton(systemImage: "chevron.left", accessibilityLabel: "Geri", fill: MP.C.introPaper) { app.router.closeKidPage() }
            Text("Rozetlerim").mpText(.section).foregroundStyle(B.ink)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            BadgeSpotButton { point in
                MPHaptics.tap()
                placeOrigin = point
                show { showsStars = true }
            } label: {
                HStack(spacing: MPSpacing.xxs) {
                    MPStarMark(size: MP.S.x5)
                    Text(verbatim: "\(score)").mpText(.cardTitle).monospacedDigit()
                }
                .foregroundStyle(B.ink)
                .padding(.horizontal, MPSpacing.md)
                .frame(minHeight: MPSize.circleButton)
                .background(MP.C.introPaper, in: Capsule())
                .fixedSize()
                .contentShape(Rectangle().inset(by: -MPSpacing.xs))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Yıldız katların")
            .accessibilityValue(MPAppLanguage.interfaceFormat("%@ yıldız", locale: interfaceLocale, String(score)))
            .accessibilityHint("Bütün katları açar")
            .accessibilityAddTraits(.isButton)
        }
        .mpClearsWindowButtons(after: MPSpacing.screenH)
        .padding(.horizontal, MPSpacing.screenH)
    }

    // MARK: - Ragi ve en yeni rozet

    @ViewBuilder
    private func greeting(_ unit: CGFloat, width: CGFloat) -> some View {
        VStack(spacing: 0) {
            Group {
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: MPSpacing.xl) {
                        bubble(unit)
                        ragi(unit)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(alignment: .bottom, spacing: MPSpacing.sm) {
                        ragi(unit)
                        bubble(unit).padding(.bottom, unit * 46)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.top, MPSpacing.xl)
            .zIndex(1)
            // Ragi'nin durduğu kâğıt tepe; altındaki tepenin yanlarından da görünür.
            HillCap(radius: HillGeometry(size: CGSize(width: width, height: 1)).radius).fill(B.paper)
                .padding(.top, -6 * unit)
                .padding(.bottom, -110 * unit)
                .frame(height: 158 * unit)
                .accessibilityHidden(true)
        }
        .background(alignment: .top) {
            BadgeClouds(unit: unit, lively: !still && !covered && !pastSky).accessibilityHidden(true)
        }
    }

    private func ragi(_ unit: CGFloat) -> some View {
        EndingHeroFigure(hero: .ragi, height: 88 * unit, move: cheers, lively: !still && !covered)
            .fixedSize()
            .onTapGesture { cheers += 1 }
    }

    @ViewBuilder
    private func bubble(_ unit: CGFloat) -> some View {
        if let newest {
            BadgeSpotButton { point in
                MPHaptics.tap()
                cardOrigin = point
                show { card = newest }
            } label: {
                HStack(spacing: MPSpacing.sm) {
                    BadgeSpin(badge: newest, size: 62 * min(unit, 1.6), lively: !still)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Yeni rozetin").mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                        Text(LocalizedStringKey(newest.title)).mpText(.cardTitle).foregroundStyle(B.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .multilineTextAlignment(.leading)
                }
                .padding(.leading, MPSpacing.sm)
                .padding(.trailing, MPSpacing.lg)
                .padding(.vertical, MPSpacing.xs)
                .background { BadgeBubble().fill(MP.C.introPaper) }
                .background { BadgeBubble().fill(MP.C.World.ground).offset(y: MP.E.widthLG) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Yeni rozetin") + Text(verbatim: ": ") + Text(LocalizedStringKey(newest.title)))
            .accessibilityHint("Rozetin ayrıntısını açar")
            .accessibilityAddTraits(.isButton)
        } else {
            WorldBubble(text: MPBadgeCopy.emptyGreeting)
                .accessibilityElement(children: .combine)
        }
    }

    // MARK: - Masal anıların

    private var memoriesSection: some View {
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            if !memories.isEmpty {
                Text("Masal anıların").mpText(.section).foregroundStyle(B.white)
                    .accessibilityAddTraits(.isHeader)
                ForEach(memories) { memory in
                    HStack(spacing: MPSpacing.md) {
                        MPIconTile(systemImage: memory.icon, tone: memory.tone, size: 44, filled: true)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                            Text(LocalizedStringKey(memory.title)).mpText(.footnote).foregroundStyle(B.moon.face)
                            Text(verbatim: memory.value).mpText(.cardTitle).foregroundStyle(B.white)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(MPSpacing.md)
                    .background(B.plum, in: RoundedRectangle(cornerRadius: MPRadius.input, style: .continuous))
                    .background {
                        RoundedRectangle(cornerRadius: MPRadius.input, style: .continuous).fill(B.night).offset(y: MP.E.widthLG)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .mpColumn()
        .padding(.top, MPSpacing.xl)
    }
}

// MARK: - Tepe

/// Bir tepe: üstünde üç yer, içinde adları ve tepenin adı. En büyük yazı boylarında
/// yerler alt alta satır olur.
private struct BadgeHillSection: View {
    let hill: BadgeHill
    let earned: Set<String>
    let width: CGFloat
    let unit: CGFloat
    let lively: Bool
    let onOpen: (MPBadgeFamily, CGPoint) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var onScreen = false
    @State private var seen = false

    private typealias B = MP.C.Badge

    private var isNight: Bool { hill == .night }
    private var ink: Color { isNight ? B.white : B.ink }
    /// Tepe genişlikle büyür: geniş ekranda da iki kenara ulaşır.
    private var radius: CGFloat { HillGeometry(size: CGSize(width: width, height: 1)).radius }

    var body: some View {
        content
            .frame(maxWidth: .infinity)
            .background {
                ZStack(alignment: .top) {
                    if isNight { NightSparkles(unit: unit).offset(y: -92 * unit) }
                    // Bir sonraki tepenin yanlarından bu renk görünür.
                    HillCap(radius: radius).fill(hill.color).padding(.bottom, -110 * unit)
                }
                .accessibilityHidden(true)
            }
            .onGeometryChange(for: Bool.self) { proxy in
                let frame = proxy.frame(in: .scrollView)
                return frame.minY < (proxy.bounds(of: .scrollView)?.height ?? .infinity) - 30 && frame.maxY > -40
            } action: { visible in
                onScreen = visible
                if visible { seen = true }
            }
    }

    @ViewBuilder
    private var content: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: MPSpacing.lg) {
                title
                ForEach(hill.places, id: \.self) { family in
                    BadgeSpotButton { onOpen(family, $0) } label: {
                        VStack(alignment: .leading, spacing: MPSpacing.sm) {
                            figure(family)
                            name(family)
                        }
                    }
                    .modifier(PlaceSpeech(family: family, earned: earned))
                }
            }
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.top, unit * 30)
            .padding(.bottom, unit * 40)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            let stage = HillGeometry(size: CGSize(width: width, height: 1))
            ZStack(alignment: .topLeading) {
                if !isNight { trail }
                title
                    .padding(.horizontal, PageWidth.gutter(width, column: PageWidth.shelfColumn))
                    .frame(width: width, alignment: hill.rawValue % 2 == 0 ? .trailing : .leading)
                    .offset(y: 50 * unit)
                    .opacity(seen ? 1 : 0)
                    .animation(MP.M.slow.delay(0.2), value: seen)
                    .accessibilitySortPriority(1)
                ForEach(Array(hill.places.enumerated()), id: \.element) { i, family in
                    let x = width / 2 + CGFloat(i - 1) * min(89 * unit, width * 0.316)
                    let ground = drop(x, stage)
                    BadgeSpotButton { onOpen(family, $0) } label: {
                        VStack(spacing: 0) {
                            figure(family)
                                .scaleEffect(seen || !lively ? 1 : 0.01, anchor: .bottom)
                                .animation(lively ? MP.M.Hill.jelly.delay(0.05 + Double(i) * 0.09) : nil, value: seen)
                            name(family)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                                .frame(width: 88 * unit, height: 24 * unit)
                        }
                        .contentShape(Rectangle())
                    }
                    .modifier(PlaceSpeech(family: family, earned: earned))
                    .position(x: x, y: ground - 29 * unit)
                }
            }
            .frame(width: width, height: 186 * unit, alignment: .topLeading)
        }
    }

    /// Tepenin yüzeyi `x`'te doruktan ne kadar aşağıda.
    private func drop(_ x: CGFloat, _ stage: HillGeometry) -> CGFloat {
        let dx = abs(x - width / 2)
        return radius - (radius * radius - dx * dx).squareRoot()
    }

    private var title: some View {
        Text(LocalizedStringKey(hill.title)).mpText(.section).foregroundStyle(ink)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }

    private func name(_ family: MPBadgeFamily) -> some View {
        Text(LocalizedStringKey(family.title)).mpText(.supporting).fontWeight(.heavy).foregroundStyle(ink)
    }

    /// 100 birim boyunda kutu; yerin dibi kutunun altından 6 birim yukarıda.
    private func figure(_ family: MPBadgeFamily) -> some View {
        TimelineView(.animation(minimumInterval: MP.M.RagiBeat.frame, paused: !lively || !onScreen)) { timeline in
            Canvas { context, size in
                // Her yer kendi zamanında kıpırdar.
                let t = lively ? timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600)
                    + Double(family.title.count) : 0
                let growth = family.growth(earned: earned)
                let scale = BadgeObject.scale(family, count: growth.count, in: CGSize(width: family == .pals ? 90 : 82, height: 80))
                let c = context.placed(size.width / 2, size.height - 6 * unit, scaleX: unit)
                c.oval(0, -1, 29, 4, B.ink.opacity(isNight ? 0.24 : 0.12))
                BadgeObject.draw(family, growth, in: c.placed(0, 0, scaleX: scale), at: t)
            }
        }
        .frame(width: 98 * unit, height: 98 * unit)
        .dynamicTypeSize(.large)
    }

    /// Bir tepeden ötekine inen noktalı yol.
    private var trail: some View {
        Canvas { context, size in
            let side: CGFloat = hill.rawValue % 2 == 0 ? 1 : -1
            let points: [(CGFloat, CGFloat)] = (0...24).map { i in
                let v = CGFloat(i) / 24
                return (-side * (58 * sin(v * .pi * 1.6) + 20 * v), 48 + v * 60)
            }
            context.placed(size.width / 2, 0, scaleX: unit).line(points, B.white.opacity(0.75), 4.5, dash: [1, 10])
        }
        .accessibilityHidden(true)
    }
}

/// Yerin VoiceOver sözü: adı ve kazanılan rozetleri; eksik sayısı söylenmez.
private struct PlaceSpeech: ViewModifier {
    let family: MPBadgeFamily
    let earned: Set<String>
    @Environment(\.locale) private var interfaceLocale

    func body(content: Content) -> some View {
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(LocalizedStringKey(family.title))
            .accessibilityValue(value)
            .accessibilityHint("Bu yerin rozetlerini açar")
            .accessibilityAddTraits(.isButton)
    }

    private var value: String {
        let count = MPBadgeCatalog.badges(in: family).filter { earned.contains($0.id) }.count
        switch count {
        case 0: return MPAppLanguage.interfaceText("Henüz rozet yok", locale: interfaceLocale)
        case 1: return MPAppLanguage.interfaceText("1 rozet kazanıldı", locale: interfaceLocale)
        default: return MPAppLanguage.interfaceFormat("%@ rozet kazanıldı", locale: interfaceLocale, String(count))
        }
    }
}

// MARK: - Parçalar

/// Üstü tepe gibi kavisli, altı düz dolgu.
private struct HillCap: Shape {
    let radius: CGFloat

    func path(in rect: CGRect) -> Path {
        let half = min(rect.width / 2, radius)
        let drop = radius - (radius * radius - half * half).squareRoot()
        let a = Double(asin(half / radius))
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX - half, y: rect.minY + drop))
        path.addArc(center: CGPoint(x: rect.midX, y: rect.minY + radius), radius: radius,
                    startAngle: .radians(-.pi / 2 - a), endAngle: .radians(-.pi / 2 + a), clockwise: false)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Kuyruğu solda, Ragi'ye doğru.
private struct BadgeBubble: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: MP.R.button, style: .continuous)
        path.move(to: CGPoint(x: rect.minX + 22, y: rect.maxY - 4))
        path.addLine(to: CGPoint(x: rect.minX + 6, y: rect.maxY + 12))
        path.addLine(to: CGPoint(x: rect.minX + 44, y: rect.maxY - 4))
        path.closeSubpath()
        return path
    }
}

/// Nereden basıldığını da söyleyen düğme: açılan ekran oradan büyür.
private struct BadgeSpotButton<Label: View>: View {
    let action: (CGPoint) -> Void
    @ViewBuilder let label: Label

    /// Kaydırırken her karede değişir; görünümü yeniden çizdirmesin diye kutuda.
    private final class Spot { var center = CGPoint.zero }
    @State private var spot = Spot()

    var body: some View {
        Button { action(spot.center) } label: { label }
            .buttonStyle(MPPressStyle())
            .onGeometryChange(for: CGPoint.self) { proxy in
                let frame = proxy.frame(in: .global)
                return CGPoint(x: frame.midX, y: frame.midY)
            } action: { [spot] in spot.center = $0 }
    }
}

/// Balondaki rozet: sayfa açılınca bir tur döner, üstünden ışık geçer.
private struct BadgeSpin: View {
    let badge: MPBadge
    let size: CGFloat
    let lively: Bool
    @State private var run = 0

    var body: some View {
        MPClock(run: run, seconds: 2.2, waits: lively) { t in
            Canvas { context, canvas in
                let u = canvas.width / MPBadgeArt.box
                var medal = BadgeMedal(badge: badge)
                medal.turn = -2 * .pi * (1 - MPCurve.easeOut(EndingMotion.seg(t, 0.3, 1)))
                medal.shine = (t - 1.4) / 0.6
                medal.draw(in: context.placed(canvas.width / 2, canvas.height / 2 - 1.5 * u, scaleX: u))
            }
        }
        .frame(width: size, height: size)
        .dynamicTypeSize(.large)
        .onAppear { run += 1 }
    }
}

private struct BadgeClouds: View {
    let unit: CGFloat
    let lively: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: MP.M.RagiBeat.frame, paused: !lively)) { timeline in
            let t = lively ? timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600) : 0
            Canvas { context, size in
                RoomArt.cloud(context.placed(size.width * 0.2 + 6 * unit * CGFloat(sin(t * 0.5)), size.height * 0.16, scaleX: 0.6 * unit))
                RoomArt.cloud(context.placed(size.width * 0.88 + 5 * unit * CGFloat(sin(t * 0.6 + 1)), size.height * 0.24, scaleX: 0.7 * unit))
            }
        }
    }
}

private struct NightSparkles: View {
    let unit: CGFloat

    var body: some View {
        Canvas { context, size in
            for i in 0..<9 {
                context.star(size.width * CGFloat(20 + i * 31) / 282, CGFloat(6 + i * 37 % 50) * unit,
                             CGFloat(3 + i % 3) * unit, MP.C.Badge.white)
            }
        }
        .frame(height: 70 * unit)
    }
}

// MARK: - Açılış

private extension AnyTransition {
    /// Ekran dokunulan yerden daire gibi büyür, kapanınca oraya toplanır.
    static func opening(from origin: CGPoint, still: Bool) -> AnyTransition {
        still ? .opacity : .modifier(active: BadgeIris(origin: origin, open: 0), identity: BadgeIris(origin: origin, open: 1))
    }
}

private struct BadgeIris: ViewModifier {
    let origin: CGPoint
    let open: CGFloat

    func body(content: Content) -> some View {
        content.mask { IrisShape(origin: origin, open: open).ignoresSafeArea() }
    }
}

private struct IrisShape: Shape {
    let origin: CGPoint
    var open: CGFloat

    var animatableData: CGFloat {
        get { open }
        set { open = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let far = [rect.minX, rect.maxX].flatMap { x in [rect.minY, rect.maxY].map { hypot(x - origin.x, $0 - origin.y) } }.max() ?? 0
        let r = max(0, far * open)
        return Path(ellipseIn: CGRect(x: origin.x - r, y: origin.y - r, width: 2 * r, height: 2 * r))
    }
}
