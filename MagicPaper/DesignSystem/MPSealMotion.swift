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

/// Rozet mührü: yaylanarak yükselir, kâğıda vurur, bir an donar; sonra renk
/// yayılır ve Ragi sıçrar. Bir anın bütün değerleri.
struct SealFrame: Equatable {
    /// Mührün oturacağı halka, 0...1 (hafif taşar).
    var ring = 0.0
    var sealScale = 0.0
    /// Yükseklik, mührün boyuna oran; yukarı eksi.
    var sealLift = 0.0
    var sealX = 1.0, sealY = 1.0
    /// Vuruşun halkası, 0...1; 0 ve 1'de görünmez.
    var shock = 0.0
    /// Vuruşta bütün sahnenin sarsılması.
    var punch = 1.0
    /// Rozetin renginin sayfaya yayılması, 0...1.
    var wipe = 0.0
    var ragiShown = false
    var ragiRise = 0.0
    /// Başlığın harfleri için geçen süre, sn.
    var titleTime = 0.0
    var detail = 0.0
    var button = 0.0

    /// Her şeyin oturduğu son kare. Hareketi Azalt ve dokunup geçme buna gider.
    static let settled = SealFrame(ring: 1, sealScale: 1, wipe: 1, ragiShown: true, ragiRise: 1,
                                   titleTime: 100, detail: 1, button: 1)
}

enum SealMotion {
    static func frame(at t: Double) -> SealFrame {
        let b = MP.M.SealBeat.self
        guard t < b.total else { return .settled }
        var f = SealFrame()
        f.ring = MPCurve.jelly(t * MP.M.jellyResponse / b.ringEnd)

        if t < b.hit {
            let up = MPCurve.easeOut(MPCurve.part(t, from: b.rise, to: b.drop))
            let down = MPCurve.easeIn(MPCurve.part(t, from: b.drop, to: b.hit))
            f.sealScale = up * (1.32 - 0.32 * down)
            f.sealLift = -0.34 * up * (1 - down)
            // Yükselirken ve düşerken uzar.
            f.sealY = 1 + 0.1 * up
            f.sealX = 1 - 0.06 * up
            return f
        }
        // Donma: vuruş karesi `hold` kadar tutulur, sonra ezilme çözülür.
        let q = max(0, t - b.hit - b.hold)
        let wobble = exp(-8 * q) * cos(22 * q)
        f.sealScale = 1
        f.sealY = 1 - 0.2 * wobble
        f.sealX = 1 + 0.15 * wobble
        f.punch = 1 + 0.045 * exp(-9 * q)
        f.shock = MPCurve.easeOut(MPCurve.part(q, from: 0, to: 0.45))
        f.wipe = MPCurve.easeInOut(MPCurve.part(q, from: 0, to: b.wipe))
        f.ragiShown = t >= b.ragi
        f.ragiRise = MPCurve.jelly(t - b.ragi)
        f.titleTime = max(0, t - b.title)
        f.detail = MPCurve.easeOut(MPCurve.part(t, from: b.detail, to: b.detail + 0.3))
        f.button = MPCurve.easeOut(MPCurve.part(t, from: b.button, to: b.button + 0.3))
        return f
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
