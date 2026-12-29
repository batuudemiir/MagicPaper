import SwiftUI

/// Çocuk moduna dönüş: ışık çekilir, kapı kapanır, kilit oturur, fenerler söner;
/// sahne Profil'in tepesindeki kapıya küçülür. Kapı görünmüyorsa solar.
struct ParentDoorClosing: View {
    /// Tepedeki kapının ekrandaki yeri; `.zero` ise küçülmez.
    let card: CGRect
    let onCovered: () -> Void
    let onDone: () -> Void
    @State private var run = 0

    var body: some View {
        GeometryReader { geo in
            let bounds = geo.frame(in: .global)
            MPClock(run: run, seconds: MP.M.DoorShutBeat.total, waits: true) { t in
                let f = DoorMotion.closing(at: t)
                ParentDoorStage(scene: DoorScene(frame: f))
                    .opacity(run == 0 ? 0 : (t < MP.M.DoorShutBeat.cover ? f.veil : 1))
                    .frame(width: bounds.width, height: bounds.height)
                    .modifier(ParentDoorShrink(amount: f.shrink, card: card))
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .accessibilityHidden(true)
        .task {
            typealias B = MP.M.DoorShutBeat
            run = 1
            try? await Task.sleep(for: .seconds(B.cover))
            guard !Task.isCancelled else { return }
            onCovered()
            try? await Task.sleep(for: .seconds(B.closeEnd - B.cover))
            guard !Task.isCancelled else { return }
            MPHaptics.tap()
            try? await Task.sleep(for: .seconds(B.total - B.closeEnd))
            if !Task.isCancelled { onDone() }
        }
    }
}

/// Kapı sahnesinin Profil'in tepesindeki kapıya küçülmesi (`amount` 1) ve ondan ekrana
/// büyümesi (0). Kapı kendi yerine gider, ekran kapının yuvarlağına kısılır.
struct ParentDoorShrink: ViewModifier, Animatable {
    var amount: Double
    let card: CGRect

    var animatableData: Double {
        get { amount }
        set { amount = newValue }
    }

    func body(content: Content) -> some View {
        GeometryReader { geo in
            let bounds = geo.frame(in: .global)
            let hole = window(amount, in: bounds)
            content
                .frame(width: bounds.width, height: bounds.height)
                .scaleEffect(1 - (1 - ProfileHillScene.doorScale) * amount * (card == .zero ? 0 : 1),
                             anchor: UnitPoint(x: 0.5, y: 316 / DoorStageLayout.height))
                .offset(slide(amount, in: bounds))
                .mask {
                    RoundedRectangle(cornerRadius: min(hole.width, hole.height) / 2 * amount, style: .continuous)
                        .frame(width: hole.width, height: hole.height)
                        .position(x: hole.midX, y: hole.midY)
                }
                .opacity(1 - MPCurve.part(amount, from: card == .zero ? 0 : 0.8, to: 1))
        }
    }

    /// Ekrandan kapıya kısılan pencere.
    private func window(_ u: Double, in bounds: CGRect) -> CGRect {
        guard card != .zero else { return CGRect(origin: .zero, size: bounds.size) }
        let end = card.offsetBy(dx: -bounds.minX, dy: -bounds.minY)
        func mix(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * CGFloat(u) }
        return CGRect(x: mix(0, end.minX), y: mix(0, end.minY),
                      width: mix(bounds.width, end.width), height: mix(bounds.height, end.height))
    }

    private func slide(_ u: Double, in bounds: CGRect) -> CGSize {
        guard card != .zero else { return .zero }
        let door = DoorStageLayout(size: bounds.size).door(lift: 0)
        let target = CGPoint(x: card.midX - bounds.minX, y: card.midY - bounds.minY)
        return CGSize(width: (target.x - door.x) * u, height: (target.y - door.y) * u)
    }
}

/// Başlık ve tuşlar kapı ekranı doldururken gelir, küçülmeye başlar başlamaz gider:
/// yoksa karttan büyüyen pencerenin dışında, Profil'in üstünde asılı dururlar.
struct ParentDoorControlsFade: ViewModifier, Animatable {
    var amount: Double

    var animatableData: Double {
        get { amount }
        set { amount = newValue }
    }

    func body(content: Content) -> some View {
        content.opacity(1 - MPCurve.part(amount, from: 0, to: 0.12))
    }
}

/// Odaya ışığın içinden girildi: ışık odanın üstünde bir kez solar.
struct ParentLightCurtain: View {
    @State private var gone = false

    var body: some View {
        MP.C.Room.light
            .ignoresSafeArea()
            .opacity(gone ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear { withAnimation(MP.M.slow) { gone = true } }
    }
}
