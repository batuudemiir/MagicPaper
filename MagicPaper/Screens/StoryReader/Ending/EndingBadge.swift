import SwiftUI

// Masal sonundaki yeni rozetin iki parçası: dikilen madalyon ve büyüyen yer.

/// Sarı yıldız iğne gibi dolaşıp kenarı diker; sonra kumaş, en son resim çıkar.
struct SewnBadge: View {
    let badge: MPBadge
    let sewing: EndingSewing
    let t: Double
    let unit: CGFloat

    private typealias B = MP.C.Badge

    var body: some View {
        Canvas { context, canvas in
            let scale = CGFloat(EndingMotion.badgeScale) * unit
            let c = context.placed(canvas.width / 2, canvas.height / 2, scaleX: scale)
            guard sewing.fabric <= 0 else {
                var medal = BadgeMedal(badge: badge)
                medal.fabric = sewing.fabric
                medal.picture = sewing.picture
                medal.shine = sewing.shine
                let size = 0.86 + 0.14 * CGFloat(sewing.fabric)
                return medal.draw(in: c.placed(0, 0, scaleX: size), at: t)
            }
            let family = badge.family
            c.placed(0, 0, alpha: EndingMotion.seg(t, MP.M.EndingBadgeBeat.sew - 0.05, 0.3))
                .fill(BadgeMedal.outline(family, radius: 50), with: .color(B.white.opacity(0.5)))
            guard sewing.thread > 0 else { return }
            BadgeMedal.stitch(family, radius: 45, color: family.tone.edge, width: 3.4, amount: sewing.thread, in: c)
            let turn = sewing.thread * 2 * .pi, tip = turn - .pi / 2
            for i in 1..<6 where turn > Double(i) * 0.13 {
                let a = tip - Double(i) * 0.13
                c.star(52 * CGFloat(cos(a)), 52 * CGFloat(sin(a)), CGFloat(6 - i), B.white)
            }
            c.fiveStar(45 * CGFloat(cos(tip)), 45 * CGFloat(sin(tip)), 13, B.gold, turn: t * 8)
        }
        .frame(width: 210 * unit, height: 210 * unit)
    }
}

/// Rozetin yeri, tepenin üstünde: eski hâlinden yeni hâline büyür.
struct BadgePlaceFigure: View {
    let family: MPBadgeFamily
    let before: BadgeGrowth
    let after: BadgeGrowth
    /// Yeni parçanın çıkışı, 0...1.
    let part: Double
    let squash: Double
    let unit: CGFloat
    let t: Double

    private static let box = CGSize(width: 150, height: 215)

    /// Yerin tepesi, tepenin yüzeyinden yukarı, birim.
    static func top(_ family: MPBadgeFamily, _ growth: BadgeGrowth) -> CGFloat {
        BadgeObject.height(family, count: growth.count) * BadgeObject.scale(family, count: growth.count, in: box)
    }

    var body: some View {
        Canvas { context, canvas in
            let growth = BadgeGrowth(zip(before.parts, after.parts).map { EndingMotion.mix($0, $1, part) })
            // Boy yeni hâline göre: büyürken yer küçülmez.
            let scale = BadgeObject.scale(family, count: after.count, in: Self.box)
            let c = context.placed(canvas.width / 2, canvas.height - 16 * unit, scaleX: unit)
            c.oval(0, 1, 46, 5, MP.C.Badge.ink.opacity(0.12))
            BadgeObject.draw(family, growth, in: c.placed(0, 3, scaleX: scale * CGFloat(1 + squash), scaleY: scale * CGFloat(1 - squash)), at: t)
        }
        .frame(width: 230 * unit, height: 270 * unit)
        .padding(.bottom, -16 * unit)
    }
}
