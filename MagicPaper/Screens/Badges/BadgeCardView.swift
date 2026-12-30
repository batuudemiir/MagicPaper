import SwiftUI

/// Rozet avuçta: öne sıçrar, parmakla döner, kalınlığı görünür. Arkasında kazanıldığı
/// gün ve onu kazandıran masal işlidir.
struct BadgeCardView: View {
    let badge: MPBadge
    let date: Date?
    /// Rozeti kazandıran masalın adı; bilinmiyorsa boş.
    let story: String
    let onClose: () -> Void

    @Environment(\.locale) private var interfaceLocale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Radyan; π'nin tek katlarında arkası önde.
    @State private var turn = 0.0
    @State private var grabbed: Double?
    @State private var opened = Date()
    @State private var landed = false

    private typealias B = MP.C.Badge

    private var still: Bool { reduceMotion || holdsStill }
    private var showsBack: Bool { cos(turn) < 0 }

    var body: some View {
        GeometryReader { outer in
            let unit = min(outer.size.width / 282, outer.size.height / 540)
            let side = 230 * unit * (typeSize.isAccessibilitySize ? 0.62 : 1)
            VStack(spacing: MPSpacing.lg) {
                HStack {
                    MPCircleButton(systemImage: "xmark", accessibilityLabel: "Kapat", fill: MP.C.introPaper, action: onClose)
                    Spacer()
                }
                .mpClearsWindowButtons(after: MPSpacing.screenH)
                Spacer(minLength: 0)
                medal(side)
                WorldTitle(text: badge.title, color: B.white, delay: still ? 0 : 0.5)
                Text(verbatim: earnedLine).mpText(.body).foregroundStyle(B.white)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                Button { flip() } label: {
                    Text(showsBack ? "Önünü çevir" : "Arkasını çevir").mpText(.button).foregroundStyle(B.ink)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, MPSpacing.xxl)
                        .frame(minHeight: MPSize.minTouchHero)
                        .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : 280)
                        .background(B.white, in: RoundedRectangle(cornerRadius: MP.R.button, style: .continuous))
                }
                .buttonStyle(MPChunkyPressStyle(edge: B.night))
                .accessibilityValue(showsBack ? Text(verbatim: backText) : Text(verbatim: ""))
            }
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.vertical, MPSpacing.sm)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background { backdrop }
        .task { await land() }
        .accessibilityAction(.escape, onClose)
        .accessibilityAddTraits(.isModal)
    }

    private var earnedLine: String { date.map { MPBadgeCopy.earnedLine($0, locale: interfaceLocale) } ?? "" }
    private var day: String { date.map { MPBadgeCopy.dateText($0, locale: interfaceLocale) } ?? "" }
    private var backText: String { [day, story].filter { !$0.isEmpty }.joined(separator: ", ") }

    private var backdrop: some View {
        ZStack {
            badge.family.tone.edge
            B.night.opacity(0.42)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func medal(_ side: CGFloat) -> some View {
        BadgeInHand(badge: badge, day: day, story: story, turn: turn, opened: opened, lively: !still)
            .frame(width: side, height: side)
            .background {
                TimelineView(.animation(minimumInterval: MP.M.RagiBeat.frame, paused: still)) { timeline in
                    WorldRays(count: 14).fill(B.white.opacity(0.09))
                        .frame(width: side * 3, height: side * 3)
                        .rotationEffect(.radians(still ? 0 : timeline.date.timeIntervalSince(opened) * 0.12))
                }
                .allowsHitTesting(false)
            }
            .contentShape(Circle())
            .onTapGesture { flip() }
            .gesture(DragGesture(minimumDistance: 6)
                .onChanged { value in
                    let from = grabbed ?? turn
                    grabbed = from
                    turn = from + Double(value.translation.width / side) * .pi
                }
                .onEnded { value in
                    let from = grabbed ?? turn
                    grabbed = nil
                    rest(at: ((from + Double(value.predictedEndTranslation.width / side) * .pi) / .pi).rounded())
                })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(LocalizedStringKey(badge.title))
            .accessibilityValue(Text(verbatim: [earnedLine, story].filter { !$0.isEmpty }.joined(separator: " ")))
            .accessibilityAddTraits(.isImage)
    }

    private func flip() { rest(at: (turn / .pi).rounded() + 1) }

    private func rest(at half: Double) {
        MPHaptics.tap()
        MPSound.play(.page)
        if still { turn = half * .pi } else { withAnimation(MP.M.Hill.settle) { turn = half * .pi } }
    }

    private func land() async {
        guard !landed else { return }
        landed = true
        opened = Date()
        if !still { try? await Task.sleep(for: .seconds(MP.M.BadgeCardBeat.land)) }
        guard !Task.isCancelled else { return }
        MPHaptics.success()
        MPSound.play(.earned)
    }
}

/// Elde duran madalyon: gelişte iki tur döner, sonra hafifçe salınır.
private struct BadgeInHand: View, Animatable {
    let badge: MPBadge
    let day: String
    let story: String
    var turn: Double
    let opened: Date
    let lively: Bool

    var animatableData: Double {
        get { turn }
        set { turn = newValue }
    }

    private typealias Motion = EndingMotion
    private typealias Beat = MP.M.BadgeCardBeat

    var body: some View {
        TimelineView(.animation(paused: !lively)) { timeline in
            Canvas { context, size in
                draw(in: context, size: size, t: lively ? timeline.date.timeIntervalSince(opened) : 9)
            }
        }
        .dynamicTypeSize(.large)
    }

    private func draw(in context: GraphicsContext, size: CGSize, t: Double) {
        let u = size.width / 124
        let come: Double = MPCurve.easeOut(Motion.seg(t, 0.04, Beat.land))
        let bump = CGFloat(Motion.wobble(t - Beat.land, 0.12, speed: 20, decay: 6))
        let spin: Double = 1 - MPCurve.easeOut(Motion.seg(t, 0.05, Beat.spin))
        var medal = BadgeMedal(badge: badge, day: day, story: story)
        medal.turn = turn + 4 * Double.pi * spin
        medal.shine = (t - Beat.spin) / 0.7
        let scale = CGFloat(Motion.mix(0.4, 1, come)) * u
        // Aşağıdan sıçrayıp gelir, sonra hafifçe salınır.
        let below: Double = (1 - come) * 60 - 30 * Motion.arc(come)
        let sway: Double = 2 * sin(t * 1.8)
        let y = size.height / 2 + CGFloat(below + sway) * u
        let hand = context.placed(size.width / 2, y, turn: 0.03 * sin(t * 1.3), scaleX: scale * (1 + bump), scaleY: scale * (1 - bump))
        medal.draw(in: hand, at: t)
    }
}
