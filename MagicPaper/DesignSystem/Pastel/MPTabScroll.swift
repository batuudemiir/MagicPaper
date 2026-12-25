import SwiftUI

/// Çocuk kök sekmesinin kaydırması: seçili sekmeye yeniden dokununca başa döner.
/// Açık alt sayfaları `MPRouter.reselectTab` kapatır.
struct MPTabScroll<Content: View>: View {
    let tab: MPTab
    /// Kaydırma tepeden ayrıldı mı (saat çubuğu zemini için, isteğe bağlı).
    var scrolled: Binding<Bool>? = nil
    /// Boyalı sahneyle başlayan sayfa (ana sayfa) saat çubuğunun zeminini kendisi yönetir.
    var ownsBackdrop = false
    @ViewBuilder var content: Content

    @EnvironmentObject private var app: MPAppState
    @State private var localScrolled = false
    private let top = "mp-tab-top"

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(showsIndicators: false) {
                content.id(top).mpTracksScroll(scrolled ?? $localScrolled)
            }
            // Kaydırınca içerik saatin arkasından geçmesin (9 Aralık incelemesi).
            .overlay(alignment: .top) {
                if scrolled == nil, !ownsBackdrop { MPStatusBarBackdrop(visible: localScrolled) }
            }
            .onChange(of: app.router.tabReselections) { _, _ in
                guard app.router.tab == tab else { return }
                withAnimation(MP.M.gated(MP.M.base)) { reader.scrollTo(top, anchor: .top) }
            }
        }
    }
}
