import SwiftUI

// On beş yerin kodla çizilen resimleri. Dipleri (0, 0), ölçüleri 282 birimlik
// tasarım genişliğinde; çağıran bağlamı `placed` ile yerine koyar.

extension GraphicsContext {
    private typealias B = MP.C.Badge

    /// Beş köşeli, köşeleri yumuşak yıldız.
    func fiveStar(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: Color, turn: Double = 0) {
        guard size > 0 else { return }
        let c = placed(x, y, turn: turn, scaleX: size / 12)
        let points: [(CGFloat, CGFloat)] = [(0, -10), (3, -3.6), (10, -3), (4.7, 1.8), (6.2, 9), (0, 5.2),
                                            (-6.2, 9), (-4.7, 1.8), (-10, -3), (-3, -3.6)]
        var path = Path()
        path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        path.closeSubpath()
        c.fill(path, with: .color(color))
        c.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 2.4, lineJoin: .round))
    }

    /// Yay; açılar radyan, saat yönünde artar.
    func curve(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ from: Double, _ to: Double, _ color: Color, _ width: CGFloat) {
        var path = Path()
        path.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: .radians(from), endAngle: .radians(to), clockwise: false)
        stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    /// Üst yarısı dolu daire.
    func dome(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color) {
        var path = Path()
        path.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: .radians(.pi), endAngle: .radians(2 * .pi), clockwise: false)
        path.closeSubpath()
        fill(path, with: .color(color))
    }

    func bend(_ from: (CGFloat, CGFloat), _ control: (CGFloat, CGFloat), _ to: (CGFloat, CGFloat), _ color: Color, _ width: CGFloat) {
        var path = Path()
        path.move(to: CGPoint(x: from.0, y: from.1))
        path.addQuadCurve(to: CGPoint(x: to.0, y: to.1), control: CGPoint(x: control.0, y: control.1))
        stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    func heart(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: Color) {
        guard size > 0 else { return }
        var path = Path()
        path.move(to: CGPoint(x: 0, y: 9))
        path.addCurve(to: CGPoint(x: 0, y: -6), control1: CGPoint(x: -16, y: -3), control2: CGPoint(x: -8, y: -14))
        path.addCurve(to: CGPoint(x: 0, y: 9), control1: CGPoint(x: 8, y: -14), control2: CGPoint(x: 16, y: -3))
        placed(x, y, scaleX: size / 10).fill(path, with: .color(color))
    }

    /// Alev; dibi (x, y).
    func candleFlame(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ t: Double) {
        guard size > 0 else { return }
        let c = placed(x, y, turn: 0.05 * sin(t * 7), scaleX: size, scaleY: size * CGFloat(1 + 0.09 * sin(t * 11)))
        for (w, h, side, color) in [(CGFloat(13), CGFloat(22), CGFloat(7), B.orange), (7, 13, 3, B.gold)] {
            var path = Path()
            path.move(to: CGPoint(x: 0, y: -h))
            path.addQuadCurve(to: CGPoint(x: side, y: 0), control: CGPoint(x: w, y: -h * 0.4))
            path.addQuadCurve(to: CGPoint(x: -side, y: 0), control: CGPoint(x: 0, y: 4))
            path.addQuadCurve(to: CGPoint(x: 0, y: -h), control: CGPoint(x: -w, y: -h * 0.4))
            c.fill(path, with: .color(color))
        }
    }

    /// Resmin içindeki harf ya da sayı; `y` yazının taban çizgisi.
    func letter(_ text: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: Color, heading: Bool = false) {
        let font = heading ? MP.F.displayHeavy(size) : Font.custom(MP.F.body, size: size)
        let resolved = resolve(Text(verbatim: text).font(font).fontWeight(.heavy).foregroundColor(color))
        let box = CGSize(width: 400, height: 200)
        let measured = resolved.measure(in: box), base = resolved.firstBaseline(in: box)
        draw(resolved, in: CGRect(x: x - measured.width / 2, y: y - base, width: measured.width, height: measured.height))
    }

    /// Resmi, dolu alanının dibi (0, 0) olacak boyda çizer.
    func friend(_ friend: WorldFriend, height: CGFloat, silhouette: Color? = nil) {
        let art = friend.art
        let full = CGSize(width: height / art.box.height * art.aspect, height: height / art.box.height)
        let rect = CGRect(x: -art.box.midX * full.width, y: -art.box.maxY * full.height, width: full.width, height: full.height)
        let image = Image(decorative: friend.assetName)
        guard let silhouette else { return draw(image, in: rect) }
        drawLayer { layer in
            layer.draw(image, in: rect)
            layer.blendMode = .sourceIn
            layer.fill(Path(rect), with: .color(silhouette))
        }
    }
}

enum BadgeObject {
    private typealias B = MP.C.Badge

    /// Yerin boyu, birim; sahnede ölçeklemek için.
    static func height(_ family: MPBadgeFamily, count: Double) -> CGFloat {
        switch family {
        case .stories: 14 + 7.6 * CGFloat(count)
        case .readingDays: 40 + 5 * CGFloat(count)
        case .words: 78
        case .adventure: count > 1 ? 58 : 42
        case .places: 86
        case .series: 36
        case .pals: 48
        case .friends: 50
        case .family: 64
        case .learning: 76
        case .stage: 62
        case .discovery: 74
        case .bedtime: 68
        case .secret: 80
        case .special: 42
        }
    }

    static func width(_ family: MPBadgeFamily) -> CGFloat {
        switch family {
        case .stories: 50
        case .readingDays: 62
        case .words: 74
        case .adventure: 66
        case .places: 52
        case .series: 84
        case .pals: 92
        case .friends: 84
        case .family: 68
        case .learning: 34
        case .stage: 76
        case .discovery: 56
        case .bedtime: 60
        case .secret: 72
        case .special: 60
        }
    }

    /// Yer `box`'a sığsın diye ölçek. Boyu bugünkü rozet sayısından biraz büyük
    /// tutulur: kule uzayınca ekrandan taşmaz.
    static func scale(_ family: MPBadgeFamily, count: Double, in box: CGSize) -> CGFloat {
        let total = Double(MPBadgeCatalog.badges(in: family).count)
        return min(box.height / height(family, count: min(total, count + 1.5)), box.width / width(family), 2.6)
    }

    static func draw(_ family: MPBadgeFamily, _ g: BadgeGrowth, in c: GraphicsContext, at t: Double, sway: Double = 0) {
        switch family {
        case .stories: tower(c, g)
        case .readingDays: tree(c, g, t)
        case .words: garden(c, g, t)
        case .adventure: camp(c, g, t)
        case .places: balloon(c, g, t)
        case .series: train(c, g, t)
        case .pals: pals(c, g, t)
        case .friends: hearts(c, g, t)
        case .family: house(c, g, t)
        case .learning: lighthouse(c, g, t)
        case .stage: stage(c, g, t)
        case .discovery: signpost(c, g, t)
        case .bedtime: moon(c, g, t)
        case .secret: secretTree(c.placed(0, 0, turn: sway), g, t)
        case .special: cake(c, g, t)
        }
    }

    // MARK: - Okuma tepesi

    private static func tower(_ c: GraphicsContext, _ g: BadgeGrowth) {
        var y: CGFloat = 0
        for i in 0..<Int(g.count.rounded(.up)) {
            let u = g.piece(i), w = CGFloat(48 - i * 7 % 13), x = CGFloat(i * 5 % 7 - 3) * 1.1
            let raw = min(1, max(0, g.count - Double(i)))
            let book = c.placed(x, y - 3.5 - (1 - u) * 26, turn: i % 2 == 1 ? 0.03 : -0.025, alpha: raw * 3)
            book.box(-w / 2, -3.6, w, 7.4, 1.8, B.books[i % 6])
            book.box(w / 2 - 9, -2.1, 9.5, 4.4, 0.8, B.cream)
            book.box(-w / 2 + 5, -3.6, 3, 7.4, 0, B.white.opacity(0.4))
            y -= 7.6 * CGFloat(raw)
        }
        if g.count > 10.5 { c.fiveStar(0, y - 9, 10, B.gold) }
    }

    private static func tree(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        let b = 0.42 + 0.58 * CGFloat(min(1, g.count / 7))
        let whole = c.placed(0, 0, scaleX: b)
        whole.box(-4.5, -34, 9, 36, 3, B.trunk)
        whole.line([(0, -22), (11, -34)], B.trunk, 4)
        let crown = whole.placed(0, -46, turn: 0.03 * sin(t * 1.3))
        crown.dot(-15, 4, 17, B.teal)
        crown.dot(15, 4, 17, B.teal)
        crown.dot(0, -9, 21, B.leaf)
        crown.dot(-6, -14, 8, B.shine)
        let spots: [(CGFloat, CGFloat)] = [(-14, -46), (12, -44), (0, -62), (-22, -40), (20, -54), (2, -42), (-10, -58)]
        for (i, p) in spots.enumerated() where g.piece(i) > 0 {
            let apple = c.placed(p.0 * b, p.1 * b, scaleX: g.piece(i))
            apple.dot(0, 0, 4.6, i % 2 == 1 ? B.orange : B.red)
            apple.dot(-1.4, -1.4, 1.3, B.white.opacity(0.63))
        }
    }

    private static func garden(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        for (x, s) in [(CGFloat(-15), CGFloat(0.85)), (15, 0.9), (0, 1.15)] {
            c.line([(x * 0.6, 2), (x, -22 * s)], B.stem, 3)
            let flower = c.placed(x, -24 * s, scaleX: s)
            for i in 0..<6 {
                flower.placed(0, 0, turn: Double(i) * .pi / 3).oval(0, -5.5, 3.7, 5.5, x == 0 ? B.pals.sky : B.white)
            }
            flower.dot(0, 0, 3.4, B.gold)
        }
        c.placed(-9, -4, turn: -0.4).oval(0, 0, 9, 4, B.teal)
        c.placed(9, -4, turn: 0.4).oval(0, 0, 9, 4, B.teal)
        let letters = ["A", "Ç", "E", "Ğ", "K", "Ş"]
        let spots: [(CGFloat, CGFloat)] = [(-26, -40), (24, -38), (-4, -54), (-30, -62), (30, -60), (8, -74)]
        for (i, p) in spots.enumerated() where g.piece(i) > 0 {
            let q = Double(i) * 1.05 + t * 0.5, color = B.books[(i + 3) % 6]
            let fly = c.placed(p.0 + 3 * CGFloat(sin(q * 2)), p.1 + 3 * CGFloat(cos(q * 2.6)),
                               turn: 0.15 * sin(q * 3), scaleX: g.piece(i))
            let flap = 0.45 + 0.55 * CGFloat(abs(sin(t * 7 + Double(i) * 2)))
            for side in [CGFloat(-1), 1] {
                let wing = fly.placed(0, 0, scaleX: side * flap, scaleY: 1)
                wing.placed(6, -3, turn: -0.4).oval(0, 0, 6.5, 5.6, color)
                wing.placed(5, 4, turn: 0.4).oval(0, 0, 4.4, 3.8, color)
            }
            fly.box(-1.3, -6, 2.6, 12, 1.3, B.ink)
            fly.letter(letters[i], 0, 3.4, 8.5, B.white)
        }
    }

    // MARK: - Macera tepesi

    private static func camp(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        func tent(_ x: CGFloat, _ s: CGFloat, _ color: Color) {
            let k = c.placed(x, 0, scaleX: s)
            k.shape([(-24, 0), (0, -38), (24, 0)], color)
            k.shape([(-9, 0), (0, -24), (9, 0)], B.plum)
            k.shape([(-9, 0), (0, -24), (-3, 0)], B.lighthouse.face)
            k.line([(-3, -43), (0, -38), (3, -43)], B.wood, 2.4)
        }
        if g.piece(4) > 0 { tent(-22, 0.66 * g.piece(4), B.teal) }
        if g.piece(0) > 0 { tent(0, g.piece(0), B.orange) }
        if g.piece(1) > 0 {
            let k = c.placed(0, -40, scaleX: g.piece(1)), w = 2 * CGFloat(sin(t * 4))
            k.line([(0, 0), (0, -20)], B.wood, 2.4)
            var flag = Path()
            flag.move(to: CGPoint(x: 1, y: -20))
            flag.addQuadCurve(to: CGPoint(x: 17, y: -16), control: CGPoint(x: 9, y: -22 + w))
            flag.addQuadCurve(to: CGPoint(x: 1, y: -10), control: CGPoint(x: 9, y: -13 + w))
            flag.closeSubpath()
            k.fill(flag, with: .color(B.gold))
        }
        if g.piece(2) > 0 {
            let k = c.placed(31, 0, scaleX: g.piece(2))
            k.line([(-7, 0), (7, -3)], B.wood, 3.6)
            k.line([(7, 0), (-7, -3)], B.trunk, 3.6)
            k.candleFlame(0, -3, 0.75, t)
        }
        if g.piece(3) > 0 {
            let k = c.placed(-33, 0, scaleX: g.piece(3))
            k.line([(0, 0), (0, -25), (7, -25)], B.wood, 2.4)
            k.dot(7, -17, 9, B.light.opacity(0.33))
            k.box(3.5, -23, 7, 10, 2, B.light)
        }
    }

    private static func balloon(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        let k = c.placed(0, -5 - 3 * CGFloat(sin(t * 1.2)), turn: 0.04 * sin(t * 0.9))
        k.line([(-7, -12), (-12, -33)], B.wood, 1.5)
        k.line([(7, -12), (12, -33)], B.wood, 1.5)
        k.box(-8, -13, 16, 12, 3, B.trunk)
        k.box(-8, -10, 16, 2, 0, B.shine)
        var skin = Path()
        skin.move(to: CGPoint(x: -9, y: -29))
        skin.addCurve(to: CGPoint(x: 0, y: -82), control1: CGPoint(x: -34, y: -50), control2: CGPoint(x: -24, y: -82))
        skin.addCurve(to: CGPoint(x: 9, y: -29), control1: CGPoint(x: 24, y: -82), control2: CGPoint(x: 34, y: -50))
        skin.closeSubpath()
        var inside = k
        inside.clip(to: skin)
        inside.fill(skin, with: .color(B.white))
        for (i, color) in [B.orange, B.purple, B.teal, B.pink].enumerated() {
            let h = 57 * min(1, g.piece(i))
            if h > 0 { inside.box(-28 + CGFloat(i) * 14, -27 - h, 14, h + 2, 0, color) }
        }
        inside.placed(-12, -64, turn: 0.4).oval(0, 0, 6, 12, B.shine)
    }

    private static func train(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        func wheel(_ k: GraphicsContext, _ x: CGFloat) {
            k.dot(x, -4, 4.4, B.ink)
            k.dot(x, -4, 1.7, B.white)
        }
        c.line([(-44, 1), (44, 1)], B.wood, 2)
        for (i, color) in [B.orange, B.teal, B.pink, B.blue].enumerated().reversed() where g.piece(i) > 0 {
            let u = g.piece(i)
            let k = c.placed(11 - CGFloat(i) * 17.5 - (1 - u) * 20, -CGFloat(abs(sin(t * 6 + Double(i)))) * 0.8, alpha: Double(u))
            k.box(-7.5, -19, 15, 13, 2.5, color)
            k.letter("\(i + 2)", 0, -9, 9, B.white)
            wheel(k, -4)
            wheel(k, 4)
        }
        let k = c.placed(30, -CGFloat(abs(sin(t * 6))) * 0.8)
        k.box(-9, -26, 10, 20, 2.5, B.purple)
        k.box(-7, -23, 6, 7, 1.5, B.light)
        k.box(-1, -18, 17, 12, 3.5, B.purple)
        k.box(8, -25, 5, 9, 1.5, B.plum)
        k.box(-11, -29, 14, 4, 2, B.plum)
        for x in [CGFloat(-4), 4, 12] { wheel(k, x) }
        for i in 0..<3 {
            let u = CGFloat((t * 0.6 + Double(i) * 0.33).truncatingRemainder(dividingBy: 1))
            k.dot(10 - u * 16, -29 - u * 24, 2.5 + u * 5, B.white.opacity(0.85 * Double(1 - u)))
        }
    }

    // MARK: - Arkadaş tepesi

    /// Rozetlerin sırası: Kestane, Tarçın, Yıldız, Böğürtlen, Simit.
    static let palOrder: [WorldFriend] = [.kestane, .tarcin, .yildiz, .bogurtlen, .simit]

    /// Tanışılan arkadaş gelir; tanışılmayanın gölgesi bekler.
    private static func pals(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        let xs: [CGFloat] = [-39, -20, 0, 20, 39], heights: [CGFloat] = [33, 39.6, 34.1, 48.4, 37.4]
        for i in [1, 3, 0, 4, 2] {
            let u = g.own(i), friend = palOrder[i]
            if u < 1 { c.placed(xs[i], 0, alpha: 0.5 * Double(1 - u)).friend(friend, height: heights[i], silhouette: B.branchDark) }
            if u > 0 {
                let hop = CGFloat(abs(sin(t * 2.2 + Double(i) * 1.3))) * 1.6
                c.placed(xs[i], -hop, scaleX: u).friend(friend, height: heights[i])
            }
        }
    }

    private static func hearts(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        for x in [CGFloat(-38), 38] {
            c.line([(x, 2), (x, -44)], B.wood, 4)
            c.dot(x, -46, 4, B.gold)
        }
        c.bend((-38, -41), (0, -14), (38, -41), B.white, 2)
        for (i, color) in [B.red, B.purple, B.orange, B.teal].enumerated() {
            let u = 0.17 + CGFloat(i) * 0.22
            let k = c.placed(-38 + 76 * u, -41 + 54 * u * (1 - u), turn: 0.12 * sin(t * 2 + Double(i)))
            if g.piece(i) > 0 {
                k.placed(0, 9, scaleX: g.piece(i)).heart(0, 0, 9.5, color)
            } else {
                k.stroke(Path(ellipseIn: CGRect(x: -5.5, y: 2.5, width: 11, height: 11)), with: .color(B.white.opacity(0.7)),
                         style: StrokeStyle(lineWidth: 1.5, dash: [2.5, 3]))
            }
        }
    }

    private static func house(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        if g.count > 0.5 {
            for i in 0..<3 {
                let u = CGFloat((t * 0.35 + Double(i) * 0.33).truncatingRemainder(dividingBy: 1))
                c.heart(17 + u * 6 * CGFloat(sin(Double(i) * 2 + Double(u) * 5)), -62 - u * 24, 3 + 3 * u, B.red.opacity(Double(1 - u)))
            }
        }
        c.box(12, -62, 9, 20, 1.5, B.brick)
        c.box(-27, -38, 54, 40, 4, B.skin)
        c.shape([(-34, -36), (0, -64), (34, -36)], B.roof)
        c.box(-6, -19, 12, 21, 6, B.brick)
        c.dot(3, -8, 1.3, B.gold)
        let windows: [(CGFloat, CGFloat)] = [(-22, -19), (11, -19), (-22, -33), (11, -33), (-5.5, -51)]
        for (i, p) in windows.enumerated() {
            c.box(p.0, p.1, 11, 10, 2.5, B.shut)
            guard g.piece(i) > 0 else { continue }
            c.placed(0, 0, alpha: Double(g.piece(i))).box(p.0, p.1, 11, 10, 2.5, B.light)
            c.dot(p.0 + 5.5, p.1 + 5, 2.6 * g.piece(i), B.orange)
        }
    }

    // MARK: - Merak tepesi

    private static func lighthouse(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        for i in 0..<5 {
            let w = 15 - CGFloat(i) * 1.5, y = -CGFloat(i) * 10
            let ring: [(CGFloat, CGFloat)] = [(-w, y + 1), (w, y + 1), (w - 1.5, y - 10), (-w + 1.5, y - 10)]
            c.shape(ring, B.faded)
            c.placed(0, 0, alpha: Double(g.piece(i))).shape(ring, i % 2 == 1 ? B.white : B.orange)
        }
        let lit = g.count > 0.3
        if lit {
            let sweep = sin(t * 0.9) * 0.5
            for side in [CGFloat(-1), 1] {
                c.placed(0, -59, turn: sweep * 0.25 * Double(side), alpha: 0.6 * min(1, g.count / 2))
                    .shape([(0, -2), (side * 46, -13), (side * 46, 11), (0, 3)], B.light)
            }
        }
        c.box(-9, -65, 18, 14, 2, lit ? B.light : B.fadedDeep)
        c.box(-11, -53, 22, 4, 2, B.purple)
        c.shape([(-12, -64), (0, -76), (12, -64)], B.purple)
    }

    private static let plays: [BadgeIcon] = [.turban, .shadowPlay, .fox, .gingerbread, .swan]

    /// Sahnede son görülen oyunun resmi durur; hiçbiri görülmediyse perde boş.
    private static func stage(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        c.box(-36, -7, 72, 9, 2, B.trunk)
        c.box(-32, -52, 64, 46, 2, B.lighthouse.face)
        if let last = plays.indices.last(where: { g.own($0) > 0 }) {
            BadgeIconArt.draw(plays[last], in: c.placed(0, -28, scaleX: 0.8 * g.own(last)), at: t)
        }
        for side in [CGFloat(-1), 1] {
            for i in 0..<3 {
                let sway = 1 - 0.075 * CGFloat(sin(t + Double(i)))
                c.box(side * 31 - 4 - side * CGFloat(i) * 6 * sway, -54, 8, 49 - CGFloat(i) * 1.5, 3, i % 2 == 1 ? B.rose : B.pink)
            }
        }
        var valance = Path()
        valance.move(to: CGPoint(x: -38, y: -58))
        valance.addLine(to: CGPoint(x: 38, y: -58))
        valance.addLine(to: CGPoint(x: 38, y: -50))
        for i in 0..<5 {
            let x = 38 - CGFloat(i) * 15.2
            valance.addQuadCurve(to: CGPoint(x: x - 15.2, y: -50), control: CGPoint(x: x - 7.6, y: -39))
        }
        valance.closeSubpath()
        c.fill(valance, with: .color(B.rose))
        if g.own(5) > 0 { c.fiveStar(0, -62, 10 * g.own(5), B.gold) }
    }

    private static func signpost(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        c.line([(0, 2), (0, -70)], B.wood, 5)
        for (i, color) in [B.purple, B.pink, B.teal, B.gold, B.blue].enumerated() {
            // Dokuz rozet, beş ok.
            let u = BadgeGrowth.pop(g.count * 5 / 9 - Double(i))
            guard u > 0 else { continue }
            let d: CGFloat = i % 2 == 1 ? 1 : -1
            let k = c.placed(0, -64 + CGFloat(i) * 11.5, turn: 0.04 * sin(t * 2 + Double(i)) * Double(d), scaleX: u)
            k.shape([(-8 * d, -4.5), (22 * d, -4.5), (28 * d, 0), (22 * d, 4.5), (-8 * d, 4.5)], color)
            k.box(d > 0 ? 0 : -16, -1, 16, 2, 0, B.white.opacity(0.56))
        }
        c.dot(0, -72, 4.5, B.gold)
    }

    // MARK: - Gece tepesi

    private static func moon(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        let k = c.placed(0, -44, turn: 0.03 * sin(t))
        k.placed(0, 0, turn: -0.24).fill(IntroCrescent().path(in: CGRect(x: -24, y: -24, width: 48, height: 48)), with: .color(B.goldSoft))
        let spots: [(CGFloat, CGFloat)] = [(10, -2), (22, 12), (24, -14), (6, 22), (-24, -24), (20, 30)]
        for (i, p) in spots.enumerated() where g.piece(i) > 0 {
            k.line([(p.0, p.1 - 13), (p.0, p.1 - 4)], B.white.opacity(0.44), 1)
            k.fiveStar(p.0, p.1, 6.5 * g.piece(i) * CGFloat(1 + 0.1 * sin(t * 2 + Double(i))), i % 2 == 1 ? B.white : B.gold,
                       turn: 0.12 * sin(t * 1.7 + Double(i)))
        }
    }

    private static func secretTree(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        c.shape([(-14, 2), (-11, -38), (11, -38), (14, 2)], B.trunk)
        c.line([(-14, 1), (-20, 2)], B.trunk, 5)
        c.line([(14, 1), (20, 2)], B.trunk, 5)
        c.dot(-19, -48, 17, B.branchDark)
        c.dot(19, -48, 17, B.branchDark)
        c.dot(0, -60, 22, B.branch)
        c.dot(0, -42, 14, B.branch)
        c.oval(0, -20, 8.5, 10.5, B.night)
        // Kovuktaki gözler kırpar ve bakınır.
        let open = CGFloat(FriendMotion.eye(t: t, seed: 0.3)), look = 0.7 * CGFloat(sin(t * 0.8))
        for side in [CGFloat(-1), 1] {
            c.oval(side * 3.5, -21, 2.8, 3.2 * open + 0.2, B.white)
            if open > 0.4 { c.dot(side * 3.5 + look, -20.8, 1.3, B.ink) }
        }
        let spots: [(CGFloat, CGFloat)] = [(-22, -52), (4, -72), (21, -46), (-6, -54), (14, -62), (-14, -66), (28, -56)]
        for (i, p) in spots.enumerated() {
            c.star(p.0, p.1, 6 * g.piece(i) * CGFloat(1 + 0.2 * sin(t * 3 + Double(i))), i % 2 == 1 ? B.white : B.gold)
        }
    }

    private static func cake(_ c: GraphicsContext, _ g: BadgeGrowth, _ t: Double) {
        c.box(-30, -6, 60, 7, 3, B.white)
        c.box(-24, -24, 48, 19, 4, B.pink)
        c.box(-24, -24, 48, 7, 3, B.cream)
        for i in 0..<4 { c.dot(-18 + CGFloat(i) * 12, -17, 4, B.cream) }
        for i in 0..<4 where g.piece(i) > 0 {
            let k = c.placed(-16.5 + CGFloat(i) * 11, -24, scaleX: g.piece(i))
            k.box(-2, -13, 4, 14, 1.5, B.books[i + 1])
            k.candleFlame(0, -13, 0.42, t + Double(i))
        }
    }
}
