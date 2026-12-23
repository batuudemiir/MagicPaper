import SwiftUI

/// Okuyucuda yeni kelimeye dokununca açılan kâğıt kart (21 Ekim 2026).
///
/// Kelime (başlık fontu, `MP.F.displaySM`), tek cümlelik anlamı ve "dinle" dairesi. İçerik olduğu
/// için cam değil kâğıt: `mpEdge` ile sert alt kenar, gölge yok. Kapat düğmesi
/// yok; kartın dışında bir yere dokununca kapanır (`StoryReaderView`), o
/// dokunuş sayfayı çevirmez. VoiceOver'da kaçış hareketi kapatır.
struct ReaderWordCard: View {
    let word: StoryWord
    let theme: MP.ReadTheme
    /// `nil`: dinle düğmesi yok (cihaz anlatıcısı kapalı).
    let onSpeak: (() -> Void)?
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Kart çizgiden açılır, sonra kalem kelimenin altını çizer.
    @State private var opened = false

    var body: some View {
        VStack(alignment: .leading, spacing: MP.S.x1) {
            HStack(alignment: .center, spacing: MP.S.x3) {
                Text(word.term)
                    .font(MP.F.displaySM())
                    .foregroundStyle(theme.foreground)
                    .fixedSize(horizontal: false, vertical: true)
                    .mpPenUnderline(opened, color: theme.highlight)
                Spacer(minLength: MP.S.x2)
                if let onSpeak {
                    Button(action: onSpeak) {
                        MPIcon("speaker.wave.2", size: MP.G.md, weight: .semibold)
                            .foregroundStyle(MP.C.brandInk)
                            .frame(width: MP.S.tapMin, height: MP.S.tapMin)
                            .background(MP.C.brandSoft, in: Circle())
                            .contentShape(Circle())
                    }
                    .buttonStyle(MPPressStyle())
                    .accessibilityLabel("\(word.term) kelimesini dinle")
                }
            }
            Text(word.meaning)
                .font(MP.F.bodyMD())
                .foregroundStyle(theme.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, MP.S.x4)
        .padding(.vertical, MP.S.x3)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Açık kâğıtta kart bir ton daha açık; koyu kâğıtta sayfanın kendi
        // tonunda, kenarıyla ayrılır.
        .mpEdge(fill: theme.isDark ? theme.paper : MP.C.surfaceCard,
                edge: theme.isDark ? theme.muted.opacity(0.35) : MP.C.edgeCard,
                radius: MP.R.card)
        .scaleEffect(y: opened || reduceMotion ? 1 : 0.2, anchor: .bottom)
        .onAppear { withAnimation(MP.M.gated(MP.M.spring)) { opened = true } }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Yeni kelime: \(word.term)")
        .accessibilityAction(.escape, onClose)
    }
}
