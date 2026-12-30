import SwiftUI

private struct PageGutterKey: EnvironmentKey { static let defaultValue: CGFloat = MPSpacing.screenH }

extension EnvironmentValues {
    /// Sayfanın yan boşluğu (`PageWidth.gutter`). Yana kayan sıralar bununla ekranın kenarına
    /// kadar taşar; geniş ekranda sütunun kenarında kesilmez.
    var pageGutter: CGFloat {
        get { self[PageGutterKey.self] }
        set { self[PageGutterKey.self] = newValue }
    }
}

extension View {
    /// Tepesi olmayan düz sayfada içerik geniş ekranda ortadaki yazı sütununda durur;
    /// telefonda yalnız `gutter` kadar yan boşluk. Sayfanın kaydırılan içeriğine ve alt düğmesine.
    func mpColumn(gutter: CGFloat = MPSpacing.screenH) -> some View {
        padding(.horizontal, gutter)
            .frame(maxWidth: PageWidth.textColumn + 2 * MPSpacing.screenH)
            .frame(maxWidth: .infinity)
    }

    /// Aynı sütunda duran üst satır; iPad penceresinin düğmelerinden de kaçar.
    func mpHeaderColumn() -> some View { modifier(HeaderColumn()) }
}

private struct HeaderColumn: ViewModifier {
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        let gutter = PageWidth.gutter(width)
        content
            .mpClearsWindowButtons(after: gutter)
            .padding(.horizontal, gutter)
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}
