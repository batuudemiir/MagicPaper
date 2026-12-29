import SwiftUI

/// Sahnesi olmayan çocuk sayfası (karar: 30 Aralık 2026, Batuhan: "make simple"): başlık,
/// altında tek iş. Raf, arama, Haftam ve Kelimeler. Kâğıdı tepe sayfalarınınkiyle aynı.
struct KidPlainPage<Content: View>: View {
    let title: String
    var spacing: CGFloat = MPSpacing.xxl
    var bottomPadding: CGFloat = MPSpacing.xxxl
    let onBack: () -> Void
    @ViewBuilder let content: Content

    @State private var pastHeader = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: spacing) {
                HillPageHeader(title: title, onBack: onBack)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, MPSpacing.lg)
                    .mpTracksScroll($pastHeader)
                content
            }
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.bottom, bottomPadding)
        }
        .overlay(alignment: .top) { MPStatusBarBackdrop(visible: pastHeader) }
        .background(MP.C.Room.paper.ignoresSafeArea())
    }
}
