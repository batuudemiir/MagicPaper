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
