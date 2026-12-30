import SwiftUI

/// Sahnesi olmayan çocuk sayfası (karar: 30 Aralık 2026, Batuhan: "make simple"): başlık,
/// altında tek iş. Raf, arama, Haftam ve Kelimeler. Kâğıdı tepe sayfalarınınkiyle aynı.
struct KidPlainPage<Content: View>: View {
    let title: String
    var spacing: CGFloat = MPSpacing.xxl
    var bottomPadding: CGFloat = MPSpacing.xxxl
    /// Geniş ekranda ortadaki sütun; kapak ızgarasında `shelfColumn`.
    var column: CGFloat = PageWidth.textColumn
    let onBack: () -> Void
    @ViewBuilder let content: Content

    @State private var pastHeader = false
    @State private var width: CGFloat = 390

    var body: some View {
        let gutter = PageWidth.gutter(width, column: column)
        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: spacing) {
                HillPageHeader(title: title, onBack: onBack)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .mpClearsWindowButtons(after: gutter)
                    .padding(.top, MPSpacing.lg)
                    .mpTracksScroll($pastHeader)
                content
            }
            .padding(.horizontal, gutter)
            .padding(.bottom, bottomPadding)
            .environment(\.pageGutter, gutter)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .overlay(alignment: .top) { MPStatusBarBackdrop(visible: pastHeader) }
        .background(MP.C.Room.paper.ignoresSafeArea())
    }
}
