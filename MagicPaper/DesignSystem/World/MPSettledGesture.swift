import SwiftUI

extension View {
    /// Parmağı izleyen jest: `onEnded` gelmeden kesilse de `settled` çağrılır.
    ///
    /// Sistem bir sürüklemeyi yarıda kesebilir: ikinci parmak, bildirim merkezi,
    /// jestin o an kapanması. SwiftUI o zaman `onEnded` çağırmaz, sürüklenen şey
    /// havada kalır (çark iki koltuk arasında, sayfa yarı kıvrık). `settled` her
    /// jestten sonra bir kez gelir, `onEnded` geldiyse ondan sonra; bu yüzden
    /// yapacak iş kalmadıysa hiçbir şey yapmamalı.
    func mpGesture<G: Gesture>(_ gesture: G, including mask: GestureMask = .all, simultaneous: Bool = false,
                               settled: @escaping () -> Void) -> some View {
        modifier(MPSettledGesture(gesture: gesture, mask: mask, simultaneous: simultaneous, settled: settled))
    }
}

private struct MPSettledGesture<G: Gesture>: ViewModifier {
    let gesture: G
    let mask: GestureMask
    let simultaneous: Bool
    let settled: () -> Void

    /// Jest biterken de kesilirken de SwiftUI bunu kendisi sıfırlar.
    @GestureState private var isLive = false

    func body(content: Content) -> some View {
        let tracked = gesture.updating($isLive) { _, live, _ in live = true }
        Group {
            if simultaneous {
                content.simultaneousGesture(tracked, including: mask)
            } else {
                content.gesture(tracked, including: mask)
            }
        }
        .onChange(of: isLive) { _, live in
            guard !live else { return }
            // Bir tur sonra: `onEnded` geldiyse sözü önce onundur.
            DispatchQueue.main.async { if !isLive { settled() } }
        }
    }
}
