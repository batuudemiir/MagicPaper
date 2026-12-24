import SwiftUI

/// Hareket setinin saf parçaları (karar: 23 Aralık 2026, Batuhan;
/// `docs/HAREKET_SETI.md`). Zamandan değere: çizimden bağımsız, test edilir.
/// Süreler burada değil, `MP.M`'de.
enum MPCurve {

    /// `a` ile `b` arasındaki yol, 0...1.
    static func part(_ t: Double, from a: Double, to b: Double) -> Double {
        min(max((t - a) / (b - a), 0), 1)
    }

    static func easeOut(_ u: Double) -> Double { 1 - pow(1 - u, 3) }
    static func easeIn(_ u: Double) -> Double { u * u * u }
    static func easeInOut(_ u: Double) -> Double { u < 0.5 ? 4 * u * u * u : 1 - pow(-2 * u + 2, 3) / 2 }

    /// `MP.M.jelly`'nin zamandan okunan hâli: 0'dan çıkar, 1'i iki kez geçip oturur.
    static func jelly(_ t: Double) -> Double {
        guard t > 0 else { return 0 }
        let z = MP.M.jellyDamping
        let w = 2 * .pi / MP.M.jellyResponse
        let wd = w * (1 - z * z).squareRoot()
        return 1 - exp(-z * w * t) * (cos(wd * t) + z * w / wd * sin(wd * t))
    }
}

/// Başlık harf harf jöle gibi yerine zıplar. Yerleşim baştan kurulur, satır
/// kaymaz; VoiceOver düz metni okur. iOS 17'de metin bütün olarak belirir.
struct MPPopText: View {
    let text: Text
    /// İlk harften beri geçen süre, sn.
    let time: Double

    var body: some View {
        if #available(iOS 18.0, *) {
            text.textRenderer(PopRenderer(time: time))
        } else {
            text.opacity(MPCurve.part(time, from: 0, to: 0.26))
        }
    }
}

@available(iOS 18.0, *)
extension Text.Layout {
    /// iOS 27 ortalı metni `displayPadding` kadar genişlemiş kutuda ortalar ve satırlar
    /// sağa kayar. En soldaki satırın payı kadar geri alınır, `padding`'den çok değil.
    func drift(padding: CGFloat) -> CGFloat {
        Swift.min(map { $0.typographicBounds.rect.minX }.min() ?? 0, padding)
    }
}

@available(iOS 18.0, *)
private struct PopRenderer: TextRenderer {
    let time: Double

    /// Harf zıplarken satırdan taşar; kırpılmasın.
    var displayPadding: EdgeInsets {
        EdgeInsets(top: MP.S.x6, leading: MP.S.x2, bottom: MP.S.x3, trailing: MP.S.x2)
    }

    func draw(layout: Text.Layout, in ctx: inout GraphicsContext) {
        ctx.translateBy(x: -layout.drift(padding: displayPadding.leading), y: 0)
        var index = 0
        for line in layout {
            for run in line {
                for slice in run {
                    let local = time - Double(index) * MP.M.SealBeat.letterGap
                    index += 1
                    guard local > 0 else { continue }
                    let grown = MPCurve.jelly(local)
                    let box = slice.typographicBounds.rect
                    var letter = ctx
                    letter.opacity = min(1, local * 12)
                    letter.translateBy(x: box.midX, y: box.maxY + (1 - grown) * box.height * 0.5)
                    letter.scaleBy(x: max(0.01, grown), y: max(0.01, grown))
                    letter.translateBy(x: -box.midX, y: -box.maxY)
                    letter.draw(slice)
                }
            }
        }
    }
}

/// Kenarı dilimli kâğıt daire: rozetin rengi bununla yayılır, mührün altı bununla kesilir.
struct ScallopCircle: Shape {
    var bumps = 14
    /// Dilimin derinliği, yarıçapa oran.
    var depth = 0.035

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = Double(min(rect.width, rect.height)) / 2 / (1 + depth)
        let steps = bumps * 12
        var p = Path()
        for i in 0..<steps {
            let a = 2 * Double.pi * Double(i) / Double(steps)
            let reach = r * (1 + depth * cos(a * Double(bumps)))
            let point = CGPoint(x: c.x + cos(a) * reach, y: c.y + sin(a) * reach)
            if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
        }
        p.closeSubpath()
        return p
    }
}
