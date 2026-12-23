import Foundation

/// Tepenin içindeki odanın hareket hesapları (karar: 23 Aralık 2026, Batuhan;
/// `docs/HAREKET_SETI.md`). Zamandan değere saf fonksiyonlar; `RoomMotionTests` ölçer.
extension MP.M {
    /// Kapı açılır, saniye: kilit gevşer, düşer, kapı döner, ışığa girilir.
    enum DoorBeat {
        static let fall: Double = 0.32
        static let lockGone: Double = 1.1
        static let swing: Double = 0.5
        static let swingEnd: Double = 1.25
        static let enter: Double = 1.25
        static let total: Double = 2.0
        /// Odaya girilmeyen işlerde (paylaşma, silme) kapı açılınca biter.
        static let opened: Double = 1.35
    }

    /// Çocuk moduna dönüş: ışıktan çıkılır, kapı kapanır, kilit oturur, karta küçülür.
    enum DoorShutBeat {
        static let cover: Double = 0.18
        static let out: Double = 0.63
        static let close: Double = 0.6
        static let closeEnd: Double = 1.1
        static let lock: Double = 1.16
        static let dim: Double = 1.45
        static let shrink: Double = 1.7
        static let total: Double = 2.15
    }

    /// Kapının yukarı çekilip tuşlara yer açması.
    static let doorLift: Double = 0.5
    /// Yazılan rakamın feneri yakması ve yanlışta sönmesi.
    static let lanternLight: Double = 0.12
    static let doorShake: Double = 0.7

    /// Haftanın evleri: eski sokak iner, yenisi kat kat çıkar.
    enum StreetBeat {
        static let sink: Double = 0.2
        static let gap: Double = 0.07
        static let window: Double = 0.35
        static let windowGap: Double = 0.09
        static let total: Double = 2.4
    }

    /// Sayfanın tepesindeki şekil: gelir, işini bir kez yapar, durur.
    enum PropBeat {
        static let act: Double = 0.45
        static let total: Double = 2.0
    }
    static let counting: Double = 0.9
}

/// Kapının bir andaki duruşu.
struct DoorFrame: Equatable {
    /// 0 kapalı, 1 ardına kadar açık.
    var open = 0.0
    /// Kilidin kemeri, 0 kapalı ... 1 açık; düşüşü punto (tasarım birimi) ve saydamlığı.
    var shackle = 0.0
    var lockDrop = 0.0
    var lockAlpha = 1.0
    /// Kilit yerine otururken 0'dan 1'e, taşarak.
    var lockScale = 1.0
    /// Işığın içine girme: sahnenin büyümesi ve ekranı kaplayan ışık.
    var zoom = 1.0
    var veil = 0.0
    /// Fenerlerin ışığı.
    var lanterns = 1.0
    /// Karta küçülme, 0 tam ekran ... 1 kart.
    var shrink = 0.0
}

enum DoorMotion {
    static let deepest = 5.2

    /// Doğru şifreden ya da tanınan yüzden sonra geçen süre.
    static func opening(at t: Double, entersRoom: Bool) -> DoorFrame {
        guard t > 0 else { return DoorFrame() }
        let b = MP.M.DoorBeat.self
        var f = DoorFrame()
        f.shackle = min(1.2, MPCurve.jelly(t))
        let falling = max(0, t - b.fall)
        f.lockDrop = falling * falling * 900
        f.lockAlpha = 1 - MPCurve.part(t, from: b.lockGone - 0.2, to: b.lockGone)
        f.open = MPCurve.easeInOut(MPCurve.part(t, from: b.swing, to: b.swingEnd))
        if entersRoom {
            let enter = MPCurve.easeIn(MPCurve.part(t, from: b.enter, to: b.total))
            f.zoom = 1 + (deepest - 1) * enter
            f.veil = min(1, max(0, enter * 1.6 - 0.5))
        }
        return f
    }

    /// Hareketi Azalt: kapı açık durur, kıpırdamaz.
    static let openStill = DoorFrame(open: 1, lockAlpha: 0)

    static func closing(at t: Double) -> DoorFrame {
        let b = MP.M.DoorShutBeat.self
        var f = DoorFrame()
        let back = 1 - MPCurve.easeOut(MPCurve.part(t, from: b.cover, to: b.out))
        f.zoom = 1 + (deepest - 1) * back
        f.veil = t < b.cover ? MPCurve.part(t, from: 0, to: b.cover) : min(1, max(0, back * 1.4))
        f.open = 1 - MPCurve.easeInOut(MPCurve.part(t, from: b.close, to: b.closeEnd))
        f.lockScale = t < b.lock ? 0 : MPCurve.jelly(t - b.lock)
        f.lockAlpha = t < b.lock ? 0 : 1
        f.shackle = 1 - MPCurve.part(t, from: b.lock, to: b.lock + 0.1)
        f.lanterns = 1 - MPCurve.part(t, from: b.dim, to: b.dim + 0.25)
        f.shrink = MPCurve.easeInOut(MPCurve.part(t, from: b.shrink, to: b.total))
        return f
    }

    /// Yanlış şifrede sağa sola sallanma, radyan.
    static func shake(at t: Double) -> Double {
        guard t > 0, t < MP.M.doorShake else { return 0 }
        return 0.16 * exp(-5 * t) * sin(24 * t)
    }
}

/// Haftanın sokağı: okunan gün ev, okunmayan gün ağaç.
struct WeekStreet: Equatable {
    static let tallest = 7
    static let steps = [5, 10, 15, 20, 30, 60]

    let minutes: [Int]
    /// Bir pencerenin dakikası: en uzun gün yedi kattan yükseğe çıkmasın.
    let minutesPerWindow: Int

    init(minutes: [Int]) {
        self.minutes = minutes
        let peak = minutes.max() ?? 0
        minutesPerWindow = Self.steps.first { peak <= $0 * Self.tallest } ?? 60
    }

    /// O günün yanan pencereleri; 0 ise ağaç.
    func windows(day: Int) -> Int {
        guard minutes.indices.contains(day), minutes[day] > 0 else { return 0 }
        let count = (minutes[day] + minutesPerWindow - 1) / minutesPerWindow
        return min(count, Self.tallest)
    }

    /// Evin (ya da ağacın) yükselişi, 0 yerde ... 1 yerinde.
    static func rise(day: Int, at t: Double) -> Double {
        MPCurve.jelly(t - Double(day) * MP.M.StreetBeat.gap)
    }

    static func light(day: Int, window: Int, at t: Double) -> Double {
        let b = MP.M.StreetBeat.self
        return MPCurve.jelly(t - Double(day) * b.gap - b.window - Double(window) * b.windowGap)
    }
}

/// Uyku saatinin göğü: ay 18.30 ile 22.00 arasında bir yay üstünde durur.
struct BedtimeSky: Equatable {
    static let first = 18.5
    static let last = 22.0
    static let step = 0.25

    /// Saat, ondalıklı; 20.5 = 20.30.
    var hour: Double

    init(hour: Double) { self.hour = min(max(hour, Self.first), Self.last) }

    init(hour: Int, minute: Int) {
        // Gece yarısından sonraki uyku saati yayın sonunda durur.
        let value = Double(hour) + Double(minute) / 60
        self.init(hour: value < 12 ? Self.last : value)
    }

    /// Yayın başından sonuna yol, 0...1.
    var travel: Double { (hour - Self.first) / (Self.last - Self.first) }

    /// Göğün kararması, 0 gün batımı ... 1 gece.
    var darkness: Double { min(1, max(0, (hour - Self.first) / 2.4)) }

    /// Evin pencereleri: gece ilerledikçe söner.
    var windowLight: Double { 1 - 0.88 * min(1, max(0, (darkness - 0.55) / 0.4)) }

    /// 282'lik tasarım genişliğinde ayın yeri; y tepenin üstünden yukarı artı.
    static func position(travel u: Double) -> (x: Double, up: Double) {
        (46 + 190 * u, 44 + 92 * sin((0.12 + 0.5 * u) * .pi))
    }

    /// Parmağın yatay yerinden (tasarım birimi) en yakın çeyrek saat.
    static func snapped(x: Double) -> BedtimeSky {
        let u = min(1, max(0, (x - 46) / 190))
        let raw = first + u * (last - first)
        return BedtimeSky(hour: (raw / step).rounded() * step)
    }

    func stepped(_ count: Int) -> BedtimeSky {
        BedtimeSky(hour: ((hour / Self.step).rounded() + Double(count)) * Self.step)
    }

    var clock: (hour: Int, minute: Int) {
        let total = Int((hour * 60).rounded())
        return (total / 60, total % 60)
    }
}

/// Günlük süre mumu: dakika arttıkça uzar.
enum CandleMotion {
    static func height(minutes: Int) -> Double { 18 + min(60, max(0, Double(minutes))) }
}
