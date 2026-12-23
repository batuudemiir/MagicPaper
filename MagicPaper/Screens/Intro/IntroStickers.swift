import SwiftUI

// Markanın iki küçük şekli: parıltı (kalemin ucu, logodaki i'nin noktası) ve hilal.

/// Dört köşeli parıltı.
struct IntroSparkle: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        let w = r * 0.22
        var path = Path()
        path.move(to: CGPoint(x: c.x, y: c.y - r))
        path.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: CGPoint(x: c.x + w, y: c.y - w))
        path.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: CGPoint(x: c.x + w, y: c.y + w))
        path.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: CGPoint(x: c.x - w, y: c.y + w))
        path.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: CGPoint(x: c.x - w, y: c.y - w))
        path.closeSubpath()
        return path
    }
}

/// Hilal ay: dolu daireden kaydırılmış ikinci daire çıkarılır.
struct IntroCrescent: Shape {
    func path(in rect: CGRect) -> Path {
        let d = min(rect.width, rect.height)
        let disc = Path(ellipseIn: CGRect(x: rect.midX - d / 2, y: rect.midY - d / 2, width: d, height: d))
        let bite = d * 0.84
        let cut = Path(ellipseIn: CGRect(x: rect.midX - bite / 2 + d * 0.3, y: rect.midY - bite / 2 - d * 0.2,
                                         width: bite, height: bite))
        return disc.subtracting(cut)
    }
}

struct IntroMoon: View {
    let diameter: CGFloat
    var body: some View {
        IntroCrescent()
            .fill(MP.C.introMoon)
            .frame(width: diameter, height: diameter)
            .accessibilityHidden(true)
    }
}
