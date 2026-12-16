import SwiftUI

/// İlk açılış: dört renkli tanıtım sayfası, sonra karşılama formu.
///
/// Karar (12 Aralık 2026, Batuhan): App Store'daki startup uygulamaları gibi cesur.
/// Her sayfa tek, doygun bir renk; dev Baloo başlık; büyük Ragi kenardan taşar;
/// beyaz çıkartmalar (çip, balon, kitap kapağı, madalyon) hafif eğik yüzer.
///
/// Geçişler (ikinci tur, 12 Aralık 2026, Batuhan "animasyon ve geçişler"):
/// - sayfa parmağı izler; zemin rengi kaydırırken bir sonrakine karışır, yazı
///   sayfadan yavaş, çıkartmalar hızlı kayar (derinlik),
/// - başlık kelime kelime yükselir, ilerleme çizgisi dolarak ilerler,
/// - aynı Ragi sayfadan sayfaya yürür, yeni sayfaya zıplayarak iner, dokununca sevinir,
/// - çıkartmaya dokununca sallanır (titreşim + parıltı sesi),
/// - "Başlayalım" rengi düğmeden yayarak karşılamaya geçer.
/// Reduce Motion: yalnızca çapraz geçiş; kaydırma, yüzme, zıplama yok.
struct IntroFlowView<Welcome: View>: View {
    @State private var page: IntroPage
    /// Sayfanın kaydırma payı (pt). Bırakınca ya da düğmeyle geçince sıfıra yaylanır.
    @State private var drag: CGFloat = 0
    @State private var revealed: Set<IntroPage>
    @State private var visited: Set<IntroPage> = []
    @State private var ragiCheer = false
    @State private var wipe = false
    @State private var wipeGrow = false
    /// Açılış anı (splash C): mor ekranda hilal belirir, parıltılar yanar, sonra
    /// ilk sayfa yerine oturur. Yalnızca ilk sayfadan başlarken, bir kez.
    @State private var opening: Bool
    @State private var wipeOrigin = CGPoint.zero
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
    /// Parmağı izleyen sayfalama; Reduce Motion ve görüntü testinde tek sayfa, çapraz geçiş.
    private var paging: Bool { !preview && !reduceMotion }
    private var compact: Bool { typeSize.isAccessibilitySize }
    private var playsAmbience: Bool { page == .narrator || page == .forest }

    init(start: IntroPage = .lamp, preview: Bool = false, reduceMotionOverride: Bool? = nil,
         onClose: (() -> Void)? = nil, @ViewBuilder welcome: @escaping () -> Welcome) {
        _page = State(initialValue: start)
        _revealed = State(initialValue: preview ? Set(IntroPage.allCases) : [])
        _opening = State(initialValue: start == .lamp && !preview)
        self.preview = preview
        self.reduceMotionOverride = reduceMotionOverride
        self.onClose = onClose
        self.welcome = welcome
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if page == .welcome {
                welcome()
                    .transition(.opacity)
            } else {
                story
                    .transition(.opacity)
            }

            if opening {
                IntroOpening(reduceMotion: reduceMotion)
                    .transition(.opacity)
            }

            if wipe {
                Circle()
                    .fill(MP.C.introPurple)
                    .frame(width: 80, height: 80)
                    .scaleEffect(wipeGrow ? 30 : 0.2)
                    .position(wipeOrigin)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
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
        .onAppear {
            guard !preview else { return }
            // Kaydırırken takılmasın: büyük resimler ve ilk masalın paketi şimdi,
            // arka planda hazırlanır.
            IntroImageCache.shared.prewarm(IntroImageCache.friendAssets + [IntroImageCache.coverAsset],
                                           longestPixels: 640)
            StoryRuntimeRouter.shared.prewarm()
            // Sesler ve dokunsal desen de (16 Aralık 2026): çevirme karesinde dosya açılmaz.
            MPSound.warmUp()
            MPHaptics.prepare()
        }
        .onChange(of: scenePhase) { _, _ in updateAmbience() }
        .onChange(of: settings.sounds) { _, enabled in
            if enabled { updateAmbience() } else { MPSound.stopAll() }
        }
        .onDisappear { MPSound.stopLoop() }
    }

    // MARK: - Tanıtım sayfaları

    private var story: some View {
        GeometryReader { proxy in
            let width = max(proxy.size.width, 1)
            ZStack(alignment: .top) {
                backdrop(width: width)

                VStack(spacing: 0) {
                    topBar
                        .opacity(opening ? 0 : 1)
                    pages(width: width)
                    MPButton(title: page == .forest ? IntroCopy.start : IntroCopy.next,
                             kind: .onColor, size: .hero, fullWidth: true) { advance() }
                        .accessibilityIdentifier("intro.next")
                        .background {
                            GeometryReader { button in
                                Color.clear
                                    .onAppear { wipeOrigin = button.frame(in: .global).center }
                                    .onChange(of: button.frame(in: .global)) { _, frame in wipeOrigin = frame.center }
                            }
                        }
                        .padding(.horizontal, MPSpacing.screenH)
                        .padding(.bottom, MPSpacing.lg)
                        .opacity(opening ? 0 : 1)
                        .offset(y: opening ? MPSpacing.xxxl : 0)
                        .zIndex(2)
                }
            }
            .contentShape(Rectangle())
            .gesture(swipe(width: width))
        }
    }

    /// Zemin: bu sayfanın rengi, üstünde kaydırılan komşunun rengi kaydırma oranında.
    private func backdrop(width: CGFloat) -> some View {
        let toward = IntroPage(rawValue: page.rawValue + (drag < 0 ? 1 : -1))
        let share = min(1, abs(drag) / width)
        return ZStack {
            page.background
            if let toward, toward != .welcome, drag != 0 {
                toward.background.opacity(share)
            }
        }
        .ignoresSafeArea()
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : nil, value: page)
    }

    private var topBar: some View {
        HStack(spacing: MPSpacing.md) {
            HStack(spacing: MPSpacing.xs) {
                ForEach(IntroPage.story) { step in
                    Capsule()
                        .fill(page.ink.opacity(0.28))
                        .overlay(alignment: .leading) {
                            Capsule()
                                .fill(page.ink)
                                .scaleEffect(x: filled(step) ? 1 : 0.001, anchor: .leading)
                        }
                        .frame(height: 5)
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.6), value: filled(step))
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
            Button { finish() } label: {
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

    private func filled(_ step: IntroPage) -> Bool {
        step.rawValue < page.rawValue || (step == page && revealed.contains(page))
    }

    /// Sayfalar yan yana; görünen sayfa ve iki komşusu çizilir.
    private func pages(width: CGFloat) -> some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack(alignment: .topLeading) {
                ragi(in: size, width: width)
                if paging {
                    ForEach(IntroPage.story.filter { abs($0.rawValue - page.rawValue) <= 1 }) { current in
                        let shift = CGFloat(current.rawValue - page.rawValue) * width + drag
                        pageContent(current, size: size, relative: shift / width)
                            .offset(x: shift)
                            .accessibilityHidden(current != page)
                    }
                } else {
                    pageContent(page, size: size, relative: 0)
                        .id(page)
                        .transition(.opacity)
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .frame(maxHeight: .infinity)
    }

    /// Bir sayfanın yazısı ve çıkartmaları. `relative`: sayfanın ekrana göre yeri
    /// (0 ortada, -1 solda, 1 sağda); yazı biraz geride, çıkartmalar biraz önde kalır.
    private func pageContent(_ current: IntroPage, size: CGSize, relative: CGFloat) -> some View {
        let shown = revealed.contains(current)
        let ragi = IntroStage.ragiWidth(size, compact: compact)
        return VStack(alignment: .leading, spacing: 0) {
            // Yazı sayfasından biraz geride kayar ama kendi şeridinde kırpılır:
            // komşu sayfanın başlığı bu sayfaya hiç taşmaz, kayarken solar.
            textBlock(current, shown: shown)
                .offset(x: -relative * size.width * 0.18)
                .opacity(1 - min(abs(relative), 1) * 0.6)
                .frame(width: size.width, alignment: .leading)
                .clipped()
                .zIndex(1)
            GeometryReader { stage in
                IntroStage(page: current, size: stage.size, ragi: ragi, shown: shown,
                           lively: lively && current == page, reduceMotion: reduceMotion, compact: compact)
                    .offset(x: relative * size.width * 0.35)
                    .accessibilityHidden(true)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    private func textBlock(_ current: IntroPage, shown: Bool) -> some View {
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            IntroHeadline(key: IntroCopy.title(current), compact: compact, shown: shown, reduceMotion: reduceMotion)
                .foregroundStyle(current.ink)
                .accessibilityFocused($focusedPage, equals: current)
            if let body = IntroCopy.body(current) {
                Text(LocalizedStringKey(body))
                    .font(MP.F.bodyLG(.semibold))
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                    .foregroundStyle(current.ink.opacity(0.86))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 320, alignment: .leading)
                    .modifier(Rise(shown: shown, delay: 0.3, reduceMotion: reduceMotion))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, MPSpacing.screenH)
        .padding(.top, compact ? MPSpacing.md : MPSpacing.xxl)
        .allowsHitTesting(false)
    }

    // MARK: - Ragi

    /// Ragi'nin sayfadaki yatay yeri. Lambada sağdan dışarıda bekler, beşlide soldan çıkar.
    private func ragiX(_ target: IntroPage, size: CGSize, ragi: CGFloat) -> CGFloat {
        switch target {
        case .hero: size.width - ragi * 0.48
        case .narrator: size.width - ragi * 0.42
        case .lamp: size.width + ragi
        case .forest, .welcome: -ragi
        }
    }

    /// Aynı Ragi bütün sayfalarda. Kaydırırken iki sayfadaki yeri arasında yürür;
    /// yeni sayfaya varınca kısa bir zıplamayla iner, dokununca sevinir.
    private func ragi(in size: CGSize, width: CGFloat) -> some View {
        let ragiWidth = IntroStage.ragiWidth(size, compact: compact)
        let height = ragiWidth / 0.87
        let toward = IntroPage(rawValue: page.rawValue + (drag < 0 ? 1 : -1)) ?? page
        let share = min(1, abs(drag) / width)
        let here = ragiX(page, size: size, ragi: ragiWidth)
        let there = ragiX(toward, size: size, ragi: ragiWidth)
        let x = here + (there - here) * share
        let pose = (share > 0.5 ? toward.ragi : nil) ?? page.ragi ?? toward.ragi
        let glow: Double = page == .narrator ? 1 - share : (toward == .narrator ? share : 0)
        return ZStack {
            // Anlatıcı sayfasında Ragi'nin arkasında yumuşak bir ışık dairesi.
            Circle()
                .fill(MP.C.introPaper.opacity(0.55))
                .frame(width: ragiWidth * 1.25, height: ragiWidth * 1.25)
                .scaleEffect(0.3 + 0.7 * glow)
                .opacity(glow)
            if let pose {
                MascotImage(mascot: pose, width: ragiWidth, act: ragiCheer ? .cheer : nil)
                    .id(pose)
                    .transition(.opacity)
                    .keyframeAnimator(initialValue: CGFloat.zero, trigger: page) { content, hop in
                        content.offset(y: -hop)
                    } keyframes: { _ in
                        KeyframeTrack {
                            LinearKeyframe(0, duration: 0.3)
                            SpringKeyframe(lively ? ragiWidth * 0.1 : 0, duration: 0.18, spring: .snappy)
                            SpringKeyframe(0, duration: 0.4, spring: .bouncy)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { cheer() }
            }
        }
        .frame(width: ragiWidth, height: height)
        .position(x: x, y: size.height - height / 2 + MPSpacing.lg)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : MP.M.pop, value: page)
        .accessibilityHidden(true)
    }

    private func cheer() {
        guard !ragiCheer, !preview else { return }
        MPHaptics.tap()
        MPSound.play(.ragi)
        ragiCheer = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.4))
            ragiCheer = false
        }
    }

    // MARK: - Gezinme

    private func swipe(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 16)
            .onChanged { gesture in
                guard paging, abs(gesture.translation.width) > abs(gesture.translation.height) else { return }
                var x = gesture.translation.width
                let target = IntroPage(rawValue: page.rawValue + (x < 0 ? 1 : -1))
                // İlk sayfanın solunda ve karşılamanın önünde kenar esner, gitmez.
                if target == nil || target == .welcome { x *= 0.3 }
                drag = x
                if let target, target != .welcome, abs(x) > 20, !revealed.contains(target) {
                    revealed.insert(target)
                }
            }
            .onEnded { gesture in
                let x = gesture.translation.width
                let flung = gesture.predictedEndTranslation.width
                let target = IntroPage(rawValue: page.rawValue + (x < 0 ? 1 : -1))
                let sideways = abs(x) > abs(gesture.translation.height)
                if !paging {
                    if let target, sideways, abs(x) > 60 { target == .welcome ? finish() : open(target) }
                    return
                }
                let commits = sideways && (abs(x) > width * 0.33 || abs(flung) > width * 0.6)
                guard let target, target != .welcome, commits else {
                    withAnimation(MP.M.pop) { drag = 0 }
                    return
                }
                open(target, width: width)
            }
    }

    private func advance() {
        guard let next = IntroPage(rawValue: page.rawValue + 1) else { return }
        if next == .welcome { finish() } else { open(next) }
    }

    private func open(_ target: IntroPage, width: CGFloat? = nil) {
        guard page != target, target != .welcome else { return }
        if !preview {
            MPHaptics.pageTurn()  // sayfa sesini de çalar; ayrıca çalınınca ses iki kez çalıyordu
        }
        let forward = target.rawValue > page.rawValue
        guard paging else {
            withAnimation(.easeInOut(duration: 0.2)) { page = target }
            return
        }
        // Sayfa değişir ve kaydırma payı aynı karede bir sayfa kayar: ekran yerinde
        // kalır, sonra yeni sayfaya yaylanır. Düğme de parmak da aynı yoldan geçer.
        let step = width ?? UIScreen.main.bounds.width
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) {
            drag += forward ? step : -step
            page = target
        }
        withAnimation(MP.M.pop) { drag = 0 }
    }

    /// Karşılamaya geçiş: renk düğmeden yayılır, form yerine oturur.
    private func finish() {
        guard page != .welcome else { return }
        if !preview {
            MPHaptics.pageTurn()  // sayfa sesini de çalar; ayrıca çalınınca ses iki kez çalıyordu
        }
        guard paging else {
            withAnimation(.easeInOut(duration: 0.2)) { page = .welcome }
            return
        }
        // Önce daire düğmenin üstünde belirir, sonra ekranı kaplar; altında karşılama
        // açılır ve mor çekilirken bandın moru yerinde kalır.
        wipe = true
        Task { @MainActor in
            await Task.yield()
            withAnimation(.easeIn(duration: 0.4)) { wipeGrow = true }
            try? await Task.sleep(for: .milliseconds(400))
            page = .welcome
            withAnimation(MP.M.slow) { wipe = false }
            wipeGrow = false
        }
    }

    private func pageOpened() async {
        if opening {
            if !preview { MPSound.play(.lamp) }
            do { try await Task.sleep(for: .milliseconds(reduceMotion ? 700 : 1500)) } catch { return }
            withAnimation(reduceMotion ? .easeInOut(duration: 0.3) : MP.M.slow) { opening = false }
            visited.insert(.lamp)
        }
        focusedPage = page
        if !revealed.contains(page) {
            do { try await Task.sleep(for: .milliseconds(90)) } catch { return }
            revealed.insert(page)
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

/// Açılış anı: lansman ekranının morunda hilal büyüyerek belirir, etrafında
/// parıltılar sırayla yanar. Yazı yok; ilk sayfanın başlığı ardından gelir.
private struct IntroOpening: View {
    let reduceMotion: Bool
    @State private var lit = false

    var body: some View {
        GeometryReader { proxy in
            let d = min(proxy.size.width * 0.42, 180)
            ZStack {
                MP.C.introPurple
                Circle()
                    .fill(MP.C.introMoon.opacity(0.18))
                    .frame(width: d * 1.9, height: d * 1.9)
                    .scaleEffect(lit ? 1 : 0.4)
                    .opacity(lit ? 1 : 0)
                IntroMoon(diameter: d)
                    .rotationEffect(.degrees(lit ? -12 : -40))
                    .scaleEffect(lit ? 1 : 0.3)
                    .opacity(lit ? 1 : 0)
                ForEach(0..<5) { index in
                    let angle = Double(index) * 72 - 90
                    let r = d * 0.95
                    IntroSparkle()
                        .fill(index.isMultiple(of: 2) ? MP.C.introStar : MP.C.introPaper)
                        .frame(width: index == 0 ? 26 : 16, height: index == 0 ? 26 : 16)
                        .scaleEffect(lit ? 1 : 0)
                        .offset(x: cos(angle * .pi / 180) * r, y: sin(angle * .pi / 180) * r)
                        .animation(reduceMotion ? nil : MP.M.pop.delay(0.35 + Double(index) * 0.08), value: lit)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .animation(reduceMotion ? .easeOut(duration: 0.2) : MP.M.pop, value: lit)
        .task { lit = true }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

private extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
}

/// Dev başlık: kelimeler sırayla aşağıdan yükselir. Erişilebilirlikte tek başlık.
private struct IntroHeadline: View {
    let key: String
    let compact: Bool
    let shown: Bool
    let reduceMotion: Bool
    @Environment(\.locale) private var locale

    var body: some View {
        let words = IntroCopy.localized(key, locale: locale).split(separator: " ").map(String.init)
        IntroWordFlow(spacing: compact ? 10 : 13, lineSpacing: compact ? -6 : -10) {
            ForEach(Array(words.enumerated()), id: \.offset) { index, word in
                Text(word)
                    .font(MP.F.introDisplay(compact))
                    .tracking(MP.tightTracking(54) * 2)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .modifier(Rise(shown: shown, delay: Double(index) * 0.07, reduceMotion: reduceMotion))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(LocalizedStringKey(key)))
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("intro.heading")
    }
}

/// Kelimeleri satıra dizen düzen; satır arası Baloo'nun geniş satır kutusunu sıkıştırır.
private struct IntroWordFlow: Layout {
    var spacing: CGFloat
    var lineSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let height = rows.reduce(0) { $0 + $1.height } + lineSpacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: rows.map(\.width).max() ?? 0, height: max(0, height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.items {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + lineSpacing
        }
    }

    private struct Row {
        var items: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let last = rows.count - 1
            let extra = rows[last].items.isEmpty ? size.width : size.width + spacing
            if rows[last].width + extra > width, !rows[last].items.isEmpty {
                rows.append(Row())
            }
            let current = rows.count - 1
            rows[current].width += rows[current].items.isEmpty ? size.width : size.width + spacing
            rows[current].height = max(rows[current].height, size.height)
            rows[current].items.append(index)
        }
        return rows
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
    /// Ragi'nin genişliği (ekranın Ragi katmanıyla aynı).
    let ragi: CGFloat
    let shown: Bool
    let lively: Bool
    let reduceMotion: Bool
    let compact: Bool

    var body: some View {
        // Süzülme ve parıltı ekranın kendi animasyonuyla (repeatForever): eskiden
        // TimelineView her karede bütün sahneyi yeniden kuruyordu, kaydırırken
        // takılmanın ana nedeni buydu (16 Aralık 2026).
        ZStack(alignment: .topLeading) {
            switch page {
            case .lamp: lamp()
            case .hero: hero()
            case .narrator: narrator()
            case .forest: forest()
            case .welcome: EmptyView()
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    /// Ragi'nin genişliği (sahne ve balon aynı ölçüyü kullanır).
    static func ragiWidth(_ size: CGSize, compact: Bool) -> CGFloat {
        min(size.width * (compact ? 0.42 : 0.66), size.height * 0.45)
    }

    private var w: CGFloat { size.width }
    private var h: CGFloat { size.height }

    // Lamba: dev hilal, parıltılar, tek çip.
    @ViewBuilder private func lamp() -> some View {
        let moon = min(w * 0.74, h * 0.82)
        IntroMoon(diameter: moon)
            .piece(at: CGPoint(x: w * 0.7, y: h * 0.5), tilt: -12, order: 0, shown: shown,
                   reduceMotion: reduceMotion, float: drift(0, 6))
        sparkles(color: MP.C.introPaper, accent: MP.C.introStar)
        if !compact, let chip = IntroCopy.chips(.lamp).first {
            IntroChip(symbol: chip.symbol, text: chip.text)
                .piece(at: CGPoint(x: w * 0.38, y: h * 0.8), tilt: -4, order: 3, shown: shown,
                       reduceMotion: reduceMotion, float: drift(2, 4))
        }
    }

    // Kahraman: eğik kitap kapağı (ad sırayla değişir), iki çip, Ragi'nin balonu.
    @ViewBuilder private func hero() -> some View {
        let card = min(w * 0.4, h * 0.46)
        IntroCyclingBookCard(width: card, lively: lively)
            .piece(at: CGPoint(x: w * 0.27, y: h * 0.42), tilt: -8, order: 0, shown: shown,
                   reduceMotion: reduceMotion, float: drift(1, 4))
        if !compact {
            let chips = IntroCopy.chips(.hero)
            if chips.count == 2 {
                IntroChip(symbol: chips[0].symbol, text: chips[0].text, tint: MPWorldTone.pink.deep)
                    .piece(at: CGPoint(x: w * 0.3, y: h * 0.06), tilt: -5, order: 2, shown: shown,
                           reduceMotion: reduceMotion, float: drift(3, 3))
                IntroChip(symbol: chips[1].symbol, text: chips[1].text, tint: MPWorldTone.pink.deep)
                    .piece(at: CGPoint(x: w * 0.25, y: h * 0.84), tilt: 4, order: 3, shown: shown,
                           reduceMotion: reduceMotion, float: drift(5, 3))
            }
            let ragiTop = h + MPSpacing.lg - ragi / 0.87
            IntroBubble(text: IntroCopy.heroBubble)
                .piece(at: CGPoint(x: w * 0.6, y: max(h * 0.2, ragiTop - MPSpacing.xxxl)),
                       tilt: 3, order: 4, shown: shown, reduceMotion: reduceMotion, float: drift(4, 3))
        }
    }

    // Anlatıcı: yumuşak ışık dairesi (Ragi'nin arkası), "15 dk" etiketi, çip, küçük ay.
    @ViewBuilder private func narrator() -> some View {
        IntroMinutesBadge(text: IntroCopy.minutes, diameter: min(w * 0.27, h * 0.3))
            .piece(at: CGPoint(x: w * 0.2, y: h * 0.26), tilt: -10, order: 1, shown: shown,
                   reduceMotion: reduceMotion, float: drift(0, 5))
        IntroMoon(diameter: min(w * 0.14, h * 0.16))
            .piece(at: CGPoint(x: w * 0.86, y: h * 0.08), tilt: -20, order: 2, shown: shown,
                   reduceMotion: reduceMotion, float: drift(2, 3))
        if !compact, let chip = IntroCopy.chips(.narrator).first {
            IntroChip(symbol: chip.symbol, text: chip.text)
                .piece(at: CGPoint(x: w * 0.3, y: h * 0.62), tilt: 4, order: 3, shown: shown,
                       reduceMotion: reduceMotion, float: drift(4, 4))
        }
        IntroSparkle()
            .fill(MP.C.introPurple)
            .frame(width: 26, height: 26)
            .piece(at: CGPoint(x: w * 0.42, y: h * 0.1), tilt: 0, order: 4, shown: shown,
                   reduceMotion: reduceMotion, float: drift(1, 3), tappable: false)
    }

    // Orman: beş arkadaş madalyonu, gece gökte parıltılar. Ragi bu karede yok.
    @ViewBuilder private func forest() -> some View {
        let d = min(w * 0.36, h * 0.38)
        let friends: [(String, MPWorldTone, CGPoint, Double, CGFloat)] = [
            ("profile_character_tarcin", .peach, CGPoint(x: 0.24, y: 0.22), -7, 1),
            ("profile_character_yildiz", .sky, CGPoint(x: 0.75, y: 0.18), 6, 0.9),
            ("profile_character_bogurtlen", .yellow, CGPoint(x: 0.5, y: 0.52), -2, 1.18),
            ("profile_character_kestane", .pink, CGPoint(x: 0.2, y: 0.8), 5, 0.92),
            ("profile_character_simit", .mint, CGPoint(x: 0.8, y: 0.78), -6, 1)
        ]
        sparkles(color: MP.C.introStar, accent: MP.C.introPaper)
        ForEach(Array(friends.enumerated()), id: \.offset) { index, friend in
            IntroFriendSticker(asset: friend.0, tone: friend.1, diameter: d * friend.4)
                .piece(at: CGPoint(x: w * friend.2.x, y: h * friend.2.y), tilt: friend.3, order: index,
                       shown: shown, reduceMotion: reduceMotion, float: drift(Double(index), 4))
        }
    }

    /// Sahneye serpilmiş parıltılar; canlıyken yavaşça büyüyüp küçülür.
    @ViewBuilder private func sparkles(color: Color, accent: Color) -> some View {
        let spots: [(CGFloat, CGFloat, CGFloat)] = [
            (0.12, 0.1, 22), (0.44, 0.04, 14), (0.9, 0.06, 18), (0.08, 0.5, 14),
            (0.36, 0.42, 30), (0.94, 0.42, 12), (0.6, 0.94, 16), (0.06, 0.94, 20)
        ]
        ForEach(Array(spots.enumerated()), id: \.offset) { index, spot in
            IntroSparkle()
                .fill(index.isMultiple(of: 3) ? accent : color)
                .frame(width: spot.2, height: spot.2)
                .modifier(IntroPulse(active: lively, delay: Double(index) * 0.45))
                .piece(at: CGPoint(x: w * spot.0, y: h * spot.1), tilt: 0, order: 1 + index % 4,
                       shown: shown, reduceMotion: reduceMotion, float: .still, tappable: false)
        }
    }

    /// Yavaş yukarı aşağı süzülme; her çıkartma kendi gecikmesiyle.
    private func drift(_ seed: Double, _ amount: CGFloat) -> IntroDrift {
        IntroDrift(amount: amount, delay: seed * 0.45, active: lively)
    }
}

/// Kapaktaki ad sırayla değişir; yalnızca kapak yeniden çizilir.
private struct IntroCyclingBookCard: View {
    let width: CGFloat
    let lively: Bool
    @State private var index = 0

    var body: some View {
        let names = IntroCopy.sampleNames
        IntroBookCard(name: names[index % names.count], width: width)
            .animation(MP.M.gated(MP.M.slow), value: index)
            .task(id: lively) {
                guard lively else { return }
                while !Task.isCancelled {
                    do { try await Task.sleep(for: .seconds(2.4)) } catch { return }
                    index += 1
                }
            }
    }
}

/// Çıkartmanın süzülmesi: ekranın kendi animasyonu, gövde yeniden kurulmaz.
struct IntroDrift: Equatable {
    var amount: CGFloat
    var delay: Double
    var active: Bool
    static let still = IntroDrift(amount: 0, delay: 0, active: false)
}

private struct IntroFloat: ViewModifier {
    let drift: IntroDrift
    @State private var up = false

    func body(content: Content) -> some View {
        content
            .offset(y: drift.active && drift.amount > 0 ? (up ? drift.amount : -drift.amount) : 0)
            .onAppear(perform: restart)
            .onChange(of: drift.active) { _, _ in restart() }
    }

    private func restart() {
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { up = false }
        guard drift.active, drift.amount > 0 else { return }
        withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true).delay(drift.delay)) {
            up = true
        }
    }
}

/// Parıltının yavaşça büyüyüp küçülmesi.
private struct IntroPulse: ViewModifier {
    let active: Bool
    let delay: Double
    @State private var small = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(active && small ? 0.6 : 1)
            .onAppear(perform: restart)
            .onChange(of: active) { _, _ in restart() }
    }

    private func restart() {
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { small = false }
        guard active else { return }
        withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true).delay(delay)) {
            small = true
        }
    }
}

private extension View {
    /// Çıkartmayı yerine koyar: sırası gelince küçükten, düz açıdan eğikliğine yaylanır.
    /// Dokununca sallanır (parıltılar hariç).
    func piece(at point: CGPoint, tilt: Double, order: Int, shown: Bool,
               reduceMotion: Bool, float: IntroDrift, tappable: Bool = true) -> some View {
        modifier(IntroPiece(point: point, tilt: tilt, order: order, shown: shown,
                            reduceMotion: reduceMotion, float: float, tappable: tappable))
    }
}

private struct IntroPiece: ViewModifier {
    let point: CGPoint
    let tilt: Double
    let order: Int
    let shown: Bool
    let reduceMotion: Bool
    let float: IntroDrift
    let tappable: Bool
    @State private var taps = 0

    func body(content: Content) -> some View {
        content
            .keyframeAnimator(initialValue: Wiggle(), trigger: taps) { view, wiggle in
                view.rotationEffect(.degrees(wiggle.angle)).scaleEffect(wiggle.scale)
            } keyframes: { _ in
                KeyframeTrack(\.angle) {
                    SpringKeyframe(reduceMotion ? 0 : -9, duration: 0.1)
                    SpringKeyframe(reduceMotion ? 0 : 7, duration: 0.12)
                    SpringKeyframe(reduceMotion ? 0 : -4, duration: 0.12)
                    SpringKeyframe(0, duration: 0.3, spring: .bouncy)
                }
                KeyframeTrack(\.scale) {
                    SpringKeyframe(reduceMotion ? 1 : 1.12, duration: 0.14)
                    SpringKeyframe(1, duration: 0.4, spring: .bouncy)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                guard tappable, shown else { return }
                taps += 1
                MPHaptics.selection()
                MPSound.play(.twinkle)
            }
            .allowsHitTesting(tappable)
            .scaleEffect(shown || reduceMotion ? 1 : 0.4)
            .rotationEffect(.degrees(shown || reduceMotion ? tilt : tilt - 18))
            .opacity(shown ? 1 : 0)
            .animation(reduceMotion ? .easeOut(duration: 0.2)
                       : MP.M.pop.delay(0.12 + Double(order) * 0.07), value: shown)
            .modifier(IntroFloat(drift: float))
            .position(point)
    }
}

private struct Wiggle {
    var angle: Double = 0
    var scale: CGFloat = 1
}
