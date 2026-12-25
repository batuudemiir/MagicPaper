import SwiftUI

/// Aa panelinden kâğıt değişti: eski kâğıdın sayfası ve yayılmanın başladığı yer.
struct ReaderPaperChange: Equatable {
    let id: Int
    let from: MP.ReadTheme
    /// Ekran koordinatında.
    let origin: CGPoint
}

/// Eski sayfa üstte durur ve dokunulan yerden açılan delik altındaki yeni kâğıdı
/// gösterir. Yeni sayfa zaten yerindedir; bitince üstteki kalkar.
struct ReaderPaperSpread: ViewModifier {
    let from: CGPoint
    let onDone: () -> Void

    @State private var reach: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .mask {
                GeometryReader { proxy in
                    let frame = proxy.frame(in: .global)
                    let center = CGPoint(x: from.x - frame.minX, y: from.y - frame.minY)
                    let far = hypot(max(center.x, proxy.size.width - center.x), max(center.y, proxy.size.height - center.y))
                    Rectangle()
                        .overlay {
                            Circle()
                                .frame(width: 2 * far, height: 2 * far)
                                .scaleEffect(max(reach, 0.001))
                                .position(center)
                                .blendMode(.destinationOut)
                        }
                        .compositingGroup()
                }
            }
            .onAppear {
                withAnimation(.timingCurve(0.3, 0.1, 0.3, 1, duration: MP.M.ReaderBeat.spread), completionCriteria: .logicallyComplete) {
                    reach = 1
                } completion: { onDone() }
            }
    }
}
