import SwiftUI

/// Akşam kartında seçilen yol; pencere kapandıktan sonra `MPAppState`
/// açar (`runBedtimeChoice`).
enum BedtimeChoice: Equatable {
    /// Uyku öncesi modunda yeni masal: doğrudan "Masalda kimler olsun?".
    case bedtimeStory
    /// Yarım kalan masala devam.
    case resume(Story)
    /// Mod adımından, üç mod da seçilebilir.
    case otherStory
    /// Uyku modunda dinlemek (Faz 11, `MPFeatures.sleepMode`).
    case sleepMode
}

/// "Bu geceki masal": uyku saatinde Ana sayfa kartının açtığı pencere
/// (karar 15 Ekim 2026, `docs/UYKU_MODU_V2_PLANI.md`).
///
/// Yalnızca karta dokununca açılır; akşam kendiliğinden gelmez (ilke 7).
/// Uyku öncesi öne çıkar, ama akşam başka bir masal da seçilebilir. Ragi
/// burada yok: sahnede zaten uyuyor, ekranda tek maskot.
struct BedtimeStorySheet: View {
    /// Yarım kalan masal, varsa (`MPTonightSource`).
    let resumeStory: Story?
    /// Uyku modunda dinlenecek bir masal var ve uyku modu açık (Faz 11).
    var canListen = false
    let onChoose: (BedtimeChoice) -> Void

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var settings = MPSettingsStore.shared
    @ObservedObject private var routine = MPBedtimeRoutine.shared

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: MPSpacing.lg) {
                BedtimeWindow(done: settings.bedtimeRoutine
                              ? routine.done(for: ProfileManager.shared.currentProfile?.id).count : 0)

                VStack(spacing: MPSpacing.xs) {
                    Text("Bu geceki masal")
                        .mpText(.page).foregroundStyle(MPColor.textPrimary)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    Text("Kısa, sakin ve uykuya hazırlayan bir masal.")
                        .mpText(.body).foregroundStyle(MPColor.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // Faz 11: akşam sırası. Ebeveyn Güvenlik'ten kapatabilir.
                if settings.bedtimeRoutine {
                    BedtimeRoutineCard()
                }

                VStack(spacing: MPSpacing.sm) {
                    MPButton(title: "Uyku masalı yaz", systemImage: "moon.fill", fullWidth: true) {
                        choose(.bedtimeStory)
                    }
                    .accessibilityHint("Masalda kimlerin olacağını seçmeye geçer")

                    if let story = resumeStory {
                        VStack(spacing: MPSpacing.xxs) {
                            MPButton(title: "Kaldığın yerden devam et", systemImage: "play.fill",
                                     kind: .secondary, fullWidth: true) {
                                choose(.resume(story))
                            }
                            .accessibilityLabel("Kaldığın yerden devam et: \(story.title)")
                            Text(story.title).mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                                .multilineTextAlignment(.center)
                                .accessibilityHidden(true)
                        }
                    }

                    if canListen {
                        MPButton(title: "Uyku modunda dinle", systemImage: "headphones",
                                 kind: .secondary, fullWidth: true) {
                            choose(.sleepMode)
                        }
                        .accessibilityHint("Son uyku masalı sesli okunur, ekran yavaşça kararır")
                    }

                    MPButton(title: "Başka bir masal seçeyim", kind: .ghost) {
                        choose(.otherStory)
                    }
                    .accessibilityHint("Masal türünü seçmeye geçer")
                }
            }
            .padding(.horizontal, MPSpacing.screenH + MPSpacing.lg)
            .padding(.top, MPSpacing.xxl)
            .padding(.bottom, MPSpacing.lg)
        }
        .mpSheet(.full)
    }

    private func choose(_ choice: BedtimeChoice) {
        MPHaptics.tap()
        onChoose(choice)
        dismiss()
    }
}

/// Odanın penceresi: akşam sırasının adımları tamamlandıkça gökyüzü koyulaşır,
/// son adımda (ışık) ay bütünüyle doğar. Yavaş ve sessiz; zıplama yok.
private struct BedtimeWindow: View {
    /// Tamamlanan adım, 0...4.
    let done: Int

    private var night: Double { Double(done) / Double(MPBedtimeRoutine.Step.allCases.count) }

    private static let stars: [(x: CGFloat, y: CGFloat, size: CGFloat)] = [
        (0.2, 0.28, 8), (0.8, 0.22, 10), (0.68, 0.6, 7), (0.32, 0.62, 6)
    ]

    var body: some View {
        let width = MPSize.minTouchHero * 1.8
        let height = MPSize.minTouchHero * 1.2
        ZStack {
            MPWorldTone.lav.soft
            MP.C.introNight.opacity(0.25 + 0.75 * night)
            ForEach(0..<Self.stars.count, id: \.self) { i in
                IntroSparkle().fill(MP.C.introStar)
                    .frame(width: Self.stars[i].size, height: Self.stars[i].size)
                    .position(x: width * Self.stars[i].x, y: height * Self.stars[i].y)
                    .opacity(done > i ? 1 : 0)
            }
            Circle().fill(MP.C.introMoon)
                .frame(width: height * 0.42, height: height * 0.42)
                .offset(y: height * 0.62 * (1 - night))
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous))
        .animation(MP.M.gated(MP.M.nightRise), value: done)
        .accessibilityHidden(true)
    }
}

#Preview("Bu geceki masal") {
    Color.clear.sheet(isPresented: .constant(true)) {
        BedtimeStorySheet(resumeStory: nil) { _ in }
    }
}
