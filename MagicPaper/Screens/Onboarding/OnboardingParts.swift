import SwiftUI
import StoryEngine

// İlk açılışın küçük parçaları: tepenin arkasını gizleyen kesik, uçan harf,
// yaş pastaları ve arkadaş çarkı. Hepsi yalnızca `OnboardingView`de.

/// Tepenin üstünde kalan alan: Ragi tepenin ardındayken onunla kırpılır.
struct AboveHill: Shape {
    var top: CGFloat
    let geometry: HillGeometry
    /// Ragi tepeye çıktı: kırpma kalkar.
    let open: Bool

    var animatableData: CGFloat {
        get { top }
        set { top = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let whole = Path(rect)
        guard !open else { return whole }
        let r = geometry.radius
        let hill = Path(ellipseIn: CGRect(x: rect.midX - r, y: rect.minY + top, width: r * 2, height: r * 2))
        return whole.subtracting(hill)
    }
}

/// Yazılan harf alandan kalkıp kitabın etiketine uçar.
struct FlyingLetter: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let from: CGPoint
    let to: CGPoint

    static let flight = 0.36
}

struct FlyingLetterView: View {
    let letter: FlyingLetter

    var body: some View {
        Text(verbatim: letter.text)
            .mpText(.page)
            .foregroundStyle(MP.C.introNight)
            .keyframeAnimator(initialValue: 0.0, repeating: false) { view, u in
                view
                    .scaleEffect(1 + 0.6 * 4 * u * (1 - u))
                    .rotationEffect(.degrees((1 - u) * 28))
                    .position(x: letter.from.x + (letter.to.x - letter.from.x) * u,
                              y: letter.from.y + (letter.to.y - letter.from.y) * u - 70 * 4 * u * (1 - u))
            } keyframes: { _ in
                CubicKeyframe(1, duration: FlyingLetter.flight)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Dört yaş aralığı dört pasta: seçilince mumlar yaş kadar, sırayla yanar.
struct AgeCakes: View {
    let bands: [AgeBand]
    let selected: AgeBand?
    var animated = true
    let onSelect: (AgeBand) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: MP.S.x4), GridItem(.flexible())], spacing: MP.S.x4) {
            ForEach(bands, id: \.self) { band in
                let isOn = band == selected
                Button { onSelect(band) } label: {
                    VStack(spacing: MP.S.x1) {
                        CandleCake(candles: band.lowerBound, lit: isOn, animated: animated)
                            .frame(height: 44)
                        Text("\(band.lowerBound)-\(band.upperBound) yaş")
                            .mpText(.cardTitle)
                            .foregroundStyle(MP.C.introInk)
                    }
                    .padding(.vertical, MP.S.x3)
                    .frame(maxWidth: .infinity, minHeight: MPSize.minTouchHero)
                    .background(isOn ? MP.C.introYellow : MP.C.introPaper,
                                in: RoundedRectangle(cornerRadius: MP.R.button, style: .continuous))
                }
                .buttonStyle(MPChunkyPressStyle(edge: isOn ? MP.C.World.edgeYellow : MP.C.World.edgeLilac))
                .accessibilityLabel(Text("\(band.lowerBound)-\(band.upperBound) yaş"))
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityIdentifier("onboarding.age.\(band.lowerBound)")
            }
        }
    }
}

private struct CandleCake: View {
    let candles: Int
    let lit: Bool
    let animated: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var burning = 0

    private static let cakeWidth: CGFloat = 100
    private static let candleWidth: CGFloat = 12

    private var moving: Bool { animated && !reduceMotion }

    /// Mumlar pastanın üstünde kalır: sayı arttıkça sıklaşır.
    private var candleSpacing: CGFloat {
        guard candles > 1 else { return 0 }
        let room = Self.cakeWidth - MP.S.x2 - Self.candleWidth * CGFloat(candles)
        return min(MP.S.x1, room / CGFloat(candles - 1))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: candleSpacing) {
                ForEach(0..<candles, id: \.self) { index in
                    let on = lit && (index < burning || !moving)
                    VStack(spacing: 1) {
                        IntroSparkle()
                            .fill(lit ? MP.C.introPaper : MP.C.introYellow)
                            .frame(width: Self.candleWidth, height: Self.candleWidth)
                            .scaleEffect(on ? 1 : 0, anchor: .bottom)
                        Capsule().fill(MP.C.World.candle).frame(width: 4, height: 14)
                    }
                }
            }
            RoundedRectangle(cornerRadius: MP.R.xs, style: .continuous)
                .fill(MP.C.World.lilac)
                .frame(width: Self.cakeWidth, height: 16)
                .overlay(alignment: .top) {
                    Capsule().fill(MP.C.World.stem).frame(height: 6)
                }
        }
        .animation(moving ? MP.M.Hill.jelly : nil, value: burning)
        .accessibilityHidden(true)
        .task(id: lit) {
            guard lit, moving else { burning = 0; return }
            for index in 1...max(candles, 1) {
                do { try await Task.sleep(for: .milliseconds(index == 1 ? 90 : 60)) } catch { return }
                burning = index
            }
        }
    }
}

/// Arkadaş çarkı: tepe parmakla döner, arkadaşlar sırayla öne gelir. Dizin sınırsızdır,
/// liste başa sarar.
struct FriendWheel: Equatable {
    /// İki arkadaş arasındaki açı (radyan).
    static let gap = 0.31

    var friends: [WorldFriend] = []
    /// Ortadaki arkadaşın sırası.
    var index = 0
    /// Parmağın payı, arkadaş cinsinden.
    var pull = 0.0

    var position: Double { Double(index) + pull }
    /// Tepenin çarkla birlikte döndüğü açı.
    var angle: Double { (position - Double(start)) * Self.gap }
    private(set) var start = 0

    init(friends: [WorldFriend] = [], first: WorldFriend = .kestane) {
        self.friends = friends
        start = friends.firstIndex(of: first) ?? 0
        index = start
    }

    func friend(at i: Int) -> WorldFriend? {
        guard !friends.isEmpty else { return nil }
        return friends[((i % friends.count) + friends.count) % friends.count]
    }

    var chosen: WorldFriend { friend(at: index) ?? .kestane }

    /// Ortadaki ve iki yanındaki ikişer sıra: ekrana girebilecek olanlar.
    var visible: [Int] { friends.isEmpty ? [] : Array((index - 2)...(index + 2)) }
}
