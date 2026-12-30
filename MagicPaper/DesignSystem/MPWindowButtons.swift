import SwiftUI

extension View {
    /// iPad'de küçültülmüş pencerenin kapat, küçült ve büyüt düğmeleri sol üst köşede,
    /// uygulamanın üstünde durur; bizim geri ve kapat düğmemiz onların altında kalıyordu
    /// (30 Aralık 2026). Üst satır düğmeler varken sağa kayar ve kalan yere sığar.
    /// Pencere düğmesi yalnız iPad'de vardır: telefonda yerleşim hiç değişmez.
    @ViewBuilder
    func mpClearsWindowButtons() -> some View {
        if #available(iOS 26.0, *), UIDevice.current.userInterfaceIdiom == .pad {
            containerCornerOffset(.leading, sizeToFit: true)
        } else {
            self
        }
    }
}
