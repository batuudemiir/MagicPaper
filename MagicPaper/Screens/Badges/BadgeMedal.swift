import SwiftUI

/// Dikilmiş kumaş madalyon: rozetin bir andaki duruşu ve çizimi. Yarıçapı 50 birim,
/// ortası (0, 0). Her yerin kesimi başka; kilitlinin yalnız dikişi görünür.
struct BadgeMedal {
    let badge: MPBadge
    var isUnlocked = true
    /// Gece tepesinde mi: kilitli dikişin rengi.
    var onNight = false
    /// Dönüş, radyan: 0 ön, π arka.
    var turn = 0.0
    /// İp kenarın ne kadarını dikti, 0...1.
    var thread = 1.0
    /// Kumaşın ve resmin çıkışı; 1'i aşıp oturabilir.
    var fabric = 1.0
    var picture = 1.0
    /// Üstünden geçen ışık, 0...1; dışında görünmez.
    var shine = -1.0
    /// Arkadaki yazı: önce gün, altında masalın adı.
    var day = ""
    var story = ""

    private typealias B = MP.C.Badge

    /// Rozetin kesimi, `radius` yarıçapında.
    static func outline(_ family: MPBadgeFamily, radius: CGFloat) -> Path {
        let cut = family.cut
        guard cut.bumps > 0 else { return Path(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius)) }
        var path = Path()
        path.addLines((0..<96).map { i in
            let q = Double(i) * .pi / 48 - .pi / 2
            let r = Double(radius) * (1 + cut.depth * cos(cut.bumps * (q + .pi / 2)) - cut.depth * 0.5)
            return CGPoint(x: r * cos(q), y: r * sin(q))
        })
        path.closeSubpath()
        return path
    }

    func draw(in c: GraphicsContext, at t: Double = 0) {
        guard isUnlocked else { return drawLocked(in: c) }
        let family = badge.family, tone = family.tone
        let facing = cos(turn) >= 0
        let width = max(0.03, abs(CGFloat(cos(turn))))
        let rim = Self.outline(family, radius: 50)
        // Kalınlık: dönerken kenarı yandan görünür.
        let depth = 9 * CGFloat(sin(turn)) * (facing ? -1 : 1)
        if abs(depth) > 0.1 {
            for i in 1...4 { c.placed(depth * CGFloat(i) / 4, 0, scaleX: width, scaleY: 1).fill(rim, with: .color(tone.edge)) }
        }
        c.placed(0, 5, scaleX: width, scaleY: 1).fill(rim, with: .color(tone.edge))
        let face = c.placed(0, 0, scaleX: width, scaleY: 1)
        face.fill(rim, with: .color(tone.edge))
        let cloth = Self.outline(family, radius: 45.5)
        if fabric > 0 { face.placed(0, 0, scaleX: CGFloat(fabric)).fill(cloth, with: .color(facing ? tone.face : B.cream)) }
        Self.stitch(family, radius: 40.5, color: facing ? tone.edge : B.faded, width: 2, amount: thread, in: face)
        if facing { front(face, cloth: cloth, at: t) } else { back(face) }
    }

    private func front(_ c: GraphicsContext, cloth: Path, at t: Double) {
        if picture > 0 { drawPicture(in: c.placed(0, 0, scaleX: CGFloat(picture)), at: t) }
        if shine > 0, shine < 1 {
            var inside = c
            inside.clip(to: cloth)
            let gleam = inside.placed(-80 + 160 * CGFloat(shine), 0, turn: 0.4)
            gleam.box(-9, -70, 18, 140, 0, B.white.opacity(0.44))
            gleam.box(14, -70, 5, 140, 0, B.white.opacity(0.44))
        }
        if let number, picture > 0.6 {
            let label = "\(number)", w = 17 + CGFloat(label.count) * 8
            c.box(-w / 2, 34, w, 19, 9.5, badge.family.tone.edge)
            c.letter(label, 0, 48.5, 14.5, B.white)
        }
    }

    private func back(_ c: GraphicsContext) {
        guard !day.isEmpty else { return drawPlainBack(c) }
        let lines = story.isEmpty ? [] : c.wrapped(story, size: 10, width: 66, limit: 3)
        let top = -CGFloat(lines.count) * 6.5
        c.letter(day, 0, top + 4, 12.5, badge.family.tone.edge)
        for (i, line) in lines.enumerated() { c.letter(line, 0, top + 21 + CGFloat(i) * 13, 10, B.ink) }
    }

    private func drawPlainBack(_ c: GraphicsContext) { c.fiveStar(0, 0, 16, B.gold) }

    private func drawLocked(in c: GraphicsContext) {
        let family = badge.family
        c.fill(Self.outline(family, radius: 48), with: .color(onNight ? B.white.opacity(0.08) : B.white.opacity(0.5)))
        let color = onNight ? B.white.opacity(0.55) : B.stitch
        Self.stitch(family, radius: 45, color: color, width: 2.6, amount: thread, in: c)
        if badge.isSecret {
            c.letter("?", 0, 15, 42, color)
        } else {
            drawPicture(in: c.placed(0, 0, alpha: 0.18), at: 0)
        }
    }

    static func stitch(_ family: MPBadgeFamily, radius: CGFloat, color: Color, width: CGFloat, amount: Double,
                       in context: GraphicsContext) {
        guard amount > 0 else { return }
        var c = context
        if amount < 1 {
            var slice = Path()
            slice.move(to: .zero)
            slice.addArc(center: .zero, radius: radius * 1.4, startAngle: .radians(-.pi / 2),
                         endAngle: .radians(-.pi / 2 + amount * 2 * .pi), clockwise: false)
            slice.closeSubpath()
            c.clip(to: slice)
        }
        c.stroke(outline(family, radius: radius), with: .color(color),
                 style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: [6, 5.3]))
    }

    /// Kademeli rozetin eşiği; ilk katta ve ailede resim yeter.
    private var number: Int? {
        guard BadgeIcon(badgeID: badge.id) == nil, badge.threshold > 1, badge.family != .family else { return nil }
        return badge.threshold
    }

    private func drawPicture(in c: GraphicsContext, at t: Double) {
        if let icon = BadgeIcon(badgeID: badge.id) {
            var scale: CGFloat = 1.22
            if case .friend = icon { scale = 1.32 }
            return BadgeIconArt.draw(icon, in: c.placed(0, 0, scaleX: scale), at: t)
        }
        let family = badge.family, total = MPBadgeCatalog.badges(in: family).count, tier = badge.tier
        if family == .stories, tier > 5 {
            // Tek kule madalyona sığmaz: ikiye bölünür.
            let left = (tier + 1) / 2
            for (x, count) in [(CGFloat(-15), left), (15, tier - left)] {
                BadgeObject.draw(family, BadgeGrowth(first: Double(count), of: total),
                                 in: c.placed(x, 20, scaleX: 0.62, scaleY: 0.86), at: t)
            }
            if tier == total { c.fiveStar(0, -30, 9, B.gold) }
            return
        }
        let height = BadgeObject.height(family, count: Double(tier))
        let q = min(58 / height, 66 / BadgeObject.width(family), 1.25)
        BadgeObject.draw(family, BadgeGrowth(first: Double(tier), of: total),
                         in: c.placed(0, height * q / 2 - (number == nil ? 0 : 4), scaleX: q), at: t)
    }
}

extension GraphicsContext {
    /// Sözcükleri `width`'e sığan satırlara böler; sığmayan son satır üç noktayla biter.
    func wrapped(_ text: String, size: CGFloat, width: CGFloat, limit: Int) -> [String] {
        func fits(_ line: String) -> Bool {
            let font = Font.custom(MP.F.body, size: size)
            return resolve(Text(verbatim: line).font(font).fontWeight(.heavy)).measure(in: CGSize(width: 1000, height: 100)).width <= width
        }
        var lines: [String] = []
        for word in text.split(separator: " ").map(String.init) {
            if let last = lines.last, fits(last + " " + word) { lines[lines.count - 1] = last + " " + word } else { lines.append(word) }
        }
        let cut = lines.count > limit
        lines = Array(lines.prefix(limit))
        for i in lines.indices where cut && i == lines.count - 1 || !fits(lines[i]) {
            var line = lines[i]
            while !line.isEmpty, !fits(line + "…") { line.removeLast() }
            lines[i] = line.trimmingCharacters(in: .whitespaces) + "…"
        }
        return lines
    }
}

/// Duran madalyon: her ekranın küçük rozeti. Süstür; adı ve durumu yanındaki yazıda.
struct MPBadgeArt: View {
    let badge: MPBadge
    let unlocked: Bool
    var size: CGFloat = 56

    /// Kesimin ve alttaki kalınlığın sığdığı kutu, birim.
    static let box: CGFloat = 112

    var body: some View {
        Canvas { context, canvas in
            let u = canvas.width / Self.box
            BadgeMedal(badge: badge, isUnlocked: unlocked)
                .draw(in: context.placed(canvas.width / 2, canvas.height / 2 - 1.5 * u, scaleX: u))
        }
        .frame(width: size, height: size)
        .dynamicTypeSize(.large)
        .accessibilityHidden(true)
    }

    /// VoiceOver'ın söylediği durum.
    static func spokenState(_ badge: MPBadge, unlocked: Bool) -> String {
        guard unlocked else { return "Kilitli" }
        return badge.family.isTiered ? "Kazanıldı, \(badge.tier). kat" : "Kazanıldı"
    }
}
