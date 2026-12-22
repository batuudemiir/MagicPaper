import SwiftUI

/// Tam ekran rozet ve kat anı (rozet planı 4.2, karar 15 Kasım 2026).
///
/// Gündüz masal sonu yaprağından önce gelir. Yeni bir modal değil: okuyucunun
/// içinde, kapanış yaprağının üstünde bir sahne (bir modal açıkken başka
/// modal açılmaz). Birden çok rozet aynı ekranda, küçük armalarla. Otomatik
/// kapanma ve geri sayım yok; uyku vaktinde hiç açılmaz.
///
/// 23 Aralık 2026 (Batuhan, `docs/HAREKET_SETI.md`): arma bir mühür. Yükselir,
/// kâğıda vurur, bir an donar; ses ve tek titreşim vuruşta. Rozetin rengi sayfaya
/// yayılır, Ragi sıçrar, başlık harf harf gelir (`SealMotion`). Oynarken dokunmak
/// sona atlar, sonra "Devam" ya da ekrana dokunmak masal sonuna geçer. Reduce
/// Motion'da son kare yalnızca belirir.
struct MPAwardMoment: View {
    let badges: [MPBadge]
    let levels: [MPStarLevel]
    let theme: MP.ReadTheme
    /// Kutlama yaprak gerçekten açılınca başlar (okuyucu önceden çizebilir).
    let isCurrent: Bool
    let onContinue: () -> Void

    @Environment(\.locale) private var interfaceLocale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start: Date?
    @State private var finished = false
    /// Vuruşun sesi ve titreşimi verildi mi: an başına bir kez.
    @State private var struck = false

    private static let sealSize: CGFloat = 140

    private var level: MPStarLevel? { levels.last }
    private var lead: MPBadge? { badges.first }
    /// Büyük armanın altında küçük durenlar: kat varsa bütün rozetler, yoksa ilkinden sonrakiler.
    private var rest: [MPBadge] { level == nil ? Array(badges.dropFirst()) : badges }
    private var tone: MPWorldTone { level == nil ? (lead?.tone ?? .lav) : .yellow }

    var body: some View {
        if let level { levelMoment(level) } else { badgeMoment }
    }

    /// Yeni yıldız katı nadir bir andır: yıldızlar birleşip tek yıldız olur
    /// (3. aşama). Aynı anda gelen rozetler altında küçük durur.
    private func levelMoment(_ level: MPStarLevel) -> some View {
        MPMomentStage(title: MPBadgeCopy.momentHeadline(badge: lead, level: level, locale: interfaceLocale),
                      detail: MPBadgeCopy.momentDetail(badge: lead, level: level, locale: interfaceLocale),
                      tone: .yellow, theme: theme, cue: .twinkle, isCurrent: isCurrent, onContinue: onContinue) { t, f in
            StarLevelArtMoment(level: level, t: t, f: f)
        } footer: {
            if rest.count > 1 { others }
        }
    }

    private var badgeMoment: some View {
        TimelineView(.animation(minimumInterval: MP.M.RagiBeat.fluid, paused: finished || start == nil)) { context in
            scene(frame(at: context.date))
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: advance)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(spokenSummary)
        .task(id: isCurrent) { await play() }
    }

    private func frame(at date: Date) -> SealFrame {
        if finished { return .settled }
        guard let start else { return SealFrame() }
        return SealMotion.frame(at: max(0, date.timeIntervalSince(start)))
    }

    private func play() async {
        guard isCurrent, !finished else { return }
        if reduceMotion {
            strike()
            withAnimation(MP.M.slow) { finished = true }
            return
        }
        let beat = MP.M.SealBeat.self
        start = Date()
        try? await Task.sleep(for: .seconds(beat.hit))
        if !Task.isCancelled { strike() }
        try? await Task.sleep(for: .seconds(beat.total - beat.hit))
        // Yaprak yarıda kapandıysa da son kare kalır, döngü durur.
        finished = true
    }

    private func strike() {
        guard !struck else { return }
        struck = true
        MPHaptics.storyEnding()
        MPSound.play(.ending)
    }

    /// Oynarken dokunmak sona atlar; oturmuşsa devam eder.
    private func advance() {
        guard finished else {
            strike()
            finished = true
            return
        }
        onContinue()
    }

    private func scene(_ f: SealFrame) -> some View {
        ZStack {
            ReaderPaper(theme: theme)
            // Renk yayılınca zemin bütünüyle rozetin tonu; yazı hep bunun üstünde.
            tone.soft.ignoresSafeArea().opacity(f.wipe >= 1 ? 1 : 0)
            VStack(spacing: MPSpacing.lg) {
                Spacer(minLength: MP.S.navBarHeight)

                seal(f)

                MascotTouch(mascot: .cheer, width: 132, act: f.ragiShown && !reduceMotion ? .leap : .still)
                    .offset(y: (1 - f.ragiRise) * MP.S.x10)
                    .opacity(f.ragiShown ? 1 : 0)
                    .accessibilityHidden(true)

                VStack(spacing: MPSpacing.xs) {
                    MPPopText(text: Text(MPBadgeCopy.momentHeadline(badge: lead, level: level, locale: interfaceLocale)),
                              time: f.titleTime)
                        .mpText(.page).foregroundStyle(MPColor.textPrimary)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    if let detail = MPBadgeCopy.momentDetail(badge: lead, level: level, locale: interfaceLocale) {
                        Text(detail).mpText(.body).foregroundStyle(MPColor.textPrimary)
                            .multilineTextAlignment(.center)
                            .opacity(f.detail)
                    }
                }

                if rest.count > (level == nil ? 0 : 1) {
                    others.opacity(f.detail)
                }

                Spacer(minLength: MPSpacing.md)

                MPButton(title: "Devam", size: .hero, fullWidth: true, action: onContinue)
                    .padding(.horizontal, MPSpacing.lg)
                    .offset(y: (1 - f.button) * MP.S.x5)
                    .opacity(f.button)
                    .accessibilityHint("Masalın sonuna geçer")
            }
            .scaleEffect(f.punch)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, StoryPageView.gutter)
            .padding(.bottom, MPSpacing.xl)
        }
    }

    /// Halka, vuruş ve mühür. Yayılan renk mührün arkasından çıkar; yerleşimi büyütmez.
    private func seal(_ f: SealFrame) -> some View {
        ZStack {
            ScallopCircle().fill(MPColor.backgroundSurface)
                .frame(width: Self.sealSize * 1.5, height: Self.sealSize * 1.5)
                .scaleEffect(f.ring)
            Circle().strokeBorder(tone.deep.opacity(0.5 * (1 - f.shock)), lineWidth: MP.S.x2 * (1 - f.shock))
                .frame(width: Self.sealSize, height: Self.sealSize)
                .scaleEffect(1 + f.shock * 1.1)
                .opacity(f.shock > 0 ? 1 : 0)
            Group {
                if let lead {
                    MPBadgeArt(badge: lead, unlocked: true, size: Self.sealSize)
                }
            }
            .scaleEffect(x: f.sealScale * f.sealX, y: f.sealScale * f.sealY, anchor: .bottom)
            .offset(y: f.sealLift * Self.sealSize)
        }
        .background {
            if f.wipe > 0, f.wipe < 1 {
                // Ekranın köşesine yetişecek boy; büyütülür, yerleşime girmez.
                ScallopCircle().fill(tone.soft)
                    .frame(width: Self.sealSize, height: Self.sealSize)
                    .scaleEffect(1 + f.wipe * 17)
            }
        }
        .accessibilityHidden(true)
    }

    /// Küçük armalar ve "ve N rozet daha"; kalan değil, kazanılan söylenir.
    private var others: some View {
        let small = level == nil ? rest : Array(rest.dropFirst())
        return VStack(spacing: MPSpacing.xs) {
            HStack(spacing: MPSpacing.sm) {
                ForEach(small.prefix(4)) { MPBadgeArt(badge: $0, unlocked: true, size: 44) }
            }
            Text(small.count == 1 ? "ve 1 rozet daha" : "ve \(small.count) rozet daha")
                .mpText(.footnote).foregroundStyle(MPColor.textPrimary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(small.map(\.title).joined(separator: ", "))
    }

    /// VoiceOver: "Yeni rozet: Ay arkadaşı, 2. kat."
    private var spokenSummary: String {
        var parts: [String] = []
        if let level { parts.append("Yeni yıldız katı: \(level.title)") }
        for badge in badges {
            parts.append(badge.family.isTiered
                         ? "Yeni rozet: \(badge.family.title), \(badge.tier). kat"
                         : "Yeni rozet: \(badge.title)")
        }
        return parts.joined(separator: ". ") + "."
    }
}
