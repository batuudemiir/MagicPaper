import SwiftUI
import StoryEngine

/// 21 · Masal yazılıyor ve masal hazır, tepe dünyasında (karar: 23 Aralık 2026,
/// Batuhan; `docs/HAREKET_SETI.md`).
///
/// Çevrimdışı motor masalı milisaniyede kurar. Ekran bu işi saklamaz, özenle
/// gösterir. Kitap ortaya gelir; masal gerçekten kurulunca masaldaki arkadaş
/// içine atlar, tepeden kopan harfler sayfalara toplanır, alttaki satır yapılan
/// işi söyler (`StoryPreparationScript`). Sonra kitap titrer, sıçrar, tepeye
/// çarpar ve açılır; arkadaş içinden fırlar, açık sayfa büyür ve masalın ilk
/// sayfası olur (`StoryReadyMotion`).
///
/// Dokunulacak hiçbir şey yok (17 Aralık 2026, Batuhan): masal kendiliğinden
/// açılır. Uyku masalında her şey yavaş ve sessizdir; harflerin yerine yıldız
/// gelir, kâğıt saçılmaz. Hareketi Azalt'ta kareler durur, aralarında solma var.
/// Ragi bu sahnede yok: beşliyle aynı kareye girmez.
struct StoryPreparationView: View {

    let childName: String
    let modeTitle: String?
    /// Kurulan masal; `nil` iken arkadaş tepede bekler.
    let story: Story?
    /// Masal kurulunca akışın topladığı gerçekler.
    var facts: PreparationFacts? = nil
    /// Açık sayfa ekranı doldurunca kendiliğinden çağrılır: masal açılır.
    let onRead: () -> Void
    /// 10 · İlk masal: "Elif'in ilk masalı yazılıyor".
    var title: String = "Masal yazılıyor"
    /// Seçilen yol arkadaşı; masal kurulana kadar tepede o bekler.
    var companionID: String? = nil
    /// Masal oluşturma dünyasından gelindiyse sahnenin son hâli.
    var opening: CreationOpening? = nil

    private enum Act { case arriving, writing, ready }

    @State private var act: Act = .arriving
    @State private var index = 0
    @State private var hillTop: CGFloat?
    @State private var hillSteps = 3.0
    @State private var start = Date()
    @State private var storyAt: Date?
    @State private var readyAt: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.dynamicTypeSize) private var typeSize
    @ObservedObject private var settings = MPSettingsStore.shared

    // MARK: - Masalın gerçekleri

    /// Sürpriz'de kimin geldiği masal hazır olana kadar yazılmaz.
    private var shownFacts: PreparationFacts? {
        guard var facts else { return nil }
        facts.hidesCompanion = opening?.isSurprise == true
        return facts
    }

    private var steps: [StoryPreparationScript.Step] {
        shownFacts.map(StoryPreparationScript.steps(for:)) ?? []
    }

    private var beat: StoryPreparationScript.Beat {
        steps.indices.contains(index) ? steps[index].beat : .openBook
    }

    /// Masal var ve sıra bitti. Gerçekleri olmayan bir masal (olmaması gerekir) beklemez.
    private var isDone: Bool { story != nil && (facts == nil || beat == .bind) }

    private var mode: StoryMode? { facts?.mode ?? opening?.mode }

    private var isNight: Bool {
        mode == .bedtime || (facts?.isBedtime ?? MPBedtime.isBedtime(settings: settings))
    }

    /// Masal kurulunca kitaba giren: masalda gerçekten olan arkadaş.
    private var storyActor: WorldActor? {
        switch opening?.actor {
        case .family, .medal: return opening?.actor
        default: break
        }
        return WorldFriend(companionID: story?.origin?.companionID).map(WorldActor.friend)
    }

    private var writingActor: WorldActor? {
        if opening?.isSurprise == true { return .surprise }
        if story != nil { return storyActor }
        return opening?.actor ?? WorldFriend(companionID: companionID).map(WorldActor.friend)
    }

    // MARK: - Renk ve yer

    private var sky: Color {
        switch act {
        case .arriving:
            return opening?.mode?.worldSky ?? writingActor?.color ?? MP.C.introPurple
        case .writing:
            if isNight { return MP.C.introNight }
            switch mode {
            case .learning: return MP.C.Creation.learningWriting
            case .adventure: return MP.C.Creation.adventureWriting
            default: return MP.C.introPurple
            }
        case .ready:
            if isNight { return MP.C.introNight }
            switch mode {
            case .learning: return MP.C.Creation.learningSky
            case .adventure: return MP.C.Creation.adventureReady
            default: return MP.C.World.lilac
            }
        }
    }

    private var hill: Color {
        guard act != .arriving else { return MP.C.World.hillPaper }
        if isNight { return MP.C.World.hillNight }
        guard act == .writing else { return MP.C.World.hillPaper }
        switch mode {
        case .learning: return MP.C.Creation.learningWritingHill
        case .adventure: return MP.C.Creation.adventureWritingHill
        default: return MP.C.World.hillNight
        }
    }

    /// Okuyucunun kâğıdı.
    private var paper: Color { settings.readingTheme(chosen: settings.readTheme).background }

    private var isLarge: Bool { typeSize.isAccessibilitySize }
    /// Sahnenin devraldığı tepe: kendi akışımızda konu adımınınki, ilk açılışta soruların tepesi.
    private var firstTop: CGFloat { opening == nil ? 0.622 : CreationStage.topic.hillTop(large: isLarge) }
    private var writingTop: CGFloat { isLarge ? 0.7 : 0.777 }
    /// Kitabın havada durduğu yükseklik.
    private func float(_ size: CGSize) -> CGFloat { writingTop * 0.743 * size.height }
    private var readyTop: CGFloat { isLarge ? 0.56 : 0.674 }

    private var moves: Bool { !reduceMotion && !holdsStill }

    var body: some View {
        GeometryReader { geo in
            let safe = geo.safeAreaInsets
            let size = CGSize(width: geo.size.width, height: geo.size.height + safe.top + safe.bottom)
            ZStack(alignment: .topLeading) {
                if !pageFills {
                    SpreadingSky(color: sky, origin: UnitPoint(x: 0.5, y: act == .ready ? 0.66 : 0.5))
                    StoryStage(
                        top: (hillTop ?? firstTop) * size.height, turn: hillSteps * HillGeometry.step,
                        size: size, firstTop: firstTop * size.height, float: float(size), large: isLarge,
                        writingActor: writingActor, storyActor: storyActor,
                        mode: mode, sticker: opening?.sticker, label: SeriesCopy.genitive(childName),
                        fromCreation: opening != nil, night: isNight, hill: hill,
                        page: paper,
                        start: start, storyAt: storyAt, readyAt: readyAt, hold: pageHold, moves: moves)
                    if act == .ready { readyWords(size: size, safe: safe) } else { writingWords(size: size, safe: safe) }
                } else {
                    // Boydan taşar: güvenli alan bir an sıfır gelse de kenar açık kalmaz.
                    paper.scaleEffect(y: 1.4)
                }
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .offset(y: -safe.top)
        }
        // Uygulamaya dönülünce güvenli alan bir an sıfır gelir ve sahne ekranı
        // tam örtmez; kenarda sahnenin kendi rengi görünür, beyaz değil.
        .background((pageCovers || pageFills ? paper : sky).ignoresSafeArea())
        .onAppear {
            start = Date()
            AccessibilityNotification.Announcement(title).post()
            withAnimation(moves ? MP.M.Hill.roll : MP.M.base) {
                act = .writing
                hillTop = writingTop
                hillSteps = 4
            }
            if !isNight { MPSound.play(.lamp) }
        }
        .task(id: story?.id) { if let story { ReaderStory.warmUp(story) } }
        .task(id: facts) { await play() }
        .task(id: isDone) { if isDone { await finish() } }
    }

    // MARK: - Sözler

    private func writingWords(size: CGSize, safe: EdgeInsets) -> some View {
        VStack(spacing: MP.S.x4) {
            JellyProgressBar(progress: progress, tint: MP.C.introStar, track: MP.C.World.shine)
                .padding(.horizontal, MP.S.x4)
                .frame(maxWidth: PageWidth.bar)
                .accessibilityHidden(true)
            // Başlığı markanın kalemi yazar (18 Aralık 2026, Batuhan).
            MPPenWrittenText(
                text: Text(LocalizedStringKey(title))
                    .font(title.count > 18 ? MP.F.displayXL() : MP.F.introDisplay(true))
                    .foregroundColor(MP.C.introPaper),
                duration: 0.8, delay: 0.5, tipSize: MP.S.x5)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(isLarge ? 0.5 : 0.7)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .frame(maxHeight: isLarge ? titleRoom(size: size, safe: safe) : nil, alignment: .top)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            VStack(spacing: MP.S.x1) {
                line(facts == nil ? nil : steps.first { $0.beat == .cast }?.line, shown: index > 0)
                line(StoryPreparationScript.workLine(in: steps, at: index), shown: true)
            }
            .frame(minHeight: MP.S.x10, alignment: .top)
        }
        .padding(.horizontal, MP.S.screenGutter)
        .padding(.top, safe.top + MP.S.x3)
        .padding(.bottom, safe.bottom + MP.S.x5)
        .frame(width: size.width, height: size.height)
        .animation(MP.M.gated(MP.M.base), value: index)
        .transition(.opacity)
    }

    /// En büyük yazı boylarında başlık, ilerleme çubuğu ile kitabın üstü arasına sığar.
    private func titleRoom(size: CGSize, safe: EdgeInsets) -> CGFloat {
        let book = GrowingBook<EmptyView>.height(width: StoryStage.bigBook(size: size, large: true))
        return max(MP.S.x10, float(size) - book - safe.top - MP.S.x3 - MP.S.x6 - MP.S.x4 - MP.S.x2)
    }

    @ViewBuilder private func line(_ text: String?, shown: Bool) -> some View {
        if let text, shown {
            Text(LocalizedStringKey(text))
                .font(MP.F.bodyLG(.bold))
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .foregroundStyle(MP.C.introPaper)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .id(text)
                .transition(.opacity)
                .accessibilityAddTraits(.updatesFrequently)
        }
    }

    private var progress: Double {
        guard steps.count > 1 else { return 0 }
        return Double(index + 1) / Double(steps.count - 1)
    }

    private func readyWords(size: CGSize, safe: EdgeInsets) -> some View {
        let ink = isNight ? MP.C.introPaper : MP.C.introInk
        return VStack(spacing: MP.S.x1) {
            WorldTitle(text: StoryPreparationScript.readyTitle(shownFacts), color: ink, style: .cover,
                       delay: moves ? MP.M.StoryReadyBeat.title : 0)
            if let bound = steps.last?.line {
                Text(LocalizedStringKey(bound))
                    .mpText(.body)
                    .foregroundStyle(ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            }
        }
        .padding(.horizontal, MP.S.screenGutter)
        .padding(.top, readyTop * size.height + MP.S.x8)
        .frame(width: size.width, height: size.height, alignment: .top)
        .opacity(pageCovers ? 0 : 1)
        .animation(MP.M.gated(MP.M.base), value: pageCovers)
        .transition(.opacity)
    }

    // MARK: - Oynatma

    /// VoiceOver "Masal hazır"ı okuyabilsin diye sayfa biraz geç büyür (sn).
    private var pageHold: Double { voiceOver ? 2 : 0 }
    @State private var pageCovers = false
    /// Sayfa ekranı doldurdu. Okuyucu solarak gelirken altından eski sahne
    /// görünmesin diye geriye yalnızca kâğıt kalır.
    @State private var pageFills = false

    /// Adımlar sırayla, her biri kendi süresince. Atlanmaz.
    private func play() async {
        guard facts != nil else { return }
        // Kitap yerine gelmeden arkadaş atlamaz.
        let leap = max(Date(), start.addingTimeInterval(MP.M.WritingBeat.book))
        storyAt = leap
        let steps = self.steps
        for i in steps.indices {
            if Task.isCancelled { return }
            index = i
            let hold = steps[i].hold
            if hold > 0 { try? await Task.sleep(for: .seconds(hold)) }
        }
    }

    /// Masal hazır: kitap açılır, sayfa büyür, masal başlar.
    private func finish() async {
        readyAt = Date()
        withAnimation(moves ? MP.M.Hill.roll : MP.M.base) {
            act = .ready
            hillTop = readyTop
        }
        let total = StoryReadyMotion.seconds(calm: isNight)
        let hit = moves ? MP.M.StoryReadyBeat.hit : 0
        do {
            try await Task.sleep(for: .seconds(hit))
            if !isNight {
                MPHaptics.success()
                MPSound.play(.ready)
            }
            AccessibilityNotification.Announcement(StoryPreparationScript.readyTitle(shownFacts)).post()
            try await Task.sleep(for: .seconds(MP.M.StoryReadyBeat.page + pageHold - hit))
            pageCovers = moves
            try await Task.sleep(for: .seconds(total - MP.M.StoryReadyBeat.page))
            if moves {
                pageFills = true
                // Kâğıt bir kare çizilsin, sonra okuyucu gelsin.
                try await Task.sleep(for: .milliseconds(50))
            }
        } catch { return }
        onRead()
    }
}

/// Sahnenin zamana bağlı parçaları: tepe, kitap, arkadaş, harfler, açılan
/// sayfa. Değerler saf fonksiyonlardan (`WritingMotion`, `StoryReadyMotion`);
/// burada yalnızca yerlerine çizilirler.
private struct StoryStage: View, Animatable {
    var top: CGFloat
    var turn: Double
    let size: CGSize
    /// Sahnenin devraldığı tepe ve kitabın havada durduğu yükseklik.
    let firstTop: CGFloat
    let float: CGFloat
    /// En büyük yazı boylarında kitap küçülür, başlığa yer kalır.
    let large: Bool
    let writingActor: WorldActor?
    let storyActor: WorldActor?
    let mode: StoryMode?
    let sticker: String?
    let label: String
    /// Kitap ve arkadaş zaten sahnedeydi.
    let fromCreation: Bool
    let night: Bool
    let hill: Color
    /// Okuyucunun kâğıdı.
    let page: Color
    let start: Date
    let storyAt: Date?
    let readyAt: Date?
    let hold: Double
    let moves: Bool

    var animatableData: AnimatablePair<CGFloat, Double> {
        get { AnimatablePair(top, turn) }
        set { top = newValue.first; turn = newValue.second }
    }

    private var geometry: HillGeometry { HillGeometry(size: size) }
    /// Prototipin birimi: 282 genişlik.
    private var unit: CGFloat { PageWidth.worldUnit(size) }
    private var smallBook: CGFloat { min(size.width * 0.234, size.height * 0.11) }
    private var bigBook: CGFloat { Self.bigBook(size: size, large: large) }
    static func bigBook(size: CGSize, large: Bool) -> CGFloat {
        min(size.width * 0.475, size.height * 0.22) * (large ? 0.66 : 1)
    }
    private var middle: CGFloat { size.width / 2 }

    /// Harfler kitap yerine oturunca kopmaya başlar.
    private static let lettersFrom = 1.2

    private struct Moment {
        /// Ekranın saati, sn.
        var t = 0.0
        var book = 1.0
        var leap = WritingLeap()
        var letters: [WritingLetter] = []
        var ready = StoryReadyFrame()
        var isReady = false
    }

    private func moment(_ now: Date) -> Moment {
        var m = Moment()
        guard moves else {
            m.t = 60
            m.leap = WritingMotion.leap(at: storyAt == nil ? nil : 60, calm: night)
            m.isReady = readyAt != nil
            if m.isReady { m.ready = StoryReadyMotion.frame(at: MP.M.StoryReadyBeat.page, calm: night); m.ready.paper = false }
            return m
        }
        m.t = max(0, now.timeIntervalSince(start))
        m.book = WritingMotion.book(at: m.t)
        m.leap = WritingMotion.leap(at: storyAt.map { now.timeIntervalSince($0) }, calm: night)
        m.letters = WritingMotion.letters(at: m.t - Self.lettersFrom, calm: night,
                                          until: readyAt.map { $0.timeIntervalSince(start) - Self.lettersFrom })
        if let readyAt {
            let q = now.timeIntervalSince(readyAt), page = MP.M.StoryReadyBeat.page
            m.isReady = true
            m.ready = StoryReadyMotion.frame(at: q < page ? q : max(page, q - hold), calm: night)
        }
        return m
    }

    var body: some View {
        TimelineView(.animation(paused: !moves)) { timeline in
            scene(moment(timeline.date))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func scene(_ m: Moment) -> some View {
        ZStack(alignment: .topLeading) {
            if night { moon(m) }
            if m.isReady, !night { rays(m) }
            HillWorld(top: top, turn: turn + max(0, m.t - 0.7) * (night ? 0.05 : 0.1) * (moves ? 1 : 0),
                      sky: .clear, hill: hill, night: night || readyAt == nil, lively: moves)
            if !m.isReady { halo(m) }
            letters(m)
            if m.isReady, let storyActor, m.ready.friend > 0 { sprung(storyActor, m) }
            book(m)
            if m.leap.outside, let writingActor { waiting(writingActor, m) }
            if m.ready.paper {
                PaperBurst(kind: PaperKind(mode: mode)).position(x: middle, y: top - size.height * 0.12)
            }
            if m.ready.page > 0 { growingPage(CGFloat(m.ready.page)) }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    // MARK: - Gök

    private func moon(_ m: Moment) -> some View {
        let u = fromCreation ? CGFloat(m.book) : 1
        let from = CGPoint(x: size.width * 0.518, y: geometry.rimY(x: size.width * 0.518, top: firstTop) - size.height * 0.136)
        return WorldMoon(size: size.height * (0.128 - 0.03 * u))
            .position(x: from.x + (size.width * 0.86 - from.x) * u, y: from.y + (size.height * 0.29 - from.y) * u)
    }

    private func rays(_ m: Moment) -> some View {
        WorldRays()
            .fill(MP.C.Creation.ray)
            .frame(width: size.width * 2.3, height: size.width * 2.3)
            .rotationEffect(.radians(m.t * 0.22))
            .scaleEffect(max(0.001, m.ready.friend))
            .position(x: middle, y: top - size.height * 0.15)
    }

    /// Yazan kitabın arkasındaki ışık halkaları.
    private func halo(_ m: Moment) -> some View {
        let shown = m.leap.outside ? 0 : max(0, m.leap.inCover)
        return ZStack {
            Circle().fill(MP.C.Creation.halo).frame(width: 244 * unit, height: 244 * unit)
            Circle().fill(MP.C.Creation.halo).frame(width: 192 * unit, height: 192 * unit)
        }
        .scaleEffect(max(0.001, shown * (1 + 0.02 * sin(m.t * 3))))
        .position(x: middle, y: float - bigBook * 0.66)
    }

    private func letters(_ m: Moment) -> some View {
        Canvas { context, _ in
            for letter in m.letters {
                let i = letter.index, life = letter.life
                let seed = abs(sin(Double(i + 3) * 12.9898) * 43758.5453)
                let x0 = size.width * CGFloat(0.106 + 0.787 * (seed - seed.rounded(.down)))
                let ground = geometry.rimY(x: x0, top: top)
                let e = CGFloat(MPCurve.easeInOut(MPCurve.part(life, from: 0.3, to: 1)))
                let arc = 4 * e * (1 - e), side: CGFloat = i.isMultiple(of: 2) ? -1 : 1
                let rise = 20 * unit * CGFloat(MPCurve.easeOut(min(1, life / 0.25)))
                var c = context
                c.translateBy(x: x0 + (middle - x0) * e + side * 46 * unit * arc,
                              y: (ground - rise) + (float - bigBook * 0.7 - ground + rise) * e - 30 * unit * arc)
                let grown = CGFloat(life < 0.3 ? MPCurve.jelly(life * 0.95) : 1) * (1 - 0.65 * e)
                c.scaleBy(x: max(0.01, grown), y: max(0.01, grown))
                if night || i % 4 == 3 {
                    let r = 9 * unit
                    c.rotate(by: .radians(life * (night ? 1 : 5)))
                    c.fill(IntroSparkle().path(in: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)),
                           with: .color(i.isMultiple(of: 2) ? MP.C.introPaper : MP.C.introStar))
                } else {
                    c.rotate(by: .radians(Double(e) * 4 * Double(side)))
                    let glyph = Self.alphabet[(i * 11) % Self.alphabet.count]
                    c.draw(Text(verbatim: String(glyph)).font(MP.F.displayHeavy(28 * unit))
                        .foregroundColor(MP.C.Creation.letters[i % MP.C.Creation.letters.count]), at: .zero)
                }
            }
        }
    }

    private static let alphabet = Array("abcçdefgğhıiklmnoöprsştuüvyz")

    // MARK: - Kitap

    @ViewBuilder private func book(_ m: Moment) -> some View {
        let u = CGFloat(m.book), f = m.ready
        let from = fromCreation
            ? CGPoint(x: size.width * 0.752, y: geometry.rimY(x: size.width * 0.752, top: firstTop) + MP.S.x1)
            : CGPoint(x: middle, y: 0)
        let bob = moves && !m.isReady ? 3 * unit * CGFloat(sin(m.t * (night ? 1.2 : 2))) * u : 0
        let x = from.x + (middle - from.x) * u
        let written = from.y + (float - from.y) * u - 60 * unit * 4 * u * (1 - u) + bob
        let y = written + (top + MP.S.x1 - written) * CGFloat(f.drop) - 90 * unit * CGFloat(f.air)
        // Arkadaşı olmayan masalda (beşlinin dışındaki masallar) kitap kapalı kalır.
        let open = storyActor == nil ? 0 : CGFloat(f.open)
        let width = smallBook + (bigBook - smallBook) * u

        if open > 0 {
            OpenBookArt(color: (storyActor ?? .surprise).color)
                .frame(width: 236 * unit, height: 70 * unit)
                .scaleEffect(x: open, y: 1, anchor: .bottom)
                .position(x: middle, y: top - 22 * unit)
        }
        if open < 1 {
            CreationBook(label: label, actor: writingActor, mode: mode, sticker: sticker,
                         width: width, thickness: 0.4 + 1.1 * CGFloat(min(1, m.t / 6)),
                         inside: m.leap.outside ? 0 : CGFloat(m.leap.inCover))
                .scaleEffect(x: CGFloat(f.scaleX) * (1 - 0.98 * open), y: CGFloat(f.scaleY), anchor: .bottom)
                .rotationEffect(.radians(f.shake + 0.05 * Double(1 - u) * (fromCreation ? 1 : 0)), anchor: .bottom)
                .standing(at: CGPoint(x: x, y: y))
        }
    }

    // MARK: - Arkadaş

    /// Masal kurulana kadar tepede bekler, sonra kitaba atlar.
    private func waiting(_ actor: WorldActor, _ m: Moment) -> some View {
        let leap = m.leap, p = CGFloat(leap.path)
        let x0 = size.width * 0.284
        let ground = geometry.rimY(x: x0, top: top) + MP.S.x1
        let goal = float - bigBook * 0.25
        let scale = 0.66 * (1 - 0.45 * p)
        return WorldActorFigure(actor: actor, height: actor.stature * size.height,
                                sleepy: night ? 1 - p : 0, lively: moves)
            .scaleEffect(x: scale * CGFloat(leap.scaleX), y: scale * CGFloat(leap.scaleY), anchor: .bottom)
            .rotationEffect(.radians(night ? 0 : Double(p * p) * 0.7))
            .standing(at: CGPoint(x: x0 + (middle - x0) * p,
                                  y: ground + (goal - ground) * p - size.height * 0.2 * CGFloat(leap.lift)))
            .transition(.opacity)
    }

    /// Açılan sayfaların arasından çıkar; ayağı kitabın içinde kalır.
    private func sprung(_ actor: WorldActor, _ m: Moment) -> some View {
        let f = m.ready, out = CGFloat(f.friend)
        let scale = night ? 0.7 + 0.14 * out : 0.45 + 0.5 * out
        return WorldActorFigure(actor: actor, height: actor.stature * size.height, sleepy: night ? 1 : 0, lively: moves)
            .scaleEffect(x: scale * CGFloat(f.friendScaleX), y: scale * CGFloat(f.friendScaleY), anchor: .bottom)
            .standing(at: CGPoint(x: middle, y: top - 14 * unit + 60 * unit * (1 - out)
                                  - size.height * 0.2 * CGFloat(f.friendLift)))
            .mask(alignment: .top) {
                // Yükselirken tepenin altından görünmez.
                Rectangle().frame(height: max(0, top + MP.S.x1))
            }
    }

    /// Açık sayfa büyür, okuyucunun kâğıdı olur.
    private func growingPage(_ u: CGFloat) -> some View {
        let width = size.width * (0.73 + 0.3 * u), height = size.height * (0.06 + 0.96 * u)
        let y = (top - 20 * unit) * (1 - u) + size.height / 2 * u
        return RoundedRectangle(cornerRadius: MP.R.sm * (1 - u), style: .continuous)
            .fill(page)
            .frame(width: width, height: height)
            .position(x: middle, y: y)
            .opacity(min(1, Double(u) * 8))
    }
}

/// Açık kitap: iki yaprak ve soluk satırları. Alt kenarı tepededir. Masal sonunda da açık.
struct OpenBookArt: View {
    let color: Color
    /// Kapanırken yanların kalkması; 0 yatık.
    var lift: CGFloat = 0

    var body: some View {
        Canvas { context, size in
            var c = context
            let s = size.width / 236
            c.translateBy(x: size.width / 2, y: size.height - 18 * s)
            c.scaleBy(x: s, y: s)
            let up = lift * 70
            var shell = Path()
            shell.move(to: CGPoint(x: -112, y: -20 - up))
            shell.addQuadCurve(to: CGPoint(x: 0, y: 2), control: CGPoint(x: -60, y: 8))
            shell.addQuadCurve(to: CGPoint(x: 112, y: -20 - up), control: CGPoint(x: 60, y: 8))
            shell.addLine(to: CGPoint(x: 108, y: -2 - up))
            shell.addQuadCurve(to: CGPoint(x: 0, y: 10), control: CGPoint(x: 60, y: 18))
            shell.addQuadCurve(to: CGPoint(x: -108, y: -2 - up), control: CGPoint(x: -60, y: 18))
            shell.closeSubpath()
            c.fill(shell, with: .color(color))
            c.fill(shell, with: .color(MP.C.World.ground))
            for side in [-1.0, 1.0] {
                var leaf = Path()
                leaf.move(to: CGPoint(x: 0, y: 2))
                leaf.addQuadCurve(to: CGPoint(x: side * 106, y: -18 - up), control: CGPoint(x: side * 52, y: 8))
                leaf.addLine(to: CGPoint(x: side * 92, y: -46 - up))
                leaf.addQuadCurve(to: CGPoint(x: 0, y: -28), control: CGPoint(x: side * 46, y: -26))
                leaf.closeSubpath()
                c.fill(leaf, with: .color(MP.C.introPaper))
                for j in 0..<3 {
                    let k = Double(j)
                    var line = Path()
                    line.move(to: CGPoint(x: side * 16, y: -20 + k * 7.5))
                    line.addQuadCurve(to: CGPoint(x: side * (84 + k * 4), y: -34 + k * 8 - up),
                                      control: CGPoint(x: side * 50, y: -19 + k * 7.8))
                    c.stroke(line, with: .color(MP.C.Creation.pageLine), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
                }
            }
        }
    }
}

#Preview("21 · Masal yazılıyor") {
    StoryPreparationView(
        childName: "Ela", modeTitle: "Macera", story: nil,
        facts: PreparationFacts(childName: "Ela", companion: .init(name: "Tarçın", kind: "tilki"),
                                familyName: "Mia", mode: .adventure, hasNewWord: false,
                                firstSentence: "Ela, ağaçların arasında parlayan küçük bir yol gördü.",
                                pageCount: 8, storyOrdinal: 1, isFirstRun: false, isBedtime: false),
        onRead: {}, companionID: WorldFriend.tarcin.companionID)
}

#Preview("21 · Uyku masalı") {
    StoryPreparationView(
        childName: "Ela", modeTitle: "Uyku öncesi", story: nil,
        facts: PreparationFacts(childName: "Ela", companion: .init(name: "Kestane", kind: "kirpi"),
                                familyName: nil, mode: .bedtime, hasNewWord: false,
                                firstSentence: "Ela, ay ışığının pencereden süzüldüğünü gördü.",
                                pageCount: 8, storyOrdinal: 4, isFirstRun: false, isBedtime: true),
        onRead: {}, companionID: WorldFriend.kestane.companionID)
}
