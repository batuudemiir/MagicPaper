import SwiftUI
import StoryEngine

/// Masal türünün resmi (25 Aralık 2026, Batuhan: eski boyalı üç resim güzel gelmiyordu).
/// Tepe dünyasının şekilleri, tek büyük özne: yorganın altında uyuyan ay, uğur böceğine
/// bakan büyüteç, yükselen balon. Üç katman; yalnızca özne kıpırdar.
/// Verilen yeri doldurur. Çizimin kaynağı: `Tools/mode_scenes`.
struct ModeScene: View {
    let mode: StoryMode
    /// Özne kendi kendine sakince kıpırdar. Hareketi Azalt'ta durur.
    var lively = false
    /// Dokunuldu: ay yorgana gömülür, büyüteç yaklaşır, balon yükselir.
    var stirred = false
    /// Kitap kapağında: özne biraz küçülür, tepesi ad etiketinin altında kalmaz.
    var onCover = false
    /// 0...1: kapağa arkadaş girerken özne küçülüp göğe çekilir, arkasında kalmaz.
    var away: CGFloat = 0

    /// Tuvalin boy/en oranı; kitap kapağıyla aynı.
    static let ratio: CGFloat = 396.0 / 300

    @State private var out = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let width = max(geo.size.width, geo.size.height / Self.ratio)
            let height = width * Self.ratio
            ZStack {
                layer("back")
                layer("hero")
                    .scaleEffect(heroScale, anchor: heroAnchor)
                    .rotationEffect(.degrees(heroTilt), anchor: heroAnchor)
                    .offset(y: heroLift * height)
                    .scaleEffect(onCover ? 0.86 : 1, anchor: UnitPoint(x: 0.5, y: 0.72))
                    .scaleEffect(1 - far.shrink * away)
                    .offset(x: far.x * width * away, y: far.y * height * away)
                layer("front")
            }
            .frame(width: width, height: height)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: lively, initial: true) { _, on in
            if on, !reduceMotion {
                withAnimation(MP.M.idle) { out = true }
            } else {
                withAnimation(MP.M.base) { out = false }
            }
        }
    }

    private func layer(_ name: String) -> some View {
        Image(decorative: "\(mode.sceneAsset)-\(name)").resizable()
    }

    private var isStirred: Bool { stirred && !reduceMotion }

    private var heroAnchor: UnitPoint {
        mode == .learning ? UnitPoint(x: 0.8, y: 0.82) : UnitPoint(x: 0.5, y: 0.7)
    }

    /// Ay nefes alır; büyüteç yaklaşır.
    private var heroScale: CGFloat {
        switch mode {
        case .bedtime: out ? 1.03 : 1
        case .learning: isStirred ? 1.1 : 1
        case .adventure: 1
        }
    }

    private var heroTilt: Double {
        switch mode {
        case .bedtime: isStirred ? -4 : 0
        case .learning: (out ? 4 : 0) - (isStirred ? 6 : 0)
        case .adventure: out ? 2.5 : 0
        }
    }

    /// Göğe çekilen öznenin yeri. Büyüteç biraz daha küçük ve kenarda: böceğe kulak binmesin.
    private var far: (shrink: CGFloat, x: CGFloat, y: CGFloat) {
        mode == .learning ? (0.64, 0.335, -0.1) : (0.58, 0.29, -0.09)
    }

    /// Boyun payı; eksi yukarı.
    private var heroLift: CGFloat {
        switch mode {
        case .bedtime: isStirred ? 0.03 : 0
        case .learning: 0
        case .adventure: (out ? -0.02 : 0) - (isStirred ? 0.08 : 0)
        }
    }
}

#Preview {
    HStack {
        ForEach(StoryMode.displayOrder, id: \.self) { mode in
            ModeScene(mode: mode, lively: true).frame(width: 110, height: 145)
        }
    }
}
