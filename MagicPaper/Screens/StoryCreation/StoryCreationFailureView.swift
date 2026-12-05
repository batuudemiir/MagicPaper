import SwiftUI

/// 43 · Üretim başarısız (`UretimHata`).
///
/// Bir cümle ve bir yol: ayrıntı log'a gider, ebeveyne değil (§29). Suçlamaz.
/// Teslimdeki "Yıldızın geri verildi" satırı yok: yıldız yok.
struct StoryCreationFailureView: View {

    let onRetry: () -> Void
    let onClose: () -> Void
    var reason: StoryFailureReason = .general
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                MPCircleButton(systemImage: "xmark", accessibilityLabel: String(localized: "Kapat", locale: locale), action: onClose)
                Spacer()
            }
            .padding(.top, MPSpacing.sm)

            MPStateView(mascot: .surprised, tone: .pink, title: String(localized: "Masal biraz takılı kaldı", locale: locale),
                        message: reason.message(in: locale)) {
                MPButton(title: String(localized: "Tekrar dene", locale: locale), systemImage: "arrow.counterclockwise", fullWidth: true, action: onRetry)
                    .padding(.horizontal, MPSpacing.xl)
                MPButton(title: String(localized: "Ana sayfaya dön", locale: locale), kind: .ghost, action: onClose)
            }
        }
        .padding(.horizontal, MPSpacing.screenH)
    }
}

#Preview("43 · Üretim başarısız") {
    StoryCreationFailureView(onRetry: {}, onClose: {})
        .background(MPColor.backgroundKid)
}
