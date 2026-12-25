import SwiftUI

/// Hareket setinin ekran anları (3. ve 4. aşama, `docs/HAREKET_SETI.md`).
///
/// Birden çok parçası aynı saate bağlı olan anlar buradadır: `MPClock` geçen
/// süreyi verir, saf fonksiyonlar o süreden bütün değerleri hesaplar
/// (`MotionSetTests`). Süreler `MP.M`'de, çizim ekranda.

// MARK: - Saat

/// Bir anın saati. `run` artınca 0'dan `seconds`'a yürür ve orada kalır.
/// Hiç oynamadıysa içerik son karede durur; `waits` ise ilk karede bekler.
/// Hareketi Azalt'ta ve görüntü testlerinde hep son kare.
struct MPClock<Content: View>: View {
    let run: Int
    let seconds: Double
    var waits = false
    @ViewBuilder let content: (Double) -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    var body: some View {
        if reduceMotion || holdsStill {
            content(seconds)
        } else {
            KeyframeAnimator(initialValue: 0.0, trigger: run) { t in
                content(run == 0 ? (waits ? 0 : seconds) : t)
            } keyframes: { _ in
                KeyframeTrack {
                    MoveKeyframe(0.0)
                    LinearKeyframe(seconds, duration: seconds)
                }
            }
        }
    }
}

/// Metin değişince harf harf yerine zıplar (`MPPopText`); ilk gelişinde durur.
struct MPPopOnChange: View {
    let text: String
    private var length: Double { Double(text.count) * MP.M.SealBeat.letterGap + 0.8 }

    @State private var run = 0

    var body: some View {
        MPClock(run: run, seconds: length) { t in
            MPPopText(text: Text(LocalizedStringKey(text)), time: t)
        }
        .onChange(of: text) { _, _ in run += 1 }
    }
}

extension View {
    /// Saatten hesaplanmış bir duruşu olduğu gibi uygular.
    func mpHeld(_ p: MPPose, anchor: UnitPoint = .center) -> some View {
        scaleEffect(x: p.scaleX, y: p.scaleY, anchor: anchor)
            .rotationEffect(.radians(p.angle), anchor: anchor)
            .offset(y: p.lift)
    }

    /// Görünür olduktan `delay` sonra anı bir kez oynatır.
    func mpPoseOnce(after delay: Double = 0, seconds: Double, anchor: UnitPoint = .center,
                    pose: @escaping (Double) -> MPPose) -> some View {
        modifier(MPPoseOnce(delay: delay, seconds: seconds, anchor: anchor, pose: pose))
    }
}

private struct MPPoseOnce: ViewModifier {
    let delay: Double
    let seconds: Double
    let anchor: UnitPoint
    let pose: (Double) -> MPPose
    @State private var plays = 0

    func body(content: Content) -> some View {
        content
            .mpPose(on: plays, seconds: seconds, anchor: anchor, pose: pose)
            .task {
                guard plays == 0 else { return }
                try? await Task.sleep(for: .seconds(delay))
                if !Task.isCancelled { plays = 1 }
            }
    }
}

// MARK: - Küçük duruşlar

extension MPMoment {
    /// Seçilen yüz: çömelir, zıplar, çerçevesine ezilerek oturur.
    static func leap(at t: Double) -> MPPose {
        let b = MP.M.FaceBeat.self
        guard t > 0, t < b.total else { return .rest }
        if t < b.crouch {
            let down = MPCurve.easeOut(MPCurve.part(t, from: 0, to: b.crouch))
            return MPPose(scaleX: 1 + 0.08 * down, scaleY: 1 - 0.14 * down)
        }
        let air = MPCurve.part(t, from: b.crouch, to: b.land)
        if air < 1 {
            return MPPose(scaleX: 0.95, scaleY: 1.07, lift: -b.height * 4 * air * (1 - air))
        }
        let wobble = exp(-9 * (t - b.land)) * cos(22 * (t - b.land))
        return MPPose(scaleX: 1 + 0.1 * wobble, scaleY: 1 - 0.15 * wobble)
    }

    /// Madalyona düşen harf: yukarıdan hızlanarak iner, ezilip oturur.
    static func drop(at t: Double) -> MPPose {
        let b = MP.M.DropBeat.self
        guard t > 0, t < b.total else { return .rest }
        if t < b.hit {
            let fall = MPCurve.easeIn(MPCurve.part(t, from: 0, to: b.hit))
            return MPPose(scaleX: 0.95, scaleY: 1.08, lift: -b.height * (1 - fall))
        }
        let wobble = exp(-9 * (t - b.hit)) * cos(24 * (t - b.hit))
        return MPPose(scaleX: 1 + 0.16 * wobble, scaleY: 1 - 0.2 * wobble)
    }
}

/// Menü satırının simgesi: her biri kendi hareketiyle bir kez kıpırdar.
struct MPIconMove {
    enum Kind { case hop, swing, stamp }
    let kind: Kind
    let delay: Double

    var seconds: Double {
        switch kind {
        case .hop: MP.M.HopBeat.total
        case .swing: MP.M.bellRing
        case .stamp: MP.M.StampBeat.total
        }
    }

    func pose(_ t: Double) -> MPPose {
        switch kind {
        case .hop: MPMoment.hop(at: t)
        case .swing: MPMoment.bell(at: t)
        case .stamp: MPMoment.stamp(at: t)
        }
    }
}

extension View {
    @ViewBuilder
    func mpIconMove(_ move: MPIconMove?) -> some View {
        if let move {
            mpPoseOnce(after: move.delay, seconds: move.seconds, pose: move.pose)
        } else {
            self
        }
    }
}

// MARK: - Büyütecin arama kutusuna dönüşmesi

private struct SearchGrow: ViewModifier, Animatable {
    /// 0 büyüteç kadar, 1 bütün kutu.
    var open: CGFloat
    var animatableData: CGFloat {
        get { open }
        set { open = newValue }
    }

    func body(content: Content) -> some View {
        content.mask(alignment: .trailing) {
            GeometryReader { geo in
                let small = geo.size.height
                RoundedRectangle(cornerRadius: MPRadius.input + MP.S.x2, style: .continuous)
                    .frame(width: small + max(0, geo.size.width - small) * open)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            // Sert alt kenar ve köşeler maskeye takılmasın.
            .padding(-MP.S.x2)
        }
        .opacity(Double(min(1, open * 4)))
    }
}

extension View {
    /// Yeri hep ayrılmış arama kutusu: `open` olunca aynı biçimde uzar.
    @ViewBuilder
    func mpSearchReveal(_ open: Bool, reduceMotion: Bool) -> some View {
        if reduceMotion {
            opacity(open ? 1 : 0)
        } else {
            modifier(SearchGrow(open: open ? 1 : 0))
        }
    }
}

extension AnyTransition {
    /// Kutu, büyütecin durduğu sağ kenardan sola uzar.
    static var mpSearchGrow: AnyTransition {
        .modifier(active: SearchGrow(open: 0), identity: SearchGrow(open: 1))
    }
}

// MARK: - Kitaplığın boyanması

/// Boya kovasının ve yıldızın bir andaki duruşu. Ölçüler 282'lik tasarım
/// genişliğinde: `x` tepenin ortasından sağa, `up` doruktan yukarı.
struct PaintFrame: Equatable {
    var x = 0.0, up = 0.0
    /// Kovanın eğimi, radyan; 0 dik.
    var tilt = 0.0
    var bucket = 0.0
    /// Akan boyanın kalınlığı, 0...1.
    var stream = 0.0
    var starX = 0.0, starUp = 0.0, spin = 0.0
    var star = 0.0
}

enum PaintMotion {
    /// Üç kitabın tepedeki yeri.
    static let books: [Double] = [-24, 28, 80]
    /// Kovanın dökmeye başladığı ve bitirdiği yer.
    static let from = -56.0, to = 112.0
    static let height = 96.0
    /// Kova eğilince ağzı, ortasından bu kadar sağda.
    static let lip = 17.0

    static func frame(at t: Double) -> PaintFrame {
        let b = MP.M.PaintBeat.self
        guard t > 0, t < b.gone else { return PaintFrame() }
        var f = PaintFrame()
        f.x = from - lip + (to - from) * MPCurve.part(t, from: b.pour, to: b.pourEnd)
        let sink = MPCurve.easeIn(MPCurve.part(t, from: b.pourEnd, to: b.gone))
        f.up = height * MPCurve.jelly(t) * (1 - sink)
        // Yıldız içine düşünce kova bir an çöker.
        if t > b.hit { f.up -= 9 * exp(-9 * (t - b.hit)) * sin(20 * (t - b.hit)) }
        f.bucket = MPCurve.part(t, from: 0, to: 0.08) * (1 - MPCurve.part(t, from: b.gone - 0.12, to: b.gone))
        f.tilt = 1.75 * MPCurve.easeInOut(MPCurve.part(t, from: b.tip, to: b.pour))
            * (1 - MPCurve.easeInOut(MPCurve.part(t, from: b.pourEnd, to: b.gone)))
        f.stream = MPCurve.part(t, from: b.pour - 0.05, to: b.pour + 0.05)
            * (1 - MPCurve.part(t, from: b.pourEnd - 0.05, to: b.pourEnd + 0.05))
        if t < b.hit {
            // Yıldız sayacından (sağ üst) kovaya kavisle.
            let u = MPCurve.easeInOut(MPCurve.part(t, from: 0, to: b.hit))
            f.starX = 112 + (from - lip - 112) * u
            f.starUp = 210 + (height + 20 - 210) * u + 26 * 4 * u * (1 - u)
            f.spin = 2 * .pi * u
            f.star = MPCurve.easeOut(MPCurve.part(t, from: 0, to: 0.12))
        }
        return f
    }

    /// Boyanın tepede ulaştığı yer, 0 (hiç) ... 1 (sonu).
    static func path(at t: Double) -> Double {
        MPCurve.part(t, from: MP.M.PaintBeat.pour, to: MP.M.PaintBeat.pourEnd)
    }

    /// `index`'inci kitabın boyanmış payı, soldan sağa: kova üstünden geçerken.
    static func paint(_ index: Int, at t: Double) -> Double {
        let halfBook = 23.0
        let x = from + (to - from) * path(at: t)
        return MPCurve.part(x, from: books[index] - halfBook, to: books[index] + halfBook)
    }

    /// Boyası biten kitap zıplar.
    static func book(_ index: Int, at t: Double) -> MPPose {
        let b = MP.M.PaintBeat.self
        let reach = (books[index] - from) / (to - from)
        return MPMoment.hop(at: t - b.pour - (b.pourEnd - b.pour) * reach)
    }
}

// MARK: - Yeni bölümün kilidi

struct LockFrame: Equatable {
    var check = MPPose.rest
    var checkShown = true
    /// İlerleme çizgisinin yeni bölüm için uzayan payı.
    var line = 1.0
    /// Kilidin kemeri açılır, sonra kilit düşer ve solar.
    var shake = 0.0
    var fall = 1.0
    var button = 1.0
}

enum LockMotion {
    static func frame(at t: Double) -> LockFrame {
        let b = MP.M.LockBeat.self
        guard t < b.total else { return LockFrame() }
        var f = LockFrame()
        f.checkShown = t >= b.check
        let q = t - b.check
        if q > 0 {
            let wobble = exp(-9 * q) * cos(22 * q)
            f.check = MPPose(scaleX: 1 + 0.3 * wobble, scaleY: 1 + 0.3 * wobble)
        }
        f.line = MPCurve.easeInOut(MPCurve.part(t, from: b.line, to: b.lineEnd))
        let rattle = MPCurve.part(t, from: b.open, to: b.fall)
        let swing: Double = sin(rattle * 4 * Double.pi)
        f.shake = 0.3 * swing * (1 - rattle)
        f.fall = MPCurve.easeIn(MPCurve.part(t, from: b.fall, to: b.button + 0.1))
        f.button = t < b.button ? 0 : MPCurve.jelly(t - b.button)
        return f
    }
}

// MARK: - Ayraç

struct RibbonFrame: Equatable {
    var length = 1.0
    var swing = 0.0
    var line = 1.0
}

enum RibbonMotion {
    static func frame(at t: Double) -> RibbonFrame {
        let b = MP.M.RibbonBeat.self
        guard t < b.total else { return RibbonFrame() }
        let q = max(0, t - b.drop)
        return RibbonFrame(length: MPCurve.jelly(q),
                           swing: 0.22 * exp(-4 * q) * sin(12 * q),
                           line: MPCurve.easeOut(MPCurve.part(t, from: b.line, to: b.lineEnd)))
    }
}

// MARK: - İlk kitap

struct LandingFrame: Equatable {
    /// Yükseklik, kitabın boyuna oran; yukarı eksi.
    var lift = 0.0
    var angle = 0.0
    var scaleX = 1.0, scaleY = 1.0
    var opacity = 1.0
}

enum LandingMotion {
    /// Kitap yukarıdan dönerek gelir, `hit` anında yerine basılır.
    static func frame(at t: Double) -> LandingFrame {
        let b = MP.M.FirstBookBeat.self
        guard t < b.total else { return LandingFrame() }
        if t < b.hit {
            let u = MPCurve.part(t, from: b.start, to: b.hit)
            let fall = MPCurve.easeIn(u)
            return LandingFrame(lift: -1.1 * (1 - fall), angle: -0.5 * (1 - MPCurve.easeInOut(u)),
                                scaleX: 1, scaleY: 1 + 0.06 * u,
                                opacity: MPCurve.part(t, from: b.start, to: b.start + 0.15))
        }
        let q = t - b.hit
        let wobble = exp(-8 * q) * cos(22 * q)
        return LandingFrame(scaleX: 1 + 0.1 * wobble, scaleY: 1 - 0.14 * wobble)
    }
}
