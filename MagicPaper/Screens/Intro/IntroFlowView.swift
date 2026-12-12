import SwiftUI

/// İlk açılış: dört renkli tanıtım sayfası, sonra karşılama formu.
///
/// Karar (12 Aralık 2026, Batuhan): App Store'daki startup uygulamaları gibi cesur.
/// Her sayfa tek, doygun bir renk; dev Baloo başlık; büyük Ragi kenardan taşar;
/// beyaz çıkartmalar (çip, balon, kitap kapağı, madalyon) hafif eğik yüzer.
/// Geçiş: zemin renkten renge döner, başlık satır satır yükselir, çıkartmalar sırayla
/// yaylanarak girer, Ragi sayfadan sayfaya yürür (aynı Ragi; poz değişir).
/// Reduce Motion: yalnızca çapraz geçiş, yüzme ve yaylanma yok.
struct IntroFlowView<Welcome: View>: View {
    @State private var page: IntroPage
    /// Sayfa değişince önce `false`, bir kare sonra `true`: girişleri tetikler.
    @State private var entered: Bool
    @State private var forward = true
    @State private var drag: CGFloat = 0
    @State private var visited: Set<IntroPage> = []
    @AccessibilityFocusState private var focusedPage: IntroPage?
    @ObservedObject private var settings = MPSettingsStore.shared
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase

    private let preview: Bool
    private let reduceMotionOverride: Bool?
    private let onClose: (() -> Void)?
    private let welcome: () -> Welcome

    private var reduceMotion: Bool { reduceMotionOverride ?? systemReduceMotion }
    /// Süren hareket (yüzme, parıltı, ad döngüsü) yalnızca canlı ekranda.
    private var lively: Bool { !preview && !reduceMotion && !holdsStill && scenePhase == .active }
    private var compact: Bool { typeSize.isAccessibilitySize }
    private var playsAmbience: Bool { page == .narrator || page == .forest }

    init(start: IntroPage = .lamp, preview: Bool = false, reduceMotionOverride: Bool? = nil,
         onClose: (() -> Void)? = nil, @ViewBuilder welcome: @escaping () -> Welcome) {
        _page = State(initialValue: start)
        _entered = State(initialValue: preview)
        self.preview = preview
        self.reduceMotionOverride = reduceMotionOverride
        self.onClose = onClose
        self.welcome = welcome
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if page == .welcome {
                welcome()
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            } else {
                story
                    .transition(.opacity)
            }

            if let onClose {
                Button(action: onClose) {
                    MPIcon("xmark", size: MP.G.sm)
                        .foregroundStyle(page.ink)
                        .frame(width: MPSize.minTouchParent, height: MPSize.minTouchParent)
                }
                .accessibilityLabel("Kapat")
                .padding(.leading, MPSpacing.sm)
            }
        }
        .task(id: page) { await pageOpened() }
        .onChange(of: scenePhase) { _, _ in updateAmbience() }
        .onChange(of: settings.sounds) { _, enabled in
            if enabled { updateAmbience() } else { MPSound.stopAll() }
        }
        .onDisappear { MPSound.stopLoop() }
    }

    // MARK: - Tanıtım sayfaları

    private var story: some View {
        GeometryReader { _ in
            ZStack(alignment: .top) {
                page.background
                    .ignoresSafeArea()
                    .animation(reduceMotion ? .easeInOut(duration: 0.2) : MP.M.page, value: page)

                VStack(alignment: .leading, spacing: 0) {
                    topBar
                    textBlock
                        .id(page)
                        .transition(textTransition)
                        .offset(x: drag * 0.25)
                    stageView
                    MPButton(title: page == .forest ? IntroCopy.start : IntroCopy.next,
                             kind: .onColor, size: .hero, fullWidth: true) { advance() }
                        .accessibilityIdentifier("intro.next")
                        .padding(.horizontal, MPSpacing.screenH)
                        .padding(.bottom, MPSpacing.lg)
                        .zIndex(2)
                }
            }
            .contentShape(Rectangle())
            .gesture(swipe)
        }
    }

    private var textTransition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(insertion: .opacity,
                           removal: .opacity.combined(with: .offset(x: forward ? -60 : 60)))
    }

    private var topBar: some View {
        HStack(spacing: MPSpacing.md) {
            HStack(spacing: MPSpacing.xs) {
                ForEach(IntroPage.story) { step in
                    Capsule()
                        .fill(page.ink.opacity(step.rawValue <= page.rawValue ? 1 : 0.28))
                        .frame(height: 5)
                }
            }
            .padding(.leading, onClose == nil ? 0 : MPSize.minTouchParent)
            .accessibilityElement()
            .accessibilityLabel("Sayfa \(page.rawValue + 1) / \(IntroPage.story.count)")
            Button { settings.sounds.toggle() } label: {
                MPIcon(settings.sounds ? "speaker.wave.2.fill" : "speaker.slash.fill", size: MP.G.sm)
                    .frame(width: MPSize.minTouchParent, height: MPSize.minTouchParent)
            }
            .accessibilityLabel(settings.sounds ? "Sesler açık" : "Sesler kapalı")
            Button { open(.welcome) } label: {
                Text(LocalizedStringKey(IntroCopy.skip)).mpText(.button)
                    .frame(minHeight: MPSize.minTouchParent)
            }
            .accessibilityIdentifier("intro.skip")
        }
        .buttonStyle(.plain)
        .foregroundStyle(page.ink)
        .padding(.horizontal, MPSpacing.screenH)
        .animation(MP.M.gated(MP.M.base), value: page)
    }

    private var textBlock: some View {
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            Text(LocalizedStringKey(IntroCopy.title(page)))
                .font(MP.F.introDisplay(compact))
                .tracking(MP.tightTracking(54) * 2)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .foregroundStyle(page.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($focusedPage, equals: page)
                .accessibilityIdentifier("intro.heading")
                .modifier(Rise(shown: entered, delay: 0, reduceMotion: reduceMotion))
            if let body = IntroCopy.body(page) {
                Text(LocalizedStringKey(body))
                    .font(MP.F.bodyLG(.semibold))
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                    .foregroundStyle(page.ink.opacity(0.86))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 320, alignment: .leading)
                    .modifier(Rise(shown: entered, delay: 0.08, reduceMotion: reduceMotion))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, MPSpacing.screenH)
        .padding(.top, compact ? MPSpacing.md : MPSpacing.xxl)
        .zIndex(1)
    }

    // MARK: - Sahne

    private var stageView: some View {
        GeometryReader { geo in
            let size = geo.size
            // Ragi arkada, çıkartmalar önünde: çip ve balon Ragi'nin kenarına biner.
            ZStack(alignment: .topLeading) {
                ragi(in: size)
                IntroStage(page: page, size: size, shown: entered, lively: lively,
                           reduceMotion: reduceMotion, compact: compact)
                    .id(page)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(x: forward ? -40 : 40)))
                    .offset(x: drag * 0.5)
            }
            .frame(width: size.width, height: size.height)
        }
        .frame(maxHeight: .infinity)
        .accessibilityHidden(true)
    }

    /// Aynı Ragi bütün sayfalarda: sayfaya göre yeri ve pozu değişir, lamba ve beşli
    /// sayfasında kenardan çıkar. Konumu yaylanarak değiştiği için sayfadan sayfaya yürür.
    private func ragi(in size: CGSize) -> some View {
        let width = IntroStage.ragiWidth(size, compact: compact)
        let height = width / 0.87
        let pose = page.ragi
        let x: CGFloat
        switch page {
        case .hero: x = size.width - width * 0.48
        case .narrator: x = size.width - width * 0.42
        case .lamp: x = size.width + width
        case .forest, .welcome: x = -width
        }
        let y = size.height - height / 2 + MPSpacing.lg
        return ZStack {
            // Anlatıcı sayfasında Ragi'nin arkasında yumuşak bir ışık dairesi.
            Circle()
                .fill(MP.C.introPaper.opacity(0.55))
                .frame(width: width * 1.25, height: width * 1.25)
                .scaleEffect(page == .narrator ? 1 : 0.2)
                .opacity(page == .narrator ? 1 : 0)
            if let pose {
                MascotImage(mascot: pose, width: width)
                    .id(pose)
                    .transition(.opacity)
            }
        }
        .frame(width: width, height: height)
        .position(x: x, y: y)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : MP.M.pop, value: page)
    }

    // MARK: - Gezinme

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 24)
            .onChanged { gesture in
                guard abs(gesture.translation.width) > abs(gesture.translation.height) else { return }
                drag = reduceMotion ? 0 : gesture.translation.width
            }
            .onEnded { gesture in
                let x = gesture.translation.width
                withAnimation(MP.M.gated(MP.M.base)) { drag = 0 }
                guard abs(x) > 60, abs(x) > abs(gesture.translation.height) else { return }
                if let target = IntroPage(rawValue: page.rawValue + (x < 0 ? 1 : -1)) { open(target) }
            }
    }

    private func advance() {
        guard let next = IntroPage(rawValue: page.rawValue + 1) else { return }
        open(next)
    }

    private func open(_ target: IntroPage) {
        guard page != target else { return }
        if !preview {
            MPSound.play(.page)
            MPHaptics.pageTurn()
        }
        forward = target.rawValue > page.rawValue
        entered = preview || reduceMotion
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : MP.M.page) {
            page = target
        }
    }

    private func pageOpened() async {
        focusedPage = page
        if !entered {
            do { try await Task.sleep(for: .milliseconds(120)) } catch { return }
            entered = true
        }
        guard !preview else { return }
        updateAmbience()
        guard visited.insert(page).inserted else { return }
        let cue: MPSound.Cue?
        switch page {
        case .lamp: cue = .lamp
        case .forest: cue = .twinkle
        case .hero: cue = .ragi
        default: cue = nil
        }
        guard let cue else { return }
        do { try await Task.sleep(for: .milliseconds(page == .lamp ? 400 : 650)) } catch { return }
        MPSound.play(cue)
    }

    private func updateAmbience() {
        if playsAmbience && !preview && settings.sounds && scenePhase == .active {
            MPSound.startLoop(.forestAmbience)
        } else {
            MPSound.stopLoop(fadeOut: page == .welcome && scenePhase == .active ? 1 : 0)
        }
    }
}

/// Satırın aşağıdan yükselerek gelişi (Reduce Motion'da yalnızca görünür olur).
private struct Rise: ViewModifier {
    let shown: Bool
    let delay: Double
    let reduceMotion: Bool
    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 28)
            .animation(reduceMotion ? .easeOut(duration: 0.2) : MP.M.pop.delay(delay), value: shown)
    }
}

// MARK: - Sayfa sahneleri

/// Bir sayfanın çıkartmaları. Konumlar sahnenin boyutuna orantılı; her parça
/// sırayla, eğikliğini alarak yaylanır ve sonra birkaç noktalık yüzer.
private struct IntroStage: View {
    let page: IntroPage
    let size: CGSize
    let shown: Bool
    let lively: Bool
    let reduceMotion: Bool
    let compact: Bool

    var body: some View {
        TimelineView(.animation(paused: !lively)) { timeline in
            let time = lively ? timeline.date.timeIntervalSinceReferenceDate : 0
            ZStack(alignment: .topLeading) {
                switch page {
                case .lamp: lamp(time)
                case .hero: hero(time)
                case .narrator: narrator(time)
                case .forest: forest(time)
                case .welcome: EmptyView()
                }
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
        }
    }

    /// Ragi'nin genişliği (sahne ve balon aynı ölçüyü kullanır).
    static func ragiWidth(_ size: CGSize, compact: Bool) -> CGFloat {
        min(size.width * (compact ? 0.42 : 0.66), size.height * 0.86 * 0.87)
    }

    private var w: CGFloat { size.width }
    private var h: CGFloat { size.height }

    // Lamba: dev hilal, parıltılar, tek çip.
    @ViewBuilder private func lamp(_ time: Double) -> some View {
        let moon = min(w * 0.74, h * 0.82)
        IntroMoon(diameter: moon)
            .piece(at: CGPoint(x: w * 0.7, y: h * 0.5), tilt: -12, order: 0, shown: shown,
                   reduceMotion: reduceMotion, float: float(time, 0, 6))
        sparkles(time, color: MP.C.introPaper, accent: MP.C.introStar)
        if !compact, let chip = IntroCopy.chips(.lamp).first {
            IntroChip(symbol: chip.symbol, text: chip.text)
                .piece(at: CGPoint(x: w * 0.38, y: h * 0.8), tilt: -4, order: 3, shown: shown,
                       reduceMotion: reduceMotion, float: float(time, 2, 4))
        }
    }

    // Kahraman: eğik kitap kapağı (ad sırayla değişir), iki çip, Ragi'nin balonu.
    @ViewBuilder private func hero(_ time: Double) -> some View {
        let card = min(w * 0.4, h * 0.46)
        let names = IntroCopy.sampleNames
        let name = lively ? names[Int(time / 2.4) % names.count] : names[0]
        IntroBookCard(name: name, width: card)
            .animation(MP.M.gated(MP.M.slow), value: name)
            .piece(at: CGPoint(x: w * 0.27, y: h * 0.42), tilt: -8, order: 0, shown: shown,
                   reduceMotion: reduceMotion, float: float(time, 1, 4))
        if !compact {
            let chips = IntroCopy.chips(.hero)
            if chips.count == 2 {
                IntroChip(symbol: chips[0].symbol, text: chips[0].text, tint: MPWorldTone.pink.deep)
                    .piece(at: CGPoint(x: w * 0.3, y: h * 0.06), tilt: -5, order: 2, shown: shown,
                           reduceMotion: reduceMotion, float: float(time, 3, 3))
                IntroChip(symbol: chips[1].symbol, text: chips[1].text, tint: MPWorldTone.pink.deep)
                    .piece(at: CGPoint(x: w * 0.25, y: h * 0.84), tilt: 4, order: 3, shown: shown,
                           reduceMotion: reduceMotion, float: float(time, 5, 3))
            }
            let ragiTop = h + MPSpacing.lg - Self.ragiWidth(size, compact: compact) / 0.87
            IntroBubble(text: IntroCopy.heroBubble)
                .piece(at: CGPoint(x: w * 0.6, y: max(h * 0.2, ragiTop - MPSpacing.xxxl)),
                       tilt: 3, order: 4, shown: shown, reduceMotion: reduceMotion, float: float(time, 4, 3))
        }
    }

    // Anlatıcı: yumuşak ışık dairesi (Ragi'nin arkası), "15 dk" etiketi, çip, küçük ay.
    @ViewBuilder private func narrator(_ time: Double) -> some View {
        IntroMinutesBadge(text: IntroCopy.minutes, diameter: min(w * 0.27, h * 0.3))
            .piece(at: CGPoint(x: w * 0.2, y: h * 0.26), tilt: -10, order: 1, shown: shown,
                   reduceMotion: reduceMotion, float: float(time, 0, 5))
        IntroMoon(diameter: min(w * 0.14, h * 0.16))
            .piece(at: CGPoint(x: w * 0.86, y: h * 0.08), tilt: -20, order: 2, shown: shown,
                   reduceMotion: reduceMotion, float: float(time, 2, 3))
        if !compact, let chip = IntroCopy.chips(.narrator).first {
            IntroChip(symbol: chip.symbol, text: chip.text)
                .piece(at: CGPoint(x: w * 0.3, y: h * 0.62), tilt: 4, order: 3, shown: shown,
                       reduceMotion: reduceMotion, float: float(time, 4, 4))
        }
        IntroSparkle()
            .fill(MP.C.introPurple)
            .frame(width: 26, height: 26)
            .piece(at: CGPoint(x: w * 0.42, y: h * 0.1), tilt: 0, order: 4, shown: shown,
                   reduceMotion: reduceMotion, float: float(time, 1, 3))
    }

    // Orman: beş arkadaş madalyonu, gece gökte parıltılar. Ragi bu karede yok.
    @ViewBuilder private func forest(_ time: Double) -> some View {
        let d = min(w * 0.36, h * 0.38)
        let friends: [(String, MPWorldTone, CGPoint, Double, CGFloat)] = [
            ("profile_character_tarcin", .peach, CGPoint(x: 0.24, y: 0.22), -7, 1),
            ("profile_character_yildiz", .sky, CGPoint(x: 0.75, y: 0.18), 6, 0.9),
            ("profile_character_bogurtlen", .yellow, CGPoint(x: 0.5, y: 0.52), -2, 1.18),
            ("profile_character_kestane", .pink, CGPoint(x: 0.2, y: 0.8), 5, 0.92),
            ("profile_character_simit", .mint, CGPoint(x: 0.8, y: 0.78), -6, 1)
        ]
        sparkles(time, color: MP.C.introStar, accent: MP.C.introPaper)
        ForEach(Array(friends.enumerated()), id: \.offset) { index, friend in
            IntroFriendSticker(asset: friend.0, tone: friend.1, diameter: d * friend.4)
                .piece(at: CGPoint(x: w * friend.2.x, y: h * friend.2.y), tilt: friend.3, order: index,
                       shown: shown, reduceMotion: reduceMotion, float: float(time, Double(index), 4))
        }
    }

    /// Sahneye serpilmiş parıltılar; canlıyken yavaşça büyüyüp küçülür.
    @ViewBuilder private func sparkles(_ time: Double, color: Color, accent: Color) -> some View {
        let spots: [(CGFloat, CGFloat, CGFloat)] = [
            (0.12, 0.1, 22), (0.44, 0.04, 14), (0.9, 0.06, 18), (0.08, 0.5, 14),
            (0.36, 0.42, 30), (0.94, 0.42, 12), (0.6, 0.94, 16), (0.06, 0.94, 20)
        ]
        ForEach(Array(spots.enumerated()), id: \.offset) { index, spot in
            let pulse = lively ? 0.75 + 0.25 * sin(time * 1.6 + Double(index) * 1.3) : 1
            IntroSparkle()
                .fill(index.isMultiple(of: 3) ? accent : color)
                .frame(width: spot.2, height: spot.2)
                .scaleEffect(pulse)
                .piece(at: CGPoint(x: w * spot.0, y: h * spot.1), tilt: 0, order: 1 + index % 4,
                       shown: shown, reduceMotion: reduceMotion, float: .zero)
        }
    }

    private func float(_ time: Double, _ seed: Double, _ amount: CGFloat) -> CGSize {
        guard lively else { return .zero }
        return CGSize(width: 0, height: amount * sin(time * 0.9 + seed * 1.7))
    }
}

private extension View {
    /// Çıkartmayı yerine koyar: sırası gelince küçükten, düz açıdan eğikliğine yaylanır.
    func piece(at point: CGPoint, tilt: Double, order: Int, shown: Bool,
               reduceMotion: Bool, float: CGSize) -> some View {
        self
            .scaleEffect(shown || reduceMotion ? 1 : 0.4)
            .rotationEffect(.degrees(shown || reduceMotion ? tilt : tilt - 18))
            .opacity(shown ? 1 : 0)
            .animation(reduceMotion ? .easeOut(duration: 0.2)
                       : MP.M.pop.delay(0.12 + Double(order) * 0.07), value: shown)
            .offset(float)
            .position(point)
    }
}
