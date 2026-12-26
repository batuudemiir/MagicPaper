import CoreGraphics
import Foundation

/// Masal sonunun hareketleri (karar: 23 Aralık 2026, Batuhan; `docs/HAREKET_SETI.md`).
/// Zamandan değere saf fonksiyonlar: çizimden bağımsız, `EndingMotionTests`'te sınanır.
///
/// Ölçü birimi prototipinki: ekran 282 birim geniş. `x` ekranın ortasından sağa,
/// `y` tepenin en üst noktasından aşağı artar; yukarısı eksidir. Hareketi Azalt'ta
/// ekran her sahnenin son karesini gösterir.

// MARK: - Süreler

extension MP.M {
    /// Son sayfa kitaba çekilir, kitap kapanır, masalın kahramanı üstüne konar (sn).
    enum EndingCloseBeat {
        /// Son sayfa bir an olduğu gibi durur.
        static let hold: Double = 0.25
        static let pull: Double = 0.95
        static let swallow: Double = 0.82
        static let hero: Double = 0.88
        static let shut: Double = 1.95
        static let title: Double = 2.2
        static let detail: Double = 2.75
        static let total: Double = 4.4
    }

    /// Kazanılanlar kitaptan karolara uçar (sn).
    enum EndingEarnedBeat {
        static let tiles: Double = 0.5
        static let bravo: Double = 0.65
        static let first: Double = 1.05
        static let gap: Double = 0.5
        static let flight: Double = 0.45
        /// Son kazanılan konduktan sonra.
        static let question: Double = 0.55
        static let fact: Double = 0.9
        static let button: Double = 1.1
        static let rest: Double = 0.8
    }

    /// Sarı yıldız rozetin kenarını diker; kumaş, ardından resim çıkar (sn).
    enum EndingBadgeBeat {
        static let sew: Double = 0.35
        /// Dikiş kapanır, kumaş patlar.
        static let hit: Double = 1.3
        static let picture: Double = 1.46
        static let title: Double = 1.5
        static let button: Double = 2.2
        static let total: Double = 3
    }

    /// Rozet yerine uçar, yer büyür (sn).
    enum EndingPlacingBeat {
        static let hit: Double = 0.74
        static let title: Double = 0.84
        static let button: Double = 1.35
        static let total: Double = 2.1
    }

    /// Beş bölüm tek cilt olur (sn).
    enum EndingSeriesBeat {
        static let first: Double = 0.86
        static let gap: Double = 0.25
        static let merge: Double = 2.2
        static let hit: Double = 2.95
        static let title: Double = 3.2
        static let button: Double = 3.9
        static let total: Double = 4.7
    }

    /// Son beş kitap geçer, sayı elliye yuvarlanır (sn).
    enum EndingFiftyBeat {
        static let roll: Double = 0.7
        static let hit: Double = 2.45
        static let title: Double = 2.75
        static let button: Double = 3.5
        static let total: Double = 4.4
    }

    /// Yıldızlar birleşir, kahraman yakalar (sn).
    enum EndingStarBeat {
        static let first: Double = 0.7
        static let gap: Double = 0.12
        static let merge: Double = 1.75
        static let big: Double = 2.08
        static let hit: Double = 2.72
        static let title: Double = 3
        static let button: Double = 3.6
        static let total: Double = 4.3
    }

    /// Kahraman kitaba atlar, kitap Kitaplık'a uçar, dünya oraya kapanır (sn).
    enum EndingHomeBeat {
        /// Sahne başlamadan yazıların çekilmesi.
        static let clear: Double = 0.2
        static let jump: Double = 0.05
        static let inside: Double = 0.45
        /// Okuyucu bu anda yerini uygulamanın üstündeki aynı sahneye bırakır.
        static let fly: Double = 0.5
        static let land: Double = 0.8
        static let total: Double = 1.6
    }

    /// Uyku öncesi: her şey yavaş ve sessiz (sn).
    enum EndingNightBeat {
        static let hold: Double = 0.4
        static let pull: Double = 1.35
        static let hero: Double = 1.15
        static let blanket: Double = 1.75
        static let title: Double = 2.6
        static let detail: Double = 2.9
        static let extras: Double = 3.2
        static let button: Double = 3.6
        static let total: Double = 4.4
    }

    /// Masal oyunları (sn).
    enum StoryGameBeat {
        /// Oyun tepeyle dönüp yerine oturur, altındaki son kaldırılır.
        static let cover: Double = 1.6
        /// İşaret tamamlanınca okun gösterdiği yere dönmeden önce.
        static let look: Double = 1.4
        /// Tepe döndükten sonra bitiş.
        static let arrive: Double = 1.6
        /// Son damladan ya da perdeden sonra bitiş.
        static let end: Double = 1.2
        static let fall: Double = 0.42
        static let curtain: Double = 0.9
        /// Bitişten sonra ana sayfa düğmesi.
        static let home: Double = 0.7
        /// Fener söndükten sonra ekranın kararması.
        static let lamp: Double = 1.2
    }

    /// Okuma vakti doldu: ayraç araya girer, kitap sakince kapanır (sn).
    enum EndingTimeUpBeat {
        static let pull: Double = 0.4
        static let pullFor: Double = 1.05
        static let hero: Double = 1.32
        static let ribbon: Double = 1.4
        static let close: Double = 1.9
        static let title: Double = 2.3
        static let detail: Double = 2.5
        static let button: Double = 2.9
        static let total: Double = 3.6
    }
}

// MARK: - Yer ve duruş

/// Tepedeki bir nokta, prototip biriminde.
struct EndingSpot: Equatable {
    var x = 0.0
    var y = 0.0
}

/// Bir şeyin bir andaki duruşu. `spot` alt kenarının ortası, yani ayağıdır.
struct EndingPose: Equatable {
    var spot = EndingSpot()
    /// Kendi boyuna oran.
    var size = 1.0
    /// 1 olağan; büyüğü uzar, küçüğü basılır.
    var stretch = 1.0
    var spin = 0.0
    var shown = true
    /// Kitabın içinden çıkıyor: ağzın altı görünmez.
    var inBook = false

    /// Basılınca enlenir.
    var wide: Double { 1 + (1 - stretch) * 0.75 }
}

enum EndingMotion {
    /// Tepenin yarıçapı, birim.
    static let hill = 520.0
    /// Kitabın ağzı: açık sayfaların arası.
    static let mouth = -19.0
    /// Kapalı kitabın genişliği ve üstünde durulan yükseklik.
    static let bookWidth = 110.0
    static let onBook = EndingSpot(x: 0, y: -bookWidth * 1.32 + 4)

    /// `a`'dan başlayıp `d` süren yol, 0...1.
    static func seg(_ t: Double, _ a: Double, _ d: Double) -> Double { min(max((t - a) / d, 0), 1) }
    static func mix(_ a: Double, _ b: Double, _ u: Double) -> Double { a + (b - a) * u }
    static func arc(_ u: Double) -> Double { 4 * u * (1 - u) }

    static func spring(_ t: Double, response: Double, damping: Double) -> Double {
        guard t > 0 else { return 0 }
        let w = 2 * Double.pi / response, d = w * (1 - damping * damping).squareRoot()
        return 1 - exp(-damping * w * t) * (cos(d * t) + damping * w / d * sin(d * t))
    }

    static func wobble(_ t: Double, _ amount: Double, speed: Double, decay: Double) -> Double {
        t > 0 ? amount * exp(-decay * t) * sin(speed * t) : 0
    }

    /// Konunca basılıp toparlanma: 1 çevresinde.
    static func settle(_ t: Double, _ amount: Double = 0.24) -> Double {
        t > 0 ? 1 - amount * exp(-t * 8) * sin(t * 22) : 1
    }

    /// Havadayken boy: kalkarken ve inerken uzar.
    private static func airborne(_ u: Double) -> Double { 1 + 0.12 * abs(1 - 2 * u) }

    /// Tepenin bir soruluk dönüşü, 0...1 (hafif taşar): `MP.M.Hill.roll`.
    static func roll(_ t: Double) -> Double { spring(t - 0.06, response: 0.78, damping: 0.72) }

    /// `x`'te tepenin yüzeyi.
    static func rim(_ x: Double) -> Double {
        hill - (hill * hill - min(x * x, hill * hill)).squareRoot()
    }

    /// Bir yerden ötekine tek sıçrayış.
    static func leap(_ t: Double, at a: Double, land d: Double, from: EndingSpot, to: EndingSpot, height: Double) -> EndingPose {
        let u = seg(t, a, d - a)
        var p = EndingPose()
        if t < a {
            p.spot = from
            p.stretch = 1 - 0.16 * seg(t, a - 0.14, 0.14)
        } else if u < 1 {
            p.spot = EndingSpot(x: mix(from.x, to.x, u), y: mix(from.y, to.y, u * u) - height * arc(u))
            p.stretch = airborne(u)
        } else {
            p.spot = to
            p.stretch = settle(t - d)
        }
        return p
    }
}

// MARK: - Kitap kapanır

/// Ortadaki kitap: önce açık, vuruşta kapalı.
struct EndingBookPose: Equatable {
    var isShut = false
    var scaleX = 1.0
    var scaleY = 1.0
    /// Açık sayfaların kenarlarının kalkması, 0...1.
    var lift = 0.0
}

extension EndingMotion {
    private typealias Close = MP.M.EndingCloseBeat

    static func closingBook(_ q: Double) -> EndingBookPose {
        let hit = Close.shut
        guard q < hit else {
            let z = q - hit, grown = spring(z + 0.05, response: 0.4, damping: 0.4)
            let wave = wobble(z, 0.16, speed: 21, decay: 8) + wobble(z - 0.62, 0.09, speed: 22, decay: 8)
            return EndingBookPose(isShut: true,
                                  scaleX: (1 + wave) * mix(1.7, 1, min(1.08, grown)),
                                  scaleY: (1 - wave) * mix(0.55, 1, min(1.06, grown)))
        }
        // Kitap yutar, şişer; sonra sayfalar kalkar ve kapanır.
        let gulp = wobble(q - Close.swallow, 0.13, speed: 19, decay: 7)
        let folding = seg(q, hit - 0.09, 0.09)
        let raised = MPCurve.easeInOut(seg(q, hit - 0.24, 0.2))
        return EndingBookPose(isShut: false, scaleX: (1 - 0.42 * folding) * (1 + gulp * 0.7), scaleY: 1,
                              lift: max(0, raised * 0.62 * (1 + folding)))
    }

    /// Masalın kahramanı kitaptan çıkar; kitap kapanınca havalanır, üstüne konar.
    static func closingHero(_ q: Double) -> EndingPose {
        var p = EndingPose()
        let e = q - Close.hero
        guard e > 0 else { p.shown = false; return p }
        let u = min(1, e / 0.62), z = q - Close.shut
        p.size = mix(0.45, 1, MPCurve.easeOut(min(1, u / 0.6)))
        p.inBook = u < 0.45
        if z < 0 {
            let hop = u < 1 ? 96 * arc(u) * (1 - u * 0.2) : 0
            p.spot.y = -14 - hop + (1 - MPCurve.easeOut(min(1, u / 0.35))) * 60
            p.stretch = u < 1 ? 1 + 0.14 * abs(1 - 2 * u) : settle(e - 0.62, 0.22)
            p.stretch *= 1 - 0.1 * MPCurve.easeInOut(seg(q, Close.shut - 0.24, 0.2))
        } else {
            let c = min(1, z / 0.62)
            p.spot.y = c < 1 ? mix(-14, onBook.y, c) - 150 * arc(c) : onBook.y
            p.spin = c < 1 ? MPCurve.easeInOut(c) * 2 * .pi : 0
            p.stretch = c < 1 ? 1 + 0.13 * abs(1 - 2 * c) : settle(z - 0.62, 0.26)
        }
        return p
    }
}

// MARK: - Rozet

/// Dikilen rozetin bir anı.
struct EndingSewing: Equatable {
    /// İpin kenarda aldığı yol, 0...1.
    var thread = 0.0
    /// Kumaş ve resim, jöle gibi çıkarken 1'i aşabilir.
    var fabric = 0.0
    var picture = 0.0
    var shine = -1.0
}

extension EndingMotion {
    /// Kahraman tepede durur, rozet başının üstünde dikilir. Madalyonun yarıçapı 50 birim.
    static let underBadge = EndingSpot(x: 0, y: 4)
    static let badgeSky = -256.0
    static let badgeScale = 1.36

    static func sewing(_ t: Double) -> EndingSewing {
        typealias Beat = MP.M.EndingBadgeBeat
        return EndingSewing(thread: MPCurve.easeInOut(seg(t, Beat.sew, Beat.hit - Beat.sew)),
                            fabric: MPCurve.jelly(t - Beat.hit),
                            picture: MPCurve.jelly(t - Beat.picture),
                            shine: (t - 2) / 0.6)
    }

    static func badgeHero(_ t: Double) -> EndingPose {
        typealias Beat = MP.M.EndingBadgeBeat
        var p = leap(t, at: 0.14, land: 0.62, from: onBook, to: underBadge, height: 60)
        // Resim çıkınca iki kez sevinçle zıplar.
        for (at, height, air) in [(Beat.picture, 34.0, 0.44), (Beat.picture + 0.56, 16, 0.32)] where t > at {
            let u = seg(t, at, air)
            p.spot.y = underBadge.y - (u < 1 ? height * arc(u) : 0)
            p.stretch = u < 1 ? airborne(u) : settle(t - at - air, 0.18)
        }
        return p
    }
}

// MARK: - Rozet yerine konur

extension EndingMotion {
    private typealias Placing = MP.M.EndingPlacingBeat
    static let besidePlace = EndingSpot(x: -88, y: rim(-88) + 3)
    static let placingSize = 0.72

    static func placingHero(_ t: Double) -> EndingPose {
        var p = leap(t, at: 0.14, land: 0.6, from: underBadge, to: besidePlace, height: 40)
        p.size = mix(1, placingSize, MPCurve.easeInOut(seg(t, 0.14, 0.46)))
        let up = seg(t, Placing.hit + 0.06, 0.46)
        if up > 0 {
            p.spot.y = besidePlace.y - (up < 1 ? 34 * arc(up) : 0)
            p.stretch = up < 1 ? airborne(up) : settle(t - Placing.hit - 0.52, 0.18)
        }
        return p
    }

    /// Uçan madalyonun merkezi; `target` yerin tepesi (birim, tepeden yukarı eksi).
    static func flyingBadge(_ t: Double, target: Double) -> EndingPose {
        let u = MPCurve.easeInOut(seg(t, 0.12, Placing.hit - 0.12))
        return EndingPose(spot: EndingSpot(x: 0, y: mix(badgeSky, target, u) - 70 * arc(u)),
                          size: mix(badgeScale, 0.24, u), spin: u * 2 * .pi, shown: t < Placing.hit)
    }

    /// Yeni parçanın çıkışı, 0...1, ve yerin basılıp toparlanması.
    static func growing(_ t: Double) -> (part: Double, squash: Double) {
        (seg(t, Placing.hit, 0.5), wobble(t - Placing.hit, 0.13, speed: 18, decay: 5))
    }
}

// MARK: - Seri

extension EndingMotion {
    private typealias Series = MP.M.EndingSeriesBeat
    static let volumeWidth = 104.0
    static let onVolume = EndingSpot(x: 0, y: -134)

    static func episodeX(_ i: Int, of count: Int) -> Double {
        (Double(i) - Double(count - 1) / 2) * min(49, 245 / Double(max(count, 1)))
    }

    /// Bölümün kitabı: önce tepede, basılınca havada halkaya, sonra ortaya.
    /// `size` 42 birimlik kitaba oran.
    static func episode(_ i: Int, of count: Int, at t: Double) -> EndingPose {
        var p = EndingPose()
        let x = episodeX(i, of: count)
        let q = t - (Series.first + Double(i) * Series.gap)
        p.spot = EndingSpot(x: x, y: rim(x) + 3)
        p.shown = t < Series.hit - 0.25
        guard q > 0 else { return p }
        let gather = MPCurve.easeIn(seg(t, Series.merge, 0.5))
        let u = MPCurve.easeInOut(min(1, q / 0.5))
        let slot = Double(i) - Double(count - 1) / 2
        let a = -Double.pi / 2 + slot * 2 * .pi / Double(max(count, 1)) + (t - 1) * 1.6 + 2.5 * gather
        let ring = 78 * (1 - gather)
        p.spot.x = mix(x, ring * cos(a), u)
        p.spot.y = mix(rim(x) + 3, -220 + ring * 0.8 * sin(a) + 28, u)
        p.size = 1 - 0.25 * gather
        p.spin = u * 0.25 * sin(a)
        p.stretch = q < 0.08 ? 1 - 0.2 * q / 0.08 : 1
        return p
    }

    /// Beşinin birleştiği kalın cilt.
    static func volume(_ t: Double) -> EndingPose {
        var p = EndingPose()
        p.shown = t > 2.6
        p.size = max(0.01, spring(t - 2.6, response: 0.35, damping: 0.6))
        let z = t - Series.hit
        p.spot.y = z < 0 ? mix(-191, 0, MPCurve.easeIn(seg(t, 2.72, Series.hit - 2.72))) : 0
        p.stretch = 1 - wobble(z, 0.18, speed: 21, decay: 8) - wobble(z - 0.36, 0.08, speed: 22, decay: 8)
        return p
    }

    /// Kahraman bölümden bölüme seker, kenarda bekler, cildin üstüne atlar.
    static func seriesHero(_ t: Double, of count: Int) -> EndingPose {
        let side = EndingSpot(x: 111, y: rim(111) + 4)
        var stops: [(at: Double, spot: EndingSpot)] = [(0.12, onBook)]
        for i in 0..<count {
            let x = episodeX(i, of: count)
            stops.append((Series.first + Double(i) * Series.gap, EndingSpot(x: x, y: rim(x) - 50)))
        }
        let off = Series.first + Double(count) * Series.gap + 0.05
        stops.append((off, side))
        stops.append((max(off + 0.1, 2.5), side))
        stops.append((Series.hit + 0.36, onVolume))

        var p = EndingPose()
        p.size = mix(1, 0.8, seg(t, 0.1, 0.5))
        guard t >= stops[0].at else { p.spot = onBook; return p }
        guard let next = stops.firstIndex(where: { $0.at > t }) else {
            p.spot = onVolume
            p.stretch = settle(t - stops[stops.count - 1].at, 0.25)
            return p
        }
        let a = stops[next - 1], b = stops[next], u = (t - a.at) / (b.at - a.at)
        let last = next == stops.count - 1, waits = a.spot == b.spot
        let height = next == 1 ? 66.0 : last ? 150 : waits ? 0 : 40
        p.spot.x = mix(a.spot.x, b.spot.x, u)
        p.spot.y = mix(a.spot.y, b.spot.y, last ? u * u : u) - height * arc(u)
        p.stretch = waits
            ? settle(t - a.at, 0.2) - 0.16 * seg(t, b.at - 0.13, 0.13)
            : 1 + 0.13 * abs(1 - 2 * u) - 0.2 * max(0, 1 - u / 0.16)
        return p
    }
}

// MARK: - Ellinci masal

extension EndingMotion {
    private typealias Fifty = MP.M.EndingFiftyBeat
    static let fiftyStep = 0.19
    static let onFifty = EndingSpot(x: 0, y: -88 * 1.32 + 4)

    /// Altından geçen kitap sayısı, 0...5; başta ve sonda yavaş.
    static func passed(_ t: Double) -> Double {
        let u = seg(t, Fifty.roll, Fifty.hit - Fifty.roll)
        if u < 0.25 { return 5 * u * u * 8 / 3 }
        if u < 0.75 { return 5 * (1.0 / 6 + (u - 0.25) * 4 / 3) }
        return 5 * (1 - (1 - u) * (1 - u) * 8 / 3)
    }

    /// 45'ten 50'ye sayaç: gösterilen sayı ve sıradakine kayış.
    static func counter(_ t: Double) -> (number: Int, slide: Double) {
        let p = passed(t)
        guard p < 5 else { return (50, 0) }
        return (45 + Int(p), MPCurve.easeInOut(seg(p.truncatingRemainder(dividingBy: 1), 0.55, 0.45)))
    }

    /// Sayının boyu: gelir, vuruşta sıçrar.
    static func counterScale(_ t: Double) -> Double {
        let z = t - Fifty.hit
        return spring(t - 0.45, response: 0.5, damping: 0.64) * (z > 0 ? 1.12 + wobble(z, 0.22, speed: 20, decay: 6) : 1)
    }

    /// `i` 1...5; ellinci kitap durunca büyür (42'den 88 birime).
    static func fiftyBookWidth(_ i: Int, at t: Double) -> Double {
        i == 5 ? mix(42, 88, spring(t - Fifty.hit, response: 0.4, damping: 0.4)) : 42
    }

    static func fiftyHero(_ t: Double) -> EndingPose {
        var p = EndingPose()
        p.size = mix(1, 0.72, seg(t, 0.1, 0.5))
        let z = t - Fifty.hit, way = passed(t)
        if t < Fifty.roll {
            let u = seg(t, 0.1, Fifty.roll - 0.1)
            p.spot.y = mix(onBook.y, 4, u * u) - 50 * arc(u)
        } else if z < 0 {
            // Her kitabın üstünden bir kez atlar.
            let u = (way + 0.5).truncatingRemainder(dividingBy: 1)
            p.spot.y = 4 - (way < 0.5 ? 0 : 86 * arc(u))
            p.stretch = way < 0.5 ? 1 : airborne(u)
        } else {
            let u = min(1, z / 0.4)
            p.spot.y = u < 1 ? mix(-82, onFifty.y, u) - 46 * arc(u) : onFifty.y
            p.stretch = u < 1 ? 1.05 : settle(z - 0.4, 0.25)
        }
        return p
    }
}

// MARK: - Yıldız katı

extension EndingMotion {
    private typealias Star = MP.M.EndingStarBeat
    private static let starSky = -228.0

    /// Beş yıldızın yeri; sırası bağlanınca beş köşeli yıldız çizer. Ortaya toplanır.
    static func smallStar(_ i: Int, at t: Double) -> EndingPose {
        let a = -Double.pi / 2 + Double(i) * 2 * 2 * .pi / 5
        let gather = MPCurve.easeIn(seg(t, Star.merge, 0.35))
        var p = EndingPose()
        p.spot = EndingSpot(x: 82 * cos(a) * (1 - gather), y: starSky + 72 * sin(a) * (1 - gather))
        p.size = max(0.01, MPCurve.jelly(t - Star.first - Double(i) * Star.gap) * (1 - 0.4 * gather))
        p.spin = gather * 3
        p.shown = gather < 1 && t > Star.first + Double(i) * Star.gap
        return p
    }

    /// Yıldızları bağlayan çizginin boyu, 0...1; birleşince silinir.
    static func starLine(_ t: Double) -> (drawn: Double, opacity: Double) {
        (seg(t, 0.95, 0.75), 1 - seg(t, Star.merge, 0.35))
    }

    static func starHero(_ t: Double) -> EndingPose {
        let ground = EndingSpot(x: 0, y: 4)
        var p = leap(t, at: 0.14, land: 0.62, from: onBook, to: ground, height: 60)
        let up = seg(t, 2.4, 0.64)
        if t > 2.26, up == 0 { p.stretch = 1 - 0.18 * seg(t, 2.26, 0.14) }
        if up > 0 {
            p.spot.y = ground.y - (up < 1 ? 74 * arc(up) : 0)
            p.stretch = up < 1 ? airborne(up) : settle(t - 3.04)
        }
        return p
    }

    /// Büyük yıldızın merkezi. `heroHeight`: kahramanın boyu, birim.
    static func bigStar(_ t: Double, heroHeight: Double) -> EndingPose {
        let hero = starHero(t)
        let head = hero.spot.y - heroHeight * 0.93 * hero.stretch - 36
        var p = EndingPose()
        p.shown = t > Star.big
        p.size = max(0.01, MPCurve.jelly(t - Star.big))
        p.spot.y = t < Star.hit ? mix(starSky, head, MPCurve.easeIn(seg(t, 2.42, Star.hit - 2.42))) : head
        p.spin = wobble(t - Star.hit, 0.3, speed: 9, decay: 2.2)
        return p
    }
}

// MARK: - Kazanılanlar

extension EndingMotion {
    private typealias Earned = MP.M.EndingEarnedBeat
    static let earnedHero = EndingSpot(x: -61, y: rim(-61) + 3)
    static let earnedBook = EndingSpot(x: 71, y: rim(71) + 3)
    static let earnedBookWidth = 66.0

    static func leaves(_ i: Int) -> Double { Earned.first + Double(i) * Earned.gap }
    static func lands(_ i: Int) -> Double { leaves(i) + Earned.flight }
    /// Son kazanılanın konduğu an; hiçbir şey yoksa kahraman yerine geçince.
    static func allLanded(_ count: Int) -> Double { count > 0 ? lands(count - 1) : Earned.bravo + 0.35 }

    static func earnedHero(_ t: Double, from: EndingSpot) -> EndingPose {
        leap(t, at: 0.16, land: 0.66, from: from, to: earnedHero, height: 70)
    }

    /// Kitap ortadan sağa geçer (`flies`) ya da yukarıdan iner; her fırlatışta sarsılır.
    static func earnedBook(_ t: Double, flies: Bool, count: Int) -> EndingPose {
        var p = EndingPose()
        if flies {
            let u = MPCurve.easeInOut(seg(t, 0.08, 0.5))
            p.spot = EndingSpot(x: mix(0, earnedBook.x, u), y: mix(0, earnedBook.y, u) - 50 * arc(u))
            p.size = mix(bookWidth / earnedBookWidth, 1, u)
            p.spin = 0.05 * u + 0.4 * arc(u)
        } else {
            p.spot = earnedBook
            p.spot.y -= (1 - spring(t - 0.3, response: 0.5, damping: 0.55)) * 260
            p.spin = 0.05
        }
        for i in 0..<count {
            let q = t - leaves(i)
            guard q > -0.14, q < Earned.gap - 0.14 else { continue }
            p.stretch = q < 0 ? 1 - 0.1 * (q + 0.14) / 0.14 : 1 + wobble(q + 0.03, 0.16, speed: 22, decay: 8)
        }
        return p
    }

    /// Kitaptan karoya uçan: 0...1 yol ve yolun üstündeki yükseklik payı.
    static func flight(_ i: Int, at t: Double) -> (path: Double, arc: Double)? {
        let u = seg(t, leaves(i), Earned.flight)
        guard u > 0, u < 1, t < lands(i) else { return nil }
        return (u, arc(u) * (1 - u * 0.3))
    }
}

// MARK: - Kitaplık'a dönüş

extension EndingMotion {
    private typealias Home = MP.M.EndingHomeBeat

    /// Kahraman kitaba atlar ve içinde kaybolur.
    static func homeHero(_ t: Double) -> EndingPose {
        var p = EndingPose()
        let a = seg(t, Home.jump, Home.inside - Home.jump)
        p.shown = a < 1
        p.spot = EndingSpot(x: mix(earnedHero.x, earnedBook.x, a),
                            y: mix(earnedHero.y, earnedBook.y - 27, MPCurve.easeInOut(a)) - 100 * arc(a))
        p.size = mix(1, 0.5, MPCurve.easeIn(a))
        p.stretch = 1.08
        p.spin = a * a * 0.6
        return p
    }

    static func homeBook(_ t: Double) -> EndingPose {
        EndingPose(spot: earnedBook, stretch: 1 - wobble(t - Home.inside, 0.16, speed: 22, decay: 8), spin: 0.05)
    }

    /// Uçuş: 0...1 yol, yay ve dünyanın kapanan dairesi (1 tam açık).
    static func homeFlight(_ t: Double) -> (path: Double, arc: Double, iris: Double, slide: Double) {
        let u = MPCurve.easeInOut(seg(t, 0, Home.land))
        return (u, arc(u), 1 - MPCurve.easeInOut(seg(t, 0.05, Home.land - 0.05)), seg(t, 0, 0.5))
    }
}

// MARK: - Uyku öncesi

extension EndingMotion {
    private typealias Night = MP.M.EndingNightBeat

    /// Uykulu kahraman kitabın içinden yükselir; `size` değil `spot.y` değişir.
    /// `covered`: yorganı çocuk çekiyorsa ne kadar örtüldüğü.
    static func nightHero(_ q: Double, height: Double, covered: Double? = nil) -> EndingPose {
        let out = MPCurve.easeInOut(seg(q, Night.hero, 0.7))
        return EndingPose(spot: EndingSpot(x: 0, y: -10 + (1 - out) * height * 0.95),
                          spin: 0.05 * (covered ?? blanket(q)), shown: out > 0, inBook: out < 1)
    }

    /// Sağ sayfa kalkar, yorgan gibi kahramanın üstüne iner.
    static func blanket(_ q: Double) -> Double { MPCurve.easeInOut(seg(q, Night.blanket, 1.25)) }
}

// MARK: - Okuma vakti doldu

extension EndingMotion {
    private typealias TimeUp = MP.M.EndingTimeUpBeat
    static let timeUpBook = EndingSpot(x: 47, y: 0)
    static let timeUpHero = EndingSpot(x: -69, y: rim(-69) + 3)

    /// 0 açık, 1 kapalı.
    static func timeUpClose(_ t: Double) -> Double { MPCurve.easeInOut(seg(t, TimeUp.close, 0.5)) }
    static func ribbon(_ t: Double) -> Double { MPCurve.easeInOut(seg(t, TimeUp.ribbon, 0.5)) }

    static func timeUpHeroPose(_ t: Double) -> EndingPose {
        let e = seg(t, TimeUp.hero, 0.5), u = seg(t, TimeUp.close - 0.1, 0.5)
        var p = EndingPose(shown: e > 0, inBook: e < 1)
        p.spot.x = mix(0, timeUpHero.x, MPCurve.easeInOut(u))
        p.spot.y = (u > 0 ? mix(-14, timeUpHero.y, u) - 24 * arc(u) : -14) + (1 - MPCurve.easeOut(e)) * 70
        p.size = mix(0.88, 1, u)
        return p
    }
}

// MARK: - Saçılan parçalar

/// Bir çarpışmada saçılan küçük şekiller. Rastgele değil, sıradan: aynı kare hep aynı.
struct EndingSpark: Equatable {
    var spot: EndingSpot
    var size: Double
    var spin: Double
    var opacity: Double
    let index: Int

    /// `spread` radyan: 6.3 her yöne, 2.4 yukarı doğru.
    static func burst(count: Int, speed: Double, spread: Double, fall: Double, life: Double, seed: Int, at t: Double) -> [EndingSpark] {
        guard t > 0, t < life else { return [] }
        return (0..<count).map { i in
            func random(_ salt: Double) -> Double {
                let v = sin(Double(i + seed * 31) * 127.1 + salt) * 43758.5
                return v - v.rounded(.down)
            }
            let angle = -Double.pi / 2 + (random(3) - 0.5) * spread
            let way = speed * (0.45 + 0.55 * random(17)) * (1 - exp(-4 * t)) / 4
            return EndingSpark(spot: EndingSpot(x: cos(angle) * way, y: sin(angle) * way + fall * t * t),
                               size: (4 + 4 * random(29)) * min(1, t * 12), spin: (random(41) - 0.5) * 9 * t,
                               opacity: 1 - EndingMotion.seg(t, life * 0.6, life * 0.4), index: i)
        }
    }
}
