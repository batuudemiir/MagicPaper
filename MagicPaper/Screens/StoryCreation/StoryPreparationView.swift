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
/// olacak"); ritüel bitince kapak gelir. Kapak kısa görünür, sonra masal
/// kendiliğinden açılır; "Sonra oku" kitaplıkta bırakır. İlk masalda ve
/// VoiceOver açıkken okuyucu kullanıcının seçimini bekler. X her zaman
/// masalı yazmadan çıkar. Reduce Motion açıkken adımlar aynı sırayla,
/// hareket yerine çapraz geçişle gelir.
struct StoryPreparationView: View {

    let childName: String
    let modeTitle: String?
    /// Kurulan masal; `nil` iken defter açık bekler.
    let story: Story?
    /// Masal kurulunca akışın topladığı gerçekler; `nil` iken defter bekler.
    var facts: PreparationFacts? = nil
    let onRead: () -> Void
    let onCancel: () -> Void
    /// 10 · İlk masal: "Elif'in ilk masalı yazılıyor", "Sonra oku".
    var title: String = "Masal yazılıyor"
    var opensAutomatically = true
    var cancelTitle: String = "Vazgeç"
    /// Masal hazırken ikinci düğme ("önce masal"da "Şimdilik geç").
    var laterTitle: String = "Sonra oku"

    @State private var index = 0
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

    private var headline: String {
        isDone ? (steps.last?.line ?? "Masal hazır.") : title
    }

    private var statusLine: String {
        isDone ? "Kitaplığında da yerini aldı." : (step?.line ?? waitingLine)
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
                    actions
                }
            }
        }
        .animation(MP.M.gated(MP.M.slow), value: palette)
        .animation(MP.M.gated(MP.M.base), value: index)
        .animation(MP.M.gated(MP.M.base), value: isDone)
        .onChange(of: isDone) { _, done in
            guard done else { return }
            MPHaptics.success()
            AccessibilityNotification.Announcement("Masal hazır.").post()
        }
        .onAppear {
            AccessibilityNotification.Announcement(title).post()
        }
        .task(id: facts) { await play() }
        .task(id: isDone) {
            guard isDone else { return }
            MPSound.play(.ready)
            guard opensAutomatically, !voiceOver else { return }
            try? await Task.sleep(for: .seconds(StoryPreparationScript.coverHold))
            if !Task.isCancelled { onRead() }
        }
    }

    // MARK: - Üst çubuk

    /// Solda X, yanında adım çizgileri: her adımda bir çizgi dolar.
    private var topBar: some View {
        HStack(spacing: MP.S.x3) {
            if opensAutomatically || isDone {
                Button(action: onCancel) {
                    MPIcon("xmark", size: MP.G.sm, weight: .bold)
                        .foregroundStyle(palette.ink)
                        .frame(width: MP.S.tapMin, height: MP.S.tapMin)
                        .contentShape(Rectangle())
                }
                .buttonStyle(MPPressStyle())
                .accessibilityLabel(isDone ? laterTitle : cancelTitle)
            }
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
                Text(LocalizedStringKey(headline))
                    .font(MP.F.introDisplay(compact))
                    .tracking(MP.tightTracking(54) * 2)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .foregroundStyle(palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .id(headline)
                    .preparationRise(reduceMotion: reduceMotion)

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
            .modifier(CoverArrival(tilt: -3, reduceMotion: reduceMotion))
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Masalın kapağı: \(story.title)")
    }

    // MARK: - Ragi

    /// Tek Ragi, sağ alttan taşar: yazarken kalemiyle, okurken kitabıyla,
    /// hazır olunca kollar havada. Poz değişince kısa bir zıplamayla iner.
    private func ragi(width: CGFloat) -> some View {
        let pose: Mascot = isDone ? .cheer : (beat == .reread ? .reading : .pencil)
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
            .offset(x: width * 0.18, y: -(isDone ? MP.S.x10 * 2.6 : MP.S.x6))
            .animation(MP.M.gated(MP.M.pop), value: isDone)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    // MARK: - Eylemler

    @ViewBuilder
    private var actions: some View {
        if isDone {
            VStack(spacing: MP.S.x1) {
                MPButton(title: "Masalı oku", systemImage: "book", kind: .onColor, size: .hero,
                         fullWidth: true, action: onRead)
                Button(action: onCancel) {
                    Text(LocalizedStringKey(laterTitle))
                        .mpText(.button)
                        .foregroundStyle(palette.ink)
                        .frame(minHeight: MP.S.tapMin)
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(MPPressStyle())
            }
            .padding(.horizontal, MP.S.screenGutter)
            .padding(.bottom, MP.S.x4)
            .transition(.opacity.combined(with: .offset(y: reduceMotion ? 0 : MP.S.x7)))
        }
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

/// Kapağın gelişi: küçükten, ters eğiklikten yerine yaylanır. Hareketi
/// Azalt'ta yalnızca belirir.
private struct CoverArrival: ViewModifier {
    let tilt: Double
    let reduceMotion: Bool
    @State private var shown = false

    func body(content: Content) -> some View {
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
        onRead: {}, onCancel: {})
}

#Preview("21 · Uyku masalı") {
    StoryPreparationView(
        childName: "Ela", modeTitle: "Uyku öncesi", story: nil,
        facts: PreparationFacts(childName: "Ela", companion: .init(name: "Kestane", kind: "ayı"),
                                familyName: nil, mode: .bedtime, hasNewWord: false,
                                firstSentence: "Ela, ay ışığının pencereden süzüldüğünü gördü.",
                                pageCount: 8, storyOrdinal: 4, isFirstRun: false, isBedtime: true),
        onRead: {}, onCancel: {})
}
