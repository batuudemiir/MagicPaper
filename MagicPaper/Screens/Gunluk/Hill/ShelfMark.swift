import SwiftUI

/// Rafın işareti (karar: 29 Aralık 2026, Batuhan; oynanabilir taslak üzerinden): kale, yel
/// değirmeni, kaplumbağa, uyuyan ay... Aynı işaret rafın kartında, rafın tepesinde ve
/// masalın sayfasında durur; çocuk rafı okumadan tanır.
enum ShelfMark: String, CaseIterable, Hashable {
    case tent, castle, windmill, turtle, moon, steps, clock, birdhouse, gramophone, stack

    /// `nil`: bütün masallar.
    init(_ shelf: ClassicShelf?) {
        switch shelf {
        case .orijinal:  self = .tent
        case .klasikler: self = .castle
        case .anadolu:   self = .windmill
        case .fabllar:   self = .turtle
        case .uyku:      self = .moon
        case .seriler:   self = .steps
        case .besDakika: self = .clock
        case .hayvanlar: self = .birdhouse
        case .sesli:     self = .gramophone
        case nil:        self = .stack
        }
    }

    var sky: Color {
        let c = MP.C.Shelves.self
        return switch self {
        case .tent:       c.original
        case .castle:     c.classics
        case .windmill:   c.anatolia
        case .turtle:     c.fables
        case .moon:       c.bedtime
        case .steps:      c.series
        case .clock:      c.short
        case .birdhouse:  c.animals
        case .gramophone: c.voiced
        case .stack:      c.all
        }
    }
}

/// İşaretin çizimi. Tepeye değdiği nokta kutunun altının `footRoom` birim üstündedir.
struct ShelfMarkView: View {
    let mark: ShelfMark
    /// Bir tasarım biriminin punto karşılığı.
    let unit: CGFloat
    let isNight: Bool
    /// Artınca işaret kendi hareketini yapar.
    var taps = 0
    /// Ağır ağır kıpırdar (bayrak, yelken); kartlarda durur.
    var lives = false

    static let size = CGSize(width: 150, height: 120)
    static let footRoom: CGFloat = 6

    @State private var tappedAt: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    var body: some View {
        let still = reduceMotion || holdsStill
        let moves = !still && ((lives && !isNight) || tappedAt != nil)
        TimelineView(.animation(minimumInterval: MP.M.RagiBeat.frame, paused: !moves)) { timeline in
            let now = timeline.date
            let clock = !still && lives && !isNight ? now.timeIntervalSinceReferenceDate : 0
            let since = still ? -1 : tappedAt.map { now.timeIntervalSince($0) } ?? -1
            Canvas { context, _ in
                let foot = context.placed(Self.size.width / 2 * unit, (Self.size.height - Self.footRoom) * unit, scaleX: unit)
                ShelfMarkArt(mark: mark, isNight: isNight, clock: clock, tap: since).draw(foot)
            }
        }
        .frame(width: Self.size.width * unit, height: Self.size.height * unit)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: taps) { _, _ in if !still { tappedAt = .now } }
        .task(id: taps) {
            guard taps > 0 else { return }
            try? await Task.sleep(for: .seconds(MP.M.ShelfBeat.mark))
            if !Task.isCancelled { tappedAt = nil }
        }
    }
}

/// Bir andaki işaret; ayağı (0, 0), boyu yaklaşık 86 birim.
struct ShelfMarkArt {
    let mark: ShelfMark
    let isNight: Bool
    /// Süren hareketin saati; dururken 0.
    let clock: Double
    /// Dokunulduğundan beri geçen süre; dokunulmadıysa -1.
    let tap: Double

    private typealias C = MP.C.Shelves

    func draw(_ context: GraphicsContext) {
        // Dokununca ezilip toparlanır.
        let squash = tap > 0 ? 1 + Self.ring(tap, 0.12, speed: 20, decay: 6) : 1
        let c = context.placed(0, 0, scaleX: CGFloat(2 - squash), scaleY: CGFloat(squash))
        if isNight && mark != .moon {
            c.drawLayer { layer in
                shape(layer)
                layer.blendMode = .sourceAtop
                layer.fill(Path(CGRect(x: -100, y: -140, width: 200, height: 160)), with: .color(C.veil))
            }
        } else {
            shape(c)
        }
        lights(c)
    }

    /// Sönen salınım.
    static func ring(_ t: Double, _ size: Double, speed: Double, decay: Double) -> Double {
        t <= 0 ? 0 : size * exp(-decay * t) * sin(speed * t)
    }

    /// Hızla açılır, `until`'e kadar durur, söner.
    private func held(until end: Double) -> Double {
        guard tap > 0 else { return 0 }
        return MPCurve.easeOut(MPCurve.part(tap, from: 0, to: 0.25)) * (1 - MPCurve.part(tap, from: end - 0.4, to: end))
    }

    private func shape(_ c: GraphicsContext) {
        switch mark {
        case .tent: tent(c)
        case .castle: castle(c)
        case .windmill: windmill(c)
        case .turtle: turtle(c)
        case .moon: moon(c)
        case .steps: steps(c)
        case .clock: alarm(c)
        case .birdhouse: birdhouse(c)
        case .gramophone: gramophone(c)
        case .stack: stack(c)
        }
    }

    /// Gecenin üstünde yanan ışıklar ve dokununca aydınlanan kapı.
    private func lights(_ c: GraphicsContext) {
        switch mark {
        case .castle:
            if isNight { for x in [-34.0, 34] { c.box(x - 3.5, -48, 7, 11, 3.5, C.light) } }
            let open = held(until: 2.6)
            if open > 0 {
                var gate = c
                gate.clip(to: Path(roundedRect: CGRect(x: -12, y: -30, width: 24, height: 32), cornerRadius: 12))
                gate.fill(Path(CGRect(x: -12, y: 2 - 32 * open, width: 24, height: 32 * open)), with: .color(C.light))
            }
        case .windmill:
            if isNight { c.box(-4, -40, 8, 9, 4, C.light) }
        case .tent:
            let open = held(until: 2.4)
            if open > 0 { c.placed(0, 0, alpha: open).shape([(-16, 2), (0, -36), (16, 2)], C.light) }
        default: break
        }
    }

    // MARK: - İşaretler

    private func flag(_ c: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ color: Color) {
        let sway = CGFloat(clock == 0 ? 0 : sin(clock * 3 + Double(x)) * 2)
        c.line([(x, y), (x, y - 17)], C.wood, 2)
        var cloth = Path()
        cloth.move(to: CGPoint(x: x, y: y - 17))
        cloth.addQuadCurve(to: CGPoint(x: x + 14, y: y - 14 + sway), control: CGPoint(x: x + 7, y: y - 19 + sway))
        cloth.addQuadCurve(to: CGPoint(x: x, y: y - 9), control: CGPoint(x: x + 7, y: y - 11))
        c.fill(cloth, with: .color(color))
    }

    private func castle(_ c: GraphicsContext) {
        c.box(-30, -46, 60, 48, 3, C.wall)
        for i in 0..<4 { c.box(-30 + CGFloat(i) * 17, -53, 9, 10, 1.5, C.wall) }
        for x in [CGFloat(-34), 34] {
            c.box(x - 12, -62, 24, 64, 4, C.wallEdge)
            c.shape([(x - 16, -60), (x, -88), (x + 16, -60)], C.roof)
            c.box(x - 3.5, -48, 7, 11, 3.5, C.pane)
        }
        c.box(-12, -30, 24, 32, 12, C.gate)
        c.line([(0, -29), (0, 1)], C.ink.opacity(0.33), 1.4)
        flag(c, -34, -86, C.flag)
        flag(c, 34, -86, C.gold)
    }

    private func windmill(_ c: GraphicsContext) {
        c.shape([(-21, 2), (-14, -52), (14, -52), (21, 2)], C.plaster)
        c.shape([(4, 2), (5, -52), (14, -52), (21, 2)], C.ink.opacity(0.08))
        c.shape([(-18, -50), (0, -74), (18, -50)], C.tile)
        c.box(-6, -19, 12, 21, 6, C.wood)
        c.box(-4, -40, 8, 9, 4, C.pane)
        // Tam beş çeyrek tur: süre dolunca kanatlar başladıkları duruştadır.
        let whole: Double = 1 - exp(-1.6 * MP.M.ShelfBeat.mark)
        let push: Double = tap > 0 ? 2.5 * Double.pi * (1 - exp(-1.6 * tap)) / whole : 0
        let turn = clock * 0.7 + push + 0.35
        for i in 0..<4 {
            let arm = c.placed(0, -55, turn: turn + Double(i) * .pi / 2)
            arm.line([(0, 0), (0, -36)], C.wood, 2.6)
            arm.box(1, -35, 10, 25, 1.5, C.sail)
            arm.line([(1, -27), (11, -27)], C.wood.opacity(0.4), 1)
            arm.line([(1, -19), (11, -19)], C.wood.opacity(0.4), 1)
        }
        c.dot(0, -55, 3.6, C.gold)
    }

    private func turtle(_ c: GraphicsContext) {
        c.line([(34, 2), (34, -66)], C.wood, 3.4)
        for row in 0..<3 {
            for column in 0..<4 {
                c.box(35 + CGFloat(column) * 7, -66 + CGFloat(row) * 7, 7, 7, 0, (row + column) % 2 == 1 ? C.ink : C.paper)
            }
        }
        for x in [CGFloat(-24), 4] { c.box(x - 7, -9, 14, 12, 6, C.skin) }
        let up = CGFloat(held(until: 2))
        let sway = CGFloat(clock == 0 ? 0 : sin(clock * 1.8) * 1.2)
        let head = c.placed(16 + sway + up * 6, -22 - up * 7, turn: Double(up) * -0.15)
        head.box(-14, 2, 20, 11, 5, C.skin)
        head.dot(6, 0, 11.5, C.skin)
        if isNight {
            head.line([(6, 0), (11, 0)], C.ink, 1.8)
        } else {
            head.dot(9, -3, 2.1, C.ink)
            smile(head, 9, 1.5, 3.6)
        }
        var shell = Path()
        shell.addArc(center: .zero, radius: 1, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        shell.closeSubpath()
        c.placed(-11, -8, scaleX: 31, scaleY: 30).fill(shell, with: .color(C.shell))
        c.box(-42, -11, 62, 7, 3.5, C.belly)
        for (x, y, r) in [(CGFloat(-11), CGFloat(-25), CGFloat(7)), (-27, -18, 5), (5, -18, 5)] { c.dot(x, y, r, C.shellSpot) }
    }

    private func smile(_ c: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color = MP.C.Shelves.ink, width: CGFloat = 1.5) {
        var path = Path()
        path.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: .radians(0.3), endAngle: .radians(2.8), clockwise: false)
        c.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    /// Takkeli hilal uyur; yanında feneri yanar.
    private func moon(_ c: GraphicsContext) {
        let rock = (clock == 0 ? 0 : sin(clock * 1.1) * 0.03) + (tap > 0 ? Self.ring(tap, 0.18, speed: 14, decay: 3.2) : 0)
        let body = c.placed(0, 2, turn: rock)
        let face = body.placed(-2, -42, turn: 0.12)
        face.dot(0, 0, 46, MP.C.Room.lightSoft)
        let full = Path(ellipseIn: CGRect(x: -38, y: -38, width: 76, height: 76))
        let bite = Path(ellipseIn: CGRect(x: 8, y: -28, width: 56, height: 56))
        face.fill(full.subtracting(bite), with: .color(C.moon))
        smile(face, -17, -4, 4.6, C.moonLine, width: 2.2)
        smile(face, -14, 9, 3.6, C.moonLine, width: 2.2)
        face.dot(-24, 6, 4, C.cheek.opacity(0.7))
        // Uyku başlığı: tepesi kalkar, ucu ponponuyla yana düşer.
        body.fill(Path { p in
            p.move(to: CGPoint(x: -23, y: -74))
            p.addCurve(to: CGPoint(x: 33, y: -68), control1: CGPoint(x: -16, y: -106), control2: CGPoint(x: 28, y: -112))
            p.addQuadCurve(to: CGPoint(x: 15, y: -74), control: CGPoint(x: 24, y: -84))
            p.closeSubpath()
        }, with: .color(C.roof))
        body.box(-27, -78, 46, 8, 4, C.paper)
        body.dot(33, -66, 5.5, C.paper)
        c.line([(42, 2), (42, -40), (33, -40)], C.wood, 2.6)
        c.dot(33, -27, 15, C.glow)
        c.box(27, -37, 12, 18, 4, C.light)
        c.box(26, -39, 14, 4, 2, C.gate)
    }

    private func steps(_ c: GraphicsContext) {
        for (i, step) in [(CGFloat(-32), CGFloat(30)), (0, 52), (32, 74)].enumerated() {
            let hop = tap > 0 ? MPMoment.hop(at: tap - Double(i) * 0.12) : .rest
            let b = c.placed(step.0, 2 + CGFloat(hop.lift), scaleX: CGFloat(hop.scaleX), scaleY: CGFloat(hop.scaleY)), h = step.1
            b.box(-15, -h + 3, 31, h, 4, MP.C.Meadow.bookBack)
            b.box(-13, -h + 1, 30, h - 1, 3, MP.C.Meadow.bookPages)
            b.box(-15, -h, 28, h, 4, [C.spines[1], C.spines[0], C.spines[3]][i])
            b.box(-15, -h, 4, h, 2, MP.C.Meadow.spine)
            for dot in 0...i { b.dot(1, -h + 10 + CGFloat(dot) * 9, 2.8, C.paper) }
        }
    }

    private func alarm(_ c: GraphicsContext) {
        let shake = tap > 0 && tap < 1 ? 0.09 * sin(tap * 60) * (1 - tap) : 0
        let b = c.placed(0, 2, turn: shake)
        for side in [CGFloat(-1), 1] {
            b.line([(side * 15, -10), (side * 22, 0)], C.wood, 5)
            var bell = Path()
            bell.addArc(center: .zero, radius: 11, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            bell.closeSubpath()
            b.placed(side * 22, -70, turn: Double(side) * 0.6).fill(bell, with: .color(C.gold))
        }
        b.dot(0, -39, 34, C.flag)
        b.dot(0, -39, 27, C.sail)
        for i in 0..<12 {
            b.placed(0, -39, turn: Double(i) * .pi / 6).box(-1, -24, 2, i % 3 == 0 ? 6 : 3, 1, C.pane)
        }
        var slice = Path()
        slice.move(to: CGPoint(x: 0, y: -39))
        slice.addArc(center: CGPoint(x: 0, y: -39), radius: 20, startAngle: .degrees(-90), endAngle: .degrees(-60), clockwise: false)
        slice.closeSubpath()
        b.fill(slice, with: .color(C.light))
        let lap = tap > 0 ? 2 * .pi * MPCurve.easeInOut(MPCurve.part(tap, from: 0, to: 0.9)) : 0
        b.placed(0, -39, turn: .pi / 6 + lap).line([(0, 0), (0, -19)], C.ink, 3)
        b.placed(0, -39, turn: -0.9).line([(0, 0), (0, -13)], C.ink, 3.6)
        b.dot(0, -39, 3, C.ink)
    }

    private func birdhouse(_ c: GraphicsContext) {
        c.box(-5, -44, 10, 46, 3, C.wood)
        let leaves = MP.C.World.leaves
        c.dot(-20, -56, 20, leaves[1])
        c.dot(20, -54, 20, leaves[1])
        c.dot(0, -70, 23, leaves[0])
        let house = c.placed(17, -40)
        house.box(-11, -12, 22, 24, 3, C.spines[3])
        house.shape([(-15, -11), (0, -25), (15, -11)], C.tile)
        house.dot(0, -1, 5.5, C.gate)
        house.box(-1, 7, 2, 6, 1, C.wood)
        // Kuş dokununca bir kavis uçup dalına döner.
        let u = tap > 0 && tap < 1.7 ? MPCurve.part(tap, from: 0, to: 1.6) : 0
        let away = CGFloat(4 * u * (1 - u))
        let bird = c.placed(-22 - 26 * away, -76 - 20 * away)
        bird.oval(0, 0, 10, 8.5, C.bird)
        bird.shape([(-8, -1), (-19, -5), (-17, 4)], C.birdWing)
        bird.shape([(9, -2), (15, 1), (9, 3)], C.gold)
        if isNight { bird.line([(3, -2), (7, -2)], C.ink, 1.4) } else { bird.dot(5, -2, 1.6, C.ink) }
        bird.placed(-1, -1, turn: away > 0 ? sin(tap * 26) * 0.9 : 0).oval(-2, away > 0 ? -4 : 0, 6, 4, C.birdWing)
    }

    private func gramophone(_ c: GraphicsContext) {
        c.box(-26, -20, 52, 22, 5, C.wood)
        c.box(-26, -20, 52, 5, 2.5, C.tile)
        c.dot(0, -8, 4, C.gold)
        c.line([(16, -20), (16, -40), (4, -46)], C.gold, 4)
        let swell = CGFloat(tap > 0 ? 1 + Self.ring(tap, 0.16, speed: 16, decay: 2.6) : 1)
        let horn = c.placed(6, -46, turn: 0.5, scaleX: swell)
        horn.shape([(0, 5), (0, -5), (-42, -27), (-42, 27)], C.gold)
        horn.oval(-42, 0, 10, 28, C.flag)
        horn.oval(-42, 0, 6, 20, C.gate)
        guard tap > 0, tap < 2.4 else { return }
        for i in 0..<3 {
            let u = MPCurve.part(tap, from: Double(i) * 0.3, to: Double(i) * 0.3 + 1.4)
            guard u > 0, u < 1 else { continue }
            let note = c.placed(-44 - CGFloat(u) * 14, -76 - CGFloat(u) * 24, turn: sin(u * 6) * 0.3, scaleX: 1, alpha: sin(u * .pi))
            note.oval(0, 0, 3.6, 2.8, C.ink)
            note.line([(3, -1), (3, -11), (7, -9)], C.ink, 1.6)
        }
    }

    private func tent(_ c: GraphicsContext) {
        c.shape([(-42, 2), (0, -72), (42, 2)], C.roof)
        c.shape([(-28, 2), (0, -72), (-14, 2)], C.plaster)
        c.shape([(14, 2), (0, -72), (28, 2)], C.plaster)
        c.shape([(-11, 2), (0, -36), (11, 2)], C.gate)
        flag(c, 0, -70, C.flag)
    }

    private func stack(_ c: GraphicsContext) {
        for (i, book) in [(CGFloat(62), 0.0), (54, 0.04), (58, -0.05), (46, 0.03)].enumerated() {
            let u = tap > 0 ? MPCurve.part(tap, from: Double(i) * 0.07, to: Double(i) * 0.07 + 0.4) : 0
            let b = c.placed(0, 2 - CGFloat(i) * 15 - CGFloat(sin(u * .pi)) * 7, turn: book.1), w = book.0
            b.box(-w / 2, -14, w, 14, 4, C.spines[i])
            b.box(-w / 2 + 6, -11, w - 3, 8, 2, MP.C.Meadow.bookPages)
            b.box(-w / 2, -14, w - 8, 3, 2, C.spines[i])
            b.box(-w / 2, -3, w - 8, 3, 1.5, C.spines[i])
        }
        flag(c, 0, -57, C.flag)
    }
}
