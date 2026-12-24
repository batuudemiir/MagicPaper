import Foundation

/// Masal oluşturma dünyasının hareketleri (karar: 23 Aralık 2026, Batuhan;
/// `docs/HAREKET_SETI.md`). Zamandan değere saf fonksiyonlar: çizimden ve
/// SwiftUI'dan bağımsız, `CreationMotionTests`'te sınanır. Hareketi Azalt'ta
/// ekran son kareyi gösterir.

// MARK: - Süreler

extension MP.M {
    /// Seçimden sonraki adıma: tepki görülür, sonra kendiliğinden geçilir (sn).
    enum CreationBeat {
        static let friend: Double = 0.85
        static let mode: Double = 1.45
        /// Uyku öncesinde ay doğar, arkadaş gözlerini kapatır; acele yok.
        static let modeNight: Double = 1.9
        static let topic: Double = 1.4
        /// Resim karttan kalkar, `stick` anında kitaba konar.
        static let lift: Double = 0.1
        static let stick: Double = 0.5
    }

    /// "Masal yaz" düğmesi: ezilir, sıçrar, düştüğü yerden bütün ekrana yayılır (sn).
    enum CreateLeapBeat {
        static let press: Double = 0.16
        static let land: Double = 0.58
        static let total: Double = 0.96
    }

    /// Masal yazılıyor: kitap ortaya gelir, arkadaş içine atlar, harfler toplanır (sn).
    enum WritingBeat {
        static let book: Double = 0.6
        static let crouch: Double = 0.3
        static let air: Double = 0.5
        /// Tepeden kopan harflerin arası ve kitaba varış süresi.
        static let letterGap: Double = 0.085
        static let letterFlight: Double = 0.95
        static let letterGapNight: Double = 0.24
        static let letterFlightNight: Double = 1.7
    }

    /// Masal hazır: kitap üç kez titrer, sıçrar, tepeye çarpar, açılır (sn).
    enum StoryReadyBeat {
        static let shake: Double = 0.15
        static let leap: Double = 0.95
        static let hit: Double = 1.32
        static let open: Double = 1.45
        static let friend: Double = 1.7
        static let title: Double = 1.95
        /// Açık sayfa büyür ve masalın ilk sayfası olur.
        static let page: Double = 3.7
        static let total: Double = 4.3
        static let landNight: Double = 1.1
        static let openNight: Double = 1.3
        static let totalNight: Double = 4.4
    }
}

// MARK: - Masal yaz düğmesi

struct CreateLeap: Equatable {
    var scaleX = 1.0, scaleY = 1.0
    /// Sıçramanın kavsi, 0...1.
    var lift = 0.0
    /// Bir tam tur, 0...1.
    var spin = 0.0
    /// Rengin ekrana yayılması, 0...1.
    var spread = 0.0

    static func frame(at t: Double) -> CreateLeap {
        let b = MP.M.CreateLeapBeat.self
        guard t > 0 else { return CreateLeap() }
        if t < b.press {
            let down = 4 * (t / b.press) * (1 - t / b.press)
            return CreateLeap(scaleX: 1 + 0.12 * down, scaleY: 1 - 0.18 * down)
        }
        let u = MPCurve.part(t, from: b.press, to: b.land)
        if u < 1 {
            let long = abs(1 - 2 * u)
            return CreateLeap(scaleX: 1 - 0.1 * long, scaleY: 1 + 0.14 * long, lift: 4 * u * (1 - u), spin: u)
        }
        return CreateLeap(spin: 1, spread: MPCurve.easeInOut(MPCurve.part(t, from: b.land, to: b.total)))
    }
}

// MARK: - Arkadaş çarkı

/// Tepedeki arkadaşların sırası. Sıra hiç değişmez; `turn` sınırsız sayar, tepe
/// hep aynı yöne dönebilsin diye.
struct SeatWheel: Equatable {
    let count: Int
    private(set) var turn: Int
    /// Parmağın çektiği pay, koltuk cinsinden.
    var drag = 0.0

    init(count: Int, seat: Int = 0) {
        self.count = max(count, 1)
        turn = seat
    }

    var seat: Int { ((turn % count) + count) % count }
    var position: Double { Double(turn) + drag }

    /// Koltuklar değişince (kardeş profile geçiş, Masal ailem'e ekleme): öndeki
    /// önde kalır; gittiyse ya da daha dönülmediyse baştaki koltuktan.
    func reseated(from old: [String], to new: [String], startSeat: Int) -> SeatWheel {
        guard turn != 0, old.indices.contains(seat), let front = new.firstIndex(of: old[seat]) else {
            return SeatWheel(count: new.count, seat: startSeat)
        }
        return SeatWheel(count: new.count, seat: front)
    }

    /// Kısa yoldan döner. Olmayan koltuk hiçbir şey yapmaz.
    mutating func go(to seat: Int) {
        guard (0..<count).contains(seat) else { return }
        drag = 0
        var step = ((seat - turn) % count + count) % count
        if step * 2 > count { step -= count }
        turn += step
    }

    /// Parmak kalkınca: az çekildiyse geri yaylanır, yoksa en az bir koltuk döner.
    mutating func release() {
        let pull = drag
        drag = 0
        guard abs(pull) > Self.threshold else { return }
        let steps = max(1, Int(abs(pull).rounded()))
        turn += pull > 0 ? steps : -steps
    }

    private static let threshold = 0.16
    private static let reach = 1.6
    /// Bir koltuk için parmağın gideceği yol, ekran genişliğine oran.
    private static let travel = 0.585

    static func seats(dragged x: Double, width: Double) -> Double {
        guard width > 0 else { return 0 }
        return min(max(-x / (width * travel), -reach), reach)
    }

    /// `seat`'in öndeki koltuğa uzaklığı, kısa yoldan ve işaretli.
    static func offset(of seat: Int, at position: Double, count: Int) -> Double {
        let n = Double(max(count, 1))
        let d = Double(seat) - position
        return d - n * (d / n).rounded()
    }

    /// 1 önde, bir koltuk ötede 0.
    static func nearness(_ offset: Double) -> Double { 1 - min(abs(offset), 1) }
}

// MARK: - Kitaba uçan resim

/// Karttan kalkıp kitaba konan resmin ya da çıkartmanın yolu.
struct CreationFlight: Equatable {
    /// 0 kartta, 1 kitapta.
    var path: Double
    /// Yolun kavsi: uçlarda 0, ortada 1.
    var arc: Double
    var shown: Bool

    static func frame(at t: Double) -> CreationFlight {
        let b = MP.M.CreationBeat.self
        let u = MPCurve.easeInOut(MPCurve.part(t, from: b.lift, to: b.stick))
        return CreationFlight(path: u, arc: 4 * u * (1 - u), shown: t > b.lift && t < b.stick)
    }
}

// MARK: - Masal yazılıyor

struct WritingLeap: Equatable {
    /// 0 tepede, 1 kapakta.
    var path = 0.0
    /// Kavsin yüksekliği, 0...1.
    var lift = 0.0
    var scaleX = 1.0, scaleY = 1.0
    /// Arkadaş kitabın dışında mı; içindeyse kapakta `inCover` kadar belirmiştir.
    var outside = true
    var inCover = 0.0
}

struct WritingLetter: Equatable {
    let index: Int
    /// Tepeden kitaba yolun payı, 0..<1.
    let life: Double
}

enum WritingMotion {
    static func book(at t: Double) -> Double {
        MPCurve.easeInOut(MPCurve.part(t, from: 0, to: MP.M.WritingBeat.book))
    }

    /// `q`: masal hazır olalı geçen süre. `nil` iken arkadaş tepede bekler:
    /// kitaba, masalda gerçekten olan arkadaş girer.
    static func leap(at q: Double?, calm: Bool) -> WritingLeap {
        guard let q, q > 0 else { return WritingLeap() }
        let b = MP.M.WritingBeat.self
        if q < b.crouch {
            let down = MPCurve.easeOut(q / b.crouch)
            return WritingLeap(scaleX: 1 + 0.12 * down, scaleY: 1 - 0.18 * down)
        }
        let u = MPCurve.part(q, from: b.crouch, to: b.crouch + b.air)
        if u < 1 {
            return WritingLeap(path: u, lift: (calm ? 0.5 : 1) * 4 * u * (1 - u), scaleX: 0.94, scaleY: 1.1)
        }
        return WritingLeap(path: 1, outside: false, inCover: MPCurve.jelly(q - b.crouch - b.air))
    }

    /// Havadaki harfler. Masal ne kadar sürerse sürsün gelirler; `until`
    /// anından sonra yenisi kopmaz, havadakiler varır.
    static func letters(at t: Double, calm: Bool, until: Double?) -> [WritingLetter] {
        guard t > 0 else { return [] }
        let b = MP.M.WritingBeat.self
        let gap = calm ? b.letterGapNight : b.letterGap
        let flight = calm ? b.letterFlightNight : b.letterFlight
        let last = Int(min(t, until ?? t) / gap)
        let first = max(0, Int(((t - flight) / gap).rounded(.up)))
        guard first <= last else { return [] }
        return (first...last).compactMap { i in
            let life = (t - Double(i) * gap) / flight
            return life >= 0 && life < 1 ? WritingLetter(index: i, life: life) : nil
        }
    }
}

// MARK: - Masal hazır

struct StoryReadyFrame: Equatable {
    /// Yazılırken durduğu yükseklikten (0) tepeye (1) iniş.
    var drop = 0.0
    /// Sıçramanın kavsi, 0...1.
    var air = 0.0
    /// Radyan.
    var shake = 0.0
    var scaleX = 1.0, scaleY = 1.0
    /// Kapalı kitaptan açık kitaba.
    var open = 0.0
    /// Arkadaşın sayfaların arasından çıkışı ve sıçrayışı, 0...1.
    var friend = 0.0
    var friendLift = 0.0
    var friendScaleX = 1.0, friendScaleY = 1.0
    /// Kâğıtlar saçıldı mı; uyku öncesinde hiç.
    var paper = false
    /// Açık sayfanın bütün ekrana büyümesi.
    var page = 0.0
}

enum StoryReadyMotion {
    static func seconds(calm: Bool) -> Double {
        calm ? MP.M.StoryReadyBeat.totalNight : MP.M.StoryReadyBeat.total
    }

    static func frame(at t: Double, calm: Bool) -> StoryReadyFrame {
        calm ? night(at: t) : day(at: t)
    }

    /// Kitap yavaşça konar ve açılır, arkadaş uyuklayarak yükselir.
    private static func night(at t: Double) -> StoryReadyFrame {
        let b = MP.M.StoryReadyBeat.self
        var f = StoryReadyFrame()
        f.drop = MPCurve.easeInOut(MPCurve.part(t, from: 0, to: b.landNight))
        f.open = MPCurve.easeInOut(MPCurve.part(t, from: b.openNight, to: b.openNight + 0.8))
        f.friend = MPCurve.easeOut(MPCurve.part(t, from: b.openNight + 0.35, to: b.openNight + 1.35))
        f.page = MPCurve.easeInOut(MPCurve.part(t, from: b.page, to: b.totalNight))
        return f
    }

    private static func day(at t: Double) -> StoryReadyFrame {
        let b = MP.M.StoryReadyBeat.self
        var f = StoryReadyFrame()
        if t > b.shake, t < b.leap {
            // Üç titreme, her biri öncekinden güçlü.
            let u = MPCurve.part(t, from: b.shake, to: b.leap) * 3
            let turn = min(2, u.rounded(.down)), local = u - turn, force = turn + 1
            f.shake = 0.05 * force * sin(local * 6 * .pi) * (1 - local)
            let press = min(1, local * 3)
            squash(&f, 1 - 0.04 * force * 4 * press * (1 - press))
        } else if t >= b.leap, t < b.hit {
            let u = MPCurve.part(t, from: b.leap, to: b.hit)
            f.air = 4 * u * (1 - u)
            f.drop = u * u
            squash(&f, 1 + 0.12 * abs(1 - 2 * u))
        } else if t >= b.hit {
            f.drop = 1
            let q = t - b.hit
            squash(&f, 1 - 0.22 * exp(-8 * q) * sin(21 * q))
        }
        f.open = MPCurve.easeInOut(MPCurve.part(t, from: b.open, to: b.open + 0.3))
        let rise = MPCurve.part(t, from: b.friend, to: b.friend + pop)
        f.friend = MPCurve.easeOut(min(1, rise / 0.6))
        f.friendLift = 4 * rise * (1 - rise)
        let landed = t - b.friend - pop
        let stretch = landed > 0 ? 1 - 0.26 * exp(-8 * landed) * sin(22 * landed) : 1 + 0.16 * abs(1 - 2 * rise) * (rise > 0 ? 1 : 0)
        f.friendScaleY = stretch
        f.friendScaleX = 1 + (1 - stretch) * 0.6
        f.paper = t >= b.friend
        f.page = MPCurve.easeInOut(MPCurve.part(t, from: b.page, to: b.total))
        return f
    }

    private static let pop = 0.72

    private static func squash(_ f: inout StoryReadyFrame, _ y: Double) {
        f.scaleY = y
        f.scaleX = 1 + (1 - y) * 0.75
    }
}
