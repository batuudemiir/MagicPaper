import SwiftUI

/// 21 · Masal yazılıyor (`Uretim`) ve bitmiş durumu (`state-Uretim-bitti`).
///
/// Çevrimdışı motor masalı milisaniyede kurar. Ekran bu işi saklamaz, özenle
/// gösterir: kimlerin masala girdiği, yaşa ve moda göre ne yapıldığı, masalın
/// gerçek ilk cümlesi, Ragi'nin son okuması. Sıra, metin ve süre
/// `StoryPreparationScript`'ten; bu görünüm yalnızca oynatır.
///
/// Yeni yüz (16 Aralık 2026, Batuhan): ilk açılışın dili. Masalın moduna göre
/// doygun tek renk zemin (`PreparationPalette`), dev başlık, beyaz çıkartmalar
/// her adımda eğik yaylanarak gelir, büyük Ragi sağ alttan taşar ve adımda
/// zıplar. Atlama yok (Batuhan: "o saniyeyi bekleyecek, en sonunda kitap hazır
/// olacak"). Ekranda dokunulacak hiçbir şey yok (17 Aralık 2026, Batuhan: X,
/// "Masalı oku" ve "Sonra oku" kalktı): ritüel bitince kapak gelir, kısa
/// görünür ve masal kendiliğinden açılır. VoiceOver açıkken kapak biraz daha
/// uzun kalır. Reduce Motion açıkken adımlar aynı sırayla, hareket yerine
/// çapraz geçişle gelir.
///
/// Markanın kalemi (18 Aralık 2026, Batuhan): açılış perdesinde "MagicPaper"
/// yazan kalem bu ekranda da yazar (`MPPenWriting`). Başlık kalemle yazılır,
/// kâğıttaki bekleyen satırları kalem çizer, ilk cümleyi kalem yazar, kapak
/// gelince altına "MagicPaper" imzası yazılır.
struct StoryPreparationView: View {

    let childName: String
    let modeTitle: String?
    /// Kurulan masal; `nil` iken defter açık bekler.
    let story: Story?
    /// Masal kurulunca akışın topladığı gerçekler; `nil` iken defter bekler.
    var facts: PreparationFacts? = nil
    /// Kapak göründükten sonra kendiliğinden çağrılır: masal açılır.
    let onRead: () -> Void
    /// 10 · İlk masal: "Elif'in ilk masalı yazılıyor".
    var title: String = "Masal yazılıyor"

    @State private var index = 0
    /// Kitap patlayıp kapağını gösterdi mi. Uyku masalında ve Hareketi
    /// Azalt'ta kapak doğrudan gelir.
    @State private var revealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var typeSize

    private var steps: [StoryPreparationScript.Step] {
        facts.map(StoryPreparationScript.steps(for:)) ?? []
    }

    private var step: StoryPreparationScript.Step? {
        steps.indices.contains(index) ? steps[index] : nil
    }

    private var beat: StoryPreparationScript.Beat { step?.beat ?? .openBook }

    private var palette: PreparationPalette { .of(facts) }

    /// Masal var ve kapağa gelindi. Gerçekleri olmayan bir masal (olmaması
    /// gerekir) beklemeden kapağa geçer.
    private var isDone: Bool {
        guard story != nil else { return false }
        return facts == nil || beat == .bind
    }

    /// Masal gelmeden önceki satır: yalnızca çocuğun adını bilir.
    private var waitingLine: String {
        "Ragi, \(SeriesCopy.genitive(childName)) masal defterini açıyor."
    }

    /// Uyku masalı sakin biter: titreme ve patlama yok.
    private var isCalm: Bool {
        guard let facts, !reduceMotion else { return true }
        return facts.isBedtime || facts.mode == .bedtime
    }

    private var isReady: Bool { isDone && (isCalm || revealed) }

    private var headline: String {
        isReady ? (steps.last?.line ?? "Masal hazır.") : title
    }

    private var statusLine: String {
        isReady ? "Kitaplığında da yerini aldı." : (step?.line ?? waitingLine)
    }

    private func reached(_ b: StoryPreparationScript.Beat) -> Bool {
        guard facts != nil else { return false }
        let order: [StoryPreparationScript.Beat] = [.openBook, .cast, .ageFit, .modeTouch, .writing, .reread, .bind]
        return (order.firstIndex(of: beat) ?? 0) >= (order.firstIndex(of: b) ?? 0)
    }

    var body: some View {
        GeometryReader { geo in
            let compact = typeSize.isAccessibilitySize || geo.size.height < 720
            ZStack(alignment: .bottomTrailing) {
                palette.background.ignoresSafeArea()

                PreparationSparkles(palette: palette, reduceMotion: reduceMotion)
                    .ignoresSafeArea()

                ragi(width: min(geo.size.width * (compact ? 0.32 : 0.4), 190))

                VStack(spacing: 0) {
                    topBar
                    ScrollView {
                        content(compact: compact, width: geo.size.width)
                            .padding(.horizontal, MP.S.screenGutter)
                            .padding(.top, compact ? MP.S.x3 : MP.S.x6)
                            .padding(.bottom, MP.S.x10)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
            }
        }
        .animation(MP.M.gated(MP.M.slow), value: palette)
        .animation(MP.M.gated(MP.M.base), value: index)
        .animation(MP.M.gated(MP.M.base), value: isDone)
        .animation(MP.M.gated(MP.M.base), value: revealed)
        .onAppear {
            AccessibilityNotification.Announcement(title).post()
        }
        .task(id: facts) { await play() }
        .task(id: isDone) {
            guard isDone else { return }
            if !isCalm {
                try? await Task.sleep(for: .seconds(MP.M.ReadyBeat.burst))
                if Task.isCancelled { return }
            }
            revealed = true
            MPHaptics.success()
            MPSound.play(.ready)
            AccessibilityNotification.Announcement("Masal hazır.").post()
            // VoiceOver "Masal hazır" ve kapağı okuyabilsin diye biraz daha uzun.
            let hold = StoryPreparationScript.coverHold + (voiceOver ? 2 : 0)
            try? await Task.sleep(for: .seconds(hold))
            if !Task.isCancelled { onRead() }
        }
    }

    // MARK: - Üst çubuk

    /// Adım çizgileri: her adımda bir çizgi dolar. Dokunulacak bir şey yok.
    private var topBar: some View {
        HStack(spacing: MP.S.x3) {
            HStack(spacing: MP.S.x2) {
                let count = max(steps.count - 1, 1)
                ForEach(0..<count, id: \.self) { i in
                    Capsule()
                        .fill(palette.ink.opacity(0.28))
                        .overlay(alignment: .leading) {
                            Capsule()
                                .fill(palette.ink)
                                .scaleEffect(x: isDone || (facts != nil && i <= index) ? 1 : 0.001, anchor: .leading)
                        }
                        .frame(height: MP.S.x1 + 1)
                        .animation(MP.M.gated(MP.M.slow), value: index)
                }
            }
            .frame(minHeight: MP.S.tapMin)
            .accessibilityHidden(true)
        }
        .padding(.horizontal, MP.S.screenGutter)
        .padding(.top, MP.S.x2)
    }

    // MARK: - İçerik

    private func content(compact: Bool, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: compact ? MP.S.x5 : MP.S.x7) {
            VStack(alignment: .leading, spacing: MP.S.x3) {
                // Başlığı markanın kalemi yazar: açılış perdesindeki kalem
                // (18 Aralık 2026, Batuhan). Satır değişince yeniden yazar.
                MPPenWrittenText(
                    text: Text(LocalizedStringKey(headline))
                        .font(MP.F.introDisplay(compact))
                        .tracking(MP.tightTracking(54) * 2)
                        .foregroundColor(palette.ink),
                    duration: Self.headlineWriting,
                    tip: palette.pen,
                    tipSize: compact ? MP.S.x5 : MP.S.x6
                )
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .id(headline)
                .transition(.asymmetric(insertion: .identity, removal: .opacity))

                Text(LocalizedStringKey(statusLine))
                    .font(MP.F.bodyLG(.semibold))
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                    .foregroundStyle(palette.ink.opacity(0.86))
                    .fixedSize(horizontal: false, vertical: true)
                    .id(statusLine)
                    .preparationRise(reduceMotion: reduceMotion)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if isDone, let story {
                cover(story, width: width)
                    .transition(.opacity)
            } else {
                workbench
                    .transition(.opacity)
            }
        }
    }

    /// Yazılırken: masala girenler ve yapılan işler çip çip, altında ilk
    /// cümlenin yazıldığı kâğıt, köşesinde Ragi'nin okuma mührü.
    private var workbench: some View {
        VStack(alignment: .leading, spacing: MP.S.x6) {
            if let facts {
                MPFlowLayout(spacing: MP.S.x3) {
                    ForEach(Array(chips(facts).enumerated()), id: \.offset) { i, chip in
                        PreparationChip(symbol: chip.symbol, text: chip.text, tint: palette.accent)
                            .preparationPop(chip.shown, tilt: Self.tilts[i % Self.tilts.count],
                                            delay: Double(i) * 0.08, reduceMotion: reduceMotion)
                    }
                }
                .accessibilityHidden(true)
            }

            PreparationPaper(
                facts: facts,
                isWriting: reached(.writing),
                inkDuration: min(MP.M.inkDuration, (step?.hold ?? MP.M.inkDuration) * 0.85)
            )
            .rotationEffect(.degrees(-1.5))
            .overlay(alignment: .bottomTrailing) {
                if let facts, let seal = StoryPreparationScript.note(for: .reread, facts: facts) {
                    PreparationChip(symbol: seal.icon, text: seal.text, tint: MP.C.calmEdge)
                        .preparationPop(reached(.reread), tilt: 6, reduceMotion: reduceMotion)
                        .offset(x: MP.S.x2, y: MP.S.x6)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    private static let tilts: [Double] = [-4, 3, -2, 5, -3]
    /// Başlığın kalemle yazılma süresi (sn).
    private static let headlineWriting: Double = 0.8

    private struct Chip {
        let symbol: String
        let text: String
        let shown: Bool
    }

    /// Kadro (çocuk, arkadaş, Masal ailem), sonra yaşın ve modun notu. Henüz
    /// gelmeyen çip yerini tutar, görünmez: sahne kaymaz.
    private func chips(_ facts: PreparationFacts) -> [Chip] {
        let turkish = Locale(identifier: "tr_TR")
        var chips: [Chip] = []
        for (i, name) in StoryPreparationScript.castNames(facts).enumerated() {
            let symbol = i == 0 ? "star.fill" : (facts.companion != nil && i == 1 ? "pawprint.fill" : "heart.fill")
            // Etiket kendi başına durur: "tilki Tarçın" değil "Tilki Tarçın".
            let label = name.prefix(1).uppercased(with: turkish) + name.dropFirst()
            chips.append(Chip(symbol: symbol, text: label, shown: reached(.cast)))
        }
        for b in [StoryPreparationScript.Beat.ageFit, .modeTouch] where steps.contains(where: { $0.beat == b }) {
            if let note = StoryPreparationScript.note(for: b, facts: facts) {
                chips.append(Chip(symbol: note.icon, text: note.text, shown: reached(b)))
            }
        }
        return chips
    }

    /// Masal hazır: kapak beyaz çerçevede, hafif eğik yaylanarak gelir.
    private func cover(_ story: Story, width: CGFloat) -> some View {
        let coverWidth = min(width * 0.62, 250)
        return StoryCover(story: story, childName: childName)
            .frame(width: coverWidth, height: coverWidth * 1.5)
            .clipShape(RoundedRectangle(cornerRadius: MP.R.card, style: .continuous))
            .padding(MP.S.x2)
            .background(MP.C.introPaper, in: RoundedRectangle(cornerRadius: MP.R.card + MP.S.x2, style: .continuous))
            .mpShadow(MP.Sh.lifted)
            .modifier(CoverArrival(tilt: -3, calm: isCalm, reduceMotion: reduceMotion,
                                   shell: palette.accent, light: palette.sparkle))
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Masalın kapağı: \(story.title)")
            .overlay(alignment: .bottom) {
                // Yayınevinin imzası: kapak gelince altına kalemle "MagicPaper"
                // yazılır, yıldız konar. Açılış perdesinin aynı kalemi.
                if isReady {
                    PreparationImprint(tone: palette.wordmark, width: min(coverWidth * 0.62, 160))
                        .alignmentGuide(.bottom) { $0[.top] - MP.S.x5 }
                }
            }
            .padding(.bottom, MP.S.x10)
    }

    // MARK: - Ragi

    /// Tek Ragi, sağ alttan taşar: yazarken kalemiyle, okurken kitabıyla,
    /// hazır olunca kollar havada. Poz değişince kısa bir zıplamayla iner.
    private func ragi(width: CGFloat) -> some View {
        let pose: Mascot = isReady ? .cheer : (beat == .reread ? .reading : .pencil)
        return MascotImage(mascot: pose, width: width)
            .id(pose)
            .transition(.opacity)
            .keyframeAnimator(initialValue: CGFloat.zero, trigger: pose) { content, hop in
                content.offset(y: -hop)
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(0, duration: 0.15)
                    SpringKeyframe(reduceMotion ? 0 : width * 0.1, duration: 0.18, spring: .snappy)
                    SpringKeyframe(0, duration: 0.4, spring: .bouncy)
                }
            }
            .offset(x: width * 0.18, y: -MP.S.x6)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    // MARK: - Oynatma

    /// Adımlar sırayla, her biri kendi süresince. Atlanmaz.
    private func play() async {
        guard facts != nil else { return }
        let steps = self.steps
        for i in steps.indices {
            if Task.isCancelled { break }
            index = i
            let hold = steps[i].hold
            if hold > 0 { try? await Task.sleep(for: .seconds(hold)) }
        }
        if !Task.isCancelled { index = max(steps.count - 1, 0) }
    }
}

/// Kapağın altındaki "MagicPaper" imzası: kapak yerine oturunca bir kez yazılır.
/// Hareketi Azalt'ta yalnızca belirir.
private struct PreparationImprint: View {
    let tone: MPWordmarkTone
    let width: CGFloat

    /// Kapak yaylanırken bekler, sonra yazar (sn); toplam kapak süresinin içinde.
    private static let delay: Double = 0.3
    private static let writing: Double = 0.65

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var written: CGFloat = 0
    @State private var dotted = false

    var body: some View {
        MPHandwrittenWordmark(progress: written, dotted: dotted, reduceMotion: reduceMotion, tone: tone)
            .frame(width: width, height: width * WordmarkPaths.aspect)
            .accessibilityHidden(true)
            .task {
                if reduceMotion {
                    withAnimation(MP.M.base) { written = 1; dotted = true }
                    return
                }
                do {
                    try await Task.sleep(for: .seconds(Self.delay))
                    withAnimation(MP.M.pen(Self.writing)) { written = 1 }
                    try await Task.sleep(for: .seconds(Self.writing - 0.08))
                    dotted = true
                } catch { return }
            }
    }
}

/// Kapağın gelişi. Gündüz: kapalı kitap üç kez titrer, ışık içine toplanır,
/// kâğıt patlar ve kapak ortaya çıkar (`ReadyMotion`; hareket seti, 3. aşama).
/// Uyku masalında küçükten yerine yaylanır. Hareketi Azalt'ta yalnızca belirir.
private struct CoverArrival: ViewModifier {
    let tilt: Double
    let calm: Bool
    let reduceMotion: Bool
    /// Kapalı kitabın kapağı ve toplanan ışık.
    let shell: Color
    let light: Color
    @State private var shown = false
    @State private var run = 0

    func body(content: Content) -> some View {
        if calm {
            quiet(content)
        } else {
            MPClock(run: run, seconds: MP.M.ReadyBeat.total, waits: true) { t in
                burst(content, ReadyMotion.frame(at: t))
            }
            .onAppear { run = 1 }
        }
    }

    /// Parlama arkada, kapalı kitap önde; ikisi de yerleşimi büyütmez.
    private func burst(_ content: Content, _ f: ReadyFrame) -> some View {
        content
            .rotationEffect(.degrees(tilt))
            .scaleEffect(max(0.001, f.cover))
            .opacity(f.cover > 0 ? 1 : 0)
            .background {
                ScallopCircle().fill(light)
                    .scaleEffect(0.3 + 1.9 * f.flash)
                    .opacity(f.cover > 0 ? 0.9 * (1 - f.flash) : 0)
            }
            .overlay {
                if f.closed > 0 { closedBook(f).accessibilityHidden(true) }
            }
    }

    private func closedBook(_ f: ReadyFrame) -> some View {
        GeometryReader { geo in
            RoundedRectangle(cornerRadius: MP.R.card, style: .continuous)
                .fill(shell)
                .overlay {
                    IntroSparkle().fill(light)
                        .frame(width: geo.size.width * 0.34, height: geo.size.width * 0.34)
                }
                .overlay(RoundedRectangle(cornerRadius: MP.R.card, style: .continuous)
                    .strokeBorder(MP.C.introPaper, lineWidth: MP.S.x2))
                .rotationEffect(Angle(degrees: tilt) + Angle(radians: f.shake))
                .scaleEffect(f.closedScale)
                .opacity(f.closed)
            ForEach(0..<8, id: \.self) { i in
                let angle = 2 * Double.pi * Double(i) / 8 + f.gather
                let reach = geo.size.width * CGFloat(0.95 * (1 - f.gather))
                IntroSparkle().fill(light)
                    .frame(width: MP.S.x5, height: MP.S.x5)
                    .position(x: geo.size.width / 2 + CGFloat(cos(angle)) * reach,
                              y: geo.size.height / 2 + CGFloat(sin(angle)) * reach)
                    .opacity(f.closed)
            }
        }
    }

    private func quiet(_ content: Content) -> some View {
        content
            .scaleEffect(shown || reduceMotion ? 1 : 0.5)
            .rotationEffect(.degrees(shown || reduceMotion ? tilt : tilt + 14))
            .opacity(shown ? 1 : 0)
            .onAppear {
                withAnimation(reduceMotion ? MP.M.base : MP.M.pop) { shown = true }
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
        onRead: {})
}

#Preview("21 · Uyku masalı") {
    StoryPreparationView(
        childName: "Ela", modeTitle: "Uyku öncesi", story: nil,
        facts: PreparationFacts(childName: "Ela", companion: .init(name: "Kestane", kind: "ayı"),
                                familyName: nil, mode: .bedtime, hasNewWord: false,
                                firstSentence: "Ela, ay ışığının pencereden süzüldüğünü gördü.",
                                pageCount: 8, storyOrdinal: 4, isFirstRun: false, isBedtime: true),
        onRead: {})
}
