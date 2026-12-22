import SwiftUI

/// Hareket setinin küçük anları (2. aşama, `docs/HAREKET_SETI.md`): basılan
/// damga, zıplayan simge, uzayan yastık, sallanan zil, oturan kart, dönen arma.
///
/// Her an zamandan duruşa saf bir fonksiyondur ve dinlenme duruşuyla başlayıp
/// dinlenme duruşuyla biter; süreler `MP.M`'de. Ekran `mpPose(on:...)` ile oynatır.
struct MPPose: Equatable {
    var scaleX = 1.0, scaleY = 1.0
    /// Punto; yukarı eksi.
    var lift = 0.0
    /// Radyan: düzlemde eğilme ve düşey eksende dönme.
    var angle = 0.0
    var spin = 0.0

    static let rest = MPPose()
}

enum MPMoment {

    /// Seçilen karo: hafifçe kalkar, `StampBeat.hit` anında kâğıda basılır, oturur.
    static func stamp(at t: Double) -> MPPose {
        let b = MP.M.StampBeat.self
        guard t > 0, t < b.total else { return .rest }
        let scale: Double
        if t < b.rise {
            scale = 1 + 0.05 * MPCurve.easeOut(MPCurve.part(t, from: 0, to: b.rise))
        } else if t < b.hit {
            scale = 1.05 - 0.11 * MPCurve.easeIn(MPCurve.part(t, from: b.rise, to: b.hit))
        } else {
            scale = 0.94 + 0.06 * MPCurve.jelly(t - b.hit)
        }
        return MPPose(scaleX: scale, scaleY: scale)
    }

    /// Seçilen sekmenin simgesi: çömelir, zıplar, inince salınır.
    static func hop(at t: Double) -> MPPose {
        let b = MP.M.HopBeat.self
        guard t > 0, t < b.total else { return .rest }
        if t < b.crouch {
            let down = MPCurve.easeOut(MPCurve.part(t, from: 0, to: b.crouch))
            return MPPose(scaleX: 1 + 0.08 * down, scaleY: 1 - 0.12 * down)
        }
        let air = MPCurve.part(t, from: b.crouch, to: b.land)
        if air < 1 {
            return MPPose(scaleX: 0.96, scaleY: 1.06, lift: -b.height * 4 * air * (1 - air))
        }
        let wobble = ring(t - b.land, decay: 10, speed: 24)
        return MPPose(scaleX: 1 + 0.09 * wobble, scaleY: 1 - 0.14 * wobble)
    }

    /// Kayan seçim yastığı: yolda uzar ve incelir, varınca toplanır.
    static func stretch(at t: Double) -> MPPose {
        let b = MP.M.StretchBeat.self
        guard t > 0, t < b.total else { return .rest }
        let pull = sin(.pi * MPCurve.part(t, from: 0, to: b.slide))
        let settle = t < b.slide ? 0 : exp(-10 * (t - b.slide)) * sin(22 * (t - b.slide))
        return MPPose(scaleX: 1 + 0.2 * pull - 0.05 * settle, scaleY: 1 - 0.14 * pull + 0.05 * settle)
    }

    /// Zil: tepesinden asılı, sönerek sallanır.
    static func bell(at t: Double) -> MPPose {
        guard t > 0, t < MP.M.bellRing else { return .rest }
        return MPPose(angle: 0.34 * exp(-4 * t) * sin(2 * .pi * t / 0.26))
    }

    /// Bırakılan kart: yanlardan hafifçe sıkışır, oturur.
    static func settle(at t: Double) -> MPPose {
        guard t > 0, t < MP.M.cardSettle else { return .rest }
        let wave = exp(-6 * t) * sin(15 * t)
        return MPPose(scaleX: 1 - 0.035 * wave, scaleY: 1 + 0.03 * wave)
    }

    /// Kazanılmış arma: kalkar, kendi çevresinde bir tur döner, yüzü çocuğa dönük iner.
    static func spin(at t: Double) -> MPPose {
        let b = MP.M.SpinBeat.self
        guard t > 0, t < b.total else { return .rest }
        let turn = MPCurve.easeInOut(MPCurve.part(t, from: 0, to: b.turn))
        let up = sin(.pi * MPCurve.part(t, from: 0, to: b.turn))
        let wobble = t < b.turn ? 0 : ring(t - b.turn, decay: 9, speed: 22)
        let scale = 1 + 0.12 * up - 0.06 * wobble
        return MPPose(scaleX: scale, scaleY: scale, lift: -b.height * up, spin: 2 * .pi * turn)
    }

    private static func ring(_ q: Double, decay: Double, speed: Double) -> Double {
        exp(-decay * q) * cos(speed * q)
    }
}

// MARK: - Oynatma

extension View {
    /// `trigger` değişince anı bir kez oynatır. Hareketi Azalt'ta ve görüntü
    /// testlerinde hiç kıpırdamaz; anlam her zaman ekranın kendi durumundadır.
    func mpPose<T: Equatable>(on trigger: T, seconds: Double, anchor: UnitPoint = .center,
                              turns: Bool = false,
                              pose: @escaping (Double) -> MPPose) -> some View {
        modifier(MPPosePlayer(trigger: trigger, seconds: seconds, anchor: anchor, turns: turns, pose: pose))
    }

    /// Seçilen karo mühür gibi basılır.
    func mpStamp<T: Equatable>(on trigger: T) -> some View {
        mpPose(on: trigger, seconds: MP.M.StampBeat.total, pose: MPMoment.stamp(at:))
    }

    /// Kazanılmış arma bir tur döner.
    func mpSpin<T: Equatable>(on trigger: T) -> some View {
        mpPose(on: trigger, seconds: MP.M.SpinBeat.total, turns: true, pose: MPMoment.spin(at:))
    }
}

private struct MPPosePlayer<T: Equatable>: ViewModifier {
    let trigger: T
    let seconds: Double
    let anchor: UnitPoint
    /// Yalnızca dönen armada: diğerlerine üç boyutlu katman eklenmez.
    let turns: Bool
    let pose: (Double) -> MPPose

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    func body(content: Content) -> some View {
        let still = reduceMotion || holdsStill
        content.keyframeAnimator(initialValue: 0.0, trigger: trigger) { view, t in
            let p = still ? .rest : pose(t)
            view
                .scaleEffect(x: p.scaleX, y: p.scaleY, anchor: anchor)
                .rotationEffect(.radians(p.angle), anchor: anchor)
                .modifier(Turn(radians: p.spin, on: turns))
                .offset(y: p.lift)
        } keyframes: { _ in
            KeyframeTrack {
                MoveKeyframe(0.0)
                LinearKeyframe(seconds, duration: seconds)
            }
        }
    }

    private struct Turn: ViewModifier {
        let radians: Double
        let on: Bool
        func body(content: Content) -> some View {
            if on {
                content.rotation3DEffect(.radians(radians), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            } else {
                content
            }
        }
    }
}

// MARK: - Sırayla geliş

enum MPArrivalStyle {
    /// Satır ve karo: alttan hafifçe yükselir.
    case rise
    /// Kitap: yukarıdan eğik gelir, rafa oturur.
    case shelf
    /// Damga, taze rozet, yapışan kart: büyükten yerine basılır.
    case stamp
}

extension View {
    /// Öğelerin sırayla gelişi. `once` verilirse o ad uygulama açılışı başına
    /// bir kez oynar; `active` kapalıysa öğe baştan yerindedir.
    func mpArrival(_ index: Int, _ style: MPArrivalStyle = .rise, once: String? = nil,
                   active: Bool = true) -> some View {
        modifier(MPArrival(index: index, style: style, once: once, active: active))
    }
}

private struct MPArrival: ViewModifier {
    let index: Int
    let style: MPArrivalStyle
    let once: String?
    let active: Bool

    @MainActor static var played: Set<String> = []

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @State private var arrived = false

    private var rests: Bool {
        arrived || !active || holdsStill || (once.map { Self.played.contains($0) } ?? false)
    }

    func body(content: Content) -> some View {
        let there = rests
        let moves = !there && !reduceMotion
        content
            .scaleEffect(moves && style == .stamp ? 1.5 : 1)
            .rotationEffect(.degrees(moves ? tilt : 0))
            .offset(y: moves ? start : 0)
            .opacity(there ? 1 : 0)
            .onAppear(perform: arrive)
    }

    private var tilt: Double {
        switch style {
        case .rise: 0
        case .shelf: -6
        case .stamp: -8
        }
    }

    private var start: CGFloat {
        switch style {
        case .rise: MP.S.x4
        case .shelf: -MP.S.x6
        case .stamp: 0
        }
    }

    private func arrive() {
        guard !rests else { arrived = true; return }
        let delay = MP.M.ArrivalBeat.delay(index)
        // Metin satırı jöle taşımaz; kitap, damga ve kart taşır.
        let curve = reduceMotion ? MP.M.easeOut : (style == .rise ? MP.M.spring : MP.M.jelly)
        withAnimation(curve.delay(delay)) { arrived = true }
        guard let once else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(MP.M.ArrivalBeat.window))
            Self.played.insert(once)
        }
    }
}

// MARK: - Basınca geçen karo

/// Dokunuşu adımı geçen seçim karosu: karo basılır, eylem (ve titreşimi)
/// tam vuruş anında gelir. Hareketi Azalt ve VoiceOver'da beklemez.
struct MPStampButton<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var stamps = 0
    @State private var pending: Task<Void, Never>?

    var body: some View {
        Button {
            pending = MPStampTap.run(still: reduceMotion || voiceOver, stamp: { stamps += 1 }, action: action)
        } label: {
            label().mpStamp(on: stamps)
        }
        .buttonStyle(MPPressStyle())
        // Vuruştan önce sayfadan çıkıldıysa seçim yapılmaz.
        .onDisappear { pending?.cancel() }
    }
}

@MainActor
enum MPStampTap {
    /// Vuruş beklenirken ikinci karoya dokunmak yok sayılır.
    private static var busy = false

    static func run(still: Bool, stamp: () -> Void, action: @escaping () -> Void) -> Task<Void, Never>? {
        guard !still else { action(); return nil }
        guard !busy else { return nil }
        busy = true
        stamp()
        return Task { @MainActor in
            try? await Task.sleep(for: .seconds(MP.M.StampBeat.hit))
            busy = false
            guard !Task.isCancelled else { return }
            action()
        }
    }
}

// MARK: - Altını çizen kalem

extension View {
    /// Kelimenin altını soldan sağa bir kalem çizer.
    func mpPenUnderline(_ on: Bool, color: Color) -> some View {
        overlay(alignment: .bottom) {
            PenLine()
                .trim(from: 0, to: on ? 1 : 0)
                .stroke(color, style: StrokeStyle(lineWidth: MP.E.width, lineCap: .round, lineJoin: .round))
                .frame(height: MP.S.x1)
                .offset(y: MP.S.x1)
                .opacity(on ? 1 : 0)
                .animation(MP.M.gated(on ? MP.M.pen(MP.M.underline) : MP.M.easeOut), value: on)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// Elle çekilmiş çizgi: düz değil, hafif dalgalı.
private struct PenLine: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY))
        p.addCurve(to: CGPoint(x: rect.maxX, y: rect.midY),
                   control1: CGPoint(x: rect.minX + rect.width * 0.35, y: rect.minY - rect.height * 0.4),
                   control2: CGPoint(x: rect.minX + rect.width * 0.65, y: rect.maxY + rect.height * 0.4))
        return p
    }
}

/// Favori kitabın kumaş ayracı: ucu çatallı şerit.
struct MPRibbonShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - rect.width * 0.5))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
