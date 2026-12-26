import SwiftUI

/// Okuyucuda "Konuşalım" (Faz 11): 2-3 sayfada bir arkadaşın yanında çıkan "?"
/// balonuna (`ReaderChrome`, 25 Aralık 2026) dokununca açılan soru kartı.
///
/// Ebeveyn içindir: çocuk okurken büyüğün sorabileceği tek bir açık soru.
/// Doğru cevabı yok, puanlanmaz, kaydedilmez (`StoryTalkPrompts`). Kart içerik
/// olduğu için cam değil kâğıt (`ReaderWordCard` ile aynı dil); dışına
/// dokununca kapanır.
struct ReaderTalkCard: View {
    let question: String
    let theme: MP.ReadTheme
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MP.S.x2) {
            Text("Konuşalım")
                .font(MP.F.labelMD())
                .foregroundStyle(theme.muted)
            Text(question)
                .font(MP.F.displaySM())
                .foregroundStyle(theme.foreground)
                .fixedSize(horizontal: false, vertical: true)
                .mpArrival(2)
            Text("Cevabın doğrusu yanlışı yok. Konuşunca masala dönebilirsiniz.")
                .font(MP.F.bodyMD())
                .foregroundStyle(theme.body)
                .fixedSize(horizontal: false, vertical: true)
                .mpArrival(4)
            MPButton(title: "Masala dön", kind: .ghost, action: onClose)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, MP.S.x4)
        .padding(.vertical, MP.S.x3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .mpEdge(fill: theme.isDark ? theme.paper : MP.C.surfaceCard,
                edge: theme.isDark ? theme.muted.opacity(0.35) : MP.C.edgeCard,
                radius: MP.R.card)
        .overlay {
            RoundedRectangle(cornerRadius: MP.R.card, style: .continuous)
                .strokeBorder(theme.isDark ? theme.muted.opacity(0.35) : MP.C.edgeCard, lineWidth: MP.E.line)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape, onClose)
    }
}
