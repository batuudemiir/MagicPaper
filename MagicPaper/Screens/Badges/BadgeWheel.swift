import SwiftUI

/// Bir yerin tepesi: yerin kendisi doruktadır, rozetler tepenin içinde tekerlek gibi
/// döner. Saf hesap: test edilir. Ölçü 282 birimlik genişlik; `y` ekranın tepesinden.
struct BadgeWheelGeometry: Equatable {
    let size: CGSize
    /// En büyük yazı boylarında sahne küçülür, yazıya yer açılır.
    let large: Bool
    /// Alttaki sekme çubuğu ve boşluğu; yazılar bunun üstünde biter.
    var bottom: CGFloat = 0

    /// Başlık ve iki satırlık cümle için ayrılan yükseklik, nokta.
    static let words: CGFloat = 132
    static let radius: CGFloat = 520
    /// Yan yana iki rozetin arası, radyan.
    static let step = 0.205
    static let depth: CGFloat = 92
    static let medal: CGFloat = 50

    /// Yazılar yerini alınca sahneye kalan yükseklik.
    private var stage: CGFloat { max(0, size.height - bottom - Self.words) }
    /// Sahnenin tepesinden yazılara kadar gereken en az yükseklik, birim.
    private static let least: CGFloat = 438
    var unit: CGFloat {
        max(0.1, large ? min(size.width / 282, size.height / 582) * 0.66 : min(size.width / 282, stage / Self.least))
    }
    var crest: CGFloat { 286 + (large ? 0 : max(0, stage / unit - Self.least) * 0.4) }
    /// Yazıların başladığı yer, nokta.
    var wordsTop: CGFloat { (crest + Self.depth + 60) * unit }

    /// `offset` rozet ötedeki madalyonun yeri (ekranın ortasından), boyu ve eğimi.
    func medal(at offset: Double) -> (x: CGFloat, y: CGFloat, scale: CGFloat, tilt: Double) {
        let a = offset * Self.step, r = Self.radius - Self.depth
        let far = CGFloat(min(1, abs(offset)))
        return (r * CGFloat(sin(a)), crest + Self.radius - r * CGFloat(cos(a)), 0.92 - 0.36 * far, a)
    }

    /// Parmağın kaydırdığı yolun kaç rozet ettiği.
    func steps(for drag: CGFloat) -> Double { -Double(drag / unit) / (Double(Self.radius - Self.depth) * Self.step) }

    enum Target: Equatable { case place, badge(Int) }

    /// Dokunulan yer; öndeki madalyon önce gelir.
    func target(at point: CGPoint, position: Double, count: Int) -> Target? {
        let x = (point.x - size.width / 2) / unit, y = point.y / unit
        for i in (0..<count).sorted(by: { abs(Double($0) - position) < abs(Double($1) - position) }) {
            let m = medal(at: Double(i) - position)
            if hypot(m.x - x, m.y - y) < max(34, Self.medal * m.scale) { return .badge(i) }
        }
        return hypot(x, y - (crest - 70)) < 80 ? .place : nil
    }

    /// Tepe `position`'a dönünce yerin büyümesi: arkada kalan rozetler yeri büyütür.
    static func growth(_ earned: [Bool], position: Double) -> BadgeGrowth {
        BadgeGrowth(earned.enumerated().map { i, has in has ? min(1, max(0, position - Double(i) + 1)) : 0 })
    }
}

/// Tepe, yer ve madalyonlar tek tuvalde. `position` ondalıklı: parmakla ve yayla akar.
struct BadgeWheel: View, Animatable {
    let family: MPBadgeFamily
    let badges: [MPBadge]
    let earned: Set<String>
    var position: Double
    let geometry: BadgeWheelGeometry
    /// Sayfanın açıldığı, öndeki rozetin durduğu, kilitliye ve yere basılan an.
    let opened: Date
    var settled: Date?
    var refused: Date?
    var poked: Date?
    var lively = true

    private typealias B = MP.C.Badge
    private typealias Motion = EndingMotion

    var animatableData: Double {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        TimelineView(.animation(paused: !lively)) { timeline in
            Canvas { context, canvas in
                draw(in: context.placed(canvas.width / 2, 0, scaleX: geometry.unit), now: timeline.date)
            }
        }
        .dynamicTypeSize(.large)
        .accessibilityHidden(true)
    }

    private func since(_ date: Date?, _ now: Date) -> Double { lively ? date.map { now.timeIntervalSince($0) } ?? -1 : -1 }

    private func draw(in c: GraphicsContext, now: Date) {
        let t = lively ? now.timeIntervalSince(opened) : 9
        let arrive = lively ? Motion.spring(t - 0.06, response: 0.6, damping: 0.7) : 1
        let night = family.isNightPlace, crest = geometry.crest, hill = BadgeWheelGeometry.radius
        if night {
            for (i, s) in Self.stars.enumerated() {
                c.star(s.0, s.1, s.2 * CGFloat(1 + 0.25 * sin(t * 1.6 + Double(i) * 2)), i % 3 == 0 ? B.gold : B.white)
            }
        } else {
            RoomArt.cloud(c.placed(-93 + 5 * CGFloat(sin(t * 0.5)), crest - 154, scaleX: 0.7))
            RoomArt.cloud(c.placed(97 + 5 * CGFloat(sin(t * 0.6 + 1)), crest - 118, scaleX: 0.7))
        }
        // Ağaçlar tepeyle, rozetlerden yavaş döner.
        let roll = (-position * 0.2 + (1 - arrive) * 0.9) * 0.7
        for i in -14..<24 {
            let a = Double(i) * 0.17 + 0.24 + roll
            guard abs(a) > 0.15, abs(a) < 0.36 else { continue }
            let tree = c.placed(hill * CGFloat(sin(a)), crest + hill - hill * CGFloat(cos(a)) + 3, turn: a,
                                scaleX: 0.6 + 0.12 * CGFloat((i + 16) % 4))
            RoomArt.tree(tree, leaf: night ? (i % 2 == 0 ? B.violet : B.branch) : (i % 2 == 0 ? B.leaf : B.teal),
                         trunk: night ? B.night : B.trunk)
        }
        c.dot(0, crest + hill, hill, B.paper)

        let sulk = since(refused, now), poke = since(poked, now)
        drawPlace(c, t: t, crest: crest, sulk: sulk, poke: poke)
        drawMedals(c, t: t, arrive: arrive, sulk: sulk, rested: since(settled, now))
    }

    private func drawPlace(_ c: GraphicsContext, t: Double, crest: CGFloat, sulk: Double, poke: Double) {
        let growth = BadgeWheelGeometry.growth(badges.map { earned.contains($0.id) }, position: position)
        let box = CGSize(width: 190, height: family == .stories ? 150 : family == .series ? 130 : 156)
        let size = BadgeObject.scale(family, count: Double(badges.filter { earned.contains($0.id) }.count), in: box)
        let rise = lively ? CGFloat(MPCurve.jelly(t - 0.16)) : 1
        let squash = CGFloat(Motion.wobble(poke, 0.16, speed: 20, decay: 6))
        let hop = poke > 0 ? 16 * CGFloat(Motion.arc(Motion.seg(poke, 0, 0.36))) : 0
        c.oval(0, crest + 3, family == .places || family == .bedtime ? 35 : 55, 5, B.ink.opacity(0.12))
        let place = c.placed(0, crest + 4 - hop, turn: family == .secret ? Motion.wobble(sulk, 0.05, speed: 24, decay: 4) : 0,
                             scaleX: size * rise * (1 + squash), scaleY: size * rise * (1 - squash))
        BadgeObject.draw(family, growth, in: place, at: t)
    }

    private func drawMedals(_ c: GraphicsContext, t: Double, arrive: Double, sulk: Double, rested: Double) {
        let front = Int(position.rounded())
        for i in badges.indices.sorted(by: { abs(Double($0) - position) > abs(Double($1) - position) }) {
            let offset = Double(i) - position
            guard abs(offset) < 2.6 else { continue }
            var spot = geometry.medal(at: offset + (1 - arrive) * 3)
            let has = earned.contains(badges[i].id), refuses = i == front && !has && sulk >= 0
            if refuses { spot.tilt += Motion.wobble(sulk, 0.22, speed: 26, decay: 6) }
            let pop = lively ? CGFloat(MPCurve.jelly(t - 0.22 - abs(offset) * 0.05)) : 1
            var medal = BadgeMedal(badge: badges[i], isUnlocked: has)
            let sewing = Motion.seg(sulk, 0, 0.8)
            if refuses { medal.thread = sewing }
            if i == front, has, rested >= 0 { medal.shine = (rested - 0.35) / 0.6 }
            medal.draw(in: c.placed(spot.x, spot.y, turn: spot.tilt, scaleX: spot.scale * pop), at: t)
            // Sarı yıldız dikişin çevresinde döner, sırrı söylemez.
            if refuses, sewing < 1 {
                let w = -Double.pi / 2 + sewing * 2 * .pi, r = 44 * spot.scale
                c.star(spot.x + r * CGFloat(cos(w)), spot.y + r * CGFloat(sin(w)), 9, B.gold)
            }
        }
    }

    private static let stars: [(CGFloat, CGFloat, CGFloat)] = [
        (-107, 100, 5), (-53, 74, 4), (27, 60, 4), (73, 80, 5), (111, 132, 6),
        (-117, 168, 5), (55, 158, 4), (-71, 144, 4), (-29, 52, 3), (121, 204, 4)
    ]
}
