import SwiftUI

/// Hareket setinin büyük anları (3. aşama, `docs/HAREKET_SETI.md`): zamandan
/// değere saf fonksiyonlar (`MotionSetTests`). Süreler `MP.M`'de; okuyucu
/// ve albüm kendi ekranlarında çizer. Masal sonunun büyük anları `EndingMotion`'da.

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
