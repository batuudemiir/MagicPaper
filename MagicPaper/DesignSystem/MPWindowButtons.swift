import SwiftUI

// iPad'de küçültülmüş pencerenin kapat, küçült ve büyüt düğmeleri sol üst köşede, uygulamanın
// üstünde durur; geri ve kapat düğmelerimiz onların altında kalıyordu (30 Aralık 2026).
// SwiftUI'ın `containerCornerOffset`'i gizli gezinme çubuğunun içindeki sayfalarda kaydırmıyor;
// bu yüzden düğmelerin genişliği pencerenin kökünde bir kez ölçülür.

private struct WindowButtonsKey: EnvironmentKey { static let defaultValue: CGFloat = 0 }

extension EnvironmentValues {
    /// Pencere düğmelerinin sol kenardan başlayan genişliği; telefonda 0.
    fileprivate(set) var windowButtons: CGFloat {
        get { self[WindowButtonsKey.self] }
        set { self[WindowButtonsKey.self] = newValue }
    }
}

extension View {
    /// Pencerenin kökünde: düğmelerin genişliğini ölçüp bütün sayfalara verir.
    func mpMeasuresWindowButtons() -> some View { modifier(WindowButtonsMeter()) }

    /// Üst satır pencere düğmelerinin sağından başlar. `after`: satırın kendi sol boşluğu.
    func mpClearsWindowButtons(after gutter: CGFloat) -> some View { modifier(WindowButtonsRoom(gutter: gutter)) }
}

private struct WindowButtonsMeter: ViewModifier {
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        // Pencere düğmesi yalnız iPad'de vardır; telefonun yuvarlak köşesi sayılmaz.
        if #available(iOS 26.0, *), UIDevice.current.userInterfaceIdiom == .pad {
            content
                .environment(\.windowButtons, width)
                .background {
                    Color.clear
                        .onGeometryChange(for: CGFloat.self) { $0.containerCornerInsets.topLeading.width } action: { width = $0 }
                        .ignoresSafeArea()
                }
        } else {
            content
        }
    }
}

private struct WindowButtonsRoom: ViewModifier {
    let gutter: CGFloat
    @Environment(\.windowButtons) private var buttons

    func body(content: Content) -> some View {
        content.padding(.leading, PageWidth.windowRoom(buttons: buttons, after: gutter))
    }
}
