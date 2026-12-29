import SwiftUI

/// Kaydırılan bir sayfada saat çubuğunun arkası: yazı saatin arkasından geçerken
/// okunmasın diye içerik orada bulanıklaşır ve altta yumuşakça netleşir.
///
/// 25 Aralık 2026 (Batuhan): düz beyaz şerit kalktı. Kapakların ve manzaranın
/// üstünde beyaz bir dikdörtgen gibi duruyordu. Boyalı sahneyle ya da gökle
/// başlayan sayfada sahne saatin altından çıkana kadar hiçbir şey çizilmez
/// (`mpTracksScene`).
///
/// Kullanım: kaydırma içeriğinin ilk kabına `.mpTracksScroll($scrolled)` ya da
/// sahneye `.mpTracksScene($scrolled)`; kaydırma görünümüne
/// `.overlay(alignment: .top) { MPStatusBarBackdrop(visible: scrolled) }`.
struct MPStatusBarBackdrop: View {
    let visible: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    /// Saat çubuğunun en büyük yüksekliği; sahnenin altından çıktığı yer.
    static let clock: CGFloat = 62

    var body: some View {
        // Sıfır yükseklikli şerit güvenli alanın tepesinde durur, saat çubuğunun
        // arkasına uzanır: içeriğin üstüne hiçbir zaman inmez.
        Color.clear
            .frame(maxWidth: .infinity, maxHeight: 0)
            .background(alignment: .top) {
                Group {
                    if reduceTransparency {
                        MPColor.backgroundSurface
                    } else {
                        Rectangle().fill(.ultraThinMaterial)
                            .mask {
                                LinearGradient(stops: [.init(color: MP.C.introInk, location: 0.6),
                                                       .init(color: MP.C.introInk.opacity(0), location: 1)],
                                               startPoint: .top, endPoint: .bottom)
                            }
                    }
                }
                .ignoresSafeArea(edges: [.top, .horizontal])
            }
            .opacity(visible ? 1 : 0)
            .animation(reduceMotion ? nil : MP.M.easeOut, value: visible)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

extension View {
    /// Kaydırma içeriğinin tepesi saat çubuğunun altına girdi mi.
    func mpTracksScroll(_ scrolled: Binding<Bool>) -> some View {
        onGeometryChange(for: Bool.self) { $0.frame(in: .scrollView).minY < -MPSpacing.sm } action: {
            scrolled.wrappedValue = $0
        }
    }

    /// Sayfanın başındaki sahne saat çubuğunun altından bütünüyle çıktı mı.
    func mpTracksScene(_ past: Binding<Bool>) -> some View {
        onGeometryChange(for: Bool.self) { $0.frame(in: .scrollView).maxY < MPStatusBarBackdrop.clock } action: {
            past.wrappedValue = $0
        }
    }

    /// Sayfa aşağı çekilince sahnenin üstünde beyaz boşluk açılmaz: gök yukarı uzar.
    func mpSkyAbove(_ color: Color) -> some View {
        background(alignment: .top) {
            color.frame(height: MPSkyLayout.pull).offset(y: -MPSkyLayout.pull)
                .accessibilityHidden(true)
        }
    }

    /// Aynısı boyalı resimde: resmin aynadaki yansıması üstüne eklenir, dikişi görünmez.
    func mpMirrorAbove<Art: View>(height: CGFloat, @ViewBuilder _ art: () -> Art) -> some View {
        background(alignment: .top) {
            art()
                .frame(height: height)
                .frame(maxWidth: .infinity)
                .clipped()
                .scaleEffect(x: 1, y: -1)
                .offset(y: -height)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

enum MPSkyLayout {
    /// Aşağı çekince sahnenin üstünde açılan payın en büyüğü (`mpSkyAbove`).
    static let pull: CGFloat = 900
}
