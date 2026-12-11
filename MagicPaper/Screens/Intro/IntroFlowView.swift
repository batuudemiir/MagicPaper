import SwiftUI

struct IntroFlowView<Welcome: View>: View {
    @State private var page: IntroPage
    @State private var position: IntroPage?
    @State private var visited: Set<IntroPage> = []
    @State private var zoomingLamp = false
    @State private var tilt = IntroTilt()
    @AccessibilityFocusState private var focusedPage: IntroPage?
    @ObservedObject private var settings = MPSettingsStore.shared
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase

    private let preview: Bool
    private let reduceMotionOverride: Bool?
    private let onClose: (() -> Void)?
    private let welcome: () -> Welcome

    private var reduceMotion: Bool { reduceMotionOverride ?? systemReduceMotion }
    private var autoAdvanceLamp: Bool { page == .lamp && !preview && !voiceOver && scenePhase == .active }
    private var playsAmbience: Bool { page == .narrator || page == .forest }

    init(start: IntroPage = .lamp, preview: Bool = false, reduceMotionOverride: Bool? = nil,
         onClose: (() -> Void)? = nil, @ViewBuilder welcome: @escaping () -> Welcome) {
        _page = State(initialValue: start)
        _position = State(initialValue: start)
        self.preview = preview
        self.reduceMotionOverride = reduceMotionOverride
        self.onClose = onClose
        self.welcome = welcome
    }

    var body: some View {
        GeometryReader { safe in
            ZStack(alignment: .topLeading) {
                if page == .welcome {
                    welcome()
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                } else {
                    GeometryReader { screen in
                        ZStack {
                            if reduceMotion || preview {
                                introduction(page, size: screen.size, insets: safe.safeAreaInsets)
                                    .id(page)
                                    .transition(.opacity)
                                    .simultaneousGesture(DragGesture(minimumDistance: 40).onEnded { gesture in
                                        let x = gesture.translation.width
                                        guard abs(x) > abs(gesture.translation.height) else { return }
                                        if let target = IntroPage(rawValue: page.rawValue + (x < 0 ? 1 : -1)) { open(target) }
                                    })
                            } else {
                                ScrollViewReader { reader in
                                    ScrollView(.horizontal) {
                                        LazyHStack(spacing: 0) {
                                            ForEach(IntroPage.allCases) { current in
                                                Group {
                                                    if current == .welcome {
                                                        MPColor.backgroundKid
                                                    } else {
                                                        introduction(current, size: screen.size, insets: safe.safeAreaInsets)
                                                    }
                                                }
                                                .frame(width: screen.size.width, height: screen.size.height)
                                                .id(current)
                                            }
                                        }
                                        .scrollTargetLayout()
                                    }
                                    .scrollIndicators(.hidden)
                                    .scrollTargetBehavior(.paging)
                                    .scrollPosition(id: $position)
                                    .scrollDisabled(zoomingLamp)
                                    .onAppear {
                                        if page != .lamp { reader.scrollTo(page, anchor: .center) }
                                    }
                                    .onChange(of: position) { _, target in
                                        guard let target, target != page else { return }
                                        change(to: target)
                                    }
                                }
                            }
                            chrome(insets: safe.safeAreaInsets)
                        }
                    }
                    .ignoresSafeArea(.container)
                }

                if let onClose {
                    Button(action: onClose) {
                        MPIcon("xmark", size: MP.G.sm)
                            .foregroundStyle(MPColor.textPrimary)
                            .frame(width: MPSize.minTouchParent, height: MPSize.minTouchParent)
                            .background(MPColor.backgroundKid, in: Circle())
                    }
                    .accessibilityLabel("Kapat")
                    .padding(.leading, MPSpacing.screenH)
                    .padding(.top, MPSpacing.sm)
                }
            }
        }
        .background(MPColor.backgroundKid.ignoresSafeArea())
        .task(id: autoAdvanceLamp) {
            guard autoAdvanceLamp else { return }
            do {
                try await Task.sleep(for: .seconds(2))
                try Task.checkCancellation()
                advance()
            } catch {}
        }
        .task(id: page) {
            focusedPage = page
            IntroArt.preload(after: page)
            guard !preview else { return }
            updateAmbience()
            guard visited.insert(page).inserted else { return }
            let cue: MPSound.Cue?
            switch page {
            case .lamp: cue = .lamp
            case .forest: cue = .twinkle
            default: cue = nil
            }
            if let cue {
                do { try await Task.sleep(for: .milliseconds(page == .lamp ? 600 : 900)) } catch { return }
                MPSound.play(cue)
                if cue == .lamp { MPHaptics.tap() }
            }
        }
        .onChange(of: scenePhase, initial: true) { _, _ in updateMotion(); updateAmbience() }
        .onChange(of: reduceMotion) { _, _ in updateMotion() }
        .onChange(of: page) { _, _ in updateMotion() }
        .onChange(of: settings.sounds) { _, enabled in
            if enabled { updateAmbience() } else { MPSound.stopAll() }
        }
        .onDisappear { tilt.stop(); MPSound.stopLoop() }
    }

    private func introduction(_ current: IntroPage, size: CGSize, insets: EdgeInsets) -> some View {
        let hasArt = IntroArt.image(current.layers[0].name) != nil
        let foreground = hasArt ? MP.C.textOnArt : MPColor.textPrimary
        let compact = typeSize.isAccessibilitySize
        return GeometryReader { _ in
            ZStack {
                IntroLayerStack(page: current, tilt: page == current ? tilt.x : 0,
                                active: current == page && !preview && scenePhase == .active,
                                compact: compact, reduceMotion: reduceMotion, paging: !preview && !reduceMotion,
                                zoomingLamp: zoomingLamp && current == .lamp)
                VStack(spacing: MPSpacing.sm) {
                    Color.clear
                        .frame(height: insets.top + MPSize.minTouchParent)
                        .accessibilityHidden(true)
                    ScrollView(.vertical) {
                        VStack {
                            Color.clear
                                .frame(height: max(0, size.height * (compact ? 0.37 : 0.62) - insets.top - MPSize.minTouchParent))
                                .accessibilityHidden(true)
                            IntroPageText(page: current, color: foreground,
                                          animated: !preview && !reduceMotion && current == page,
                                          focus: $focusedPage)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, MPSpacing.screenH)
                    }
                    .scrollIndicators(.hidden)
                    .scrollBounceBehavior(.basedOnSize)
                    Color.clear
                        .frame(height: insets.bottom + MPSpacing.lg + MPSize.minTouchParent + MPSpacing.xl)
                        .accessibilityHidden(true)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { if current == .lamp && page == current { advance() } }
        .accessibilityElement(children: .contain)
        .accessibilityHidden(current != page)
    }

    private func chrome(insets: EdgeInsets) -> some View {
        let current = page
        let hasArt = current.layers.first.flatMap { IntroArt.image($0.name) } != nil
        let foreground = hasArt ? MP.C.textOnArt : MPColor.textPrimary
        return VStack(spacing: MPSpacing.sm) {
            HStack(spacing: MPSpacing.sm) {
                Spacer()
                Button { settings.sounds.toggle() } label: {
                    MPIcon(settings.sounds ? "speaker.wave.2" : "speaker.slash", size: MP.G.sm)
                        .frame(width: MPSize.minTouchParent, height: MPSize.minTouchParent)
                }
                .accessibilityLabel(settings.sounds ? "Sesler açık" : "Sesler kapalı")
                .background {
                    if current == .lamp && hasArt { Capsule().fill(MPColor.brandNight) }
                }
                Button { open(.welcome) } label: {
                    Text(LocalizedStringKey(IntroCopy.skip)).mpText(.button)
                        .padding(.horizontal, MPSpacing.sm)
                        .frame(minHeight: MPSize.minTouchParent)
                }
                .background {
                    if current == .lamp && hasArt { Capsule().fill(MPColor.brandNight) }
                }
                .accessibilityIdentifier("intro.skip")
            }
            .buttonStyle(.plain)
            .foregroundStyle(foreground)
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.top, insets.top)
            Spacer()
            HStack(spacing: MPSpacing.xs) {
                ForEach(IntroPage.allCases) { dot in
                    Circle().fill(foreground.opacity(dot == current ? 1 : 0.4))
                        .frame(width: 8, height: 8)
                }
            }
            .accessibilityHidden(true)
            MPButton(title: current == .forest ? IntroCopy.start : IntroCopy.next, fullWidth: true) { advance() }
                .accessibilityIdentifier("intro.next")
                .padding(.horizontal, MPSpacing.screenH)
                .padding(.bottom, insets.bottom + MPSpacing.lg)
        }
    }

    private func advance() {
        guard !zoomingLamp, let next = IntroPage(rawValue: page.rawValue + 1) else { return }
        if page == .lamp && !reduceMotion && !preview {
            withAnimation(MP.M.page) { zoomingLamp = true }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(650))
                guard page == .lamp && zoomingLamp else { return }
                open(next)
                zoomingLamp = false
            }
        } else {
            open(next)
        }
    }

    private func open(_ target: IntroPage) {
        if reduceMotion || preview || target == .welcome {
            change(to: target)
        } else {
            withAnimation(MP.M.page) { position = target }
        }
    }

    private func change(to target: IntroPage) {
        guard page != target else { return }
        if !preview {
            MPSound.play(.page)
            MPHaptics.pageTurn()
        }
        withAnimation(reduceMotion ? .easeInOut(duration: 0.18) : MP.M.page) {
            page = target
            position = target
        }
    }

    private func updateAmbience() {
        if playsAmbience && !preview && settings.sounds && scenePhase == .active {
            MPSound.startLoop(.forestAmbience)
        } else {
            MPSound.stopLoop(fadeOut: page == .welcome && scenePhase == .active ? 1 : 0)
        }
    }

    private func updateMotion() {
        if page != .welcome && !preview && !reduceMotion && scenePhase == .active { tilt.start() }
        else { tilt.stop() }
    }
}

private struct IntroPageText: View {
    let page: IntroPage
    let color: Color
    let animated: Bool
    let focus: AccessibilityFocusState<IntroPage?>.Binding
    @Environment(\.locale) private var locale
    @State private var entrance = false
    @State private var lampLetters: Int?

    var body: some View {
        let title = IntroCopy.title(page)
        let translated = String(localized: String.LocalizationValue(title), locale: locale)
        VStack(spacing: MPSpacing.sm) {
            Text(lampLetters.map { String(translated.prefix($0)) } ?? translated)
                .accessibilityLabel(Text(LocalizedStringKey(title)))
                .mpText(.cover)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused(focus, equals: page)
                .accessibilityIdentifier("intro.heading")
                .opacity(!animated || entrance ? 1 : 0)
                .offset(y: !animated || entrance ? 0 : 16)
                .animation(.easeOut(duration: 0.4), value: entrance)
            if let body = IntroCopy.body(page) {
                Text(LocalizedStringKey(body)).mpText(.body)
                    .opacity(!animated || entrance ? 1 : 0)
                    .offset(y: !animated || entrance ? 0 : 16)
                    .animation(.easeOut(duration: 0.4).delay(0.08), value: entrance)
            }
        }
        .foregroundStyle(color)
        .multilineTextAlignment(.center)
        .frame(maxWidth: 320)
        .task(id: animated) {
            guard animated, !entrance else { return }
            if page == .lamp {
                lampLetters = 0
                do {
                    try await Task.sleep(for: .milliseconds(750))
                    entrance = true
                    for count in 1...max(1, translated.count) {
                        try await Task.sleep(for: .milliseconds(35))
                        lampLetters = count
                    }
                } catch {
                    lampLetters = nil
                }
                lampLetters = nil
            } else {
                entrance = true
            }
        }
    }
}
