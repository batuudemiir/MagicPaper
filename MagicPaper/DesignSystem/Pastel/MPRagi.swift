// MPRagi.swift
// Ragi'nin hareketi. Çizim aynı, üstüne kukla: nefes, göz kırpma, baş, kuyruk ve kol.
// Kurallar ve poz tablosu: docs/RAGI.md. Ekranlar bunu `MascotImage` üstünden kullanır.

import SwiftUI

/// Ragi'nin o anki işi. Poz değil, hareket; tek duygu kuralı poz seçiminde kalır.
enum RagiAct: String, CaseIterable {
    case still, idle, wave, cheer, read, write, sleep, walk
    /// Dokunma tepkileri (karar: 23 Aralık 2026, Batuhan): bir kez oynar, sakinleşir.
    case leap, flip, tickle, nudge
}

extension Mascot {
    /// Pozun doğal hareketi. Ekran isterse başka bir hareket verir.
    var defaultAct: RagiAct {
        switch self {
        case .waving: .wave
        case .reading, .onBook: .read
        case .pencil: .write
        case .sleeping, .sleepy: .sleep
        case .walking: .walk
        default: .idle
        }
    }

    /// Dokununca sırayla verdiği tepkiler. Rastgele değil: çocuk sırayı öğrenir.
    /// Uyuyan Ragi uyanmaz; büst pozların altı düz kesik olduğu için yerden kalkmaz.
    var touchReactions: [RagiAct] {
        switch self {
        case .sleeping, .sleepy: [.nudge]
        case .happy, .calm, .surprised: [.tickle]
        default: [.leap, .flip, .tickle]
        }
    }
}

/// Bir anın hareket değerleri. Açılar radyan, `hop` ve `squash` Ragi'nin genişliğine oran.
struct RagiFrame: Equatable {
    var head = 0.0, tail = 0.0, arm = 0.0
    var breath = 0.0
    var hop = 0.0, squash = 0.0
    /// Kulakların gövdeye geç uyması: artı dışa açılır.
    var ear = 0.0
    /// Takla (merkezden) ve gıdıklanma (ayaktan), radyan.
    var spin = 0.0, sway = 0.0
    /// 0 açık, 1 kapalı.
    var blink = 0.0
}

/// Bir zıplama: kalkış anı, havada kalma süresi, tepe yüksekliği (genişliğe oran).
struct RagiJump {
    let start: Double, air: Double, height: Double
    var landing: Double { start + air }
}

/// Takip: gövde durur, kulak, kuyruk, kol ve baş kendi ağırlığınca geç kalır.
/// Her kalkış ve iniş bir itme; itme sönerek salınır (`docs/HAREKET_SETI.md`).
struct RagiFollow {
    let speed: Double, damping: Double, reach: Double

    static let ear = RagiFollow(speed: 24, damping: 0.24, reach: 0.18)
    static let tail = RagiFollow(speed: 12, damping: 0.22, reach: 0.24)
    static let arm = RagiFollow(speed: 17, damping: 0.3, reach: 0.2)
    static let head = RagiFollow(speed: 15, damping: 0.3, reach: 0.05)

    /// İtmeden `q` saniye sonra açı.
    func swing(_ q: Double) -> Double {
        guard q > 0 else { return 0 }
        return reach * exp(-damping * speed * q) * sin(speed * q)
    }

    /// Zıplamaların toplam etkisi; kalkış inişten hafif iter.
    func angle(_ t: Double, after jumps: [RagiJump]) -> Double {
        jumps.reduce(0) { sum, jump in
            let force = min(1, jump.height / RagiMotion.fullHeight)
            return sum + force * (0.5 * swing(t - jump.start) + swing(t - jump.landing))
        }
    }
}

/// Saf hareket modeli: zamandan değere. Çizimden ve SwiftUI'dan bağımsız, test edilir.
enum RagiMotion {

    /// Takibin tam güçte olduğu zıplama yüksekliği.
    static let fullHeight = 0.26

    /// İşin zıplamaları; zıplamayan işte boş.
    static func jumps(_ act: RagiAct) -> [RagiJump] {
        let beat = MP.M.RagiBeat.self
        switch act {
        case .cheer:
            return [RagiJump(start: beat.anticipate, air: beat.hop, height: 0.15),
                    RagiJump(start: beat.anticipate + beat.hop, air: beat.hop, height: 0.08)]
        case .leap:
            return [RagiJump(start: beat.anticipate, air: beat.leapAir, height: 0.26)]
        case .flip:
            return [RagiJump(start: beat.anticipate, air: beat.flipAir, height: 0.34)]
        default:
            return []
        }
    }

    /// Bir kez oynayan işin süresi; sürekli işte sıfır.
    static func duration(_ act: RagiAct) -> Double {
        let beat = MP.M.RagiBeat.self
        if let last = jumps(act).last { return last.landing + beat.settle }
        return act == .tickle || act == .nudge ? beat.tickle : 0
    }

    /// `t` işin başından, `ambient` Ragi'nin ekrana gelişinden beri geçen süre:
    /// iş değişince nefes ve kuyruk sıçramaz.
    static func frame(act: RagiAct, t: Double, seed: Double, ambient: Double? = nil) -> RagiFrame {
        guard act != .still else { return RagiFrame() }
        var f = ambientFrame(act: act, t: ambient ?? t, seed: seed)
        let beat = MP.M.RagiBeat.self
        switch act {
        case .wave:
            // İki kez sallar, sonra kolu yavaşça dinlenir; ara ara yeniden selam verir.
            // Hazırlık (Faz 13): kol sallamadan önce bir an ters yöne çekilir.
            let local = t.truncatingRemainder(dividingBy: beat.waveEvery)
            if local < beat.anticipate {
                f.arm = -0.05 * sin(.pi * local / beat.anticipate)
            } else if local < beat.anticipate + beat.waveLength {
                let swing = local - beat.anticipate
                let envelope = sin(.pi * swing / beat.waveLength)
                f.arm = wave(swing, period: beat.waveSwing) * 0.2 * envelope
                f.head += 0.03 * envelope
            }
        case .cheer, .leap, .flip:
            // Hazırlık, zıplama, takip; sonra sakin nefes. Sürekli zıplamaz.
            leap(&f, t: t, jumps: jumps(act))
            if act == .flip, let jump = jumps(act).first {
                let u = min(max((t - jump.start) / jump.air, 0), 1)
                f.spin = 2 * .pi * u * u * (3 - 2 * u)
            }
        case .tickle:
            guard t < beat.tickle else { break }
            // Gıdıklanır: ayaktan sallanır, kulakları titrer, gözünü kısar.
            let fade = pow(1 - t / beat.tickle, 1.4)
            f.sway = sin(t * 30) * 0.07 * fade
            f.ear += sin(t * 38) * 0.12 * fade
            f.tail += sin(t * 22) * 0.12 * fade
            f.arm = sin(t * 30) * 0.1 * fade
            f.squash = -0.03 * abs(sin(t * 15)) * fade
            f.blink = max(f.blink, min(1, t * 14) * min(1, (beat.tickle - t) * 5))
        case .nudge:
            // Uyuyan Ragi yalnızca biraz yaylanır; uyanmaz.
            guard t < beat.tickle else { break }
            f.squash = -0.05 * exp(-6 * t) * sin(16 * t)
        case .read:
            f.head += wave(t, period: beat.read) * 0.022
        case .write:
            f.arm = wave(t, period: beat.write) * 0.05
            f.head += wave(t, period: beat.read) * 0.015
        case .walk:
            f.hop = abs(wave(t, period: beat.step)) * 0.012
        case .idle, .sleep, .still:
            break
        }
        return f
    }

    /// Nefes, kırpma, hafif kuyruk ve baş: her işin altında süren hareket.
    private static func ambientFrame(act: RagiAct, t: Double, seed: Double) -> RagiFrame {
        var f = RagiFrame()
        let beat = MP.M.RagiBeat.self
        let asleep = act == .sleep || act == .nudge
        f.breath = wave(t, period: asleep ? beat.sleepBreath : beat.breath) * (asleep ? 0.022 : 0.012)
        f.blink = asleep ? 0 : blink(t: t, seed: seed)
        f.tail = wave(t + seed * 3, period: beat.tail) * (asleep ? 0.012 : 0.06)
        f.head = wave(t + seed * 5, period: beat.head) * (asleep ? 0 : 0.016)
        return f
    }

    /// Çömel, uza, uç, bas, otur. Yükseklik parabol: yerçekimi gibi hızlanır.
    private static func leap(_ f: inout RagiFrame, t: Double, jumps: [RagiJump]) {
        guard let first = jumps.first else { return }
        let deep = 0.045 + 0.35 * first.height
        if t < first.start {
            // Çömelir: zıplamanın gücü buradan gelir gibi görünür.
            f.squash = -deep * sin(.pi / 2 * t / first.start)
        } else if let jump = jumps.first(where: { t >= $0.start && t < $0.landing }) {
            let u = (t - jump.start) / jump.air
            let force = jump.height / fullHeight
            let speed = abs(1 - 2 * u)
            f.hop = 4 * jump.height * u * (1 - u)
            // Hızlıyken uzar, tepede toparlanır; ilk karelerde çömelmeden çıkar.
            f.squash = (0.12 * speed * speed - 0.02) * force - deep * max(0, 1 - (t - jump.start) / 0.05)
        } else if let last = jumps.last, t < last.landing + MP.M.RagiBeat.settle {
            let q = t - last.landing
            let force = last.height / fullHeight
            f.squash = force * (0.1 * exp(-60 * q) - 0.26 * exp(-9 * q) * sin(24 * q))
        }
        f.ear += RagiFollow.ear.angle(t, after: jumps)
        f.tail += RagiFollow.tail.angle(t, after: jumps)
        f.arm += RagiFollow.arm.angle(t, after: jumps)
        f.head += RagiFollow.head.angle(t, after: jumps)
    }

    /// Sevinç zıplamasının bittiği an: hazırlık + iki zıplama.
    static var cheerHopsEnd: Double { jumps(.cheer).last?.landing ?? 0 }

    /// Her `blinkEvery` civarı bir kırpma; `seed` iki Ragi'yi aynı anda kırptırmaz.
    static func blink(t: Double, seed: Double) -> Double {
        let beat = MP.M.RagiBeat.self
        let every = beat.blinkEvery + seed * 1.6
        let phase = (t + seed * every).truncatingRemainder(dividingBy: every)
        guard phase < beat.blink else { return 0 }
        return sin(.pi * phase / beat.blink)
    }

    private static func wave(_ t: Double, period: Double) -> Double {
        sin(2 * .pi * t / period)
    }
}

/// Bir pozun kukla bilgisi. Koordinatlar görselin genişlik ve yüksekliğine oran;
/// yarıçaplar genişliğe oran. Boş kemik hiç oynamaz.
struct RagiRig {
    struct Bone { let pivot: CGPoint, center: CGPoint, radius: CGFloat }
    /// Havadaki kol: daire değil, kolun kendi sınırı. Omuzda (`root`) durur, `full`
    /// uzaklıkta tam döner. `cover` boşsa kolun arkası boştur, eski yeri silinir. Doluysa pati
    /// yanağın önündedir: eski yeri, `cover` sınırının dışındaki tüyle kapanır. O zaman kol
    /// `share` kadar az döner ki kapanan şerit ince kalsın.
    struct Limb {
        let pivot: CGPoint, root: CGFloat, full: CGFloat, share: Double, edge: [CGPoint], cover: [CGPoint]

        /// Yanaktan dışarı açılırken en çok bu kadar: daha fazlasında kapanan yer görünüyordu.
        static let openLimit = 0.035

        /// Çizilecek açı. Dışarı yumuşakça sınırlanır, yanağa doğru serbesttir.
        func turn(_ swing: Double) -> Double {
            let angle = swing * share, side: Double = pivot.x > 0.5 ? 1 : -1
            guard !cover.isEmpty, angle * side > 0 else { return angle }
            return side * Self.openLimit * tanh(abs(angle) / Self.openLimit)
        }
    }
    struct Eye { let center: CGPoint, rx: CGFloat, ry: CGFloat }

    var head: Bone?
    var tail: Bone?
    var arm: Bone?
    /// Havadaki sağ kol ve onun aynası gibi açılan sol kol.
    var limb: Limb?
    var limbLeft: Limb?
    var earLeft: Bone?
    var earRight: Bone?
    var eyes: [Eye] = []

    private static func bone(_ px: CGFloat, _ py: CGFloat, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Bone {
        Bone(pivot: CGPoint(x: px, y: py), center: CGPoint(x: cx, y: cy), radius: r)
    }
    private static func eye(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Eye {
        Eye(center: CGPoint(x: x, y: y), rx: rx, ry: ry)
    }

    private static func limb(_ px: CGFloat, _ py: CGFloat, root: CGFloat, full: CGFloat, share: Double = 1,
                             _ edge: [(CGFloat, CGFloat)], cover: [(CGFloat, CGFloat)] = []) -> Limb {
        Limb(pivot: CGPoint(x: px, y: py), root: root, full: full, share: share,
             edge: edge.map { CGPoint(x: $0.0, y: $0.1) }, cover: cover.map { CGPoint(x: $0.0, y: $0.1) })
    }

    // Kol sınırları çizimin saydamlığından ölçüldü (24 Aralık 2026).
    /// Yanakla pati arasındaki ince boşluktan geçer.
    private static let wavingArm = limb(0.745, 0.55, root: 0.08, full: 0.22, [
        (0.703, 0.493), (0.7256, 0.4907), (0.771, 0.469), (0.808, 0.445), (0.831, 0.4215),
        (0.8376, 0.4146), (0.8489, 0.403), (0.8489, 0.391), (0.8511, 0.3853), (0.8545, 0.3794),
        (0.8601, 0.3735), (0.8669, 0.3706), (0.8803, 0.3706), (0.884, 0.359), (0.889, 0.353),
        (0.8905, 0.341), (0.909, 0.325), (0.93, 0.315), (1.1, 0.3), (1.1, 0.7),
        (0.78, 0.7), (0.765, 0.62), (0.757, 0.6), (0.742, 0.545), (0.72, 0.512)
    ])
    /// Pati yanağın önünde: sınır parmakları izler.
    private static let cheerArm = limb(0.725, 0.53, root: 0.06, full: 0.16, share: 0.5, [
        (0.699, 0.476), (0.721, 0.461), (0.742, 0.442), (0.763, 0.427), (0.779, 0.41),
        (0.783, 0.397), (0.784, 0.3745), (0.789, 0.361), (0.802, 0.356), (0.814, 0.36),
        (0.819, 0.369), (0.8205, 0.379), (0.8325, 0.363), (0.844, 0.357), (0.853, 0.3557),
        (0.864, 0.357), (0.872, 0.368), (0.881, 0.375), (0.893, 0.392), (0.888, 0.408),
        (0.893, 0.427), (0.88, 0.447), (0.854, 0.45), (0.841, 0.461), (0.822, 0.4856),
        (0.8, 0.5175), (0.7696, 0.557), (0.745, 0.584), (0.737, 0.575), (0.732, 0.53),
        (0.715, 0.5)
    ], cover: [
        // Parmak aralarını atlar.
        (0.699, 0.476), (0.721, 0.461), (0.742, 0.442), (0.763, 0.427), (0.776, 0.41),
        (0.779, 0.392), (0.781, 0.372), (0.788, 0.359), (0.802, 0.353), (0.83, 0.352),
        (0.853, 0.352), (0.868, 0.355), (0.885, 0.372), (0.9, 0.392), (0.897, 0.43),
        (0.88, 0.452), (0.841, 0.468), (0.8, 0.5175), (0.7696, 0.557), (0.745, 0.584),
        (0.737, 0.575), (0.732, 0.53), (0.715, 0.5)
    ])
    /// Sol pati, aynı kural.
    private static let cheerArmLeft = limb(0.47, 0.55, root: 0.075, full: 0.17, share: 0.5, [
        (0.486, 0.503), (0.464, 0.49), (0.443, 0.473), (0.422, 0.4607), (0.4, 0.45),
        (0.385, 0.439), (0.3826, 0.423), (0.378, 0.407), (0.368, 0.3995), (0.3577, 0.399),
        (0.349, 0.4055), (0.346, 0.416), (0.344, 0.4216), (0.333, 0.411), (0.32, 0.4066),
        (0.304, 0.408), (0.298, 0.416), (0.298, 0.4287), (0.2865, 0.432), (0.2776, 0.441),
        (0.276, 0.452), (0.281, 0.4625), (0.29, 0.467), (0.2836, 0.4767), (0.284, 0.491),
        (0.292, 0.498), (0.336, 0.507), (0.3577, 0.525), (0.372, 0.537), (0.3897, 0.555),
        (0.411, 0.5746), (0.429, 0.5906), (0.448, 0.605), (0.461, 0.601), (0.493, 0.566),
        (0.5036, 0.544), (0.502, 0.523)
    ], cover: [
        (0.486, 0.503), (0.464, 0.49), (0.443, 0.473), (0.422, 0.4607), (0.4, 0.45),
        (0.388, 0.439), (0.386, 0.423), (0.381, 0.405), (0.369, 0.396), (0.352, 0.393),
        (0.35, 0.43), (0.33, 0.4), (0.302, 0.404), (0.294, 0.414), (0.28, 0.434),
        (0.272, 0.452), (0.278, 0.466), (0.279, 0.4767), (0.281, 0.494), (0.292, 0.502),
        (0.336, 0.511), (0.3577, 0.525), (0.372, 0.537), (0.3897, 0.555), (0.411, 0.5746),
        (0.429, 0.5906), (0.448, 0.605), (0.461, 0.601), (0.493, 0.566), (0.5036, 0.544),
        (0.502, 0.523)
    ])

    /// Yeni çizim gelince yalnızca bu tablolar değişir.
    static func of(_ mascot: Mascot) -> RagiRig {
        var rig = body(mascot)
        (rig.earLeft, rig.earRight) = ears(mascot)
        return rig
    }

    /// Kulak kökü ve ucu, ızgaralı çizimden ölçüldü (23 Aralık 2026).
    private static func ears(_ mascot: Mascot) -> (Bone?, Bone?) {
        switch mascot {
        case .front: (bone(0.31, 0.25, 0.22, 0.18, 0.16), bone(0.73, 0.21, 0.80, 0.14, 0.16))
        case .waving: (bone(0.34, 0.26, 0.26, 0.19, 0.15), bone(0.67, 0.20, 0.72, 0.12, 0.14))
        case .threeQuarter: (bone(0.36, 0.27, 0.28, 0.20, 0.15), bone(0.73, 0.20, 0.80, 0.13, 0.14))
        case .reading: (bone(0.33, 0.27, 0.25, 0.20, 0.15), bone(0.67, 0.21, 0.74, 0.14, 0.14))
        case .pencil: (bone(0.44, 0.23, 0.37, 0.14, 0.15), bone(0.80, 0.23, 0.89, 0.17, 0.14))
        case .onBook: (bone(0.33, 0.28, 0.24, 0.20, 0.15), bone(0.70, 0.21, 0.78, 0.14, 0.14))
        case .walking: (bone(0.38, 0.25, 0.30, 0.18, 0.15), bone(0.73, 0.21, 0.80, 0.14, 0.14))
        case .happy: (bone(0.25, 0.28, 0.14, 0.18, 0.19), bone(0.68, 0.24, 0.78, 0.14, 0.18))
        case .calm: (bone(0.25, 0.27, 0.14, 0.18, 0.18), bone(0.70, 0.23, 0.80, 0.14, 0.18))
        case .surprised: (bone(0.30, 0.28, 0.17, 0.20, 0.19), bone(0.71, 0.26, 0.82, 0.17, 0.18))
        case .curious: (bone(0.34, 0.32, 0.25, 0.25, 0.15), bone(0.73, 0.18, 0.80, 0.11, 0.14))
        case .thinking: (bone(0.35, 0.30, 0.26, 0.23, 0.16), bone(0.71, 0.18, 0.79, 0.11, 0.14))
        case .cheer: (bone(0.37, 0.28, 0.30, 0.22, 0.13), bone(0.69, 0.22, 0.73, 0.14, 0.13))
        case .sleeping, .sleepy: (nil, nil)
        }
    }

    private static func body(_ mascot: Mascot) -> RagiRig {
        switch mascot {
        case .front:
            RagiRig(head: bone(0.5, 0.52, 0.55, 0.3, 0.42), tail: bone(0.3, 0.75, 0.12, 0.72, 0.3),
                    eyes: [eye(0.485, 0.35, 0.075, 0.07), eye(0.73, 0.32, 0.075, 0.07)])
        case .waving:
            RagiRig(head: bone(0.55, 0.5, 0.55, 0.28, 0.42), tail: bone(0.3, 0.75, 0.1, 0.72, 0.25),
                    limb: wavingArm,
                    eyes: [eye(0.487, 0.32, 0.075, 0.07), eye(0.713, 0.3, 0.07, 0.07)])
        case .threeQuarter:
            RagiRig(head: bone(0.6, 0.52, 0.62, 0.28, 0.42), tail: bone(0.3, 0.75, 0.1, 0.72, 0.3),
                    eyes: [eye(0.59, 0.345, 0.075, 0.075), eye(0.81, 0.285, 0.055, 0.07)])
        case .reading:
            RagiRig(head: bone(0.5, 0.55, 0.55, 0.3, 0.4), tail: bone(0.3, 0.78, 0.1, 0.75, 0.25),
                    eyes: [eye(0.507, 0.376, 0.07, 0.075), eye(0.74, 0.336, 0.06, 0.07)])
        case .pencil:
            RagiRig(head: bone(0.55, 0.58, 0.55, 0.35, 0.42), tail: bone(0.25, 0.8, 0.08, 0.75, 0.2),
                    arm: bone(0.48, 0.62, 0.6, 0.66, 0.12),
                    eyes: [eye(0.565, 0.42, 0.065, 0.07), eye(0.76, 0.43, 0.06, 0.065)])
        case .onBook:
            RagiRig(head: bone(0.55, 0.55, 0.6, 0.3, 0.42), tail: bone(0.25, 0.75, 0.07, 0.72, 0.22),
                    eyes: [eye(0.54, 0.385, 0.07, 0.075), eye(0.765, 0.35, 0.06, 0.075)])
        case .walking:
            RagiRig(head: bone(0.6, 0.5, 0.66, 0.28, 0.33), tail: bone(0.3, 0.7, 0.1, 0.68, 0.25),
                    eyes: [eye(0.6, 0.32, 0.07, 0.075), eye(0.833, 0.3, 0.045, 0.065)])
        case .happy:
            RagiRig(head: bone(0.5, 0.72, 0.5, 0.4, 0.55),
                    eyes: [eye(0.413, 0.42, 0.085, 0.08), eye(0.69, 0.41, 0.085, 0.08)])
        case .curious:
            RagiRig(head: bone(0.6, 0.6, 0.62, 0.33, 0.4), tail: bone(0.3, 0.82, 0.12, 0.75, 0.25),
                    eyes: [eye(0.555, 0.38, 0.065, 0.075), eye(0.79, 0.324, 0.055, 0.065)])
        case .calm:
            RagiRig(head: bone(0.5, 0.75, 0.5, 0.42, 0.55),
                    eyes: [eye(0.405, 0.44, 0.08, 0.085), eye(0.713, 0.43, 0.08, 0.085)])
        case .surprised:
            RagiRig(head: bone(0.5, 0.75, 0.5, 0.42, 0.55),
                    eyes: [eye(0.387, 0.432, 0.085, 0.085), eye(0.696, 0.432, 0.08, 0.085)])
        case .thinking:
            RagiRig(head: bone(0.55, 0.58, 0.6, 0.33, 0.4), tail: bone(0.3, 0.82, 0.1, 0.78, 0.25),
                    eyes: [eye(0.56, 0.38, 0.065, 0.075), eye(0.775, 0.31, 0.05, 0.065)])
        case .cheer:
            // Kollar havada: iki kol da inişte açılır (23 Aralık 2026). Gözler
            // ızgaralı kırpımdan ölçüldü (23 Kasım 2026).
            RagiRig(head: bone(0.53, 0.5, 0.525, 0.3, 0.33), tail: bone(0.32, 0.72, 0.18, 0.72, 0.2),
                    limb: cheerArm, limbLeft: cheerArmLeft,
                    eyes: [eye(0.5, 0.338, 0.047, 0.05), eye(0.673, 0.298, 0.04, 0.045)])
        case .sleeping, .sleepy:
            RagiRig()
        }
    }
}

private struct RagiHoldsStillKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// Görüntü testleri için: Ragi kımıldamaz, kare her koşuda aynı.
    var ragiHoldsStill: Bool {
        get { self[RagiHoldsStillKey.self] }
        set { self[RagiHoldsStillKey.self] = newValue }
    }
}

/// Canlı Ragi. Reduce Motion, düşük güç modunda ve `still` işinde düz çizim: anlam kaybolmaz,
/// Ragi yerinde durur.
struct RagiPuppet: View {
    let mascot: Mascot
    let width: CGFloat
    let act: RagiAct

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @State private var born = Date()
    @State private var start = Date()
    /// Kutlama ya da tepki oynuyor: akıcı kare hızı. Sonra sakin hıza döner.
    @State private var lively = false
    @State private var seed = Double.random(in: 0...1)

    private var moves: Bool {
        guard act != .still, !reduceMotion, !holdsStill, !ProcessInfo.processInfo.isLowPowerModeEnabled else { return false }
        #if DEBUG
        // UI testleri sürekli hareket eden ekranda durgunluk beklerken takılır.
        if MPDebugLaunch.isDemo && !MPDebugLaunch.ragiStudio { return false }
        #endif
        return true
    }

    var body: some View {
        // Zamanlayıcılar dalın dışında: iş `still`den sevince geçince de baştan
        // başlar (önceden yaprak önceden çizilmişse zıplama görünmeden geçiyordu).
        puppet
            .onChange(of: act) { _, _ in start = Date() }
            .task(id: act) {
                let length = RagiMotion.duration(act)
                lively = length > 0
                guard length > 0 else { return }
                try? await Task.sleep(for: .seconds(length))
                if !Task.isCancelled { lively = false }
            }
    }

    @ViewBuilder
    private var puppet: some View {
        if moves {
            TimelineView(.animation(minimumInterval: lively ? MP.M.RagiBeat.fluid : MP.M.RagiBeat.frame)) { context in
                let f = RagiMotion.frame(act: act, t: max(0, context.date.timeIntervalSince(start)), seed: seed,
                                         ambient: max(0, context.date.timeIntervalSince(born)))
                drawing(blink: f.blink)
                    .modifier(RagiBonesEffect(rig: RagiRig.of(mascot), frame: f, width: width))
                    .scaleEffect(x: 1 - f.breath * 0.5 - f.squash * 0.6,
                                 y: 1 + f.breath + f.squash, anchor: .bottom)
                    .rotationEffect(.radians(f.sway), anchor: .bottom)
                    .rotationEffect(.radians(f.spin))
                    .offset(y: -f.hop * width)
            }
        } else {
            drawing(blink: 0)
        }
    }

    private func drawing(blink: Double) -> some View {
        Image(mascot.assetName)
            .resizable()
            .scaledToFit()
            .frame(width: width)
            .overlay {
                if blink > 0 { RagiEyelids(eyes: RagiRig.of(mascot).eyes, closed: blink) }
            }
    }
}

/// Göz kapakları: göz bandının rengiyle kapanır, altta ince bir kirpik çizgisi kalır.
private struct RagiEyelids: View {
    let eyes: [RagiRig.Eye]
    let closed: Double

    var body: some View {
        Canvas { context, size in
            for eye in eyes {
                let rx = eye.rx * size.width
                let ry = eye.ry * size.width
                let c = CGPoint(x: eye.center.x * size.width, y: eye.center.y * size.height)
                // Kapak yukarıdan iner: yükseklik büyür, merkez yukarıda başlar.
                let height = 2 * ry * closed
                let rect = CGRect(x: c.x - rx, y: c.y - ry, width: 2 * rx, height: height)
                context.fill(Path(ellipseIn: rect), with: .color(MP.C.ragiLid))
                if closed > 0.7 {
                    var lash = Path()
                    lash.move(to: CGPoint(x: c.x - rx * 0.7, y: c.y))
                    lash.addQuadCurve(to: CGPoint(x: c.x + rx * 0.7, y: c.y),
                                      control: CGPoint(x: c.x, y: c.y + ry * 0.45))
                    context.stroke(lash, with: .color(MP.C.ragiLash),
                                   style: StrokeStyle(lineWidth: max(1, size.width * 0.012), lineCap: .round))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct RagiBonesEffect: ViewModifier {
    let rig: RagiRig
    let frame: RagiFrame
    let width: CGFloat

    func body(content: Content) -> some View {
        // Sallanan pati ve kulak çizimin kenarını aşar; pay olmadan ucu kesilirdi.
        let margin = width * 0.1
        return content
            .padding(margin)
            .visualEffect { [rig, frame, width] effect, proxy in
                let area = CGRect(origin: .zero, size: proxy.size).insetBy(dx: margin, dy: margin)
                let (hp, ha) = Self.args(rig.head, frame.head, area)
                let (tp, ta) = Self.args(rig.tail, frame.tail, area)
                let (ap, aa) = Self.args(rig.arm, frame.arm, area)
                let (lp, la) = Self.args(rig.earLeft, -frame.ear, area)
                let (rp, ra) = Self.args(rig.earRight, frame.ear, area)
                let (kp, kr, ke, kc) = Self.args(rig.limb, frame.arm, area)
                let (mp, mr, me, mc) = Self.args(rig.limbLeft, -frame.arm, area)
                return effect.layerEffect(
                    ShaderLibrary.ragiBones(hp, ha, tp, ta, ap, aa, lp, la, rp, ra,
                                            kp, kr, ke, kc, mp, mr, me, mc),
                    maxSampleOffset: CGSize(width: width * 0.25, height: width * 0.25))
            }
            .padding(-margin)
    }

    nonisolated private static func args(_ bone: RagiRig.Bone?, _ angle: Double, _ area: CGRect) -> (Shader.Argument, Shader.Argument) {
        guard let bone else { return (.float3(0, 0, 0), .float3(0, 0, 0)) }
        let pivot = place(bone.pivot, area), center = place(bone.center, area)
        return (.float3(pivot.x, pivot.y, angle), .float3(center.x, center.y, bone.radius * area.width))
    }

    nonisolated private static func args(_ limb: RagiRig.Limb?, _ angle: Double, _ area: CGRect) -> (Shader.Argument, Shader.Argument, Shader.Argument, Shader.Argument) {
        // Boş dizi gölgelendiriciye gitmez; iki sayı "kol yok" demektir.
        guard let limb else { return (.float3(0, 0, 0), .float3(0, 0, 0), .floatArray([0, 0]), .floatArray([0, 0])) }
        let pivot = place(limb.pivot, area)
        let flat = { (points: [CGPoint]) -> [Float] in
            points.flatMap { point -> [Float] in
                let p = place(point, area)
                return [Float(p.x), Float(p.y)]
            }
        }
        return (.float3(pivot.x, pivot.y, limb.turn(angle)),
                .float3(limb.root * area.width, limb.full * area.width, 0.004 * area.width),
                .floatArray(flat(limb.edge)), .floatArray(limb.cover.isEmpty ? [0, 0] : flat(limb.cover)))
    }

    nonisolated private static func place(_ point: CGPoint, _ area: CGRect) -> CGPoint {
        CGPoint(x: area.minX + point.x * area.width, y: area.minY + point.y * area.height)
    }
}
