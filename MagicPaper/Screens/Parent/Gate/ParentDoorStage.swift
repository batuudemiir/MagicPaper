import SwiftUI

/// Kapının sahnesi: gece, tepe, yuvarlak kapı, fenerler. Giriş (`ParentDoorGate`)
/// ve çocuk moduna dönüş (`ParentDoorClosing`) aynı çizimi kullanır.
struct DoorScene {
    var frame = DoorFrame()
    /// 0 kapı ortada büyük, 1 yukarıda küçük (altında tuş takımı).
    var lift = 0.0
    /// Şifrenin dört feneri; ip görünmüyorsa boş.
    var lights: [Double] = []
    var shake = 0.0
    /// Yıldızların ve ağaçların kendi kıpırdaması; duruyorsa 0.
    var time = 0.0
}

/// 282 × 582 birimlik sahnenin ekrandaki yeri. Saf hesap.
struct DoorStageLayout: Equatable {
    static let width: CGFloat = 282
    static let height: CGFloat = 582

    let unit: CGFloat
    let origin: CGPoint
    /// Yatay ekranda kapı solda, tuşlar sağda durur; kapı yukarı çekilmez.
    let isWide: Bool

    init(size: CGSize) {
        isWide = size.width > size.height
        if isWide {
            unit = max(size.height, 1) / 440
            origin = CGPoint(x: size.width * 0.27 - Self.width / 2 * unit, y: 0)
        } else {
            unit = max(min(size.width / Self.width, size.height / Self.height), 0.01)
            origin = CGPoint(x: (size.width - Self.width * unit) / 2, y: (size.height - Self.height * unit) / 2)
        }
    }

    static func doorY(lift: Double) -> CGFloat { 316 - 80 * CGFloat(lift) }

    /// Kapının ekrandaki merkezi.
    func door(lift: Double) -> CGPoint {
        CGPoint(x: origin.x + Self.width / 2 * unit, y: origin.y + Self.doorY(lift: lift) * unit)
    }
}

struct ParentDoorStage: View {
    let scene: DoorScene

    var body: some View {
        Canvas { context, size in
            let layout = DoorStageLayout(size: size)
            let doorY = DoorStageLayout.doorY(lift: scene.lift)
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(MP.C.Room.night))
            // Işığa girerken bütün sahne kapının merkezinden büyür.
            let zoom = CGFloat(scene.frame.zoom)
            let c = context
                .placed(layout.origin.x, layout.origin.y, scaleX: layout.unit)
                .placed(141, doorY, scaleX: zoom)
                .placed(-141, -doorY)
            draw(c, doorY: doorY)
            if scene.frame.veil > 0 {
                context.placed(0, 0, alpha: scene.frame.veil)
                    .fill(Path(CGRect(origin: .zero, size: size)), with: .color(MP.C.Room.light))
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func draw(_ c: GraphicsContext, doorY: CGFloat) {
        typealias R = MP.C.Room
        let lift = CGFloat(scene.lift)
        let top = 212 - 26 * lift
        for (i, spot) in Self.stars.enumerated() {
            let size = spot.2 * CGFloat(1 + 0.25 * sin(scene.time * 1.6 + Double(i) * 2))
            c.star(spot.0, spot.1, size, i % 3 == 0 ? MP.C.introStar : R.white)
        }
        // Tuşlar gelince ay tepenin ardına batar; üst taraf yazınındır.
        if lift < 1 {
            RoomArt.moon(c.placed(232, 158 + 60 * lift, scaleX: 0.8, alpha: Double(1 - lift)))
        }
        for (i, tree) in [(22.0, 1.1), (256.0, 1.25), (52.0, 0.75)].enumerated() {
            let y = Self.ground(tree.0, top: top)
            RoomArt.tree(c.placed(tree.0, y + 2, turn: 0.025 * sin(scene.time * 1.3 + Double(i)), scaleX: tree.1),
                         leaf: R.treesNight[i % 2], trunk: R.trunkNight)
        }
        c.dot(141, top + 520, 520, R.hillNight)
        for (i, dx) in [0.0, -7, 6, -6, 4].enumerated() {
            c.placed(0, 0, alpha: Double(1 - lift)).oval(141 + dx, 418 + CGFloat(i) * 36, 15 + CGFloat(i) * 2.4, 6 + CGFloat(i), R.stone)
        }
        if lift < 1 {
            for x in [40.0, 242] {
                let lamp = c.placed(x, 300, alpha: Double(1 - lift))
                lamp.line([(-11, 36), (-11, -26), (0, -26), (0, -22)], R.edgeNight, 3)
                RoomArt.lantern(lamp, glow: scene.frame.lanterns)
            }
        }
        RoomArt.door(c.placed(141, doorY, turn: scene.shake, scaleX: 1 - 0.4 * lift), frame: scene.frame)
        if !scene.lights.isEmpty { string(c) }
    }

    /// Dört fenerli ip: yazılan her rakam birini yakar.
    private func string(_ c: GraphicsContext) {
        var rope = Path()
        rope.move(to: CGPoint(x: 40, y: 106))
        rope.addQuadCurve(to: CGPoint(x: 242, y: 106), control: CGPoint(x: 141, y: 132))
        c.stroke(rope, with: .color(MP.C.Room.string), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
        for (i, light) in scene.lights.enumerated() {
            let middle = i == 1 || i == 2
            RoomArt.lantern(c.placed(141 + (CGFloat(i) - 1.5) * 42, middle ? 140 : 136,
                                     turn: 0.05 * sin(scene.time * 1.7 + Double(i)) + scene.shake * 1.5),
                            glow: light)
        }
    }

    /// Başlığın ve sorunun altında, fenerlerin arasında kalan yerler.
    private static let stars: [(CGFloat, CGFloat, CGFloat)] = [
        (24, 132, 5), (58, 172, 4), (99, 156, 3), (183, 168, 3), (272, 96, 4), (12, 94, 4), (266, 186, 3)
    ]

    private static func ground(_ x: CGFloat, top: CGFloat) -> CGFloat {
        let dx = x - 141
        return top + 520 - (520 * 520 - dx * dx).squareRoot()
    }
}
