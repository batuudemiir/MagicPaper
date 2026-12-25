import SwiftUI

/// Tek rozetlerin resimleri. 44 birimlik kutu, ortası (0, 0).
enum BadgeIcon {
    case friend(WorldFriend), fiveFriends
    case turban, shadowPlay, fox, gingerbread, swan, globe
    case threeDoors, classic, classicPair, classicPile, classicShelf, cloud, cloudPair, gift, finger
    case bookmark, paw
    case family, microphone, soundBook
    case again, sunrise, weekend, anniversary, seasons, weekdays, comeback
    case balloons, schoolbag, cradle, tooth

    /// Yerin kendisini gösteren kademeli rozetlerde nil.
    init?(badgeID: String) {
        switch badgeID {
        case "palKestane": self = .friend(.kestane)
        case "palTarcin": self = .friend(.tarcin)
        case "palYildiz": self = .friend(.yildiz)
        case "palBogurtlen": self = .friend(.bogurtlen)
        case "palSimit": self = .friend(.simit)
        case "allPals": self = .fiveFriends
        case "stageHoca": self = .turban
        case "stageKaragoz": self = .shadowPlay
        case "stageFable": self = .fox
        case "stageGrimm": self = .gingerbread
        case "stageAndersen": self = .swan
        case "allStages": self = .globe
        case "allThreeModes": self = .threeDoors
        case "firstClassic": self = .classic
        case "fiveClassics": self = .classicPair
        case "tenClassics": self = .classicPile
        case "twentyFiveClassics": self = .classicShelf
        case "firstOriginal": self = .cloud
        case "fiveOriginals": self = .cloudPair
        case "surprise": self = .gift
        case "wordCard": self = .finger
        case "firstSeriesEpisode": self = .bookmark
        case "firstSeriesCompleted": self = .paw
        case "familyInStory": self = .family
        case "familiarVoice": self = .microphone
        case "voiceLibrary": self = .soundBook
        case "rereadThree": self = .again
        case "morningStory": self = .sunrise
        case "weekendStory": self = .weekend
        case "anniversary": self = .anniversary
        case "fourSeasons": self = .seasons
        case "allWeekdays": self = .weekdays
        case "comeback": self = .comeback
        case "specialBirthday": self = .balloons
        case "specialFirstSchoolDay": self = .schoolbag
        case "specialNewSibling": self = .cradle
        case "specialFirstLostTooth": self = .tooth
        default: return nil
        }
    }
}

enum BadgeIconArt {
    private typealias B = MP.C.Badge

    static func draw(_ icon: BadgeIcon, in c: GraphicsContext, at t: Double) {
        switch icon {
        case .friend(let friend): face(friend, in: c)
        case .fiveFriends:
            for (i, friend) in BadgeObject.palOrder.enumerated() {
                let a = -Double.pi / 2 + Double(i) * 2 * .pi / 5
                face(friend, in: c.placed(15 * CGFloat(cos(a)), 15 * CGFloat(sin(a)), scaleX: 0.44))
            }
        case .turban: turban(c)
        case .shadowPlay: shadowPlay(c)
        case .fox: fox(c)
        case .gingerbread: gingerbread(c)
        case .swan: swan(c)
        case .globe: globe(c)
        case .threeDoors:
            for (color, x) in [(B.purple, CGFloat(-15)), (B.orange, 0), (B.teal, 15)] {
                c.box(x - 6.5, -14, 13, 30, 6.5, color)
                c.dot(x + 3, 3, 1.5, B.light)
            }
        case .classic:
            book(c, B.berry)
            c.fiveStar(3, -3, 8, B.gold)
        case .classicPair:
            book(c.placed(-7, 2, turn: -0.2, scaleX: 0.85), B.blue)
            let front = c.placed(6, 0, turn: 0.12, scaleX: 0.9)
            book(front, B.berry)
            front.fiveStar(3, -3, 8, B.gold)
        case .classicPile:
            for (i, row) in [(B.berry, CGFloat(12)), (B.teal, 2), (B.purple, -8)].enumerated() {
                c.box(-19 + CGFloat(i) * 2, row.1, 38 - CGFloat(i) * 4, 9, 2, row.0)
            }
            c.fiveStar(0, -15, 9, B.gold)
        case .classicShelf:
            c.box(-21, -20, 42, 40, 4, B.trunk)
            for (row, y) in [CGFloat(-16), 2].enumerated() {
                c.box(-18, y, 36, 15, 1, B.shut)
                for i in 0..<6 {
                    let short = CGFloat(i * 3 % 4)
                    c.box(-17 + CGFloat(i) * 6, y + 1 + short, 5, 14 - short, 1, B.books[(i + row * 2) % 6])
                }
            }
        case .cloud:
            c.dot(-11, 0, 9, B.white)
            c.dot(0, -6, 13, B.white)
            c.dot(12, -1, 10, B.white)
            c.box(-20, -1, 42, 10, 5, B.white)
            c.fiveStar(0, 13, 7, B.gold)
        case .cloudPair:
            for (x, y, s, color) in [(CGFloat(-6), CGFloat(-9), CGFloat(0.9), B.white), (6, 9, 1, B.blueSoft)] {
                let k = c.placed(x, y, scaleX: s)
                k.dot(-9, 3, 7, color)
                k.dot(0, -2, 10, color)
                k.dot(9, 3, 7, color)
                k.box(-16, 3, 32, 7, 3.5, color)
            }
            c.fiveStar(12, -12, 6, B.gold)
        case .gift: gift(c)
        case .finger:
            c.box(-20, -20, 40, 17, 5, B.white)
            c.letter("Aa", 0, -7, 13, B.purple)
            c.box(-4, -6, 8, 20, 4, B.skin)
            c.box(-4, 5, 18, 15, 6, B.skin)
        case .bookmark:
            book(c, B.teal)
            ribbon(c, B.orange)
        case .paw:
            c.oval(0, 8, 11, 9, B.trunk)
            for (x, y) in [(CGFloat(-14), CGFloat(-3)), (-5, -12), (6, -12), (14, -3)] { c.oval(x, y, 4.5, 5.5, B.trunk) }
        case .family: family(c)
        case .microphone:
            c.box(-8, -20, 16, 26, 8, B.purple)
            c.curve(0, -3, 14, 0.15 * .pi, 0.85 * .pi, B.ink, 3)
            c.line([(0, 11), (0, 18)], B.ink, 3)
            c.line([(-7, 19), (7, 19)], B.ink, 3)
        case .soundBook:
            book(c, B.violet)
            for (i, h) in [CGFloat(10), 20, 14, 24, 10].enumerated() { c.box(-9 + CGFloat(i) * 5, -3 - h / 2, 3, h, 1.5, B.white) }
        case .again:
            c.curve(0, 0, 16, -0.4, 4.7, B.purple, 5)
            c.shape([(-2, -24), (9, -16), (-2, -8)], B.purple)
            c.fiveStar(0, 1, 8, B.gold)
        case .sunrise:
            for i in 0..<7 { c.placed(0, 8, turn: Double(i - 3) * 0.48).box(-1.7, -25, 3.4, 7, 1.7, B.orange) }
            c.dome(0, 8, 14, B.gold)
            c.box(-22, 8, 44, 5, 2.5, B.teal)
        case .weekend:
            for (x, color, day) in [(CGFloat(-10), B.gold, "Ct"), (10, B.orange, "Pz")] {
                c.box(x - 9, -15, 18, 32, 4, B.white)
                c.box(x - 9, -15, 18, 9, 4, color)
                c.letter(day, x, 8, 9.5, B.ink)
            }
        case .anniversary:
            c.box(-19, 2, 38, 17, 4, B.pink)
            c.box(-19, 2, 38, 6, 3, B.white)
            c.box(-2.5, -10, 5, 12, 2, B.blue)
            c.candleFlame(0, -10, 0.45, t)
        case .seasons: seasons(c)
        case .weekdays:
            for i in 0..<7 {
                let a = -Double.pi / 2 + Double(i) * 2 * .pi / 7
                c.fiveStar(17 * CGFloat(cos(a)), 17 * CGFloat(sin(a)), 6.5, B.books[i % 6])
            }
            c.letter("7", 0, 7, 20, B.purple)
        case .comeback:
            book(c, B.purple)
            ribbon(c, B.gold)
            c.line([(-9, 8), (-3, 14), (8, 2)], B.white, 3)
        case .balloons:
            for (x, y, color) in [(CGFloat(-11), CGFloat(-7), B.red), (11, -9, B.blue), (0, -14, B.gold)] {
                c.line([(x, y + 10), (0, 20)], B.wood, 1.5)
                c.oval(x, y, 8.5, 10.5, color)
                c.oval(x - 3, y - 4, 2, 3, B.shine)
            }
        case .schoolbag:
            c.curve(0, -13, 7, .pi, 2 * .pi, B.brick, 3)
            c.box(-15, -12, 30, 31, 8, B.orange)
            c.box(-10, 3, 20, 12, 4, B.skin)
            c.box(-15, -4, 30, 3, 1, B.brick)
        case .cradle:
            c.box(-19, 2, 38, 14, 7, B.blue)
            c.dot(-5, -3, 9, B.skin)
            c.dot(-8, -3, 1.2, B.ink)
            c.dot(-2, -3, 1.2, B.ink)
            c.curve(-5, 0, 2.5, 0, .pi, B.ink, 1.4)
            c.dome(8, 2, 11, B.blueSoft)
            c.curve(0, 8, 17, 0.5, .pi - 0.5, B.wood, 3)
        case .tooth: tooth(c)
        }
    }

    private static func face(_ friend: WorldFriend, in c: GraphicsContext) {
        c.dot(0, 0, 23, B.white)
        var inside = c
        inside.clip(to: Path(ellipseIn: CGRect(x: -23, y: -23, width: 46, height: 46)))
        inside.draw(Image(decorative: "Avatars/\(friend.rawValue)-portrait"), in: CGRect(x: -23, y: -23, width: 46, height: 46))
    }

    private static func book(_ c: GraphicsContext, _ color: Color) {
        c.box(-17, -20, 34, 40, 4, color)
        c.box(-17, -20, 6, 40, 3, B.ink.opacity(0.13))
        c.box(-14, 15, 29, 4, 1, B.white)
    }

    private static func ribbon(_ c: GraphicsContext, _ color: Color) {
        c.shape([(1, -24), (11, -24), (11, 6), (6, 0), (1, 6)], color)
    }

    private static func turban(_ c: GraphicsContext) {
        func beard(_ side: CGFloat, _ top: CGFloat, _ bottom: CGFloat, _ peak: CGFloat) {
            var path = Path()
            path.move(to: CGPoint(x: -side, y: top))
            path.addQuadCurve(to: CGPoint(x: 0, y: bottom), control: CGPoint(x: -side, y: bottom))
            path.addQuadCurve(to: CGPoint(x: side, y: top), control: CGPoint(x: side, y: bottom))
            path.addQuadCurve(to: CGPoint(x: -side, y: top), control: CGPoint(x: 0, y: peak))
            c.fill(path, with: .color(B.white))
        }
        beard(12, 3, 23, 3)
        c.oval(0, 4, 10, 8, B.skin)
        beard(10, 9, 20, 4)
        c.dot(-4, 3, 1.4, B.ink)
        c.dot(4, 3, 1.4, B.ink)
        c.oval(0, -20, 7, 5, B.fez)
        c.oval(0, -10, 19, 11, B.white)
        for d in [CGFloat(0), 5.5] {
            var fold = Path()
            fold.move(to: CGPoint(x: -16 + d, y: -13 - d * 0.6))
            fold.addQuadCurve(to: CGPoint(x: 16 - d * 0.4, y: -6 - d * 1.6), control: CGPoint(x: 2, y: -9 - d * 1.3))
            c.stroke(fold, with: .color(B.faded), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
    }

    private static func shadowPlay(_ c: GraphicsContext) {
        c.box(-21, -17, 42, 30, 3, B.wood)
        c.box(-18, -14, 36, 24, 2, B.light)
        let left = c.placed(-6, 6)
        left.box(-4, -12, 8, 14, 2, B.ink)
        left.dot(0, -15, 4, B.ink)
        left.shape([(-5, -17), (5, -17), (0, -23)], B.ink)
        left.line([(3, -8), (9, -11)], B.ink, 2)
        let right = c.placed(8, 6)
        right.box(-4, -11, 8, 13, 2, B.plum)
        right.dot(0, -14, 4, B.plum)
        right.box(-5, -19, 10, 4, 2, B.plum)
        c.box(-23, 13, 46, 6, 2, B.trunk)
    }

    private static func fox(_ c: GraphicsContext) {
        for side in [CGFloat(-1), 1] { c.shape([(18 * side, -20), (14 * side, 4), (2 * side, -9)], B.orange) }
        c.shape([(-17, -6), (17, -6), (0, 19)], B.orange)
        for side in [CGFloat(-1), 1] {
            c.shape([(17 * side, -6), (3 * side, 3), (0, 19)], B.cream)
            c.dot(6 * side, 1, 2.2, B.ink)
        }
        c.dot(0, 17, 3, B.ink)
    }

    private static func gingerbread(_ c: GraphicsContext) {
        c.box(-17, -6, 34, 25, 3, B.trunk)
        c.shape([(-23, -4), (0, -24), (23, -4)], B.cream)
        c.shape([(-17, -6), (0, -20), (17, -6)], B.rose)
        c.box(-5, 4, 10, 15, 5, B.shut)
        for (x, y, color) in [(CGFloat(-12), CGFloat(3), B.gold), (12, 3, B.teal), (-12, 13, B.red), (12, 13, B.blue), (0, -10, B.white)] {
            c.dot(x, y, 2.7, color)
        }
    }

    private static func swan(_ c: GraphicsContext) {
        c.oval(2, 8, 18, 10, B.white)
        c.placed(7, 3, turn: -0.4).oval(0, 0, 12, 8, B.blueSoft)
        var neck = Path()
        neck.move(to: CGPoint(x: -12, y: 8))
        neck.addCurve(to: CGPoint(x: -9, y: -17), control1: CGPoint(x: -22, y: -6), control2: CGPoint(x: -4, y: -8))
        c.stroke(neck, with: .color(B.white), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        c.dot(-9, -17, 4.5, B.white)
        c.shape([(-12, -18), (-20, -15), (-12, -14)], B.orange)
        c.dot(-10, -18, 1.2, B.ink)
        c.line([(-18, 18), (18, 18)], B.blue, 3)
    }

    private static func globe(_ c: GraphicsContext) {
        c.dot(0, -2, 17, B.blue)
        var inside = c
        inside.clip(to: Path(ellipseIn: CGRect(x: -17, y: -19, width: 34, height: 34)))
        inside.placed(-8, -8, turn: 0.4).oval(0, 0, 9, 7, B.leaf)
        inside.placed(9, 3, turn: -0.3).oval(0, 0, 8, 10, B.leaf)
        c.curve(0, -2, 20.5, -0.9, 2.2, B.wood, 3)
        c.box(-10, 18, 20, 4, 2, B.wood)
    }

    private static func gift(_ c: GraphicsContext) {
        c.box(-17, -5, 34, 24, 3, B.purple)
        c.box(-20, -11, 40, 9, 3, B.violet)
        c.box(-3, -11, 6, 30, 0, B.gold)
        for side in [CGFloat(-1), 1] {
            c.placed(7 * side, -15, turn: -0.5 * Double(side))
                .stroke(Path(ellipseIn: CGRect(x: -6, y: -4, width: 12, height: 8)), with: .color(B.gold), lineWidth: 4)
        }
    }

    private static func family(_ c: GraphicsContext) {
        c.heart(0, -8, 15, B.red)
        for (x, color, r) in [(CGFloat(-13), B.purple, CGFloat(8)), (0, B.orange, 6), (13, B.teal, 8)] {
            c.dot(x, 7 - r * 0.4, r * 0.75, B.skin)
            var body = c
            body.clip(to: Path(CGRect(x: x - r, y: 10, width: r * 2, height: 10)))
            body.oval(x, 20, r, 10, color)
        }
    }

    private static func seasons(_ c: GraphicsContext) {
        for (i, color) in [B.leaf, B.gold, B.orange, B.blue].enumerated() {
            var slice = Path()
            slice.move(to: .zero)
            slice.addArc(center: .zero, radius: 20, startAngle: .radians(-.pi / 2), endAngle: .zero, clockwise: false)
            slice.closeSubpath()
            c.placed(0, 0, turn: Double(i) * .pi / 2).fill(slice, with: .color(color))
        }
        // Kar, çiçek, güneş, yaprak: mevsim yalnız renkle söylenmez.
        c.star(-9, -9, 6, B.white)
        for i in 0..<5 {
            let a = Double(i) * 2 * .pi / 5
            c.dot(9 + 3 * CGFloat(cos(a)), -9 + 3 * CGFloat(sin(a)), 2.2, B.pink)
        }
        c.dot(9, 9, 4, B.cream)
        c.placed(-9, 9, turn: 0.7).oval(0, 0, 5, 3, B.brick)
    }

    private static func tooth(_ c: GraphicsContext) {
        var path = Path()
        path.move(to: CGPoint(x: -14, y: -14))
        for (x, y, cx, cy) in [(CGFloat(14), CGFloat(-14), CGFloat(0), CGFloat(-20)), (10, 18, 18, 2), (3, 5, 5, 18), (-3, 5, 0, 1),
                               (-10, 18, -5, 18), (-14, -14, -18, 2)] {
            path.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: cx, y: cy))
        }
        c.fill(path, with: .color(B.white))
        c.star(11, -15, 8, B.gold)
    }
}
