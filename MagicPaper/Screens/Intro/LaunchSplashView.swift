import SwiftUI

/// Açılış perdesi (17 Aralık 2026, Batuhan: "splash sadece mor bir ekran, hiçbir şey
/// yok"). Tanıtım sayfalarının diliyle: tek doygun mor, sarı hilal, yaylanan
/// parıltılar, dev Baloo yazı, kenardan taşan Ragi.
///
/// Sistemin lansman ekranı (`Info.plist` → `UILaunchScreen`: `Colors/actionPrimary`
/// + `LaunchMoon`) bu görünümün ilk karesiyle aynıdır: aynı mor, ekranın tam
/// ortasında aynı boyda ve eğiklikte hilal. Uygulama açılınca hilal yerinden
/// kıpırdamadan canlanır; ek bir "yükleniyor" anı yok.
///
/// Sıra: hilalin ışığı açılır ve parıltılar sırayla yanar → hilal yukarı süzülür,
/// "MagicPaper" ve alt yazı yükselir → Ragi sağ alttan el sallayarak çıkar.
/// Reduce Motion: hepsi tek çapraz geçişle belirir; kayma, yaylanma yok.
struct LaunchSplashView: View {
    /// Hilal çapı (pt). `Tools/make_launch_moon.py` ile aynı; değişirse ikisi birlikte.
    static let moon: CGFloat = 150
    /// Hilalin eğikliği; lansman görselindeki ile aynı.
    static let tilt: Double = -12

    let reduceMotion: Bool

    @State private var lit = false
    @State private var titled = false
    @State private var ragiOut = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var compact: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let d = Self.moon
            // Yazı gelince hilal biraz yukarı çıkar ki ikisi birlikte ortada dursun.
            let lift: CGFloat = titled && !reduceMotion ? -d * 0.42 : 0
            let ragi = min(size.width * 0.46, 210)

            ZStack {
                MP.C.introPurple

                ZStack {
                    Circle()
                        .fill(MP.C.introMoon.opacity(0.16))
                        .frame(width: d * 1.9, height: d * 1.9)
                        .scaleEffect(lit ? 1 : 0.5)
                        .opacity(lit ? 1 : 0)
                    Circle()
                        .fill(MP.C.introMoon.opacity(0.1))
                        .frame(width: d * 2.7, height: d * 2.7)
                        .scaleEffect(lit ? 1 : 0.5)
                        .opacity(lit ? 1 : 0)
                        .animation(reduceMotion ? .easeOut(duration: 0.2) : MP.M.slow.delay(0.12), value: lit)
                    IntroMoon(diameter: d)
                        .rotationEffect(.degrees(Self.tilt + (lit && !reduceMotion ? 4 : 0)))
                        .scaleEffect(lit && !reduceMotion ? 1.04 : 1)
                    ForEach(0..<6) { index in
                        sparkle(index, d: d)
                    }
                }
                .position(x: size.width / 2, y: size.height / 2 + lift)
                .animation(reduceMotion ? .easeOut(duration: 0.2) : MP.M.pop, value: lit)
                .animation(reduceMotion ? .easeOut(duration: 0.2) : MP.M.slow, value: titled)

                VStack(spacing: MPSpacing.xs) {
                    Text(verbatim: "MagicPaper")
                        .font(MP.F.introDisplay(compact))
                        .tracking(MP.tightTracking(54) * 2)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .foregroundStyle(MP.C.introPaper)
                        .modifier(SplashRise(shown: titled, delay: 0, reduceMotion: reduceMotion))
                    Text("Her çocuğun kendi masal dünyası")
                        .mpText(.cardTitle)
                        .foregroundStyle(MP.C.introPaper.opacity(0.86))
                        .multilineTextAlignment(.center)
                        .modifier(SplashRise(shown: titled, delay: 0.1, reduceMotion: reduceMotion))
                }
                .padding(.horizontal, MPSpacing.screenH)
                .frame(width: size.width)
                .position(x: size.width / 2, y: size.height / 2 + d * 0.62)

                MascotImage(mascot: .waving, width: ragi)
                    .rotationEffect(.degrees(-8))
                    .position(x: size.width - ragi * 0.34,
                              y: size.height - ragi * 0.42 + (ragiOut || reduceMotion ? 0 : ragi * 1.1))
                    .opacity(ragiOut ? 1 : 0)
                    .animation(reduceMotion ? .easeOut(duration: 0.2) : MP.M.pop, value: ragiOut)
                    .accessibilityHidden(true)
            }
            .frame(width: size.width, height: size.height)
        }
        .ignoresSafeArea()
        .task { await play() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "MagicPaper"))
        .allowsHitTesting(false)
    }

    private func sparkle(_ index: Int, d: CGFloat) -> some View {
        // Hilalin çevresinde, ağzının açık olduğu sağ üste ağırlık veren bir yay.
        let angles: [Double] = [-70, -25, 15, 160, 205, 115]
        let radii: [CGFloat] = [1.0, 0.92, 1.05, 0.98, 0.9, 1.08]
        let sizes: [CGFloat] = [28, 16, 20, 14, 18, 12]
        let angle = angles[index] * .pi / 180
        let r = d * radii[index]
        return IntroSparkle()
            .fill(index.isMultiple(of: 2) ? MP.C.introStar : MP.C.introPaper)
            .frame(width: sizes[index], height: sizes[index])
            .scaleEffect(lit ? 1 : 0)
            .rotationEffect(.degrees(lit ? 0 : -60))
            .offset(x: cos(angle) * r, y: sin(angle) * r)
            .animation(reduceMotion ? .easeOut(duration: 0.2) : MP.M.pop.delay(0.18 + Double(index) * 0.07), value: lit)
    }

    private func play() async {
        // İlk kare lansman ekranıyla aynı kalsın: bir kare bekle, sonra canlan.
        await Task.yield()
        lit = true
        if reduceMotion {
            titled = true
            ragiOut = true
            return
        }
        do { try await Task.sleep(for: .milliseconds(320)) } catch { return }
        titled = true
        do { try await Task.sleep(for: .milliseconds(220)) } catch { return }
        ragiOut = true
    }
}

/// Uygulamanın üstünde açılış perdesi: perde oynar, sonra hilal büyüyerek
/// çekilir ve altında hazır bekleyen ekran görünür. Her soğuk açılışta bir kez.
struct LaunchSplashCurtain: ViewModifier {
    let enabled: Bool
    @State private var visible: Bool
    @State private var leaving = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(enabled: Bool) {
        self.enabled = enabled
        _visible = State(initialValue: enabled)
    }

    func body(content: Content) -> some View {
        content.overlay {
            if visible {
                LaunchSplashView(reduceMotion: reduceMotion)
                    .scaleEffect(leaving && !reduceMotion ? 1.08 : 1)
                    .opacity(leaving ? 0 : 1)
                    .task { await hold() }
                    .transition(.identity)
            }
        }
    }

    private func hold() async {
        do { try await Task.sleep(for: .milliseconds(reduceMotion ? 700 : 1350)) } catch { return }
        withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : MP.M.slow) { leaving = true }
        do { try await Task.sleep(for: .milliseconds(450)) } catch { return }
        visible = false
    }
}

extension View {
    /// Açılış perdesi (`LaunchSplashView`). İlk kurulumda tanıtım kendi açılışını
    /// aynı perdeyle oynar; orada `enabled` false verilir.
    func launchSplash(enabled: Bool) -> some View {
        modifier(LaunchSplashCurtain(enabled: enabled))
    }
}

private struct SplashRise: ViewModifier {
    let shown: Bool
    let delay: Double
    let reduceMotion: Bool
    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 28)
            .animation(reduceMotion ? .easeOut(duration: 0.2) : MP.M.pop.delay(delay), value: shown)
    }
}
