import SwiftUI

struct IntroFlowView<Welcome: View>: View {
    @State private var page: IntroPage
    @State private var forward = true
    @State private var liftingLamp = false
    @GestureState private var swipe: CGFloat = 0
    @AccessibilityFocusState private var headingFocused: Bool
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.layoutDirection) private var layoutDirection

    private let preview: Bool
    private let reduceMotionOverride: Bool?
    private var autoAdvanceLamp: Bool { page == .lamp && !preview && !voiceOverEnabled }
    private var reduceMotion: Bool { reduceMotionOverride ?? systemReduceMotion }
    private let welcome: () -> Welcome

    init(
        start: IntroPage = .lamp,
        preview: Bool = false,
        reduceMotionOverride: Bool? = nil,
        @ViewBuilder welcome: @escaping () -> Welcome
    ) {
        _page = State(initialValue: start)
        self.preview = preview
        self.reduceMotionOverride = reduceMotionOverride
        self.welcome = welcome
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                MPColor.backgroundKid.ignoresSafeArea()
                if liftingLamp {
                    IntroLayerStack(page: .lamp, swipe: 0, active: false,
                                    compact: typeSize.isAccessibilitySize, reduceMotion: reduceMotion, turningLamp: true)
                        .ignoresSafeArea()
                        .zIndex(1)
                }
                if page == .welcome {
                    welcome()
                        .zIndex(2)
                        .transition(pageTransition)
                } else {
                    introduction(page, height: geometry.size.height)
                        .id(page)
                        .background {
                            if currentPageCastsShadow { MPColor.backgroundKid.mpShadow(.card) }
                        }
                        .zIndex(2)
                        .transition(pageTransition)
                        .simultaneousGesture(pagingGesture)
                }
            }
        }
        .task(id: autoAdvanceLamp) {
            guard autoAdvanceLamp else { return }
            do {
                try await Task.sleep(for: .seconds(2))
                try Task.checkCancellation()
                advance()
            } catch {
                // Sayfa değiştiğinde SwiftUI beklemeyi iptal eder.
            }
        }
    }

    private var currentPageCastsShadow: Bool { liftingLamp && page == .hero }

    private var pageTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(
            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
            removal: (liftingLamp ? AnyTransition.identity : .opacity)
        )
    }

    private func introduction(_ current: IntroPage, height: CGFloat) -> some View {
        let compact = typeSize.isAccessibilitySize
        let artwork = IntroLayerStack(page: current, swipe: swipe, active: page == current && !preview,
                                      compact: compact, reduceMotion: reduceMotion, turningLamp: liftingLamp)
        return VStack(spacing: MPSpacing.sm) {
            HStack {
                Spacer()
                MPButton(title: IntroCopy.skip, kind: .ghost) { move(to: .welcome) }
                    .accessibilityIdentifier("intro.skip")
            }
            .padding(.horizontal, MPSpacing.screenH)
            ScrollView {
                VStack(spacing: MPSpacing.md) {
                    Color.clear.frame(height: height * (compact ? 0.22 : 0.47))
                        .accessibilityHidden(true)
                    IntroPageText(page: current, animated: !preview, reduceMotion: reduceMotion,
                                  headingFocused: $headingFocused)
                }
                .padding(.horizontal, MPSpacing.screenH)
            }
            .scrollBounceBehavior(.basedOnSize)

            HStack(spacing: MPSpacing.xs) {
                ForEach(IntroPage.allCases) { dot in
                    Circle()
                        .fill(dot == current ? MPColor.actionPrimary : MPColor.textSecondary.opacity(0.35))
                        .frame(width: 8, height: 8)
                }
            }
            .accessibilityHidden(true)
            MPButton(title: current == .forest ? IntroCopy.begin : IntroCopy.next, fullWidth: true) { advance() }
                .accessibilityIdentifier("intro.next")
                .padding(.horizontal, MPSpacing.screenH)
                .padding(.bottom, MPSpacing.sm)
        }
        .background { artwork.ignoresSafeArea() }
        .contentShape(Rectangle())
        .onTapGesture {
            if current == .lamp { advance() }
        }
        .accessibilityAction(named: Text(LocalizedStringKey(IntroCopy.next))) { advance() }
        .task {
            await Task.yield()
            headingFocused = true
        }
    }

    private var pagingGesture: some Gesture {
        DragGesture(minimumDistance: 20)
            .updating($swipe) { value, offset, _ in
                if !reduceMotion, abs(value.translation.width) > abs(value.translation.height) {
                    offset = value.translation.width
                }
            }
            .onEnded { value in
                let x = value.translation.width
                guard abs(x) > 50, abs(x) > abs(value.translation.height) else { return }
                let direction = (layoutDirection == .leftToRight ? x < 0 : x > 0) ? 1 : -1
                if let target = IntroPage(rawValue: page.rawValue + direction) { move(to: target) }
            }
    }

    private func advance() {
        if let next = IntroPage(rawValue: page.rawValue + 1) { move(to: next) }
    }

    private func move(to target: IntroPage) {
        guard target != page else { return }
        forward = target.rawValue > page.rawValue
        let turnLamp = !reduceMotion && page == .lamp && target == .hero
        MPSound.play(.page)
        MPHaptics.pageTurn()
        withAnimation(reduceMotion ? .easeInOut(duration: 0.18) : MP.M.gated(MP.M.page)) {
            liftingLamp = turnLamp
            page = target
        } completion: {
            if turnLamp { liftingLamp = false }
        }
    }
}

private struct IntroPageText: View {
    let page: IntroPage
    let animated: Bool
    let reduceMotion: Bool
    let headingFocused: AccessibilityFocusState<Bool>.Binding
    @State private var headingVisible = false
    @State private var bodyVisible = false

    var body: some View {
        VStack(spacing: MPSpacing.sm) {
            Text(LocalizedStringKey(IntroCopy.title(page)))
                .mpText(.page)
                .foregroundStyle(MPColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused(headingFocused)
                .accessibilityIdentifier("intro.heading")
                .opacity(!animated || reduceMotion || headingVisible ? 1 : 0)
                .offset(y: !animated || reduceMotion || headingVisible ? 0 : 12)
            if let body = IntroCopy.body(page) {
                Text(LocalizedStringKey(body))
                    .mpText(.body)
                    .foregroundStyle(MPColor.textSecondary)
                    .opacity(!animated || reduceMotion || bodyVisible ? 1 : 0)
                    .offset(y: !animated || reduceMotion || bodyVisible ? 0 : 12)
            }
        }
        .multilineTextAlignment(.center)
        .padding(MPSpacing.lg)
        .background(MPColor.backgroundKid, in: RoundedRectangle(cornerRadius: MPRadius.sheet))
        .accessibilityElement(children: .contain)
        .task {
            guard animated, !reduceMotion else { return }
            withAnimation(MP.M.gated(MP.M.spring)) { headingVisible = true }
            try? await Task.sleep(for: .milliseconds(80))
            guard !Task.isCancelled else { return }
            withAnimation(MP.M.gated(MP.M.spring)) { bodyVisible = true }
        }
    }
}
