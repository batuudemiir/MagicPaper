import SwiftUI

/// Hareket setinin büyük anları (3. aşama, `docs/HAREKET_SETI.md`): zamandan
/// değere saf fonksiyonlar (`MotionSetTests`). Süreler `MP.M`'de; sahne
/// `MPMomentStage`, okuyucu ve albüm kendi ekranlarında çizer.

// MARK: - Masal hazır

struct ReadyFrame: Equatable {
    /// Kapalı kitap: titrer, içine çekilir.
    var closed = 0.0
    var closedScale = 1.0
    var shake = 0.0
    /// Işığın kitaba toplanması, 0 (uzakta) ... 1 (içinde).
    var gather = 1.0
    /// Kâğıt parlaması, 0...1.
    var flash = 1.0
    var cover = 1.0
}

enum ReadyMotion {
    static func frame(at t: Double) -> ReadyFrame {
        let b = MP.M.ReadyBeat.self
        guard t < b.total else { return ReadyFrame() }
        var f = ReadyFrame()
        if t < b.burst {
            // Üç titreme, her biri öncekinden güçlü; sonra kitap içine çekilir.
            let u = MPCurve.part(t, from: 0, to: b.shrink)
            let pull = MPCurve.easeIn(MPCurve.part(t, from: b.shrink, to: b.burst))
            f.closed = MPCurve.easeOut(MPCurve.part(t, from: 0, to: 0.2))
            f.closedScale = (0.62 + 0.12 * u) * (1 - 0.35 * pull)
            let tremble: Double = sin(6 * Double.pi * u)
            f.shake = 0.12 * u * tremble * (1 - pull)
            f.gather = MPCurve.easeIn(MPCurve.part(t, from: 0.1, to: b.burst))
            f.flash = 0
            f.cover = 0
            return f
        }
        f.flash = MPCurve.easeOut(MPCurve.part(t, from: b.burst, to: b.burst + 0.5))
        f.cover = 0.45 + 0.55 * MPCurve.jelly(t - b.burst)
        return f
    }
}

// MARK: - Büyük anların ortak vuruşu

struct BigFrame: Equatable {
    /// Büyük parça, vuruştan sonra jöleyle oturur.
    var hero = 1.0
    var punch = 1.0
    var shock = 1.0
    var titleTime = 100.0
    var ragi = 1.0
    var detail = 1.0
    var button = 1.0
}

enum BigMotion {
    static func frame(at t: Double) -> BigFrame {
        let b = MP.M.BigBeat.self
        guard t < b.total else { return BigFrame() }
        let q = t - b.hit
        return BigFrame(hero: q < 0 ? 0 : 0.5 + 0.5 * MPCurve.jelly(q),
                        punch: q < 0 ? 1 : 1 + 0.045 * exp(-9 * q),
                        shock: MPCurve.easeOut(MPCurve.part(q, from: 0, to: 0.5)),
                        titleTime: max(0, t - b.title),
                        ragi: MPCurve.jelly(t - b.ragi),
                        detail: MPCurve.easeOut(MPCurve.part(t, from: b.detail, to: b.detail + 0.3)),
                        button: MPCurve.easeOut(MPCurve.part(t, from: b.button, to: b.button + 0.3)))
    }

    /// Halkada dönüp ortada birleşen parçalar: beş kitap ya da katın yıldızları.
    /// Konum halkanın yarıçapına oran.
    static func gather(_ index: Int, of count: Int, at t: Double) -> (x: Double, y: Double, angle: Double, scale: Double) {
        let b = MP.M.BigBeat.self
        let shown = MPCurve.jelly(t - Double(index) * b.stagger)
        let pull = MPCurve.easeIn(MPCurve.part(t, from: b.pull, to: b.hit))
        let slot: Double = Double(index) / Double(max(count, 1))
        let turn: Double = (slot + pull - 0.25) * 2 * Double.pi
        let reach = 1 - pull
        return (cos(turn) * reach, sin(turn) * reach, 0.5 * sin(2 * .pi * pull),
                t < b.hit ? shown * (1 - 0.45 * pull) : 0)
    }

    /// Kat yıldızlarını birleştiren çizginin çizilen payı.
    static func line(at t: Double) -> Double {
        let b = MP.M.BigBeat.self
        return MPCurve.easeInOut(MPCurve.part(t, from: b.lineStart, to: b.pull))
    }

    /// 49'un 50'ye yuvarlanışı, 0...1; vuruşta tam oturur.
    static func roll(at t: Double) -> Double {
        let b = MP.M.BigBeat.self
        return MPCurve.easeIn(MPCurve.part(t, from: b.pull, to: b.hit))
    }

    /// Geçitteki kitap: sırayla gelir, vuruştan sonra bir dalgada zıplar.
    static func parade(_ index: Int, at t: Double) -> MPPose {
        let b = MP.M.BigBeat.self
        guard t < b.total else { return .rest }
        let start = Double(index) * b.stagger
        if t < b.hit {
            let up = MPCurve.jelly(t - start)
            return MPPose(scaleX: up, scaleY: up)
        }
        return MPMoment.hop(at: t - b.hit - start)
    }
}

// MARK: - Yapışan çıkartma

struct StickFrame: Equatable {
    var scale = 1.0
    var angle = 0.0
    var lift = 0.0
    var opacity = 1.0
    /// Geç oturan kenar, radyan: 0 yapışık.
    var peel = 0.0
    /// Üstünden geçen ışık, 0...1; uçlarda görünmez.
    var shine = 1.0
}

enum StickMotion {
    static func frame(at t: Double) -> StickFrame {
        let b = MP.M.StickBeat.self
        guard t < b.total else { return StickFrame() }
        if t < b.hit {
            let u = MPCurve.easeIn(MPCurve.part(t, from: b.start, to: b.hit))
            return StickFrame(scale: 1.8 - 0.8 * u, angle: 0.4 * (1 - u), lift: -160 * (1 - u),
                              opacity: MPCurve.part(t, from: b.start, to: b.start + 0.12),
                              peel: 0.9, shine: 0)
        }
        let q = t - b.hit
        let wobble: Double = exp(-9 * q) * cos(22 * q)
        let edge: Double = exp(-6 * q) * max(0, cos(5 * q))
        return StickFrame(scale: 1 + 0.08 * wobble,
                          peel: 0.9 * edge,
                          shine: MPCurve.part(t, from: b.shine, to: b.total))
    }
}

// MARK: - Haritaya düşen iğne

struct PinFrame: Equatable {
    var path = 1.0
    var lift = 0.0
    var scaleY = 1.0
    /// Yol ve iğne an bitince çekilir; yer renkli kalır.
    var marks = 0.0
    var color = 1.0
}

enum PinMotion {
    static func frame(at t: Double) -> PinFrame {
        let b = MP.M.PinBeat.self
        guard t < b.total else { return PinFrame() }
        let fall = MPCurve.easeIn(MPCurve.part(t, from: b.drop, to: b.hit))
        let q = t - b.hit
        let squash: Double = exp(-9 * q) * cos(24 * q)
        return PinFrame(path: MPCurve.easeInOut(MPCurve.part(t, from: b.start, to: b.drop)),
                        lift: -120 * (1 - fall),
                        scaleY: q < 0 ? 1.1 : 1 - 0.3 * squash,
                        marks: 1 - MPCurve.part(t, from: b.fade, to: b.total),
                        color: MPCurve.easeInOut(MPCurve.part(t, from: b.hit, to: b.fade)))
    }
}

// MARK: - Açılan kapak

struct CoverOpenFrame: Equatable {
    /// Kapağın sırtından dönüşü, 0 kapalı ... 1 açık.
    var turn = 1.0
    var scale = 1.0
    /// Kapağın ve arkasındaki kâğıdın görünürlüğü.
    var opacity = 0.0
    /// Akşam kitabından sızan ışık.
    var glow = 0.0
}

enum CoverOpenMotion {
    static func seconds(evening: Bool) -> Double {
        evening ? MP.M.CoverOpenBeat.evening : MP.M.CoverOpenBeat.day
    }

    /// `u`: anın geçen payı, 0...1.
    static func frame(at u: Double) -> CoverOpenFrame {
        guard u < 1 else { return CoverOpenFrame() }
        let hold = MP.M.CoverOpenBeat.hold
        let open = MPCurve.easeInOut(MPCurve.part(u, from: hold, to: 0.92))
        return CoverOpenFrame(turn: open, scale: 1 + 0.12 * open,
                              opacity: 1 - MPCurve.part(u, from: 0.72, to: 1),
                              glow: sin(.pi * MPCurve.part(u, from: hold * 0.5, to: 1)))
    }
}
