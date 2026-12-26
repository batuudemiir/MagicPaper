import SwiftUI

/// Ebeveyn odasının kodla çizilen şekilleri. Ölçüler 282 birimlik tasarım
/// genişliğindedir; çağıran, bağlamı `placed` ile yerine koyup ölçekler.
/// Ragi ve arkadaşlar burada yoktur.
extension GraphicsContext {
    /// Bağlamın taşınmış, döndürülmüş, ölçeklenmiş kopyası.
    func placed(_ x: CGFloat, _ y: CGFloat, turn: Double = 0, scaleX: CGFloat = 1, scaleY: CGFloat? = nil,
                alpha: Double = 1) -> GraphicsContext {
        var copy = self
        copy.translateBy(x: x, y: y)
        if turn != 0 { copy.rotate(by: .radians(turn)) }
        // Sıfır ölçek dönüşümü tersinmez yapar.
        copy.scaleBy(x: scaleX == 0 ? 0.001 : scaleX, y: (scaleY ?? scaleX) == 0 ? 0.001 : (scaleY ?? scaleX))
        copy.opacity *= min(1, max(0, alpha))
        return copy
    }

    func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color) {
        fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(color))
    }

    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ color: Color) {
        fill(Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry)), with: .color(color))
    }

    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ color: Color) {
        guard w > 0, h > 0 else { return }
        fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: min(r, w / 2, h / 2)),
             with: .color(color))
    }

    func shape(_ points: [(CGFloat, CGFloat)], _ color: Color) {
        var path = Path()
        path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        path.closeSubpath()
        fill(path, with: .color(color))
    }

    func line(_ points: [(CGFloat, CGFloat)], _ color: Color, _ width: CGFloat, dash: [CGFloat] = []) {
        var path = Path()
        path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        stroke(path, with: .color(color),
               style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: dash))
    }

    func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color) {
        guard r > 0 else { return }
        fill(IntroSparkle().path(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(color))
    }
}

enum RoomArt {
    private typealias R = MP.C.Room

    // MARK: - Doğa

    /// Ağaç; dibi (0, 0).
    static func tree(_ c: GraphicsContext, leaf: Color, trunk: Color) {
        c.box(-3, -22, 6, 24, 2, trunk)
        c.oval(0, -36, 16, 20, leaf)
        c.oval(-5, -42, 5, 7, MP.C.World.shine)
    }

    static func cloud(_ c: GraphicsContext, color: Color = MP.C.World.cloud) {
        var path = Path(roundedRect: CGRect(x: -31, y: -2, width: 64, height: 15), cornerRadius: 7.5)
        for (x, y, r) in [(-18.0, 0.0, 13.0), (0, -8, 18), (19, -1, 14)] {
            path = path.union(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)))
        }
        c.fill(path, with: .color(color))
    }

    /// Hilal; merkezi (0, 0), yarıçapı 38.
    static func moon(_ c: GraphicsContext, color: Color = MP.C.introMoon) {
        let full = Path(ellipseIn: CGRect(x: -38, y: -38, width: 76, height: 76))
        let bite = Path(ellipseIn: CGRect(x: -14, y: -50, width: 72, height: 72))
        c.dot(0, 0, 54, R.lightSoft)
        c.fill(full.subtracting(bite), with: .color(color))
    }

    // MARK: - Kapı

    static let doorRadius: CGFloat = 76

    /// Tepedeki yuvarlak kapı; merkezi (0, 0), yarıçapı 76.
    static func door(_ c: GraphicsContext, frame f: DoorFrame) {
        let r = doorRadius
        let circle = Path(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r))
        c.dot(0, 4, r + 13, R.edgeNight.opacity(0.5))
        c.dot(0, 0, r + 12, R.frame)
        c.dot(0, 0, r + 4, R.frameDark)
        for i in 0..<10 {
            let a = Double(i) * .pi / 5 + 0.3
            c.dot((r + 8) * CGFloat(sin(a)), -(r + 8) * CGFloat(cos(a)), 2, R.frameDark.opacity(0.6))
        }
        var inside = c
        inside.clip(to: circle)
        inside.fill(circle, with: .color(R.light))
        if f.open > 0 { room(inside) }

        // Kapı sol kenarından döner: düzlemde daralır, arkaya geçince arka yüzü görünür.
        let turn = cos(f.open * 1.95)
        let leaf = c.placed(-r, 0, scaleX: abs(turn) < 0.02 ? 0.02 : CGFloat(turn), scaleY: 1).placed(r, 0)
        let front = turn >= 0
        leaf.fill(circle, with: .color(front ? R.door : R.doorBack))
        var planks = leaf
        planks.clip(to: circle)
        for x in [-42.0, -14, 14, 42] { planks.line([(x, -r), (x, r)], front ? R.doorLine : R.doorLine.opacity(0.6), 2.6) }
        if front {
            planks.box(-r, -46, 2 * r, 9, 0, R.doorBack.opacity(0.6))
            planks.box(-r, 38, 2 * r, 9, 0, R.doorBack.opacity(0.6))
            planks.placed(-22, -40, turn: -0.5).oval(0, 0, 40, 22, R.white.opacity(0.1))
            leaf.dot(52, 0, 7.5, R.frameDark)
            leaf.dot(51, -1.5, 6.5, R.knob)
        }
        if front && f.lockAlpha > 0 && f.lockScale > 0 {
            lock(leaf.placed(0, CGFloat(f.lockDrop), turn: f.lockDrop > 0 ? min(0.9, f.lockDrop / 300) : 0,
                             scaleX: CGFloat(1.5 - 0.5 * f.lockScale), alpha: f.lockAlpha), shackle: f.shackle)
        }
    }

    /// Kapının ardı: koltuk, lamba, kitap rafı.
    private static func room(_ c: GraphicsContext) {
        let r = doorRadius
        c.box(-r, 34, 2 * r, 60, 0, R.floor)
        c.box(-58, -46, 38, 5, 2, R.shelf)
        for (i, height) in [16.0, 20, 14, 18].enumerated() {
            c.box(-55 + CGFloat(i) * 8, -46 - height, 6.5, height, 1.5, R.books[i])
        }
        c.box(34, -26, 3.5, 66, 1.7, R.frameDark)
        c.dot(36, -22, 30, R.white.opacity(0.33))
        c.shape([(22, -18), (29, -38), (43, -38), (50, -18)], R.flame)
        c.box(-34, -6, 50, 40, 14, R.chair[0])
        c.box(-40, 12, 14, 28, 7, R.chair[1])
        c.box(8, 12, 14, 28, 7, R.chair[1])
        c.box(-30, 18, 42, 18, 7, R.chair[2])
        c.box(-30, 40, 5, 7, 2, R.chair[0])
        c.box(8, 40, 5, 7, 2, R.chair[0])
    }

    /// Asma kilit; gövdesinin ortası (0, 10).
    static func lock(_ c: GraphicsContext, shackle open: Double) {
        let up = CGFloat(min(1.2, max(0, open)))
        var arc = Path()
        arc.move(to: CGPoint(x: -12, y: -7))
        arc.addLine(to: CGPoint(x: -12, y: -19 - 3 * up))
        arc.addArc(center: CGPoint(x: 0, y: -19 - 3 * up), radius: 12, startAngle: .degrees(180), endAngle: .degrees(0),
                   clockwise: false)
        arc.addLine(to: CGPoint(x: 12, y: -7 - 12 * up))
        c.stroke(arc, with: .color(R.shackle), style: StrokeStyle(lineWidth: 7, lineCap: .round))
        c.box(-23, -6, 46, 38, 11, R.night)
        c.box(-23, -9, 46, 38, 11, R.lock)
        c.star(0, 9, 11, open > 0.2 ? R.open : R.accent)
    }

    /// Asılı fener; askısı (0, -22).
    static func lantern(_ c: GraphicsContext, glow: Double) {
        c.line([(0, -22), (0, -12)], MP.C.brandSoftEdge, 2)
        if glow > 0 {
            c.dot(0, 0, 20 * CGFloat(glow), R.light.opacity(0.14))
            c.dot(0, 0, 15 * CGFloat(glow), R.light.opacity(0.2))
        }
        c.box(-8, -12, 16, 4, 2, R.edgeNight)
        c.box(-7, -9, 14, 17, 4, R.lanternOff)
        c.placed(0, 0, alpha: glow).box(-7, -9, 14, 17, 4, R.light)
        if glow > 0 { flame(c.placed(0, 5, scaleX: CGFloat(glow)), height: 10, color: R.flame) }
        c.box(-8, 7, 16, 4, 2, R.edgeNight)
    }

    /// Alev; dibi (0, 0).
    static func flame(_ c: GraphicsContext, height h: CGFloat, color: Color) {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: -h))
        path.addQuadCurve(to: .zero, control: CGPoint(x: h * 0.5, y: -h * 0.35))
        path.addQuadCurve(to: CGPoint(x: 0, y: -h), control: CGPoint(x: -h * 0.5, y: -h * 0.35))
        c.fill(path, with: .color(color))
    }

    // MARK: - Evler

    /// Haftanın evi: her pencere birkaç dakika. `light` pencerenin yanışı, 0...1.
    static func dayHouse(_ c: GraphicsContext, floors: Int, color: Color, roof: Color, light: (Int) -> Double) {
        let h = 8 + CGFloat(floors) * 13
        c.box(-12.5, -h, 25, h + 4, 3, color)
        c.box(6.5, -h, 6, h + 4, 0, R.ink.opacity(0.09))
        c.shape([(-16.5, -h + 1), (0, -h - 14), (16.5, -h + 1)], roof)
        for j in 0..<max(0, floors) {
            let y = -h + 4 + CGFloat(floors - 1 - j) * 13
            c.box(-5.5, y, 11, 9, 2, R.windowOff)
            let u = light(j)
            guard u > 0 else { continue }
            let pane = c.placed(0, y + 4.5, scaleX: CGFloat(u))
            pane.box(-5.5, -4.5, 11, 9, 2, R.window)
            pane.box(-0.6, -4.5, 1.2, 9, 0, MP.C.reward)
        }
    }

    /// Bir çocuğun evi; dibi (0, 0). Yuvarlak penceresine yüz dışarıdan konur.
    static func childHouse(_ c: GraphicsContext, wall: Color, roof: Color) {
        c.box(-28, -50, 56, 54, 6, wall)
        c.box(16, -50, 12, 54, 0, R.ink.opacity(0.08))
        c.shape([(-37, -47), (0, -80), (37, -47)], roof)
        c.dot(0, -27, 20, R.white)
    }

    /// Büyüyen evin duvarının boyu; `level` 0...3 (yaş bandı), arada da olur.
    static func houseWall(_ level: Double) -> CGFloat { 50 + 11 * CGFloat(level) }

    /// Çocuğun yaşla büyüyen evi; kapısının altı (0, 0). `paint` 0...1: `wall`
    /// rengi çatıdan aşağı, eski rengin (`under`) üstüne akar.
    static func growingHouse(_ c: GraphicsContext, level: Double, wall: Color, under: Color, paint: Double) {
        let h = houseWall(level), half: CGFloat = 36
        let body = Path(roundedRect: CGRect(x: -half, y: -h, width: 2 * half, height: h), cornerRadius: 6)
        var inside = c
        inside.clip(to: body)
        inside.fill(body, with: .color(paint < 1 ? under : wall))
        if paint > 0, paint < 1 {
            let drip = 2 * half / 6
            for i in 0..<6 {
                let length = CGFloat(ProfileEditMotion.drip(i, paint: paint)) * (h + drip)
                inside.box(-half + CGFloat(i) * drip - 0.5, -h - drip, drip + 1, length + drip, drip / 2, wall)
            }
        }
        inside.box(half - 13, -h, 13, h, 0, R.ink.opacity(0.08))
        for row in 0..<3 {
            let k = CGFloat(min(max(level - Double(row), 0), 1))
            guard k > 0.05 else { continue }
            for x in [CGFloat(-24), 24] {
                c.placed(x, -29 - CGFloat(row) * 11, scaleX: k).box(-5, -4, 10, 8, 2.5, R.window)
            }
        }
        c.box(-8.5, -22, 17, 22, 8.5, R.trunkNight)
        c.dot(4.5, -10, 1.6, R.knob)
        c.shape([(-46, -h + 3), (0, -h - 36), (46, -h + 3)], R.roofs[0])
        c.dot(0, -h - 5, 19, R.white)
    }

    /// Boş arsa: kesik çizgili ev, ortasında artı.
    static func plot(_ c: GraphicsContext) {
        c.line([(-26, 0), (-26, -44), (0, -68), (26, -44), (26, 0)], R.white, 2.6, dash: [6, 5])
        c.dot(0, -26, 13, R.white)
        c.line([(-6, -26), (6, -26)], R.accent, 3.6)
        c.line([(0, -32), (0, -20)], R.accent, 3.6)
    }

    /// "Akşam"ın evi; gece ilerledikçe pencereleri söner.
    static func sleepyHouse(_ c: GraphicsContext, light: Double) {
        c.box(-32, -40, 64, 44, 5, R.houses[0])
        c.box(20, -40, 12, 44, 0, R.ink.opacity(0.09))
        c.shape([(-42, -38), (0, -72), (42, -38)], R.trunkNight)
        c.box(-7, -20, 14, 24, 7, R.trunkNight)
        for x in [-20.0, 20] {
            c.box(x - 7, -31, 14, 13, 3, R.lanternOff)
            c.placed(0, 0, alpha: light).box(x - 7, -31, 14, 13, 3, R.window)
        }
    }

    /// Günlük süre mumu; tabağının altı (0, 0).
    static func candle(_ c: GraphicsContext, height h: CGFloat, burning: Double, time: Double) {
        c.box(-20, -8, 40, 8, 4, R.frame)
        c.box(-9, -8 - h, 18, h, 4, MP.C.World.candle)
        c.box(-5, -5 - h, 3, h - 6, 1.5, R.white.opacity(0.3))
        guard burning > 0.05 else { return }
        let light = c.placed(0, -9 - h, turn: 0.1 * sin(time * 9), scaleX: CGFloat(burning))
        light.dot(0, -6, 15, R.light.opacity(0.33))
        flame(light, height: 15, color: MP.C.introStar)
    }
}

// MARK: - Sayfaların şekilleri

/// Alt ayar sayfasının tepesinde duran şekil: sayfanın işini bir kez gösterir.
enum RoomProp: CaseIterable {
    case shield, sign, chest, family, microphone, cake, mailbox, books, kite, easel, star, bell

    /// `t` sayfa açıldığından beri geçen süre; `PropBeat.total`'da durur.
    func draw(_ c: GraphicsContext, at t: Double) {
        typealias R = MP.C.Room
        let q = t - MP.M.PropBeat.act
        let ring = q > 0 ? exp(-3.2 * q) * sin(13 * q) : 0
        switch self {
        case .shield:
            c.box(-3, -34, 6, 38, 2, R.wood)
            let s = c.placed(0, -52, turn: ring * 0.12)
            var path = Path()
            path.move(to: CGPoint(x: 0, y: -30))
            path.addQuadCurve(to: CGPoint(x: 27, y: -19), control: CGPoint(x: 13, y: -19))
            path.addQuadCurve(to: CGPoint(x: 0, y: 30), control: CGPoint(x: 27, y: 16))
            path.addQuadCurve(to: CGPoint(x: -27, y: -19), control: CGPoint(x: -27, y: 16))
            path.addQuadCurve(to: CGPoint(x: 0, y: -30), control: CGPoint(x: -13, y: -19))
            s.placed(0, 3).fill(path, with: .color(R.edgeNight))
            s.fill(path, with: .color(R.accent))
            var check = Path()
            check.addLines([CGPoint(x: -11, y: 0), CGPoint(x: -3, y: 9), CGPoint(x: 13, y: -10)])
            let drawn = MPCurve.easeOut(MPCurve.part(q, from: 0, to: 0.4))
            s.stroke(check.trimmedPath(from: 0, to: CGFloat(drawn)), with: .color(R.white),
                     style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))

        case .sign:
            // Tabela: askısından sallanan ad levhası.
            c.box(-34, -82, 6, 86, 2, R.wood)
            c.box(-34, -82, 58, 6, 3, R.wood)
            let s = c.placed(4, -76, turn: ring * 0.3)
            s.line([(-14, 0), (-14, 9)], R.metal, 2)
            s.line([(14, 0), (14, 9)], R.metal, 2)
            s.box(-24, 12, 48, 44, 8, R.edgeNight)
            s.box(-24, 9, 48, 44, 8, R.accent)
            s.dot(0, 24, 7.5, R.white)
            var body = Path()
            body.addArc(center: CGPoint(x: 0, y: 46), radius: 13, startAngle: .degrees(180), endAngle: .degrees(0),
                        clockwise: false)
            body.closeSubpath()
            s.fill(body, with: .color(R.white))

        case .chest:
            // Sandık: kapağı kapanır, kilidi oturur.
            let shut = MPCurve.easeIn(MPCurve.part(q, from: 0, to: 0.22))
            let lid = c.placed(-34, -36, turn: -0.5 * (1 - shut) + (shut >= 1 ? ring * 0.04 : 0))
            lid.box(0, -20, 68, 24, 10, R.door)
            lid.box(10, -20, 7, 24, 0, R.frame)
            lid.box(51, -20, 7, 24, 0, R.frame)
            c.box(-34, -34, 68, 38, 5, R.doorLine)
            c.box(-24, -34, 7, 38, 0, R.frame)
            c.box(17, -34, 7, 38, 0, R.frame)
            let on = q < 0.24 ? 0 : MPCurve.jelly(q - 0.24)
            if on > 0 { RoomArt.lock(c.placed(0, -30, scaleX: CGFloat(0.62 * on)), shackle: 0) }

        case .family:
            // İki ev, arasında sırayla açılan bayraklar.
            for (i, x) in [-34.0, 34].enumerated() {
                let house = c.placed(x, 0, scaleX: 0.86)
                house.box(-24, -46, 48, 50, 5, R.houses[i == 0 ? 2 : 3])
                house.shape([(-32, -43), (0, -72), (32, -43)], R.roofs[i])
                let light = MPCurve.part(q, from: 0.15 * Double(i), to: 0.3 + 0.15 * Double(i))
                for wx in [-10.0, 10] {
                    house.box(wx - 6, -32, 12, 12, 3, R.windowOff)
                    house.placed(0, 0, alpha: light).box(wx - 6, -32, 12, 12, 3, R.window)
                }
            }
            c.line([(-34, -62), (0, -50), (34, -62)], R.white, 2)
            for i in 0..<4 {
                let x = -21 + CGFloat(i) * 14
                let y: CGFloat = i == 0 || i == 3 ? -56.5 : -52
                let open = CGFloat(MPCurve.jelly(q - 0.12 * Double(i)))
                if open > 0 { c.placed(x, y, scaleX: 1, scaleY: open).shape([(-5, 0), (5, 0), (0, 12)], R.books[i]) }
            }

        case .microphone:
            for i in 0..<3 {
                let u = MPCurve.part(q, from: 0.16 * Double(i), to: 0.7 + 0.16 * Double(i))
                guard u > 0, u < 1 else { continue }
                for side in [-1.0, 1] {
                    var wave = Path()
                    let radius = 24 + 22 * CGFloat(u)
                    wave.addArc(center: CGPoint(x: 0, y: -60), radius: radius,
                                startAngle: .radians(side > 0 ? -0.6 : .pi - 0.6),
                                endAngle: .radians(side > 0 ? 0.6 : .pi + 0.6), clockwise: false)
                    c.stroke(wave, with: .color(R.accent.opacity(1 - u)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                }
            }
            c.box(-18, -2, 36, 6, 3, R.edgeNight)
            c.box(-2.5, -34, 5, 34, 2, R.edgeNight)
            var cradle = Path()
            cradle.addArc(center: CGPoint(x: 0, y: -56), radius: 21, startAngle: .degrees(10), endAngle: .degrees(170),
                          clockwise: false)
            c.stroke(cradle, with: .color(R.edgeNight), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            let head = c.placed(0, -60, turn: ring * 0.08)
            head.box(-14, -26, 28, 46, 14, R.accent)
            for y in [-14.0, -5, 4] { head.box(-8, y, 16, 3, 1.5, R.white.opacity(0.55)) }

        case .cake:
            c.box(-40, -4, 80, 7, 3.5, R.metal)
            c.box(-32, -30, 64, 28, 7, R.houses[0])
            c.box(-22, -52, 44, 26, 7, MP.C.World.stem)
            for i in 0..<5 { c.dot(-24 + CGFloat(i) * 12, -28, 6.5, MP.C.World.stem) }
            for i in 0..<3 {
                let x = -12 + CGFloat(i) * 12
                c.box(x - 2, -66, 4, 15, 1.5, R.books[i])
                let lit = MPCurve.jelly(q - 0.18 * Double(i))
                if lit > 0 { RoomArt.flame(c.placed(x, -67, scaleX: CGFloat(lit)), height: 11, color: MP.C.introStar) }
            }

        case .mailbox:
            c.box(-3.5, -32, 7, 36, 2, R.wood)
            // Mektup kutuya girer, bayrak kalkar.
            let slide = MPCurve.easeInOut(MPCurve.part(q, from: 0, to: 0.45))
            if slide < 1 {
                let letter = c.placed(-62 + 40 * CGFloat(slide), -50 - 16 * CGFloat(sin(.pi * slide)))
                letter.box(-13, -9, 26, 18, 3, R.white)
                letter.line([(-10, -5), (0, 3), (10, -5)], R.accent, 2.4)
            }
            let shell = c.placed(0, -32, scaleX: 1 + 0.05 * CGFloat(ring), scaleY: 1 - 0.05 * CGFloat(ring))
            var arch = Path()
            arch.move(to: CGPoint(x: -26, y: 0))
            arch.addLine(to: CGPoint(x: -26, y: -20))
            arch.addArc(center: CGPoint(x: -10, y: -20), radius: 16, startAngle: .degrees(180), endAngle: .degrees(270),
                        clockwise: false)
            arch.addLine(to: CGPoint(x: 18, y: -36))
            arch.addArc(center: CGPoint(x: 18, y: -20), radius: 16, startAngle: .degrees(270), endAngle: .degrees(0),
                        clockwise: false)
            arch.addLine(to: CGPoint(x: 34, y: 0))
            arch.closeSubpath()
            shell.fill(arch, with: .color(R.accent))
            shell.box(-20, -24, 14, 4, 2, R.edgeNight)
            let flag = MPCurve.jelly(q - 0.45)
            let arm = shell.placed(22, -14, turn: (1 - flag) * .pi / 2)
            arm.box(-2, -34, 4, 34, 2, R.flame)
            arm.box(0, -34, 15, 11, 2, R.flame)

        case .books:
            // Kitaplar üst üste düşer.
            let stack: [(CGFloat, CGFloat, Int)] = [(74, 16, 0), (62, 14, 1), (68, 15, 2), (50, 13, 3)]
            var floor: CGFloat = 3
            for (i, book) in stack.enumerated() {
                let fall = MPCurve.part(t, from: 0.12 * Double(i), to: 0.3 + 0.12 * Double(i))
                let u = CGFloat(MPCurve.easeIn(fall))
                let land = max(0, t - 0.3 - 0.12 * Double(i))
                let squash = CGFloat(fall < 1 ? 0 : 0.12 * exp(-9 * land) * cos(22 * land))
                let one = c.placed(i % 2 == 0 ? -2 : 3, floor - 60 * (1 - u), scaleX: 1 + squash, scaleY: 1 - squash,
                                   alpha: fall * 3)
                one.box(-book.0 / 2, -book.1, book.0, book.1, 3, R.books[book.2])
                one.box(-book.0 / 2 + 6, -book.1 + 3, book.0 - 6, book.1 - 6, 1, R.white)
                one.box(-book.0 / 2, -book.1, 9, book.1, 3, R.books[book.2])
                floor -= book.1
            }

        case .kite:
            // Uçurtma havalanır, ipi yerde kalır.
            let up = CGFloat(MPCurve.easeOut(MPCurve.part(t, from: 0.1, to: 1.1)))
            let x = -10 + 28 * up, y = -24 - 56 * up
            var rope = Path()
            rope.move(to: CGPoint(x: -24, y: 0))
            rope.addQuadCurve(to: CGPoint(x: x, y: y + 24), control: CGPoint(x: -10, y: y / 2 + 14))
            c.stroke(rope, with: .color(R.white), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            let k = c.placed(x, y, turn: 0.3 + ring * 0.25)
            k.shape([(0, -26), (20, 0), (0, 0)], R.books[0])
            k.shape([(0, -26), (-20, 0), (0, 0)], R.books[1])
            k.shape([(0, 28), (20, 0), (0, 0)], R.books[2])
            k.shape([(0, 28), (-20, 0), (0, 0)], R.books[3])
            c.box(-29, -5, 10, 9, 3, R.wood)

        case .easel:
            // Sehpa: kalem çocuğun yüzünü çizer.
            c.line([(0, -84), (-26, 3)], R.wood, 5)
            c.line([(0, -84), (26, 3)], R.wood, 5)
            c.box(-32, -74, 64, 54, 5, R.edgeNight)
            c.box(-32, -77, 64, 54, 5, R.white)
            let drawn = CGFloat(MPCurve.easeInOut(MPCurve.part(q, from: 0, to: 0.9)))
            var face = Path()
            face.addArc(center: CGPoint(x: 0, y: -50), radius: 15, startAngle: .degrees(-90), endAngle: .degrees(270),
                        clockwise: false)
            c.stroke(face.trimmedPath(from: 0, to: drawn), with: .color(R.accent),
                     style: StrokeStyle(lineWidth: 4, lineCap: .round))
            if drawn >= 1 {
                c.dot(-5, -53, 2, R.accent)
                c.dot(5, -53, 2, R.accent)
                var smile = Path()
                smile.addArc(center: CGPoint(x: 0, y: -49), radius: 6, startAngle: .degrees(20), endAngle: .degrees(160),
                             clockwise: false)
                c.stroke(smile, with: .color(R.accent), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
            }
            c.box(-36, -24, 72, 6, 2, R.wood)

        case .star:
            let turn = 2 * Double.pi * MPCurve.easeInOut(MPCurve.part(q, from: 0, to: 0.7))
            c.box(-2.5, -30, 5, 34, 2, R.wood)
            c.placed(0, -52, scaleX: CGFloat(cos(turn)), scaleY: 1).star(0, 0, 32, MP.C.introStar)

        case .bell:
            // Çan: askısında sallanır, tokmağı biraz geriden gelir.
            c.box(-34, -84, 6, 88, 2, R.wood)
            c.box(-34, -84, 58, 6, 3, R.wood)
            let s = c.placed(4, -78, turn: ring * 0.42)
            s.line([(0, 0), (0, 10)], R.metal, 3)
            s.placed(0, 44, turn: ring * 0.3).dot(0, 5, 6, R.wood)
            var bell = Path()
            bell.move(to: CGPoint(x: -24, y: 46))
            bell.addQuadCurve(to: CGPoint(x: 0, y: 8), control: CGPoint(x: -17, y: 8))
            bell.addQuadCurve(to: CGPoint(x: 24, y: 46), control: CGPoint(x: 17, y: 8))
            bell.closeSubpath()
            s.fill(bell, with: .color(MP.C.introStar))
            s.box(-27, 43, 54, 7, 3.5, R.accent)
        }
    }
}
