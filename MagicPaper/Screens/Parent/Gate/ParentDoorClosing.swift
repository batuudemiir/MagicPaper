import SwiftUI

/// Çocuk moduna dönüş: ışık çekilir, kapı kapanır, kilit oturur, fenerler söner;
/// sahne Profil'deki kapı kartına küçülür. Kart görünmüyorsa solar.
struct ParentDoorClosing: View {
    /// Kartın ekrandaki yeri; `.zero` ise küçülmez.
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

/// Kapı sahnesinin Profil'deki karta küçülmesi (`amount` 1) ve karttan ekrana büyümesi
/// (0). Kapı kartın sol ucundaki yerine gider, ekran kartın biçimine kısılır.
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
                .scaleEffect(1 - 0.72 * amount * (card == .zero ? 0 : 1),
                             anchor: UnitPoint(x: 0.5, y: 316 / DoorStageLayout.height))
                .offset(slide(amount, in: bounds))
                .mask {
                    RoundedRectangle(cornerRadius: MP.R.button * amount, style: .continuous)
                        .frame(width: hole.width, height: hole.height)
                        .position(x: hole.midX, y: hole.midY)
                }
                .opacity(1 - MPCurve.part(amount, from: card == .zero ? 0 : 0.8, to: 1))
        }
    }

    /// Ekrandan karta kısılan pencere.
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
        // Kartın kapısı sol uçta.
        let target = CGPoint(x: card.minX - bounds.minX + ParentDoorCard.doorWidth / 2, y: card.midY - bounds.minY)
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

/// Profil'deki "Büyükler için" kartı: tepenin kapısı küçük hâliyle. Ebeveyn
/// odasının çocuk alanındaki tek girişi (karar: 14 Kasım ve 23 Aralık 2026).
struct ParentDoorCard: View {
    static let doorWidth: CGFloat = 104

    let onFrame: (CGRect) -> Void
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: action) {
            HStack(spacing: 0) {
                if !typeSize.isAccessibilitySize { door }
                VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                    Text("Büyükler için").mpText(.section)
                    Text("Okuma özeti, ayarlar ve abonelik").mpText(.supporting)
                }
                .foregroundStyle(MP.C.Room.white)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, MPSpacing.lg)
                .padding(.leading, typeSize.isAccessibilitySize ? MPSpacing.lg : MPSpacing.sm)
                Spacer(minLength: MPSpacing.sm)
                MPIcon("chevron.right", size: MP.G.sm, weight: .semibold)
                    .foregroundStyle(MP.C.Room.white)
                    .padding(.trailing, MPSpacing.lg)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MP.C.Room.hillNight)
            .clipShape(RoundedRectangle(cornerRadius: MP.R.button, style: .continuous))
        }
        .buttonStyle(MPChunkyPressStyle(edge: MP.C.Room.edgeNight))
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { onFrame($0) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Face ID ya da büyük şifresiyle açılır")
    }

    private var door: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(MP.C.Room.night))
            let u = size.width / Self.doorWidth
            let c = context.placed(size.width / 2, size.height / 2, scaleX: u)
            for (x, y, r) in [(-40.0, -28.0, 3.5), (36, -32, 4.5), (44, -6, 2.5)] { c.star(x, y, r, MP.C.introStar) }
            c.dot(0, 190, 196, MP.C.Room.hillNight)
            RoomArt.door(c.placed(0, 6, scaleX: 0.4), frame: DoorFrame())
        }
        .frame(width: Self.doorWidth)
        .frame(minHeight: MPSize.minTouchHero + MPSpacing.xl)
        .accessibilityHidden(true)
    }
}

#Preview("Kapı kartı") {
    ParentDoorCard(onFrame: { _ in }, action: {}).padding(MPSpacing.screenH)
}
