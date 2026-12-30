import SwiftUI

/// Yıldız katları gökte bir takımyıldız: ulaşılanlar yanar, aralarını kalem birleştirir.
/// Gelecek katın kaç yıldız istediği yazmaz.
struct BadgeStarSkyView: View {
    let score: Int
    let ledger: MPBadgeLedger
    let onBack: () -> Void

    @Environment(\.locale) private var interfaceLocale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var picked: Int?
    @State private var pickedAt = Date()
    @State private var opened = Date()

    private typealias B = MP.C.Badge
    private typealias Beat = MP.M.BadgeSkyBeat

    /// Yıldızların yeri; 282 × 452 birimlik gökte, birinciden on ikinciye.
    private static let spots: [CGPoint] = [
        (44, 400), (92, 364), (66, 312), (118, 280), (172, 312), (224, 280),
        (242, 226), (196, 190), (140, 212), (84, 188), (58, 138), (124, 120)
    ].map { CGPoint(x: $0.0, y: $0.1) }

    private var levels: [MPStarLevel] { MPStarLevel.all }
    /// Ulaşılan katların sayısı.
    private var reached: Int { levels.lastIndex { ledger.starLevels[$0.id] != nil || score >= $0.threshold }.map { $0 + 1 } ?? 0 }
    private var shown: Int { picked ?? max(0, reached - 1) }
    private var still: Bool { reduceMotion || holdsStill }

    var body: some View {
        GeometryReader { outer in
            let safe = outer.safeAreaInsets
            let size = CGSize(width: outer.size.width, height: outer.size.height + safe.top + safe.bottom)
            let large = typeSize.isAccessibilitySize
            // Yazılar sekme çubuğunun üstünde yerini alır; gök kalan yere sığar.
            let stage = max(0, size.height - safe.bottom - MPSpacing.lg - BadgeWheelGeometry.words)
            let unit = max(0.1, large ? min(size.width / 282, size.height / 582) * 0.72 : min(size.width / 282, stage / 478))
            let lift = large ? 0 : max(0, stage / unit - 478) * 0.6
            ZStack(alignment: .top) {
                TimelineView(.animation(paused: still)) { timeline in
                    Canvas { context, canvas in
                        draw(in: context.placed(canvas.width / 2 - 141 * unit, lift * unit, scaleX: unit), now: timeline.date)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { point in pick(at: CGPoint(x: (point.x - size.width / 2) / unit + 141, y: point.y / unit - lift)) }
                .accessibilityHidden(true)
                words
                    .padding(.top, (478 + lift) * unit)
                    .padding(.bottom, safe.bottom + MPSpacing.lg)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .allowsHitTesting(typeSize > .large)
                header.padding(.top, safe.top + MPSpacing.sm)
            }
            .frame(width: size.width, height: size.height)
            .offset(y: -safe.top)
        }
        .background { B.night.ignoresSafeArea() }
        .task { await shine() }
        .accessibilityAction(.escape, onBack)
    }

    private var header: some View {
        HStack(spacing: MPSpacing.md) {
            MPCircleButton(systemImage: "chevron.left", accessibilityLabel: "Geri", fill: MP.C.introPaper, action: onBack)
            Text("Yıldız katların").mpText(.section).foregroundStyle(B.white)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
        }
        .mpClearsWindowButtons(after: MPSpacing.screenH)
        .padding(.horizontal, MPSpacing.screenH)
    }

    private var words: some View {
        ViewThatFits(in: .vertical) {
            caption
            ScrollView(showsIndicators: false) { caption }
        }
        .padding(.horizontal, MPSpacing.xxl)
    }

    private var caption: some View {
        VStack(spacing: MPSpacing.xs) {
            WorldTitle(text: levels[shown].title, color: B.white, style: .page)
            Text(verbatim: detail).mpText(.body).foregroundStyle(B.moon.face)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LocalizedStringKey(levels[shown].title))
        .accessibilityValue(Text(LocalizedStringKey(shown < reached ? "Ulaşıldı" : "Kilitli")) + Text(verbatim: ". " + detail))
        .accessibilityHint("Öbür katlar için yukarı ya da aşağı kaydır.")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: pick(shown + 1)
            case .decrement: pick(shown - 1)
            default: break
            }
        }
    }

    private var detail: String {
        let level = levels[shown]
        if shown >= reached { return MPAppLanguage.interfaceText(level.lockedHint, locale: interfaceLocale) }
        if shown == reached - 1 { return MPAppLanguage.interfaceFormat("Şimdi buradasın. %@ yıldızın var.", locale: interfaceLocale, String(score)) }
        return ledger.starLevels[level.id].map { MPBadgeCopy.reachedLine($0, locale: interfaceLocale) }
            ?? MPAppLanguage.interfaceText("Bu kata ulaştın.", locale: interfaceLocale)
    }

    // MARK: - Gök

    private func draw(in c: GraphicsContext, now: Date) {
        typealias Motion = EndingMotion
        let t = still ? 9 : now.timeIntervalSince(opened)
        for i in 0..<26 {
            c.star(CGFloat(i * 67 % 282), 96 + CGFloat(i * 97 % 330), 1.8 + 0.6 * CGFloat(i % 3), B.white.opacity(0.5))
        }
        c.line(Self.spots.map { ($0.x, $0.y) }, B.white.opacity(0.17), 2, dash: [2, 7])
        // Kalemin ucu: ulaşılan son yıldıza kadar.
        let tip = Double(max(0, reached - 1)) * MPCurve.easeInOut(Motion.seg(t, Beat.draw, Beat.drawFor))
        if reached > 1 {
            let whole = Int(tip), rest = CGFloat(tip - Double(whole))
            var path = Self.spots.prefix(whole + 1).map { ($0.x, $0.y) }
            if whole + 1 < reached {
                let a = Self.spots[whole], b = Self.spots[whole + 1]
                path.append((a.x + (b.x - a.x) * rest, a.y + (b.y - a.y) * rest))
            }
            c.line(path, B.gold, 3)
            if let end = path.last, tip < Double(reached - 1), t > Beat.draw { c.star(end.0, end.1, 14, B.white) }
        }
        let since = still ? 9 : picked == nil ? t - Beat.land : now.timeIntervalSince(pickedAt)
        for (i, p) in Self.spots.enumerated() {
            let lit = i < reached && tip >= Double(i) - 0.02
            var size: CGFloat = lit ? (i == reached - 1 ? 17 : 11.5) : 7
            if i == shown, since > 0 {
                let glow = 2 * CGFloat(sin(t * 3))
                c.dot(p.x, p.y, 26 + glow, B.light.opacity(0.13))
                c.dot(p.x, p.y, 18 + glow, B.light.opacity(0.2))
                size *= 1.25 + CGFloat(Motion.wobble(since, 0.3, speed: 18, decay: 6))
            }
            c.fiveStar(p.x, p.y, size, lit ? B.gold : B.violet, turn: lit ? 0.12 * sin(t * 1.4 + Double(i)) : 0)
        }
        c.dot(141, 452 + 520, 520, B.plum)
    }

    private func pick(at point: CGPoint) {
        guard let i = Self.spots.indices.min(by: { distance($0, point) < distance($1, point) }), distance(i, point) < 26 else { return }
        pick(i)
    }

    private func distance(_ i: Int, _ point: CGPoint) -> CGFloat { hypot(Self.spots[i].x - point.x, Self.spots[i].y - point.y) }

    private func pick(_ i: Int) {
        guard levels.indices.contains(i) else { return }
        MPHaptics.selection()
        picked = i
        pickedAt = Date()
    }

    private func shine() async {
        opened = Date()
        guard !still, reached > 0 else { return }
        try? await Task.sleep(for: .seconds(Beat.draw))
        guard !Task.isCancelled else { return }
        MPSound.play(.twinkle)
        try? await Task.sleep(for: .seconds(Beat.land - Beat.draw))
        if !Task.isCancelled { MPHaptics.tap() }
    }
}
