import Foundation

// Okuma sayfasının patikası (karar: 25 Aralık 2026, Batuhan; docs/superpowers/specs/
// 2026-12-25-okuma-sayfasi-design.md). Yalnızca saf hesap: ölçüler, bayrak kuralı ve
// arkadaşın yolu. Çizim `ReaderHill`'de.

extension MP.M {
    /// Patika ve sayfa anları (sn).
    enum ReaderBeat {
        static let step: Double = 0.3
        static let nightStep: Double = 0.55
        static let walkDelay: Double = 0.08
        static let leapDelay: Double = 0.16
        static let leap: Double = 0.52
        static let climbDelay: Double = 0.12
        static let climb: Double = 0.6
        static let nightFade: Double = 0.8
        /// Konduktan sonraki salınımın sönmesi.
        static let settle: Double = 0.45
        /// Sayfa indikten sonra resmin kalkışına kadar.
        static let artDelay: Double = 0.1
        static let nightArtDelay: Double = 0.15
        /// Sayfa durulduktan sonra soru balonunun belirişine kadar.
        static let balloon: Double = 1
        /// Dinlerken okuma bitince sayfanın çevrilişine kadar.
        static let autoTurn: Double = 1.1
        static let nightAutoTurn: Double = 1.6
        /// Cümleye basılı tutma.
        static let hold: Double = 0.38
        /// Yeni kâğıdın dokunulan yerden yayılışı.
        static let spread: Double = 0.6
    }
}

/// Tepenin, taşların ve düğmelerin yeri. Koordinatlar okuyucunun güvenli alanında,
/// sol üst (0, 0); tepe güvenli alanın altına doğru sürer.
struct ReaderPath: Equatable {
    let size: CGSize
    let count: Int
    /// Yatay telefon: tepe ve arkadaş alçalır.
    var compact = false

    /// Tepenin güvenli alanın altından yüksekliği.
    static func groundHeight(compact: Bool) -> CGFloat { compact ? 44 : 56 }
    static func friendHeight(compact: Bool) -> CGFloat { compact ? 34 : 52 }

    /// Metnin altında kalan pay: tepe, üstünde duran arkadaş ve küçük bir nefes.
    static func clearance(compact: Bool) -> CGFloat {
        groundHeight(compact: compact) - stoneDrop + friendHeight(compact: compact) + 6
    }

    private static let stoneDrop: CGFloat = 10
    private static let buttonRoom: CGFloat = 92
    private static let longestPath: CGFloat = 560

    var friendHeight: CGFloat { Self.friendHeight(compact: compact) }
    var crest: CGFloat { size.height - Self.groundHeight(compact: compact) }

    /// Tepe `HillGeometry` ile aynı yay; geniş ekranda düzleşir ki kenarı düğmeleri açıkta bırakmasın.
    var radius: CGFloat {
        let width = max(size.width, 1)
        return max(width * 1.844, width * width / (8 * 28))
    }

    func rimY(_ x: CGFloat) -> CGFloat {
        let dx = min(abs(x - size.width / 2), radius)
        return crest + radius - (radius * radius - dx * dx).squareRoot()
    }

    private var lead: CGFloat { max(Self.buttonRoom, (size.width - Self.longestPath) / 2) }

    /// Komşu iki taşın arası; tek sayfalık masalda sıfır.
    var spacing: CGFloat { count > 1 ? max(0, size.width - 2 * lead) / CGFloat(count - 1) : 0 }

    func x(_ page: Int) -> CGFloat {
        guard count > 1 else { return size.width / 2 }
        return lead + spacing * CGFloat(min(max(page, 0), count - 1))
    }

    /// Taşın ortası; arkadaşın ayağı buraya basar.
    func ground(_ x: CGFloat) -> CGPoint { CGPoint(x: x, y: rimY(x) + Self.stoneDrop) }
    func stone(_ page: Int) -> CGPoint { ground(x(page)) }

    /// Uzun eski masalda taşlar küçülür, birbirine değmez.
    var stoneRadius: CGFloat { count > 1 ? min(7.5, max(1.5, spacing * 0.36)) : 7.5 }

    /// `x`'e en yakın taş.
    func page(at x: CGFloat) -> Int {
        guard count > 1, spacing > 0 else { return 0 }
        return min(max(Int(((x - lead) / spacing).rounded()), 0), count - 1)
    }

    /// Sürüklenen arkadaş patikanın dışına çıkmaz.
    func onPath(_ x: CGFloat) -> CGFloat { min(max(x, self.x(0)), self.x(count - 1)) }

    var nextButton: CGPoint { CGPoint(x: size.width - 40, y: size.height - 36) }
    var listenButton: CGPoint { CGPoint(x: 40, y: size.height - 36) }

    /// Soru balonunun ortası: arkadaşın yanında, ekranın içinde.
    func balloon(_ page: Int) -> CGPoint {
        let foot = stone(page), side: CGFloat = 42
        let x = foot.x + side + 24 <= size.width - 8 ? foot.x + side : foot.x - side
        return CGPoint(x: x, y: foot.y - friendHeight)
    }

    // MARK: - Uzak ağaçlar ve ay

    /// Ağaçların ölçeği: metnin altındaki boşlukla büyür (`open`, pt).
    static func treeScale(open: CGFloat, compact: Bool = false) -> CGFloat {
        let grown = 0.42 + 0.55 * min(max(open / 125, 0), 1)
        return compact ? grown * 0.45 : grown
    }

    /// En uzun ağacın tepeden yüksekliği; metnin altındaki boşluğu aşmaz.
    static func tallestTree(open: CGFloat, compact: Bool = false) -> CGFloat {
        treeScale(open: open, compact: compact) * 90
    }

    /// Ayın merkezi: ilk sayfada tepenin ardında, son sayfada tepenin üstünde. Solda
    /// doğar: arkadaş sağa yürüdükçe açılan yere yükselir, onun arkasında kalmaz.
    func moon(_ progress: Double) -> CGPoint {
        let rise: CGFloat = compact ? 34 : 78
        let x = size.width * 0.24
        return CGPoint(x: x, y: rimY(x) + 26 - rise * CGFloat(min(max(progress, 0), 1)))
    }

    /// Masalın neresindeyiz, 0...1. Uyku masalında kâğıt ve ay bununla ilerler.
    static func progress(page: Int, count: Int) -> Double {
        ReaderPageLayout.seekFraction(page: page, count: count)
    }

    /// Alttan gelen panel metni örterse sayfanın kalkacağı pay. Metnin başı
    /// Kapat düğmesinin altına girmez.
    static func lift(textTop: CGFloat, textBottom: CGFloat, panelTop: CGFloat, topLimit: CGFloat) -> CGFloat {
        min(max(0, textBottom + 12 - panelTop), max(0, textTop - topLimit))
    }
}

/// Patikadan uzağa gidince eski taşa dikilen bayrak.
struct ReaderReturnFlag: Equatable {
    private(set) var page: Int?
    private var readOn = 0

    init() {}

    /// Patikadan başka sayfaya gidildi. Bayrak ilk ayrılınan yerde kalır.
    mutating func leave(_ from: Int, to: Int) {
        guard from != to else { return }
        if page == nil { page = from }
        readOn = 0
        if page == to { page = nil }
    }

    /// Sayfa sırayla çevrildi: bayrağa varınca ya da iki sayfa okununca kalkar.
    mutating func turned(to: Int) {
        guard let page else { return }
        readOn += 1
        if to == page || readOn >= 2 { self.page = nil }
    }
}

/// Nokta resmin sayfadaki yeri: alt ortası ve boyu, ekran koordinatında.
struct ReaderArtSpot: Equatable {
    var base: CGPoint
    var height: CGFloat
}

/// Arkadaşın iki sayfa arasındaki yolu.
enum ReaderWalk: Equatable {
    /// Bulunduğu yerde: taşta ya da resmin içinde.
    case rest(page: Int, inArt: Bool)
    /// Seke seke taştan taşa.
    case walk(fromX: CGFloat, page: Int, hops: Int)
    /// Taştan resmin içine.
    case leapIn(fromX: CGFloat, page: Int)
    /// Resimden taşa.
    case climbOut(artPage: Int, page: Int)

    /// - Parameter fromX: arkadaş sürüklenip bırakıldıysa bırakıldığı yer.
    static func between(_ from: Int, _ to: Int, path: ReaderPath, inArt: Set<Int>, fromX: CGFloat? = nil) -> ReaderWalk {
        let start = fromX ?? path.x(from)
        // Sürüklenen arkadaş taşa inmiştir; resimden çıkmaz.
        let leavesArt = inArt.contains(from) && fromX == nil
        if inArt.contains(to) { return leavesArt ? .rest(page: to, inArt: true) : .leapIn(fromX: start, page: to) }
        if leavesArt { return .climbOut(artPage: from, page: to) }
        guard from != to || fromX != nil else { return .rest(page: to, inArt: false) }
        return .walk(fromX: start, page: to, hops: fromX == nil ? min(4, max(1, abs(to - from))) : 1)
    }

    /// Resme bakan sayfa; yeri `ReaderPageRoom`'dan okunur.
    var artPage: Int? {
        switch self {
        case .leapIn(_, let page): page
        case .climbOut(let page, _): page
        case .rest, .walk: nil
        }
    }

    func duration(night: Bool) -> Double {
        typealias B = MP.M.ReaderBeat
        switch self {
        case .rest: return 0
        case .walk(_, _, let hops):
            return B.walkDelay + (night ? B.nightStep : B.step) * Double(hops) + 0.12 + B.settle
        case .leapIn: return night ? B.nightFade : B.leapDelay + B.leap
        case .climbOut: return night ? B.climbDelay + B.nightFade : B.climbDelay + B.climb + B.settle
        }
    }

    /// `t`: yolun başından saniye. `nil`: arkadaş patikada çizilmez.
    func pose(_ t: Double, path: ReaderPath, art: ReaderArtSpot?, night: Bool) -> ReaderFriendPose? {
        typealias B = MP.M.ReaderBeat
        let height = path.friendHeight
        switch self {
        case .rest(let page, let inArt):
            return inArt ? nil : ReaderFriendPose(foot: path.stone(page), height: height)

        case .walk(let fromX, let page, let hops):
            let length = (night ? B.nightStep : B.step) * Double(hops) + 0.12
            let u = MPCurve.part(t, from: B.walkDelay, to: B.walkDelay + length)
            let e = MPCurve.easeInOut(u)
            let x = fromX + (path.x(page) - fromX) * CGFloat(e)
            var pose = ReaderFriendPose(foot: path.ground(x), height: height)
            let beat = abs(sin(e * Double(hops) * .pi))
            if u > 0, u < 1 {
                pose.foot.y -= (night ? 5 : 15) * CGFloat(beat)
                pose.stretch = 0.08 * beat - 0.03
                pose.lean = 0.07 * sin(e * Double(hops) * 2 * .pi) * (path.x(page) < fromX ? -1 : 1)
            } else if u >= 1, !night {
                pose.stretch = Self.landing(t - B.walkDelay - length)
            }
            return pose

        case .leapIn(let fromX, _):
            var pose = ReaderFriendPose(foot: path.ground(fromX), height: height)
            guard !night, let art else {
                pose.opacity = 1 - MPCurve.part(t, from: 0, to: B.nightFade)
                return pose.opacity > 0 ? pose : nil
            }
            guard t >= B.leapDelay else {
                pose.stretch = -0.16 * MPCurve.part(t, from: 0, to: B.leapDelay)
                return pose
            }
            let u = MPCurve.part(t, from: B.leapDelay, to: B.leapDelay + B.leap)
            guard u < 1 else { return nil }
            let from = pose.foot, arc = CGFloat(4 * u * (1 - u))
            pose.foot = CGPoint(x: from.x + (art.base.x - from.x) * CGFloat(u),
                                y: from.y + (art.base.y - from.y) * CGFloat(u) - 97 * arc)
            pose.height = height + (art.height * 0.7 - height) * CGFloat(MPCurve.easeInOut(u))
            // Çömelmeden uzamaya bir solukta geçer.
            let push = MPCurve.part(u, from: 0, to: 0.15)
            pose.stretch = -0.16 * (1 - push) + 0.08 * abs(1 - 2 * u) * push
            pose.lean = -0.25 * Double(arc)
            pose.opacity = 1 - MPCurve.part(u, from: 0.86, to: 1)
            return pose

        case .climbOut(_, let page):
            var pose = ReaderFriendPose(foot: path.stone(page), height: height)
            guard !night, let art else {
                pose.opacity = MPCurve.part(t, from: B.climbDelay, to: B.climbDelay + B.nightFade)
                return pose
            }
            guard t >= B.climbDelay else { return nil }
            let u = MPCurve.part(t, from: B.climbDelay, to: B.climbDelay + B.climb)
            guard u < 1 else {
                pose.stretch = Self.landing(t - B.climbDelay - B.climb)
                return pose
            }
            let to = pose.foot, arc = CGFloat(4 * u * (1 - u))
            pose.foot = CGPoint(x: art.base.x + (to.x - art.base.x) * CGFloat(u),
                                y: art.base.y + (to.y - art.base.y) * CGFloat(u * u) - 64 * arc)
            pose.height = art.height * 0.6 + (height - art.height * 0.6) * CGFloat(MPCurve.easeOut(u))
            pose.stretch = 0.06
            pose.lean = 0.3 * Double(arc)
            pose.opacity = MPCurve.part(u, from: 0, to: 0.14)
            return pose
        }
    }

    /// Konunca bir kez basılıp açılma; `q` konuştan beri saniye.
    private static func landing(_ q: Double) -> Double {
        guard q > 0, q < MP.M.ReaderBeat.settle - 0.01 else { return 0 }
        return -0.12 * exp(-q * 10) * sin(q * 22)
    }
}

/// Arkadaşın bir andaki duruşu. `stretch` artı uzar, eksi basılır.
struct ReaderFriendPose: Equatable {
    var foot: CGPoint
    var height: CGFloat
    var stretch = 0.0
    var lean = 0.0
    var opacity = 1.0
}
