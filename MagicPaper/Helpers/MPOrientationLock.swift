import SwiftUI
import UIKit

/// Ekran yönü: uygulama dikey, okuyucu yatay da olabilir (3 Aralık 2026).
///
/// `Info.plist` iPhone'da yatayı da açıyordu ama yatay düzen yalnızca
/// okuyucuda var (`verticalSizeClass`). Yatakta yan yatan çocukla ana sayfa,
/// sekme çubuğu ve paywall yatayda açılıyordu. Plist hâlâ üç yönü bildirir
/// (okuyucu döndürebilsin diye); asıl izin `AppDelegate`'in
/// `supportedInterfaceOrientationsFor` cevabından, yani buradan gelir.
@MainActor
enum MPOrientationLock {
    private(set) static var mask: UIInterfaceOrientationMask = .portrait

    /// Okuyucu açıldı: masal yatayda da okunur.
    static func allowLandscape() { set(.allButUpsideDown) }

    /// Okuyucu kapandı: uygulama dikeye döner (yataysa döndürülür).
    static func portraitOnly() { set(.portrait) }

    private static func set(_ newMask: UIInterfaceOrientationMask) {
        guard newMask != mask else { return }
        mask = newMask
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
            if newMask == .portrait, scene.interfaceOrientation.isLandscape {
                scene.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait))
            }
        }
    }
}

extension View {
    /// Bu ekran görünürken yatay yön açık; kapanınca uygulama dikeye döner.
    func mpAllowsLandscape() -> some View {
        onAppear { MPOrientationLock.allowLandscape() }
            .onDisappear { MPOrientationLock.portraitOnly() }
    }
}
