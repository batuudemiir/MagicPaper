import SwiftUI

// Rozetlerin dünyası (karar: 25 Aralık 2026, Batuhan). Her rozet ailesi beş tepeden
// birinde bir yerdir: Masal kulesi, Okuma ağacı, Aile evi... Rozet kazandıkça yer büyür.
// Kaç rozet kaldığı hiçbir yerde yazmaz.

/// Rozetlerim'in tepeleri, gündüzden geceye.
enum BadgeHill: Int, CaseIterable, Identifiable {
    case reading, adventure, friends, wonder, night

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .reading: "Okuma tepesi"
        case .adventure: "Macera tepesi"
        case .friends: "Arkadaş tepesi"
        case .wonder: "Merak tepesi"
        case .night: "Gece tepesi"
        }
    }

    /// Soldan sağa üç yer.
    var places: [MPBadgeFamily] {
        switch self {
        case .reading: [.stories, .readingDays, .words]
        case .adventure: [.places, .adventure, .series]
        case .friends: [.friends, .pals, .family]
        case .wonder: [.learning, .stage, .discovery]
        case .night: [.bedtime, .secret, .special]
        }
    }

    var color: Color { MP.C.Badge.hills[rawValue] }
}

extension MPBadgeFamily {
    var tone: MP.C.Badge.Tone {
        switch self {
        case .stories: MP.C.Badge.tower
        case .readingDays: MP.C.Badge.tree
        case .words: MP.C.Badge.garden
        case .adventure: MP.C.Badge.camp
        case .places: MP.C.Badge.balloon
        case .series: MP.C.Badge.train
        case .pals: MP.C.Badge.pals
        case .friends: MP.C.Badge.hearts
        case .family: MP.C.Badge.house
        case .learning: MP.C.Badge.lighthouse
        case .stage: MP.C.Badge.stage
        case .discovery: MP.C.Badge.signpost
        case .bedtime: MP.C.Badge.moon
        case .secret: MP.C.Badge.secret
        case .special: MP.C.Badge.special
        }
    }

    /// Yerin sayfası gece göğünde mi.
    var isNightPlace: Bool {
        switch self {
        case .bedtime, .secret, .special: true
        default: false
        }
    }

    /// Madalyonun kesimi: kaç dilim ve ne kadar derin. Rozet renksiz de ayrılır.
    var cut: (bumps: Double, depth: Double) {
        switch self {
        case .stories, .readingDays, .places, .bedtime: (0, 0)
        case .words: (8, 0.09)
        case .adventure: (5, 0.05)
        case .series: (4, 0.05)
        case .pals: (5, 0.09)
        case .friends: (10, 0.05)
        case .family: (4, 0.08)
        case .learning: (12, 0.045)
        case .stage: (8, 0.055)
        case .discovery: (7, 0.05)
        case .secret: (7, 0.075)
        case .special: (12, 0.07)
        }
    }

    /// Masal sonunda yeni rozeti yerine koyan düğme.
    var putTitle: String {
        switch self {
        case .stories: "Kuleye koy"
        case .readingDays: "Ağaca as"
        case .words: "Bahçeye koy"
        case .adventure: "Kampa götür"
        case .places: "Balona tak"
        case .series: "Trene bindir"
        case .pals: "Patikaya koy"
        case .friends: "İpe as"
        case .family: "Eve götür"
        case .learning: "Fenere tak"
        case .stage: "Sahneye koy"
        case .discovery: "Tabelaya as"
        case .bedtime: "Aya as"
        case .secret: "Ağaca as"
        case .special: "Pastaya koy"
        }
    }

    /// Rozet yerine konunca.
    var grownTitle: String {
        switch self {
        case .stories: "Kulen uzadı!"
        case .readingDays: "Ağacın büyüdü!"
        case .words: "Bahçen kalabalıklaştı!"
        case .adventure: "Kampın büyüdü!"
        case .places: "Balonun renklendi!"
        case .series: "Trenin uzadı!"
        case .pals: "Patikaya biri geldi!"
        case .friends: "İpe bir kalp takıldı!"
        case .family: "Evde bir ışık yandı!"
        case .learning: "Fenerin parladı!"
        case .stage: "Perde açıldı!"
        case .discovery: "Tabelana bir ok geldi!"
        case .bedtime: "Aya bir yıldız asıldı!"
        case .secret: "Dalda bir ışık yandı!"
        case .special: "Pastada bir mum yandı!"
        }
    }

    /// Bu çocuğa gösterilen rozetler: özel gün rozeti kazanılınca görünür.
    func shown(earned: Set<String>) -> [MPBadge] {
        MPBadgeCatalog.badges(in: self).filter { !$0.isUnseenUntilEarned || earned.contains($0.id) }
    }

    /// Rozet başına yerin ne kadar büyüdüğü: kazanılan 1, kazanılmayan 0.
    func growth(earned: Set<String>) -> BadgeGrowth {
        BadgeGrowth(MPBadgeCatalog.badges(in: self).map { earned.contains($0.id) ? 1 : 0 })
    }
}

/// Bir yerin büyümesi: rozet sırasıyla 0...1 parçalar.
struct BadgeGrowth: Equatable {
    /// Rozetin kendi parçası (Patikadaşlar'da kim, Masal sahnesi'nde hangi oyun).
    let parts: [Double]
    /// Kaç rozetlik büyüdüğü; büyüme anında küsuratlı.
    let count: Double

    init(_ parts: [Double]) {
        self.parts = parts
        count = parts.reduce(0, +)
    }

    /// Bir yerin ilk `count` parçası; madalyonların içindeki küçük resimler.
    init(first count: Double, of total: Int) {
        self.init((0..<total).map { min(1, max(0, count - Double($0))) })
    }

    /// Kazanılma sırasına bakmayan resimde `i`'nci parça: çıkarken jöle gibi oturur.
    func piece(_ i: Int) -> CGFloat { Self.pop(count - Double(i)) }

    /// `i`'nci rozetin kendi parçası.
    func own(_ i: Int) -> CGFloat { parts.indices.contains(i) ? Self.pop(parts[i]) : 0 }

    static func pop(_ u: Double) -> CGFloat {
        if u <= 0 { return 0 }
        if u >= 1 { return 1 }
        return CGFloat(EndingMotion.spring(u * 0.9, response: 0.4, damping: 0.4))
    }
}
