import SwiftUI

// Ana sayfanın başı: Masal Çayırı (karar: 26 Aralık 2026, Batuhan; oynanabilir taslağı
// onayladı). Boyalı dört manzaranın yerine tepe dünyasının şekilleri: Buluşma Ağacı,
// ortada bu akşamın kitabı, solda Ragi, sağda günün konuğu. Ragi ile bir arkadaş
// yalnızca bu karede yan yana durur. Çayırın altı düz kâğıttır, orada tepe yok.

/// Çayırda ne duruyor ve altında ne yazıyor.
struct HomeMeadowStory: Equatable {
    enum Mood: Equatable {
        /// Okunacak bir masal var.
        case waiting
        /// Bugün okundu: Ragi sevinir, kitap yanda durur, yeni masal önerilmez.
        case finished
        /// Uyku masalı zamanı: kitabın yerinde yorganın altında uyuyan ay.
        case bedtime
    }

    let mood: Mood
    let eyebrow: String
    let title: String
    let note: String
    let button: String
    var art: MPBookCover.Art?
    /// Okuyucu bu kapaktan büyür.
    var bookID: UUID?
    /// Yarım kitabın ayracı.
    var isHalfRead = false

    init(mood: Mood, eyebrow: String, title: String, note: String, button: String,
         art: MPBookCover.Art? = nil, bookID: UUID? = nil, isHalfRead: Bool = false) {
        self.mood = mood
        self.eyebrow = eyebrow
        self.title = title
        self.note = note
        self.button = button
        self.art = art
        self.bookID = bookID
        self.isHalfRead = isHalfRead
    }

    /// Bu akşamın durumu. Metin `HomeTonightCopy`'den, widget ve Siri ile aynı kural.
    /// - Parameter lastRead: bugün okunduysa yanda duran kitabın kapağı.
    init(_ state: TonightState, cover: MPBookCover.Art?, bookID: UUID?, lastRead: MPBookCover.Art? = nil) {
        let copy = HomeTonightCopy.make(state)
        let mood: Mood
        let art: MPBookCover.Art?
        var half = false
        switch state {
        case .resume(let progress, _, _):
            half = progress > 0
            fallthrough
        case .unread, .reread:
            mood = .waiting
            art = cover ?? .title(copy.title, tone: .lav, modeSymbol: nil, worldSymbol: "book")
        case .readToday:
            mood = .finished
            art = lastRead
        case .bedtime:
            mood = .bedtime
            art = nil
        }
        self.init(mood: mood, eyebrow: copy.eyebrow, title: copy.title, note: copy.tag, button: copy.button,
                  art: art, bookID: bookID, isHalfRead: half)
    }
}

/// Gökten kâğıda kadar: sahne, çayır ve üstündeki söz.
struct HomeMeadow<Header: View>: View {
    let phase: HomeScenePhase
    let story: HomeMeadowStory
    var guest: WorldFriend?
    let width: CGFloat
    /// Görünen ekranın boyu: kısa telefonda düğme alt çubuğun altında kalmasın.
    let screenHeight: CGFloat
    let topInset: CGFloat
    /// Okul öncesi: alt yazı yok, konuk kendini sesiyle tanıtır.
    let isLittle: Bool
    /// Sahne ekrandan çıktı: gök durur.
    let isAway: Bool
    let onBook: () -> Void
    let onWriteWithGuest: (WorldFriend) -> Void
    @ViewBuilder var header: Header

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    private var isNight: Bool { phase == .gece }
    private var ink: Color { isNight ? MP.C.Meadow.inkNight : MP.C.Meadow.ink }
    /// En büyük yazıda başlık sahnenin üstünde değil, ondan önce gelir; sahnede ağaç ve konuk yok.
    private var isCompact: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        let stage = HomeStage.make(width: width, screenHeight: screenHeight, compact: isCompact)
        VStack(spacing: 0) {
            if isCompact { chrome }
            HomeMeadowScene(phase: phase, story: story, guest: isCompact ? nil : guest, stage: stage,
                            speaks: isLittle, isAway: isAway, onBook: onBook, onWriteWithGuest: onWriteWithGuest)
                .overlay(alignment: .top) { if !isCompact { chrome } }
            words
                .padding(.top, stage.drop(0))
                .background {
                    // Kâğıdın yuvarlak tepesi çayırın içine girer: arkasında gök açılmaz.
                    HillTop().fill(MP.C.Meadow.grass[phase.index])
                        .padding(.bottom, -stage.drop(0))
                }
        }
        .background(MP.C.Meadow.sky[phase.index])
        .animation(MP.M.gated(MP.M.slow), value: phase)
    }

    private var chrome: some View {
        header
            .mpClearsWindowButtons(after: MPSpacing.screenH)
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.top, topInset + MPSpacing.lg)
            .padding(.bottom, isCompact ? MPSpacing.lg : 0)
    }

    private var words: some View {
        VStack(spacing: MPSpacing.lg) {
            VStack(spacing: MPSpacing.xxs) {
                eyebrow
                    .mpText(.footnote).fontWeight(.bold)
                    .foregroundStyle(isNight ? MP.C.Meadow.accentNight : MP.C.Meadow.accent)
                Text(verbatim: MPAppLanguage.interfaceText(story.title, locale: locale)).mpText(.section).fontWeight(.bold).foregroundStyle(ink)
                    .accessibilityAddTraits(.isHeader)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            MPButton(title: story.button, kind: isNight ? .onColor : .primary, size: .hero, fullWidth: true,
                     chunky: true, action: onBook)
                .frame(maxWidth: 420)
        }
        .padding(.horizontal, MPSpacing.xxl)
        .padding(.bottom, MPSpacing.xxxl)
        .frame(maxWidth: .infinity)
    }

    private var eyebrow: Text {
        let first = Text(LocalizedStringKey(story.eyebrow))
        guard !isLittle, !story.note.isEmpty else { return first }
        return first + Text(verbatim: " · ") + Text(LocalizedStringKey(story.note))
    }
}

/// Çayırın ölçüleri: tasarım 282 birim genişlik, tepe 312'de.
enum HomeStage {
    static func make(width: CGFloat, screenHeight: CGFloat, compact: Bool) -> RoomStage {
        if compact { return RoomStage(width: width, scene: 150, apron: 0) }
        let unit = RoomStage(width: width, scene: 0, apron: 0).unit
        // Kısa ekranda tepe yükselir, ağacın ve kitabın boyu değişmez.
        return RoomStage(width: width, scene: min(312, max(232, screenHeight * 0.51 / unit)), apron: 0)
    }
}

/// Üst kenarı büyük tepenin yayı olan zemin.
struct HillTop: Shape {
    func path(in rect: CGRect) -> Path {
        let hill = HillGeometry(size: rect.size)
        let center = CGPoint(x: rect.midX, y: rect.minY + hill.radius)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        let steps = 48
        for i in 0...steps {
            let x = rect.minX + rect.width * CGFloat(i) / CGFloat(steps)
            let dx = x - center.x
            path.addLine(to: CGPoint(x: x, y: center.y - (hill.radius * hill.radius - dx * dx).squareRoot()))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

// MARK: - Sahne

private struct HomeMeadowScene: View {
    let phase: HomeScenePhase
    let story: HomeMeadowStory
    let guest: WorldFriend?
    let stage: RoomStage
    let speaks: Bool
    let isAway: Bool
    let onBook: () -> Void
    let onWriteWithGuest: (WorldFriend) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.mpReaderZoom) private var zoom

    /// Kitabın düşüşü uygulama açılışında bir kez; sonra yalnızca kitap değişince.
    @MainActor private static var hasLanded = false
    @State private var drops = 0
    @State private var arrived = false
    @State private var moonTaps = 0
    @State private var guestMoves = 0
    @State private var guestTalks = false
    @State private var talks = 0

    private var isNight: Bool { phase == .gece }
    private var still: Bool { reduceMotion || holdsStill }
    private var u: CGFloat { stage.unit }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HomeAir(phase: phase, stage: stage, isOpen: stage.scene > 200,
                    showsMoon: story.mood != .bedtime, still: still || isAway)
                .id(phase)
                .transition(.opacity)
            if let guest { guestFigure(guest) }
            ragi
            centerpiece
            if let guest, guestTalks { bubble(guest) }
        }
        .frame(width: stage.width, height: stage.crest, alignment: .topLeading)
        .onAppear(perform: arrive)
        .onChange(of: story.bookID) { _, _ in drops += 1 }
        .onChange(of: phase) { _, _ in guestTalks = false }
        .onChange(of: isAway) { _, away in if away { hush() } }
        .task(id: talks) {
            // VoiceOver kendi hızında gezer: balon onun altından çekilmez.
            guard guestTalks, !voiceOver else { return }
            try? await Task.sleep(for: .seconds(MP.M.guestTalk))
            if !Task.isCancelled { hush() }
        }
    }

    private func arrive() {
        guard !Self.hasLanded, !still else { arrived = true; Self.hasLanded = true; return }
        Self.hasLanded = true
        drops += 1
        withAnimation(MP.M.jelly.delay(0.15)) { arrived = true }
    }

    // MARK: Ortadaki

    @ViewBuilder private var centerpiece: some View {
        switch story.mood {
        case .bedtime:
            Button {
                moonTaps += 1
                onBook()
            } label: {
                SleepingMoon(width: 132 * u, taps: moonTaps)
            }
            .buttonStyle(MPPressStyle())
            .accessibilityHidden(true)
            .standing(at: stage.spot(2))
        case .waiting:
            if let art = story.art { book(art, x: 2, width: 98, tilt: 0) }
        case .finished:
            if let art = story.art {
                book(art, x: 43, width: 64, tilt: 6)
            }
        }
    }

    /// Kapak da kitabı açar: çocuk önce resme dokunuyor. Düğme aynı işi yazıyla söyler.
    private func book(_ art: MPBookCover.Art, x: CGFloat, width: CGFloat, tilt: Double) -> some View {
        Button(action: onBook) {
            MPClock(run: drops, seconds: HomeBookDrop.total) { t in
                let pose = HomeBookDrop.pose(at: t)
                HomeBook(art: art, width: width * u, ribbon: story.isHalfRead)
                    .mpZoomSource(story.bookID?.uuidString ?? "tonight", in: zoom)
                    .rotationEffect(.degrees(tilt), anchor: .bottom)
                    .scaleEffect(x: 1 - pose.stretch * 0.7, y: 1 + pose.stretch, anchor: .bottom)
                    .offset(y: pose.lift * u)
            }
        }
        .buttonStyle(MPPressStyle())
        .accessibilityHidden(true)
        .background(alignment: .bottom) { GroundShadow(width: width * 1.04 * u).offset(y: MP.S.x1) }
        .standing(at: CGPoint(x: stage.spot(x).x, y: stage.spot(x).y + 2 * u))
    }

    // MARK: Ragi

    private var ragi: some View {
        let finished = story.mood == .finished
        // Gece sevinç yok: bugün okunduysa da Ragi uyur, kitabı yanındadır.
        let mascot: Mascot = isNight ? .sleeping : finished ? .cheer : .reading
        let width: CGFloat = !finished ? 84 : isNight ? 96 : 112
        let foot = stage.spot(finished ? -37 : -92)
        return MascotTouch(mascot: mascot, width: width * u)
            .background(alignment: .bottom) { GroundShadow(width: width * 0.8 * u).offset(y: MP.S.x1) }
            .scaleEffect(arrived || reduceMotion ? 1 : 0.4, anchor: .bottom)
            .opacity(arrived ? 1 : 0)
            .id(mascot)
            .standing(at: CGPoint(x: foot.x, y: foot.y + 5 * u))
            .accessibilityHidden(true)
    }

    // MARK: Günün konuğu

    private func guestFigure(_ friend: WorldFriend) -> some View {
        let foot = stage.spot(102)
        return Button { greet(friend) } label: {
            Group {
                if isNight {
                    EndingHeroFigure(hero: .friend(friend), height: sleeperHeight(friend), mood: .asleep)
                } else {
                    // Çizimler sağa bakar; konuk kitaba ve Ragi'ye döner.
                    FriendFigure(friend: friend, height: friend.meadowHeight * u, move: guestMoves,
                                 lively: !isAway)
                        .scaleEffect(x: -1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .disabled(isNight)
        .accessibilityLabel(friend.name)
        .accessibilityHint("Kendini tanıtır")
        .accessibilityHidden(isNight)
        .mpZoomSource(HomeMeadowZoom.guest, in: zoom)
        .background(alignment: .bottom) { GroundShadow(width: 56 * u).offset(y: MP.S.x1) }
        .offset(x: arrived || reduceMotion ? 0 : 24 * u)
        .opacity(arrived ? 1 : 0)
        .standing(at: CGPoint(x: foot.x, y: foot.y + 5 * u))
    }

    /// Yatan arkadaş ağacın dibine sığar.
    private func sleeperHeight(_ friend: WorldFriend) -> CGFloat {
        let art = EndingSleeper.of(friend)
        let ratio = art.aspect * art.box.width / art.box.height
        return min(66, 78 / ratio) * u
    }

    private func greet(_ friend: WorldFriend) {
        MPHaptics.tap()
        guestMoves += 1
        talks += 1
        withAnimation(still ? MP.M.base : MP.M.Hill.jelly) { guestTalks = true }
        if speaks { MPSpeech.shared.speak(LittleCreationCopy.intro(for: friend.companionID, name: friend.name)) }
    }

    private func hush() {
        guard guestTalks else { return }
        withAnimation(MP.M.gated(MP.M.base)) { guestTalks = false }
    }

    private func bubble(_ friend: WorldFriend) -> some View {
        let head = stage.spot(102).y - (friend.meadowHeight + 6) * u
        return HomeGuestBubble(text: LittleCreationCopy.intro(for: friend.companionID, name: friend.name).text) {
            hush()
            onWriteWithGuest(friend)
        }
        .frame(width: 204 * u)
        .transition(reduceMotion ? .opacity
                    : .scale(scale: 0.1, anchor: UnitPoint(x: 0.86, y: 1)).combined(with: .opacity))
        .standing(at: CGPoint(x: stage.middle + 31 * u, y: head))
        .zIndex(2)
    }
}

/// Ana sayfadan masal yazmaya büyüyen parçaların kimliği.
enum HomeMeadowZoom {
    static let guest = "home-guest"
}

private extension WorldFriend {
    /// Çayırdaki boyu, tasarım birimi.
    var meadowHeight: CGFloat {
        switch self {
        case .kestane: 82
        case .bogurtlen: 96
        default: 92
        }
    }
}

/// Konuğun balonu: kendini tanıtan tek cümle ve birlikte yazma düğmesi.
private struct HomeGuestBubble: View {
    let text: String
    let onWrite: () -> Void

    var body: some View {
        VStack(spacing: MPSpacing.sm) {
            Text(LocalizedStringKey(text)).mpText(.supporting).fontWeight(.bold)
                .foregroundStyle(MP.C.Meadow.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            MPButton(title: "Birlikte yazalım", kind: .secondary, size: .small, action: onWrite)
        }
        .padding(MPSpacing.md)
        .frame(maxWidth: .infinity)
        .background {
            BalloonShape().fill(MP.C.World.ground).offset(y: MP.E.width)
            BalloonShape().fill(MP.C.Meadow.bubble)
        }
        .accessibilityElement(children: .contain)
    }

    /// Kuyruk sağ altta, konuğa doğru.
    private struct BalloonShape: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path(roundedRect: rect, cornerRadius: MP.R.button, style: .continuous)
            let x = rect.minX + rect.width * 0.84
            var tail = Path()
            tail.move(to: CGPoint(x: x - MP.S.x4, y: rect.maxY - 2))
            tail.addLine(to: CGPoint(x: x + MP.S.x1, y: rect.maxY + MP.S.x4))
            tail.addLine(to: CGPoint(x: x + MP.S.x2, y: rect.maxY - 2))
            tail.closeSubpath()
            path = path.union(tail)
            return path
        }
    }
}

// MARK: - Kitap

/// Kalın kitap: arka kapak, sayfalar, boyalı kapak ve sırtı. Hep dik durur.
struct HomeBook: View {
    let art: MPBookCover.Art
    let width: CGFloat
    /// Yarım kitabın kırmızı ayracı.
    var ribbon = false

    static func height(width: CGFloat) -> CGFloat { width * MPBookCover.aspect }

    var body: some View {
        let height = Self.height(width: width)
        let depth = width * 0.075
        let round = min(MPRadius.md, width * 0.08)
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: round, style: .continuous).fill(MP.C.Meadow.bookBack)
                .offset(x: depth, y: depth * 0.35)
            RoundedRectangle(cornerRadius: round * 0.8, style: .continuous).fill(MP.C.Meadow.bookPages)
                .frame(height: height - 4)
                .offset(x: depth * 0.75, y: depth * 0.2 + 2)
            if ribbon {
                HomeRibbon().fill(MP.C.Meadow.ribbon)
                    .frame(width: width * 0.11, height: width * 0.34)
                    .offset(x: width * 0.7, y: height - width * 0.14)
            }
            cover
                .frame(width: width, height: height)
                .overlay(alignment: .leading) {
                    HStack(spacing: 0) {
                        Rectangle().fill(MP.C.Meadow.spine).frame(width: width * 0.045)
                        Rectangle().fill(MP.C.Meadow.spineShine).frame(width: width * 0.018)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: round, style: .continuous))
        }
        .frame(width: width, height: height)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var cover: some View {
        switch art {
        case let .image(name, focus):
            ClassicCoverImage(asset: name, focus: focus, seed: name)
        case let .title(title, tone, _, _, companionID, world):
            TitleCoverFace(title: title, tone: tone, companionID: companionID, world: world)
        }
    }
}

private struct HomeRibbon: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.addLines([CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY),
                    CGPoint(x: r.midX, y: r.maxY - r.width * 0.7), CGPoint(x: r.minX, y: r.maxY)])
        p.closeSubpath()
        return p
    }
}

/// Uyku masalı zamanı: ay yamalı yorganın altında (`ModeScene`'in ay ve yorgan katmanları).
private struct SleepingMoon: View {
    let width: CGFloat
    let taps: Int
    @State private var out = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Tepenin çizgisi, resmin yukarıdan aşağıya oranı.
    private static let cut: CGFloat = 0.86

    var body: some View {
        let height = width * ModeScene.ratio
        ZStack {
            Image(decorative: "\(StoryMode.bedtime.sceneAsset)-hero").resizable()
                .scaleEffect(out ? 1.03 : 1, anchor: UnitPoint(x: 0.5, y: 0.7))
            Image(decorative: "\(StoryMode.bedtime.sceneAsset)-front").resizable()
                .mask {
                    Circle().frame(width: width * 0.96, height: width * 0.96)
                        .position(x: width / 2, y: height * Self.cut + width * 0.12)
                }
        }
        .frame(width: width, height: height)
        .frame(height: height * Self.cut, alignment: .top)
        .rotationEffect(.degrees(taps.isMultiple(of: 2) ? 0 : -2), anchor: .bottom)
        .animation(MP.M.gated(MP.M.jelly), value: taps)
        .onAppear { if !reduceMotion { withAnimation(MP.M.idle) { out = true } } }
        .accessibilityHidden(true)
    }
}

// MARK: - Gök ve ağaç

/// Günün saati: güneş ya da ay, bulutlar ya da yıldızlar, Buluşma Ağacı.
private struct HomeAir: View {
    let phase: HomeScenePhase
    let stage: RoomStage
    /// Ağaç, güneş ve bulutlar için yer var (en büyük yazıda yok).
    let isOpen: Bool
    let showsMoon: Bool
    let still: Bool

    private typealias M = MP.C.Meadow

    var body: some View {
        TimelineView(.animation(minimumInterval: MP.M.RagiBeat.frame, paused: still)) { timeline in
            let t = still ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, _ in
                let u = stage.unit
                if phase == .gece {
                    stars(context, t)
                    if showsMoon, isOpen {
                        let p = point(96, 152)
                        context.dot(p.x, p.y, 38 * u, M.inkNight.opacity(0.07))
                        RoomArt.moon(context.placed(p.x, p.y, turn: -0.2, scaleX: 0.55 * u))
                    }
                } else if isOpen {
                    sun(context)
                    for (i, c) in [(34.0, 176.0, 0.62), (160, 128, 0.74), (262, 160, 0.5)].enumerated() {
                        let p = point(c.0 + 6 * sin(t * (0.33 + 0.06 * Double(i)) + Double(i)), c.1)
                        RoomArt.cloud(context.placed(p.x, p.y, scaleX: c.2 * u), color: M.cloud)
                    }
                }
                if isOpen {
                    let foot = stage.spot(85)
                    tree(context.placed(foot.x, foot.y + 4 * u, scaleX: 1.02 * u), t)
                }
            }
        }
        // Ağacın kökü tepenin arkasına iner.
        .frame(width: stage.width, height: stage.crest + stage.drop(0))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Tasarımdaki nokta: 282'lik genişlik, tepe 312'de.
    private func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: stage.middle + CGFloat(x - 141) * stage.unit, y: stage.crest + CGFloat(y - 312) * stage.unit)
    }

    private func sun(_ c: GraphicsContext) {
        let u = stage.unit
        let (p, r): (CGPoint, CGFloat) = switch phase {
        case .sabah: (point(42, 236), 24)
        case .aksam: (point(143, 226), 60)
        default: (point(96, 146), 24)
        }
        c.dot(p.x, p.y, r * (phase == .aksam ? 1.5 : 1.75) * u, M.halo)
        c.dot(p.x, p.y, r * (phase == .aksam ? 1.25 : 1.36) * u, M.halo)
        c.dot(p.x, p.y, r * u, phase == .aksam ? M.sunEvening : M.sun)
    }

    private func stars(_ c: GraphicsContext, _ t: Double) {
        for i in 0..<22 {
            let p = point(Double((i * 67 + 18) % 282), Double(104 + (i * 83) % 190))
            let r = (2.2 + Double(i % 4) * 1.4) * (1 + 0.25 * sin(t * 1.6 + Double(i) * 2))
            c.star(p.x, p.y, CGFloat(r) * stage.unit, i % 4 == 0 ? M.star : M.inkNight)
        }
    }

    /// Buluşma Ağacı; dibi (0, 0). Gece kovuğunda ışık yanar.
    private func tree(_ c: GraphicsContext, _ t: Double) {
        let night = phase == .gece
        let trunk = night ? M.trunkNight : M.trunk
        let leaves = night ? M.leavesNight : phase == .aksam ? M.leavesEvening : M.leaves
        var branches = Path()
        branches.move(to: CGPoint(x: -8, y: -78))
        branches.addQuadCurve(to: CGPoint(x: -46, y: -110), control: CGPoint(x: -20, y: -100))
        branches.move(to: CGPoint(x: 8, y: -80))
        branches.addQuadCurve(to: CGPoint(x: 40, y: -114), control: CGPoint(x: 18, y: -104))
        c.stroke(branches, with: .color(trunk), style: StrokeStyle(lineWidth: 15, lineCap: .round))
        var body = Path()
        body.move(to: CGPoint(x: -40, y: 8))
        body.addQuadCurve(to: CGPoint(x: -22, y: -52), control: CGPoint(x: -22, y: -6))
        body.addLine(to: CGPoint(x: -17, y: -104))
        body.addLine(to: CGPoint(x: 17, y: -104))
        body.addLine(to: CGPoint(x: 22, y: -52))
        body.addQuadCurve(to: CGPoint(x: 42, y: 8), control: CGPoint(x: 22, y: -6))
        body.closeSubpath()
        c.fill(body, with: .color(trunk))

        let crown = c.placed(0, -100, turn: 0.012 * sin(t * 0.9))
        let blobs: [(Int, CGFloat, CGFloat, CGFloat)] = [
            (0, -46, -10, 34), (0, 44, -12, 34), (1, -24, -34, 38), (1, 26, -36, 38), (0, 0, -14, 34),
            (2, 0, -58, 36), (2, -52, -26, 18), (2, 50, -34, 17)
        ]
        for (i, x, y, r) in blobs { crown.dot(x, y, r, leaves[i]) }
        for (x, y, r) in [(-34.0, -50.0, 8.0), (10, -72, 9), (38, -46, 7), (-12, -28, 6)] { crown.dot(x, y, r, M.shine) }

        c.oval(0, -46, 11.5, 16, night ? M.lamp : M.hollow)
        guard night else { return }
        c.dot(0, -46, 40, M.lamp.opacity(0.16 + 0.03 * sin(t * 3)))
        c.dot(0, -46, 27, M.lamp.opacity(0.16))
        c.box(-6, -44, 4, 12, 1, M.books[0])
        c.box(-1.5, -46, 4, 14, 1, M.books[1])
        c.box(3, -43, 4, 11, 1, M.books[2])
    }
}
