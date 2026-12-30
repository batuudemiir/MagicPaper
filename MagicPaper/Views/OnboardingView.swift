import SwiftUI
import StoryEngine

/// İlk açılış, v2 (karar: 23 Aralık 2026, Batuhan: "onaylıyorum"). Sayfa yok, tek bir
/// dünya var: yazıdan düşen yıldızın yerinde bir tepe kabarır, Ragi tepeye atlar ve
/// sorar. "Devam" tepeyi tekerlek gibi döndürür, eski soru dönüp gider. Her cevap
/// çocuğun kitabına bir şey ekler: ad etikete, yaş mühre, arkadaş kapağa.
///
/// Ragi yalnız sorar: arkadaş sorusunda kitabı alıp sahneden çıkar (beşli ile aynı
/// karede durmaz). Hareketi Azalt'ta tepe dönmez, sahneler solarak değişir.
///
/// "Önce masal" (`MPRemoteFlags.storyBeforeAccount`, hukuk onayına kadar kapalı):
/// açıkken ad, yaş ve arkadaş burada sorulur, ilk masal girişten önce yazılır.
/// Dönen ebeveyn "Hesabım var" ile ad sorulmadan girişe gider (`MPWelcome.signInFirstKey`).
/// Kapalıyken: karşılama → giriş → onay → profil → ilk masal.
///
/// Akış ve arkadaş listesi `OnboardingStep.swift`, tepe ve parçaları `DesignSystem/World`.
struct OnboardingView: View {
    @Binding var isOnboardingComplete: Bool
    private let storyFirstOverride: Bool?
    private let preview: Bool
    private let reduceMotionOverride: Bool?
    private let replay: Bool
    private let onReplayComplete: (() -> Void)?

    @ObservedObject private var profileManager = ProfileManager.shared
    @ObservedObject private var settings = MPSettingsStore.shared
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.introFilmPlaying) private var filmPlaying
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.locale) private var locale

    // Cevaplar
    @State private var step: OnboardingStep
    @State private var name: String
    @State private var band: AgeBand?
    @State private var wheel: FriendWheel
    /// Yalnızca masalı yazılmış bantlar (ProfileCreationView ile aynı kaynak):
    /// ilk masal, içeriği olmayan bir bant yüzünden hata ekranına düşmesin.
    @State private var offeredBands: [AgeBand] = MPAgeRange.allCases.map(\.band)

    // Açılış ve karşılama
    @State private var opening: Bool
    @State private var written: CGFloat
    @State private var dotted: Bool
    @State private var logoStretch = false
    @State private var logoUp: Bool
    @State private var logoGone: Bool
    @State private var star: StarFlight = .hidden
    @State private var ragiDepth: CGFloat
    @State private var ragiOnTop: Bool
    @State private var greeted: Bool

    // Oyuncular
    @State private var pose: Mascot
    @State private var ragiHop = Hop()
    @State private var bookHop = Hop()
    @State private var line: String?
    @State private var bookLabel: String
    @State private var bookShown: Bool
    @State private var nameSettled: Bool
    @State private var letters: [FlyingLetter] = []
    /// Sahnenin boyu: harfler oradan uçar.
    @State private var sceneSize = CGSize.zero
    @State private var friendsHere: Bool
    /// Her arkadaşın kaç kez oynadığı, çarktaki sırasıyla.
    @State private var friendMoves: [Int: Int] = [:]
    @State private var shake = 0
    @State private var starting = false

    /// "Önce masal": ilk masal karşılamanın içinde yazılır ve okunur (Batuhan,
    /// 15 Aralık 2026). Ana sayfa arkada görünmez; masal kapanınca hesap gelir.
    @State private var firstStoryChild: FirstStoryChild?
    @FocusState private var nameFocused: Bool
    @AccessibilityFocusState private var headingFocused: Bool

    /// - Parameters:
    ///   - opening: yazı ve düşen yıldızla başlar (yalnız ilk kurulumda; öteki
    ///     açılışlarda perdeyi `LaunchSplashView` çizer).
    ///   - preview: görüntü testi ve ekran görüntüsü; örnek cevaplarla, yerine oturmuş.
    init(isOnboardingComplete: Binding<Bool>, storyFirstOverride: Bool? = nil, opening: Bool = false,
         start: OnboardingStep = .greeting, preview: Bool = false, reduceMotionOverride: Bool? = nil,
         replay: Bool = false, onReplayComplete: (() -> Void)? = nil) {
        _isOnboardingComplete = isOnboardingComplete
        self.storyFirstOverride = storyFirstOverride
        self.preview = preview
        self.reduceMotionOverride = reduceMotionOverride
        self.replay = replay
        self.onReplayComplete = onReplayComplete

        let plays = opening && !preview
        let sample = preview ? "Elif" : ""
        _step = State(initialValue: start)
        _name = State(initialValue: sample)
        _band = State(initialValue: preview && start.rawValue > OnboardingStep.name.rawValue ? AgeBandResolver.bands[1] : nil)
        _wheel = State(initialValue: FriendWheel(friends: preview ? WorldFriend.allCases : []))
        _opening = State(initialValue: plays)
        _written = State(initialValue: plays ? 0 : 1)
        _dotted = State(initialValue: !plays)
        _logoUp = State(initialValue: !plays)
        _logoGone = State(initialValue: preview || start != .greeting)
        _ragiDepth = State(initialValue: preview || start != .greeting ? 0 : 1.05)
        _ragiOnTop = State(initialValue: preview || start != .greeting)
        _greeted = State(initialValue: preview || start != .greeting)
        _pose = State(initialValue: start == .greeting ? .waving : .front)
        _bookLabel = State(initialValue: sample)
        _bookShown = State(initialValue: start != .greeting)
        _nameSettled = State(initialValue: preview)
        _friendsHere = State(initialValue: preview && start == .friend)
    }

    // MARK: - Türetilenler

    private var storyFirst: Bool { storyFirstOverride ?? MPFeatures.storyBeforeAccount }
    private var reduceMotion: Bool { reduceMotionOverride ?? systemReduceMotion }
    private var compact: Bool { typeSize.isAccessibilitySize }
    private var animates: Bool { !preview && !holdsStill }
    private var lively: Bool {
        guard animates, !reduceMotion, !filmPlaying, scenePhase == .active, firstStoryChild == nil else { return false }
        #if DEBUG
        // UI testleri sürekli hareket eden ekranda durgunluk beklerken takılır.
        if MPDebugLaunch.onboardingStill { return false }
        #endif
        return true
    }

    private var flow: [OnboardingStep] {
        OnboardingStep.flow(storyFirst: storyFirst, asksFriend: !wheel.friends.isEmpty)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var sky: Color { step.sky(friend: wheel.chosen) }

    private func text(_ key: String) -> String { MPAppLanguage.interfaceText(key, locale: locale) }
    private func text(_ key: String, _ value: String) -> String {
        MPAppLanguage.interfaceFormat(key, locale: locale, value)
    }

    private func owned(_ name: String) -> String { OnboardingCopy.owned(name, locale: locale) }

    /// Ragi'nin (ya da arkadaş sorusunun) o anki sözü; ekran okuyucunun başlığı.
    private var question: String {
        switch step {
        case .greeting: text(storyFirst ? OnboardingCopy.promise : OnboardingCopy.accountFirst)
        case .name: nameSettled && !trimmedName.isEmpty
            ? text(OnboardingCopy.nameSettled, trimmedName) : text(OnboardingCopy.nameQuestion)
        case .age: band.map { text(OnboardingCopy.ageSettled, "\($0.lowerBound)-\($0.upperBound)") }
            ?? text(OnboardingCopy.ageQuestion, trimmedName)
        case .friend: text(OnboardingCopy.friendQuestion, owned(trimmedName))
        }
    }

    private var buttonTitle: String {
        switch step {
        case .greeting: text(OnboardingCopy.start)
        case .name: text(OnboardingCopy.next)
        case .age: text(band != nil && wheel.friends.isEmpty ? OnboardingCopy.write : OnboardingCopy.next)
        case .friend: text(OnboardingCopy.friendComes, wheel.chosen.name)
        }
    }

    private var answered: Bool {
        switch step {
        case .greeting, .friend: true
        case .name: !trimmedName.isEmpty
        case .age: band != nil
        }
    }

    // MARK: - Görünüm

    var body: some View {
        GeometryReader { outer in
            let insets = outer.safeAreaInsets
            GeometryReader { full in
                if compact {
                    compactScene(size: full.size, insets: insets)
                } else {
                    scene(size: full.size, insets: insets)
                }
            }
            .onGeometryChange(for: CGSize.self) { $0.size } action: { sceneSize = $0 }
            .ignoresSafeArea()
        }
        .ignoresSafeArea(.keyboard)
        .background(sky.ignoresSafeArea())
        .onAppear {
            offeredBands = MPAgeRange.authored(StoryChoiceSources.current.authoredBands()).map(\.band)
        }
        .task(id: filmPlaying) { await begin() }
        .task(id: step) { await arrive() }
        // Ad yazılırken her yaşın arkadaşları arka planda hazırlanır: yaşa
        // dokununca bütün kitaplar taranıyor ve ekran bekliyordu (23 Aralık 2026).
        .task(id: step == .name) {
            guard step == .name else { return }
            for band in offeredBands { await OfflineStoryService.shared.warmChoices(forAge: band.upperBound) }
        }
        .onChange(of: name) { old, new in nameChanged(from: old, to: new) }
        .onChange(of: nameFocused) { _, focused in if focused { reopenName() } else { settleName() } }
        .onDisappear { MPSound.stopLoop() }
        .fullScreenCover(item: $firstStoryChild, onDismiss: finishAfterFirstStory) { child in
            OnboardingFirstStoryView(child: child, reduceMotion: reduceMotion) { firstStoryChild = nil }
        }
    }

    /// Tepenin ekrandaki yeri; açılışta ekranın altında.
    private func hillTop(_ size: CGSize) -> CGFloat {
        size.height * (opening && !reduceMotion ? 1.05 : step.hillTop)
    }

    private func scene(size: CGSize, insets: EdgeInsets) -> some View {
        let geometry = HillGeometry(size: size)
        let top = hillTop(size)
        return ZStack(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                HillWorld(top: top, turn: reduceMotion ? 0 : turn, sky: sky, hill: step.hill,
                          plants: !opening, lively: lively)
                    .id(reduceMotion ? step : .greeting)
                    .transition(.opacity)
                logo(size: size)
                actors(size: size, geometry: geometry, top: top)
                if step == .name, nameFocused { emptySpace(size: size) }
                ForEach(shownSteps) { shown in
                    panel(shown, size: size, geometry: geometry)
                        .frame(width: size.width, height: size.height, alignment: .top)
                        .onHillWheel(offset: offset(of: shown), top: top, geometry: geometry, reduceMotion: reduceMotion)
                }
                ForEach(letters) { FlyingLetterView(letter: $0) }
            }
            .phaseAnimator([0.0, 7, -5, 2, 0], trigger: shake) { view, y in
                view.offset(y: y)
            } animation: { _ in .easeInOut(duration: 0.06) }

            bubble(size: size)
            bottom(insets: insets)
                .frame(width: size.width, height: size.height, alignment: .bottom)
            topBar(insets: insets)
                .frame(width: size.width)
        }
        .frame(width: size.width, height: size.height)
    }

    private var turn: Double {
        Double(step.rawValue) * HillGeometry.step + (step == .friend ? wheel.angle : 0)
    }

    /// Önde duran soru ve komşuları: gelen sağdan, giden sola döner.
    private var shownSteps: [OnboardingStep] {
        reduceMotion ? [step] : flow.filter { abs(offset(of: $0)) <= 1 }
    }

    private func offset(of other: OnboardingStep) -> Int { other.rawValue - step.rawValue }

    // MARK: Üst çubuk

    private func topBar(insets: EdgeInsets) -> some View {
        HStack(spacing: MP.S.x3) {
            if replay {
                barButton("xmark", label: "Kapat") { onReplayComplete?() }
            } else if step != .greeting {
                barButton("chevron.left", label: "Geri", action: back)
            }
            if step != .greeting {
                JellyProgressBar(progress: step.progress)
                    .transition(.move(edge: .top).combined(with: .opacity))
            } else {
                Spacer(minLength: 0)
            }
            barButton(settings.sounds ? "speaker.wave.2.fill" : "speaker.slash.fill",
                      label: settings.sounds ? "Sesler açık" : "Sesler kapalı") {
                settings.sounds.toggle()
                if !settings.sounds { MPSound.stopAll() }
            }
        }
        .foregroundStyle(step.ink)
        .mpClearsWindowButtons(after: MP.S.x3)
        .padding(.horizontal, MP.S.x3)
        .padding(.top, max(insets.top, MP.S.x2))
        .opacity(opening ? 0 : 1)
    }

    @ViewBuilder
    private func barButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        if filmPlaying {
            // Film üstteyken düğme yok, yeri dursun: bkz. `bottom`.
            Color.clear.frame(width: MPSize.minTouchParent, height: MPSize.minTouchParent)
        } else {
            Button(action: action) {
                MPIcon(icon, size: MP.G.sm)
                    .frame(width: MPSize.minTouchParent, height: MPSize.minTouchParent)
                    .contentShape(Rectangle())
            }
            .buttonStyle(MPPressStyle())
            .accessibilityLabel(LocalizedStringKey(label))
            .transition(.identity)
        }
    }

    // MARK: Alt düğme

    /// Film oynarken hiç kurulmaz: `accessibilityHidden` yetmiyordu, ekran okuyucunun
    /// ağacında filmin altındaki düğme duruyordu (iOS 26.5, 26 Aralık 2026).
    @ViewBuilder
    private func bottom(insets: EdgeInsets) -> some View {
        if !filmPlaying { controls(insets: insets).transition(.identity) }
    }

    private func controls(insets: EdgeInsets) -> some View {
        VStack(spacing: MP.S.x2) {
            MPButton(title: buttonTitle, size: .hero, fullWidth: true, chunky: true, action: advance)
                .disabled(!answered)
                // Kapalı düğme griye döner; masal açılırken renk kalsın, dokunuş kesilsin.
                .allowsHitTesting(!starting)
                .accessibilityIdentifier("onboarding.start")
            if step == .greeting {
                VStack(spacing: MP.S.x1) {
                    if storyFirst && !replay {
                        // Dönen ebeveyn adı yeniden yazmaz: çocuklar hesaptan gelir.
                        // Sarı tepede mor yazı soluk kalıyor, mürekkep okunuyor.
                        Button(action: signInFirst) {
                            Text(LocalizedStringKey(OnboardingCopy.haveAccount))
                                .mpText(.cardTitle)
                                .foregroundStyle(MP.C.introInk)
                                .multilineTextAlignment(.center)
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(MPPressStyle())
                    }
                    Text(LocalizedStringKey(OnboardingCopy.trust))
                        .mpText(.footnote)
                        .foregroundStyle(MP.C.introInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .transition(.opacity)
            }
        }
        .frame(maxWidth: 480)
        .padding(.horizontal, MP.S.x6)
        .padding(.bottom, max(insets.bottom, MP.S.x3) + MP.S.x1)
        .offset(y: greeted || compact ? 0 : 280)
        .opacity(greeted || compact ? 1 : 0)
        // Ragi selam vermeden düğme ekranın altında bekler; ekran okuyucu da görmesin.
        .accessibilityHidden(!(greeted || compact))
    }

    // MARK: Yazı ve yıldız

    private func logo(size: CGSize) -> some View {
        let width = min(size.width - MPSpacing.screenH * 2, 340)
        let height = width * WordmarkPaths.aspect
        let starSize = WordmarkPaths.dotSize * width * 1.15
        let dot = CGPoint(x: size.width / 2 + (WordmarkPaths.dot.x - 0.5) * width,
                          y: size.height / 2 - height / 2 + WordmarkPaths.dot.y * width)
        return ZStack(alignment: .topLeading) {
            MPHandwrittenWordmark(progress: written, dotted: dotted, reduceMotion: reduceMotion, tone: .onColor)
                .frame(width: width, height: height)
                .scaleEffect(x: logoStretch ? 1.05 : 1, y: logoStretch ? 0.87 : 1, anchor: .bottom)
                .scaleEffect(logoUp ? 0.62 : 1)
                .position(x: size.width / 2, y: size.height * (logoUp ? 0.165 : 0.5))
                .opacity(step == .greeting && !logoGone ? 1 : 0)
            if star != .hidden {
                IntroSparkle()
                    .fill(MP.C.introStar)
                    .frame(width: starSize, height: starSize)
                    .rotationEffect(.degrees(star == .resting ? 0 : star == .up ? 120 : 300))
                    .scaleEffect(star == .fallen ? 1.5 : 1)
                    .position(x: star == .fallen ? size.width / 2 : dot.x,
                              y: star == .fallen ? size.height * 1.02 : dot.y - (star == .up ? size.height * 0.16 : 0))
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    // MARK: Oyuncular: Ragi, kitap, arkadaşlar

    @ViewBuilder
    private func actors(size: CGSize, geometry: HillGeometry, top: CGFloat) -> some View {
        if step == .friend || friendsHere {
            friendRing(size: size, geometry: geometry, top: top)
        }
        // Beşli ile Ragi aynı karede durmaz: arkadaşlar gelince Ragi sahnede yoktur.
        if !friendsHere && !opening {
            if bookShown { book(size: size, geometry: geometry, top: top) }
            ragi(size: size, geometry: geometry, top: top)
        }
    }

    private func ragi(size: CGSize, geometry: HillGeometry, top: CGFloat) -> some View {
        let big = min(size.width * 0.72, size.height * 0.35)
        let small = min(size.width * 0.4, size.height * 0.19)
        let height = big / 0.87
        let x: CGFloat = switch step {
        case .greeting: size.width / 2
        case .name, .age: size.width * 66 / 282
        case .friend: size.width * 1.35
        }
        let feet = geometry.rimY(x: x, top: top) + 3
        return ZStack {
            GroundShadow(width: big * 0.6)
                .position(x: big / 2, y: height)
                .opacity(ragiOnTop ? 1 : 0)
            MascotImage(mascot: pose, width: big, act: lively ? nil : .still)
                .frame(width: big, height: height, alignment: .bottom)
                .hops(ragiHop)
        }
        .frame(width: big, height: height)
        .scaleEffect(step == .greeting ? 1 : small / big, anchor: .bottom)
        .position(x: x, y: feet - height / 2 + ragiDepth * height)
        .frame(width: size.width, height: size.height)
        .mask { AboveHill(top: top, geometry: geometry, open: ragiOnTop) }
        .id(reduceMotion ? step : .greeting)
        .transition(.opacity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func book(size: CGSize, geometry: HillGeometry, top: CGFloat) -> some View {
        let big = min(size.width * 0.41, size.height * 0.19)
        let small = PageWidth.onboardingBook(size)
        let central = step == .name && nameSettled && !trimmedName.isEmpty
        let x: CGFloat = switch step {
        case .greeting, .name, .age: central ? size.width * 0.51 : size.width * 212 / 282
        case .friend: size.width * 1.4
        }
        let bottom = central ? size.height * 0.835 : geometry.rimY(x: x, top: top) + 4
        let height = GrowingBook<EmptyView>.height(width: big)
        let grown = band.flatMap { offeredBands.firstIndex(of: $0) }.map { CGFloat($0 + 1) * 0.45 } ?? 0
        return ZStack {
            GroundShadow(width: big * 1.05).position(x: big / 2, y: height)
            GrowingBook(label: owned(bookLabel), width: big,
                        seal: band.map { "\($0.lowerBound)-\($0.upperBound)" }, thickness: grown)
                .rotationEffect(.degrees(3))
                .hops(bookHop)
        }
        .frame(width: big, height: height)
        .scaleEffect(central ? 1 : small / big, anchor: .bottom)
        .position(x: x, y: bottom - height / 2)
        .id(reduceMotion ? step : .greeting)
        .transition(reduceMotion ? .opacity : .scale(scale: 0.01, anchor: UnitPoint(x: x / size.width, y: bottom / size.height)))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func friendRing(size: CGSize, geometry: HillGeometry, top: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(reduceMotion ? [wheel.index] : wheel.visible, id: \.self) { i in
                if let friend = wheel.friend(at: i) {
                    let height = friend.stature * size.height
                    let angle = reduceMotion ? 0 : (Double(i) - wheel.position) * FriendWheel.gap + (friendsHere ? 0 : 0.8)
                    ZStack {
                        GroundShadow(width: height * 0.42).position(x: size.width / 2, y: top + 2)
                        FriendFigure(friend: friend, height: height, move: friendMoves[i, default: 0],
                                     lively: lively && abs(Double(i) - wheel.position) < 1.5)
                            .position(x: size.width / 2, y: top + 3 - height / 2)
                    }
                    .frame(width: size.width, height: size.height)
                    .rotationEffect(.radians(angle), anchor: geometry.anchor(top: top))
                    .transition(.opacity)
                }
            }
        }
        .opacity(friendsHere ? 1 : 0)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    // MARK: Balon

    @ViewBuilder
    private func bubble(size: CGSize) -> some View {
        if step != .friend, let line = line ?? (preview ? question : nil) {
            let greeting = step == .greeting
            WorldBubble(text: line, tail: greeting ? 86 : 26, animated: animates && !reduceMotion)
                .frame(maxWidth: size.width * (greeting ? 0.74 : 0.58), alignment: greeting ? .center : .leading)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("onboarding.heading")
                .accessibilityFocused($headingFocused)
                .padding(.leading, greeting ? 0 : size.width * 0.38)
                .frame(width: size.width, height: size.height * (greeting ? 0.285 : 0.235),
                       alignment: greeting ? .bottom : .bottomLeading)
                .id(step)
                .transition(.opacity)
        }
    }

    // MARK: Sorular

    @ViewBuilder
    private func panel(_ shown: OnboardingStep, size: CGSize, geometry: HillGeometry) -> some View {
        switch shown {
        case .greeting:
            Color.clear.allowsHitTesting(false)
        case .name:
            nameField
                .padding(.horizontal, answerGutter(size))
                .padding(.top, nameFieldTop(size))
        case .age:
            VStack(spacing: MP.S.x3) {
                AgeCakes(bands: offeredBands, selected: band, animated: animates && !reduceMotion, onSelect: choose)
                bandsNote
            }
            .padding(.horizontal, answerGutter(size))
            .padding(.top, size.height * 0.49)
        case .friend:
            friendPanel(size: size)
        }
    }

    private func nameFieldTop(_ size: CGSize) -> CGFloat { size.height * 0.45 }

    /// Klavye açıkken boşluğa dokunmak onu kapatır. Karar dokunulan yere göre verilir:
    /// ad alanının kenarına gelen dokunuş da buraya düşebiliyor ve klavye kapanıyordu.
    private func emptySpace(size: CGSize) -> some View {
        let top = nameFieldTop(size)
        let field = (top - MP.S.x2)...(top + MPSize.inputHeight + MP.S.x2)
        return Color.clear
            .frame(width: size.width, height: size.height)
            .contentShape(Rectangle())
            .onTapGesture(coordinateSpace: .local) { point in
                if !field.contains(point.y) { nameFocused = false }
            }
            .accessibilityHidden(true)
    }

    private var nameField: some View {
        MPTextField(label: nil, placeholder: "Çocuğun adı", text: $name)
            .focused($nameFocused)
            .accessibilityIdentifier("onboarding.childName")
            .textContentType(.givenName)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .onSubmit { nameFocused = false }
            .accessibilityLabel("Çocuğun adı")
    }

    @ViewBuilder private var bandsNote: some View {
        if offeredBands.count < MPAgeRange.allCases.count {
            Text("Şimdilik \(offeredBands.first?.lowerBound ?? 3)-\(offeredBands.last?.upperBound ?? 6) yaş için masal yazıyoruz, "
                 + "daha büyük yaşların masalları hazırlanıyor.")
                .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Cevap kutularının yan boşluğu: geniş ekranda ad alanı kenardan kenara uzamaz.
    private func answerGutter(_ size: CGSize) -> CGFloat {
        max(MP.S.x6, PageWidth.gutter(size.width))
    }

    private func friendPanel(size: CGSize) -> some View {
        ZStack(alignment: .top) {
            Color.clear.contentShape(Rectangle())
                // Yarıda kesilen kaydırmada çark arada kalmaz.
                .mpGesture(wheelDrag(width: size.width)) { if wheel.pull != 0 { turnWheel(0) } }
                .onTapGesture { playFriend(after: 0) }
                .accessibilityHidden(true)
            Text(verbatim: question)
                .mpText(.page)
                .foregroundStyle(MP.C.introInk)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, MP.S.x6)
                .padding(.top, size.height * 0.13)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("onboarding.friendHeading")
                .accessibilityFocused($headingFocused)
                .allowsHitTesting(false)
            friendCaption
                .padding(.horizontal, MP.S.x4)
                .padding(.top, size.height * 0.665)
        }
    }

    private var friendCaption: some View {
        HStack(alignment: .center, spacing: MP.S.x2) {
            MPCircleButton(systemImage: "chevron.left", accessibilityLabel: "Önceki arkadaş",
                           size: MPSize.minTouchParent) { turnWheel(-1) }
            VStack(spacing: MP.S.x1) {
                Text(verbatim: wheel.chosen.name)
                    .mpText(.page).foregroundStyle(MP.C.introInk)
                ZStack(alignment: .top) {
                    // Kısa cümle de iki satır yer tutar: oklar parmağın altından kaymaz.
                    Text(verbatim: " \n ").hidden()
                    Text(LocalizedStringKey(LittleCreationCopy.intro(for: wheel.chosen.companionID, name: wheel.chosen.name).text))
                        .foregroundStyle(MPColor.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .mpText(.supporting)
                HStack(spacing: MP.S.x2) {
                    ForEach(wheel.friends) { friend in
                        let on = friend == wheel.chosen
                        Capsule()
                            .fill(on ? MP.C.introPurple : MP.C.World.edgeLilac)
                            .frame(width: on ? 20 : 8, height: 8)
                    }
                }
                .padding(.top, MP.S.x1)
                .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity)
            .id(wheel.index)
            .transition(.opacity)
            .accessibilityElement(children: .combine)
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: turnWheel(1)
                case .decrement: turnWheel(-1)
                @unknown default: break
                }
            }
            MPCircleButton(systemImage: "chevron.right", accessibilityLabel: "Sonraki arkadaş",
                           size: MPSize.minTouchParent) { turnWheel(1) }
        }
    }

    // MARK: En büyük yazı boyları

    /// Erişilebilirlik boylarında dünya sadeleşir: üstte gök, altta tepenin kâğıdında
    /// kaydırılan soru, cevap ve düğme. Ragi, kitap ve balon yok, sözler başlık olur.
    private func compactScene(size: CGSize, insets: EdgeInsets) -> some View {
        ZStack(alignment: .top) {
            HillWorld(top: size.height * 0.16, turn: 0, sky: sky, hill: step.hill, plants: false, lively: false)
            VStack(spacing: 0) {
                topBar(insets: insets)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: MP.S.x6) {
                        Text(verbatim: question)
                            .mpText(.page)
                            .foregroundStyle(MP.C.introInk)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("onboarding.heading")
                            .accessibilityFocused($headingFocused)
                        switch step {
                        case .greeting: EmptyView()
                        case .name: nameField
                        case .age:
                            AgeCakes(bands: offeredBands, selected: band, animated: false, onSelect: choose)
                            bandsNote
                        case .friend:
                            FriendFigure(friend: wheel.chosen, height: 150, lively: false)
                            friendCaption
                        }
                        bottom(insets: insets)
                    }
                    .padding(.horizontal, MP.S.x4)
                    .padding(.top, size.height * 0.12)
                }
                .scrollDismissesKeyboard(.interactively)
                .id(step)
                .transition(.opacity)
            }
        }
        .frame(width: size.width, height: size.height)
    }

    // MARK: - Akış

    private func pause(_ milliseconds: Int) async -> Bool {
        do { try await Task.sleep(for: .milliseconds(milliseconds)) } catch { return false }
        return true
    }

    /// Ekran açılınca bir kez: sesler, masal paketi, sonra yazı ve karşılama.
    private func begin() async {
        guard animates else { return }
        StoryRuntimeRouter.shared.prewarm()
        MPSound.warmUp()
        MPHaptics.prepare()
        guard !filmPlaying, step == .greeting, !greeted else { return }
        if opening { await playOpening() }
        // Açılış perdesi çekilmeden Ragi başlamaz.
        while LaunchSplashCurtain.isUp { guard await pause(80) else { return } }
        guard !Task.isCancelled else { return }
        await playGreeting()
    }

    /// Yazı kalemle yazılır, i'nin yıldızı sıçrar ve düşer; düştüğü yerde tepe kabarır.
    private func playOpening() async {
        MPSound.play(.lamp)
        await Task.yield()
        if reduceMotion {
            withAnimation(MP.M.base) { written = 1; dotted = true }
            guard await pause(500) else { return }
            withAnimation(MP.M.slow) { logoUp = true; opening = false }
            return
        }
        guard await pause(40) else { return }
        withAnimation(MP.M.pen(LaunchSplashView.writing)) { written = 1 }
        guard await pause(Int(LaunchSplashView.writing * 1000) - 80) else { return }
        dotted = true
        guard await pause(370) else { return }
        withAnimation(MP.M.base) { logoStretch = true }
        guard await pause(180) else { return }
        star = .resting
        dotted = false
        await Task.yield()
        withAnimation(MP.M.Hill.jelly) { logoStretch = false }
        withAnimation(.easeOut(duration: 0.18)) { star = .up }
        guard await pause(140) else { return }
        withAnimation(MP.M.slow) { logoUp = true }
        guard await pause(40) else { return }
        withAnimation(.easeIn(duration: 0.28)) { star = .fallen }
        guard await pause(280) else { return }
        star = .hidden
        withAnimation(MP.M.pop) { opening = false }
    }

    /// Ragi tepenin ardından bakar, çömelir, tepeye atlar ve kendini tanıtır.
    private func playGreeting() async {
        MPSound.play(.welcome)
        if reduceMotion || compact {
            pose = .waving
            ragiDepth = 0
            ragiOnTop = true
            withAnimation(MP.M.base) { greeted = true; logoGone = true; line = text(OnboardingCopy.hello) }
            headingFocused = true
            guard await pause(1200), step == .greeting else { return }
            line = question
            return
        }
        pose = .front
        guard await pause(550) else { return }
        withAnimation(MP.M.pop) { ragiDepth = 0.5 }
        guard await pause(870) else { return }
        withAnimation(.easeOut(duration: 0.2)) { ragiDepth = 0.62; logoGone = true }
        guard await pause(200) else { return }
        withAnimation(.easeOut(duration: 0.28)) { ragiDepth = -0.3 }
        guard await pause(270) else { return }
        ragiOnTop = true
        withAnimation(.easeIn(duration: 0.2)) { ragiDepth = 0 }
        guard await pause(200) else { return }
        // Yere basış: tek vuruş, tek ses.
        ragiHop.jump(0)
        pose = .waving
        MPHaptics.tap()
        MPSound.play(.ragi)
        guard await pause(280), step == .greeting else { return }
        line = text(OnboardingCopy.hello)
        withAnimation(MP.M.pop) { greeted = true }
        guard await pause(1120), step == .greeting else { return }
        line = question
        headingFocused = true
    }

    /// Yeni durak yerine otururken: balon, kitap ve arkadaşlar.
    private func arrive() async {
        guard animates, step != .greeting else { return }
        switch step {
        case .greeting:
            break
        case .name:
            guard await pause(reduceMotion ? 50 : 420) else { return }
            withAnimation(reduceMotion ? MP.M.base : MP.M.pop) { bookShown = true }
            guard await pause(reduceMotion ? 50 : 420) else { return }
            pose = .front
            line = question
            headingFocused = true
            if trimmedName.isEmpty, !UIAccessibility.isVoiceOverRunning {
                guard await pause(300) else { return }
                nameFocused = true
            }
        case .age:
            guard await pause(reduceMotion ? 50 : 850) else { return }
            pose = .front
            line = question
            headingFocused = true
        case .friend:
            // Önce Ragi kitabı alıp çıkar, sonra arkadaşlar gelir.
            guard await pause(reduceMotion ? 50 : 600) else { return }
            guard step == .friend, !starting else { return }
            withAnimation(reduceMotion ? MP.M.base : MP.M.Hill.settle) { friendsHere = true }
            headingFocused = true
            playFriend(after: 420)
        }
    }

    private func advance() {
        guard answered, !starting else { return }
        nameFocused = false
        guard let next = step.next(in: flow) else {
            if replay { onReplayComplete?() } else { finish() }
            return
        }
        open(next)
    }

    private func back() {
        guard let previous = step.previous(in: flow) else { return }
        guard !starting else { return }
        nameFocused = false
        guard step == .friend, animates else { open(previous); return }
        // Arkadaşlar çekilmeden Ragi dönmez.
        starting = true
        withAnimation(reduceMotion ? MP.M.base : .easeIn(duration: 0.3)) { friendsHere = false }
        Task { @MainActor in
            _ = await pause(320)
            starting = false
            open(previous)
        }
    }

    private func open(_ target: OnboardingStep) {
        line = nil
        MPHaptics.pageTurn()  // sayfa sesini de çalar
        if reduceMotion {
            pose = .front
            withAnimation(MP.M.base) { step = target }
            return
        }
        pose = .walking
        if target != .greeting { ragiHop.jump(target == .name ? 46 : 60, steps: 3) }
        if target == .age { bookHop.jump(60) }
        withAnimation(MP.M.Hill.roll) { step = target }
        if target == .greeting { pose = .waving; line = question }
    }

    // MARK: Ad

    private func nameChanged(from old: String, to new: String) {
        guard step == .name else { return }
        nameSettled = false
        let grew = new.count == old.count + 1 && new.hasPrefix(old) && !trimmedName.isEmpty
        guard grew, animates, !reduceMotion, !compact, let last = new.last, !last.isWhitespace else {
            bookLabel = trimmedName
            return
        }
        let size = sceneSize
        let geometry = HillGeometry(size: size)
        let x = size.width * 212 / 282
        let letter = FlyingLetter(
            text: String(last),
            from: CGPoint(x: min(answerGutter(size) + 28 + CGFloat(new.count) * 10, size.width * 0.8), y: size.height * 0.45 + MPSize.inputHeight / 2),
            to: CGPoint(x: x, y: geometry.rimY(x: x, top: size.height * OnboardingStep.name.hillTop) - PageWidth.onboardingBook(size) * 1.06))
        letters.append(letter)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(FlyingLetter.flight))
            letters.removeAll { $0.id == letter.id }
            bookLabel = trimmedName
            bookHop.jump(0)
            ragiHop.jump(9)
        }
    }

    /// Alana dönülünce kitap yerine gider, soru yeniden sorulur.
    private func reopenName() {
        guard step == .name, nameSettled else { return }
        withAnimation(reduceMotion ? MP.M.base : MP.M.Hill.settle) { nameSettled = false }
        if line != nil { line = question }
    }

    /// Klavye kapanınca ad kapağa oturur: kitap öne atlar, Ragi sevinir.
    private func settleName() {
        guard step == .name, !trimmedName.isEmpty, !nameSettled else { return }
        bookLabel = trimmedName
        withAnimation(reduceMotion ? MP.M.base : MP.M.pop) { nameSettled = true }
        line = text(OnboardingCopy.nameSettled, trimmedName)
        guard animates else { return }
        MPSound.play(.name)
        MPHaptics.tap()
        guard !reduceMotion else { return }
        bookHop.jump(50)
        cheer(40)
    }

    // MARK: Yaş

    private func choose(_ option: AgeBand) {
        guard step == .age, option != band else { return }
        withAnimation(reduceMotion ? MP.M.base : MP.M.pop) { band = option }
        // Arkadaş sorusu yalnız bu yaşın masalı yazılmış arkadaşlarıyla gelir.
        let friends = FirstStoryFriends.offered(age: option.upperBound, source: StoryChoiceSources.current)
        if friends != wheel.friends { wheel = FriendWheel(friends: friends) }
        line = question
        MPSound.play(.twinkle)
        MPHaptics.tap()
        guard !reduceMotion else { return }
        bookHop.jump(0)
        cheer(44)
    }

    private func cheer(_ height: CGFloat) {
        pose = .cheer
        // Ragi küçük çizilir: sıçrayış da onunla ölçeklenir.
        ragiHop.jump(height * 1.6)
        let at = step
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1200))
            if step == at, pose == .cheer { pose = .front }
        }
    }

    // MARK: Arkadaş

    private func wheelDrag(width: CGFloat) -> some Gesture {
        // Bir arkadaş = tepenin üstünde `gap` açısı kadar yol.
        let stride = HillGeometry(size: CGSize(width: width, height: 1)).radius * FriendWheel.gap
        return DragGesture(minimumDistance: 12)
            .onChanged { value in
                guard !reduceMotion else { return }
                wheel.pull = max(-1.4, min(1.4, -value.translation.width / stride))
            }
            .onEnded { value in
                let reach = -value.predictedEndTranslation.width / stride
                turnWheel(Int(max(-1, min(1, reach.rounded()))))
            }
    }

    private func turnWheel(_ steps: Int) {
        withAnimation(reduceMotion ? MP.M.base : MP.M.Hill.settle) {
            wheel.pull = 0
            wheel.index += steps
        }
        guard steps != 0 else { return }
        MPHaptics.selection()
        MPSound.play(.page)
        playFriend(after: 420)
    }

    /// Öne gelen arkadaş kendi hareketini bir kez yapar; Böğürtlen inince yer sarsılır.
    private func playFriend(after milliseconds: Int) {
        guard animates, !reduceMotion else { return }
        let index = wheel.index
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(milliseconds))
            guard step == .friend, friendsHere, wheel.index == index else { return }
            friendMoves[index, default: 0] += 1
            guard wheel.chosen == .bogurtlen else { return }
            try? await Task.sleep(for: .seconds(FriendMotion.bearLanding))
            guard step == .friend, wheel.index == index else { return }
            shake += 1
        }
    }

    // MARK: Bitiş

    private func finish() {
        guard storyFirst else {
            profileManager.completeOnboarding()
            isOnboardingComplete = true
            return
        }
        guard let band else { return }
        starting = true
        MPSound.play(.lamp)
        MPHaptics.tap()
        // İlk masal burada, karşılamanın üstünde yazılır ve okunur.
        let profile = profileManager.createProfile(name: trimmedName, age: band.upperBound, profileType: .child)
        profileManager.switchProfile(to: profile)
        let child = FirstStoryChild(name: profile.name,
                                    companionID: step == .friend ? wheel.chosen.companionID : nil)
        // Örtü kaymaz: masal sahnesi aynı yerde belirir.
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { firstStoryChild = child }
    }

    /// İlk masal okundu, yarıda kapandı ya da geçildi: kapı hesap oluşturmaya geçer.
    private func finishAfterFirstStory() {
        starting = false
        MPWelcome.markFirstStoryDone()
        profileManager.completeOnboarding()
        isOnboardingComplete = true
    }

    private func signInFirst() {
        MPHaptics.tap()
        UserDefaults.standard.set(true, forKey: MPWelcome.signInFirstKey)
        profileManager.completeOnboarding()
        isOnboardingComplete = true
    }
}

/// i'nin yıldızının yolu: yerinde, havada, düştü.
private enum StarFlight { case hidden, resting, up, fallen }

private struct FirstStoryChild: Identifiable {
    let name: String
    let companionID: String?
    var id: String { name }
}

/// "Önce masal"ın ilk masalı, baştan sona karşılamanın içinde: masal yazılır,
/// kendiliğinden açılır, okunur. Uygulamanın kendi durumu henüz yok; okuyucu bu
/// ekranın kendi `MPAppState`'iyle açılır.
private struct OnboardingFirstStoryView: View {
    let child: FirstStoryChild
    let reduceMotion: Bool
    let onClose: () -> Void

    @StateObject private var app = MPAppState()
    @ObservedObject private var settings = MPSettingsStore.shared
    @State private var story: Story?
    @State private var shown = false

    var body: some View {
        ZStack {
            if let story {
                // Okuyucu kapanınca (dismiss) bu örtü de kapanır.
                StoryReaderView(story: story, startingPage: 0)
                    .environmentObject(app)
                    .environmentObject(settings)
                    .transition(.opacity)
            } else {
                FirstRunView(childName: child.name, beforeAccount: true, companionID: child.companionID,
                             onFinish: { built in
                    guard let built else { onClose(); return }
                    // Masal sonu "Ana sayfaya dön" değil "Devam et" der: sırada hesap var.
                    app.readerInOnboarding = true
                    withAnimation(reduceMotion ? nil : MP.M.gated(MP.M.base)) { story = built }
                }, onSaveForLater: onClose)
                .transition(.opacity)
            }
        }
        .opacity(shown ? 1 : 0)
        .presentationBackground(.clear)
        .onAppear { withAnimation(MP.M.base) { shown = true } }
        .onDisappear {
            // Masal sonundaki "Bir masal daha": hesap ve onaydan sonra ikinci masal açılır.
            if case .create = app.afterReader {
                UserDefaults.standard.set(true, forKey: MPWelcome.continueAfterSignInKey)
            }
        }
    }
}
