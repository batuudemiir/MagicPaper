import SwiftUI

/// Bir yerin içi: tepeyi parmakla çevirince rozetler sırayla öne gelir, yer o günkü
/// hâline döner. Kilitli rozet nasıl açıldığını söyler, kaç tane kaldığını söylemez.
struct BadgePlaceView: View {
    let family: MPBadgeFamily
    let ledger: MPBadgeLedger
    var covered = false
    let onBack: () -> Void
    /// Öndeki kazanılmış rozet ve ekrandaki yeri.
    let onOpen: (MPBadge, CGPoint) -> Void

    @Environment(\.locale) private var interfaceLocale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var position = 0.0
    @State private var front = 0
    /// Parmak değdiğinde tepenin yeri.
    @State private var grabbed: Double?
    @State private var opened = Date()
    @State private var settled: Date?
    @State private var refused: Date?
    @State private var poked: Date?
    @State private var placed = false
    /// VoiceOver ile açılan rozet sayfanın ortasından büyür.
    @State private var center = CGPoint.zero

    private typealias B = MP.C.Badge

    private var earned: Set<String> { ledger.earnedIDs }
    private var badges: [MPBadge] { family.shown(earned: earned) }
    private var still: Bool { reduceMotion || holdsStill }
    private var ink: Color { family.isNightPlace ? B.white : B.ink }

    var body: some View {
        GeometryReader { outer in
            let safe = outer.safeAreaInsets
            let size = CGSize(width: outer.size.width, height: outer.size.height + safe.top + safe.bottom)
            let geometry = BadgeWheelGeometry(size: size, large: typeSize.isAccessibilitySize, bottom: safe.bottom + MPSpacing.lg)
            ZStack(alignment: .top) {
                family.tone.sky
                BadgeWheel(family: family, badges: badges, earned: earned, position: position, geometry: geometry,
                           opened: opened, settled: settled, refused: refused, poked: poked, lively: !still && !covered)
                    .contentShape(Rectangle())
                    .gesture(drag(geometry))
                    .simultaneousGesture(SpatialTapGesture().onEnded { tap($0.location, geometry) })
                words(top: geometry.wordsTop, safe: safe)
                    .allowsHitTesting(typeSize > .large)
                header.padding(.top, safe.top + MPSpacing.sm)
            }
            .frame(width: size.width, height: size.height)
            .offset(y: -safe.top)
        }
        .background { family.tone.sky.ignoresSafeArea() }
        .onGeometryChange(for: CGPoint.self) { proxy in
            let safe = proxy.safeAreaInsets
            return CGPoint(x: (proxy.size.width + safe.leading + safe.trailing) / 2,
                           y: (proxy.size.height + safe.top + safe.bottom) / 2)
        } action: { center = $0 }
        .onAppear(perform: start)
        .accessibilityAction(.escape, onBack)
    }

    private var header: some View {
        HStack(spacing: MPSpacing.md) {
            MPCircleButton(systemImage: "chevron.left", accessibilityLabel: "Geri", fill: MP.C.introPaper, action: onBack)
            Text(LocalizedStringKey(family.title)).mpText(.section).foregroundStyle(ink)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
        }
        .mpClearsWindowButtons(after: MPSpacing.screenH)
        .padding(.horizontal, MPSpacing.screenH)
    }

    // MARK: - Yazılar

    @ViewBuilder
    private func words(top: CGFloat, safe: EdgeInsets) -> some View {
        VStack(spacing: MPSpacing.md) {
            if badges.indices.contains(front) {
                let badge = badges[front], unlocked = earned.contains(badge.id)
                ViewThatFits(in: .vertical) {
                    caption(badge, unlocked)
                    ScrollView(showsIndicators: false) { caption(badge, unlocked) }
                }
                .frame(maxHeight: .infinity, alignment: .top)
                dots
            } else {
                line("Özel gün masalını okuyunca gelir.").frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .padding(.horizontal, MPSpacing.xxl)
        .padding(.top, top)
        .padding(.bottom, safe.bottom + MPSpacing.lg)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func caption(_ badge: MPBadge, _ unlocked: Bool) -> some View {
        VStack(spacing: MPSpacing.xs) {
            WorldTitle(text: badge.displayTitle(unlocked: unlocked), color: B.ink, style: .page)
            line(detail(badge))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LocalizedStringKey(badge.displayTitle(unlocked: unlocked)))
        .accessibilityValue(Text(LocalizedStringKey(MPBadgeArt.spokenState(badge, unlocked: unlocked))) + Text(verbatim: ". ")
                            + Text(verbatim: MPAppLanguage.interfaceText(detail(badge), locale: interfaceLocale)))
        .accessibilityHint(unlocked ? "Rozeti büyütür. Sıradaki rozet için yukarı ya da aşağı kaydır." : "Sıradaki rozet için yukarı ya da aşağı kaydır.")
        .accessibilityAddTraits(unlocked ? .isButton : [])
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: go(to: front + 1)
            case .decrement: go(to: front - 1)
            default: break
            }
        }
        .accessibilityAction { if unlocked { onOpen(badge, center) } }
    }

    private func line(_ text: String) -> some View {
        Text(LocalizedStringKey(text)).mpText(.body).foregroundStyle(MPColor.textSecondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func detail(_ badge: MPBadge) -> String {
        ledger.earned[badge.id].map { MPBadgeCopy.earnedLine($0, locale: interfaceLocale) } ?? badge.lockedHint
    }

    private var dots: some View {
        HStack(spacing: MPSpacing.sm) {
            ForEach(Array(badges.enumerated()), id: \.element.id) { i, badge in
                Capsule()
                    .fill(i == front ? B.purple : earned.contains(badge.id) ? B.violet.opacity(0.6) : B.faded)
                    .frame(width: i == front ? MPSpacing.lg : MPSpacing.sm, height: MPSpacing.sm)
            }
        }
        .animation(MP.M.gated(MP.M.base), value: front)
        .accessibilityHidden(true)
    }

    // MARK: - Hareket

    /// En son büyüyen kat önde açılır; hiç rozet yoksa ilki.
    private func start() {
        guard !placed else { return }
        placed = true
        front = badges.lastIndex { earned.contains($0.id) } ?? 0
        position = Double(front)
        opened = Date()
        settled = opened.addingTimeInterval(0.4)
    }

    private func drag(_ geometry: BadgeWheelGeometry) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                let from = grabbed ?? position
                grabbed = from
                // Uçlarda direnir, tepe sonsuza dönmez.
                let raw = from + geometry.steps(for: value.translation.width), last = Double(max(0, badges.count - 1))
                position = raw < 0 ? raw * 0.3 : raw > last ? last + (raw - last) * 0.3 : raw
                turned(to: Int(min(last, max(0, position)).rounded()))
            }
            .onEnded { value in
                let from = grabbed ?? position
                grabbed = nil
                let aim = from + geometry.steps(for: value.predictedEndTranslation.width)
                go(to: min(front + 1, max(front - 1, Int(aim.rounded()))))
            }
    }

    private func turned(to index: Int) {
        guard index != front, badges.indices.contains(index) else { return }
        front = index
        settled = Date()
        refused = nil
        MPHaptics.selection()
    }

    private func go(to index: Int) {
        let next = min(max(0, index), max(0, badges.count - 1))
        if next != front { MPSound.play(.page) }
        turned(to: next)
        if still { position = Double(next) } else { withAnimation(MP.M.Hill.settle) { position = Double(next) } }
    }

    private func tap(_ point: CGPoint, _ geometry: BadgeWheelGeometry) {
        switch geometry.target(at: point, position: position, count: badges.count) {
        case .place:
            MPHaptics.tap()
            poked = Date()
        case .badge(let i) where i != front: go(to: i)
        case .badge(let i):
            MPHaptics.tap()
            if earned.contains(badges[i].id) { onOpen(badges[i], point) } else { refused = Date() }
        case nil: break
        }
    }
}
