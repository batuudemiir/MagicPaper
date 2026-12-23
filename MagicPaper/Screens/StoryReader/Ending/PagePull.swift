import CoreGraphics
import Foundation

/// Son sayfanın kitaba çekilmesi (karar: 23 Aralık 2026, Batuhan). Sayfa bir kutu gibi
/// küçülmez: kitabın ağzı onu kumaş gibi içine çeker. Kelimeler tek tek uçar, resim
/// kâğıttan kopup kendi yayıyla dalar. `calm` (gece ve okuma vakti): takla yok, yaylar küçük.
///
/// Saf hesap, ekran noktasında. `p` 0 düz sayfa, 1 hepsi kitapta.
enum PagePull {
    private typealias M = EndingMotion

    /// Kumaşın bir satırı: sayfadaki yeri (`source`) ve şimdiki kenarları.
    struct Row: Equatable {
        let source: CGFloat
        let y: CGFloat
        let left: CGFloat
        let right: CGFloat
    }

    static func cloth(at p: Double, time t: Double, size: CGSize, mouth: CGPoint, calm: Bool, rows n: Int = 60) -> [Row] {
        let unit = Double(size.width) / 282, half = Double(size.width) / 2
        let mouthY = Double(mouth.y), height = Double(size.height)
        let tip = M.seg(p, 0.16, 0.4)
        return (0...n).map { i in
            let source = height * Double(i) / Double(n)
            let above = source < mouthY
            /// Ağza uzaklık, 0...1: yakın satır önce çekilir.
            let far = above ? (mouthY - source) / max(mouthY, 1) : 0
            let below = above ? 0 : (source - mouthY) / max(height - mouthY, 1)
            let narrow = MPCurve.easeInOut(M.seg(p, 0.02 + 0.26 * far, 0.52))
            let pull = M.seg(p, 0.06 + 0.16 * far, 0.74)
            let fall = above ? pull * pull * (1.5 - 0.5 * pull) : MPCurve.easeInOut(M.seg(p, 0, 0.3))
            // Uç sivrilir, gövde damla gibi kalır: hiçbir anda düz kenarlı şerit yok.
            let taper = above
                ? M.mix(1, min(1, (1 - far) / 0.55).squareRoot(), tip)
                : M.mix(1, max(0, 1 - below * below).squareRoot(), M.seg(p, 0.02, 0.16))
            let belly = (calm ? 10.0 : 16) * unit * sin(.pi * min(1, far * 1.15)) * narrow
            let sway = (calm ? 9.0 : 24) * unit * sin(t * (calm ? 4 : 8) - far * 4.2) * narrow * far * (1 - fall * 0.6)
            let neck = (above ? 11 + 9 * (1 - far) : 5) * unit
            let w = (M.mix(half, neck, narrow) + belly * (1 - fall * 0.7)) * taper
            let middle = M.mix(half, Double(mouth.x), narrow) + sway
            return Row(source: CGFloat(source), y: CGFloat(M.mix(source, mouthY, fall)),
                       left: CGFloat(middle - w), right: CGFloat(middle + w))
        }
    }

    /// Kumaşın kıvrım gölgeleri: genişliğe oran ve koyuluk.
    static let folds: [(at: Double, ink: Double)] = [(-0.98, 0.2), (-0.55, 0.1), (-0.12, 0.07), (0.34, 0.1), (0.8, 0.15), (0.99, 0.2)]

    struct Flying: Equatable {
        var spot: CGPoint
        var scale = 1.0
        var stretch = 1.0
        var spin = 0.0
        var opacity = 1.0
    }

    /// `i`. kelime: sondakiler biraz önce, her biri kendi yayıyla ağza uçar.
    static func word(_ i: Int, of count: Int, at p: Double, from: CGPoint, mouth: CGPoint, unit: Double, calm: Bool) -> Flying {
        let late = Double(count - 1 - i) / Double(max(count, 1)) * 0.12
        let u = M.seg(p, 0.03 + 0.035 * Double((i * 5) % 7) + late, 0.42)
        guard u > 0 else { return Flying(spot: from) }
        let e = u * u * (3 - 2 * u), side: Double = i.isMultiple(of: 2) ? -1 : 1, arc = M.arc(u)
        return Flying(spot: CGPoint(x: M.mix(Double(from.x), Double(mouth.x), e) + side * (calm ? 10 : 30) * unit * arc,
                                    y: M.mix(Double(from.y), Double(mouth.y), u * u) - (calm ? 14 : 58) * unit * arc),
                      scale: M.mix(1, 0.22, e),
                      spin: calm ? side * 0.12 * arc : side * (1.1 * arc + 0.5 * e),
                      opacity: 1 - M.seg(u, 0.86, 0.14))
    }

    /// Kâğıtsız çizim: çömelir, kâğıttan kopar, takla atıp ağza dalar. `spot` ortası.
    static func art(at p: Double, from: CGPoint, mouth: CGPoint, unit: Double, calm: Bool) -> Flying {
        let u = M.seg(p, 0.14, 0.74)
        guard u > 0 else {
            return Flying(spot: from, stretch: 1 - 0.15 * sin(M.seg(p, 0, 0.16) * .pi / 2))
        }
        let goal = Double(mouth.y) + 26 * unit
        let e = MPCurve.easeInOut(calm ? min(1, u * 1.15) : max(0, (u - 0.25) / 0.75))
        var f = Flying(spot: from, scale: M.mix(1, 0.26, e))
        if calm {
            f.spot = CGPoint(x: M.mix(Double(from.x), Double(mouth.x), u), y: M.mix(Double(from.y), goal, MPCurve.easeInOut(u)))
            f.spin = 0.05 * sin(u * 2 * .pi)
            f.stretch = 1 + 0.04 * abs(2 * u - 0.75) * min(1, u * 6)
        } else {
            f.spot = CGPoint(x: M.mix(Double(from.x), Double(mouth.x), u) + 34 * unit * sin(u * .pi * 1.5) * (1 - u),
                             y: M.mix(Double(from.y), goal, u * u) - 88 * unit * M.arc(u))
            f.spin = 2 * .pi * MPCurve.easeInOut(M.seg(u, 0.08, 0.86))
            f.stretch = 0.85 + 0.15 * min(1, u * 6) + 0.2 * abs(2 * u - 0.75) * min(1, u * 6)
        }
        return f
    }
}
