import SwiftUI

/// Dolapta giyinme (hareket seti, 2. aşama): seçilen parça yukarıdan iner,
/// kahraman parçanın altında hafifçe çöker ve sevinçle zıplar.
enum HeroPart: Equatable { case top, headwear, glasses }

/// Havadaki parça: tuval biriminde kalan yol ve üstünden çıkan görünüş.
struct HeroFalling: Equatable {
    let part: HeroPart
    let height: CGFloat
    let previous: HeroLook
}

/// Bir giyinme: her seçim yeni bir sayı alır, hareket bir kez oynar.
struct HeroDressing: Equatable {
    let run: Int
    let part: HeroPart
    let previous: HeroLook
}

enum HeroDressMotion {
    struct Frame: Equatable {
        /// Parçanın kalan yolu, 1...0.
        var fall = 0.0
        var pose = MPPose.rest
    }

    static func frame(at t: Double) -> Frame {
        let b = MP.M.DressBeat.self
        guard t < b.total else { return Frame() }
        if t < b.hit {
            // Kahraman yukarı bakıp gerilir, parça hızlanarak iner.
            let ready = 0.03 * MPCurve.easeOut(MPCurve.part(t, from: 0, to: b.crouch))
            return Frame(fall: 1 - MPCurve.easeIn(MPCurve.part(t, from: b.crouch, to: b.hit)),
                         pose: MPPose(scaleX: 1 - ready * 0.6, scaleY: 1 + ready))
        }
        let q = t - b.hit
        var squash = 0.1 * exp(-9 * q) * cos(20 * q)
        var lift = 0.0
        let air = MPCurve.part(t, from: b.jump, to: b.land)
        if air > 0, air < 1 {
            lift = -4 * air * (1 - air) * Double(MP.S.x4)
        } else if air >= 1 {
            squash += 0.07 * exp(-9 * (t - b.land)) * cos(20 * (t - b.land))
        }
        return Frame(pose: MPPose(scaleX: 1 + squash * 0.7, scaleY: 1 - squash, lift: lift))
    }
}

/// Dolabın büyük önizlemesi. Hareketi Azalt'ta parça yerinde belirir.
struct HeroDressingView: View {
    let look: HeroLook
    var backdrop: Color? = nil
    let dressing: HeroDressing?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Parçanın düştüğü yükseklik, tuval biriminde.
    private static let drop: CGFloat = 170

    var body: some View {
        HeroAvatarView(look: look, backdrop: backdrop)
            .keyframeAnimator(initialValue: MP.M.DressBeat.total, trigger: dressing?.run ?? 0) { _, t in
                let frame = reduceMotion ? HeroDressMotion.Frame() : HeroDressMotion.frame(at: t)
                HeroAvatarView(look: look, backdrop: backdrop, falling: falling(frame))
                    .scaleEffect(x: frame.pose.scaleX, y: frame.pose.scaleY, anchor: .bottom)
                    .offset(y: frame.pose.lift)
            } keyframes: { _ in
                KeyframeTrack {
                    MoveKeyframe(0.0)
                    LinearKeyframe(MP.M.DressBeat.total, duration: MP.M.DressBeat.total)
                }
            }
    }

    private func falling(_ frame: HeroDressMotion.Frame) -> HeroFalling? {
        guard let dressing, frame.fall > 0 else { return nil }
        return HeroFalling(part: dressing.part, height: Self.drop * CGFloat(frame.fall), previous: dressing.previous)
    }
}
