import StoryEngine
import SwiftUI

/// Masal sonunda patlayan kâğıdın ne olduğu: masalın moduna göre (karar:
/// 23 Aralık 2026, Batuhan). Gündüz okunan uyku masalında yıldız ve ay; gece patlama yok.
enum PaperKind: String, CaseIterable {
    case adventure, learning, bedtime, plain

    init(mode: StoryMode?) {
        switch mode {
        case .adventure: self = .adventure
        case .learning: self = .learning
        case .bedtime: self = .bedtime
        default: self = .plain
        }
    }

    /// Parçaların sırası; her patlamada aynı karışım.
    var shapes: [PaperShape] {
        switch self {
        case .adventure: [.leaf, .leaf, .compass, .leaf, .scrap]
        case .learning: [.letter("A"), .pencil, .letter("Ç"), .scrap, .letter("ş")]
        case .bedtime: [.star, .moon, .star, .scrap]
        case .plain: [.star, .scrap, .scrap]
        }
    }
}

enum PaperShape: Hashable {
    case star, scrap, leaf, compass, pencil, moon
    case letter(String)
}

/// Bir kâğıt parçasının uçuşu. Hava kâğıdı tutar: hızlı fırlar, çabuk yavaşlar,
/// sonra salınarak iner. Saf; test edilir.
struct PaperPiece {
    let angle: Double, speed: Double, spin: Double, flutter: Double, phase: Double
    let size: Double
    let shape: PaperShape
    let tone: MPWorldTone

    /// Havanın tutması ve iniş hızı.
    static let drag = 2.6
    static let fall = 135.0

    func position(_ t: Double) -> CGPoint {
        let reach = (1 - exp(-Self.drag * t)) / Self.drag
        let drift = sin(t * flutter + phase) * 14 * min(1, t)
        return CGPoint(x: cos(angle) * speed * reach + drift,
                       y: sin(angle) * speed * reach + Self.fall * (t - reach))
    }

    /// Kâğıdın kendi çevresinde dönmesi: ince kenarı görününce daralır.
    func flip(_ t: Double) -> Double { cos(t * flutter * 1.6 + phase) }

    static func burst(_ kind: PaperKind, count: Int = 34) -> [PaperPiece] {
        let tones: [MPWorldTone] = [.yellow, .peach, .pink, .lav, .mint, .sky]
        let shapes = kind.shapes
        return (0..<count).map { i in
            let shape = shapes[i % shapes.count]
            return PaperPiece(angle: -.pi / 2 + .random(in: -1.35...1.35),
                              speed: .random(in: 380...860),
                              spin: .random(in: -4...4),
                              flutter: .random(in: 3...6),
                              phase: .random(in: 0...(2 * .pi)),
                              size: shape == .scrap ? .random(in: 8...12) : .random(in: 11...17),
                              shape: shape,
                              tone: shape == .star || shape == .moon ? .yellow : tones[i % tones.count])
        }
    }
}

/// Ragi'nin arkasından bir kez fırlayan kâğıtlar. Parıltı değil, kâğıt: marka
/// tonlarında, havada salınarak iner, söner. Sonsuz değil; bir kez oynar ve durur.
struct PaperBurst: View {
    var kind: PaperKind = .plain

    @State private var start = Date()
    @State private var pieces: [PaperPiece]
    @State private var done = false

    init(kind: PaperKind = .plain) {
        self.kind = kind
        _pieces = State(initialValue: PaperPiece.burst(kind))
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: MP.M.RagiBeat.fluid, paused: done)) { context in
            let t = context.date.timeIntervalSince(start)
            Canvas { canvas, size in
                let life = MP.M.RagiBeat.burst
                guard !done, t > 0, t < life else { return }
                let origin = CGPoint(x: size.width / 2, y: size.height * 0.55)
                let fade = 1 - MPCurve.part(t, from: life * 0.6, to: life)
                for piece in pieces {
                    let at = piece.position(t)
                    var c = canvas
                    c.translateBy(x: origin.x + at.x, y: origin.y + at.y)
                    c.rotate(by: .radians(piece.spin * t))
                    let flip = piece.flip(t)
                    let grow = min(1, t * 9) * piece.size
                    c.scaleBy(x: grow, y: grow * (abs(flip) < 0.12 ? 0.12 : flip))
                    c.opacity = fade
                    Self.draw(piece, in: &c)
                }
            }
        }
        .frame(width: 520, height: 640)
        .allowsHitTesting(false)
        .task {
            try? await Task.sleep(for: .seconds(MP.M.RagiBeat.burst))
            done = true
        }
    }

    /// Birim boyda (yarıçap 1) çizer; boy ve dönüş bağlamdan gelir.
    private static func draw(_ piece: PaperPiece, in c: inout GraphicsContext) {
        let color = GraphicsContext.Shading.color(piece.tone.deep)
        switch piece.shape {
        case .star: c.fill(PaperOutline.star, with: color)
        case .scrap: c.fill(PaperOutline.scrap, with: color)
        case .moon: c.fill(PaperOutline.moon, with: color)
        case .leaf:
            c.fill(PaperOutline.leaf, with: color)
            c.stroke(PaperOutline.vein, with: .color(piece.tone.soft), lineWidth: 0.12)
        case .compass:
            c.fill(PaperOutline.disc, with: color)
            c.fill(PaperOutline.needle, with: .color(piece.tone.soft))
        case .pencil:
            c.fill(PaperOutline.pencilBody, with: color)
            c.fill(PaperOutline.pencilTip, with: .color(piece.tone.soft))
        case .letter(let letter):
            // Harf 21 punto çizilir, birim boya indirilir.
            c.scaleBy(x: 0.11, y: 0.11)
            c.draw(Text(verbatim: letter).font(MP.F.displaySM()).foregroundStyle(piece.tone.deep), at: .zero)
        }
    }
}

/// Kâğıt parçalarının birim boydaki kesimleri: bir kez kurulur, her karede yeniden değil.
private enum PaperOutline {
    static let star = PaperStar().path(in: CGRect(x: -1, y: -1, width: 2, height: 2))
    static let scrap = Path(roundedRect: CGRect(x: -0.6, y: -0.4, width: 1.2, height: 0.8), cornerRadius: 0.18)
    static let disc = Path(ellipseIn: CGRect(x: -0.9, y: -0.9, width: 1.8, height: 1.8))
    static let needle = polygon([(0, -0.66), (0.22, 0), (0, 0.66), (-0.22, 0)])
    static let pencilBody = polygon([(-1, -0.26), (0.5, -0.26), (0.5, 0.26), (-1, 0.26)])
    static let pencilTip = polygon([(0.5, -0.26), (1.05, 0), (0.5, 0.26)])

    static let leaf: Path = {
        var p = Path()
        p.move(to: CGPoint(x: -1, y: 0))
        p.addQuadCurve(to: CGPoint(x: 1, y: 0), control: CGPoint(x: 0, y: -1.15))
        p.addQuadCurve(to: CGPoint(x: -1, y: 0), control: CGPoint(x: 0, y: 1.15))
        p.closeSubpath()
        return p
    }()

    static let vein: Path = {
        var p = Path()
        p.move(to: CGPoint(x: -0.8, y: 0))
        p.addLine(to: CGPoint(x: 0.7, y: 0))
        return p
    }()

    static let moon = disc.subtracting(Path(ellipseIn: CGRect(x: -0.3, y: -1.05, width: 1.6, height: 1.6)))

    private static func polygon(_ points: [(Double, Double)]) -> Path {
        var p = Path()
        p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        p.closeSubpath()
        return p
    }
}

/// Beş köşeli, köşeleri hafif yuvarlak kâğıt yıldız.
struct PaperStar: Shape {
    func path(in rect: CGRect) -> Path {
        let r = min(rect.width, rect.height) / 2
        let c = CGPoint(x: rect.midX, y: rect.midY)
        var p = Path()
        for i in 0..<10 {
            let a = -Double.pi / 2 + Double(i) * .pi / 5
            let rr = i % 2 == 0 ? r : r * 0.48
            let pt = CGPoint(x: c.x + cos(a) * rr, y: c.y + sin(a) * rr)
            i == 0 ? p.move(to: pt) : p.addLine(to: pt)
        }
        p.closeSubpath()
        return p.strokedPath(StrokeStyle(lineWidth: r * 0.12, lineJoin: .round)).union(p)
    }
}
