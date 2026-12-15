import SwiftUI

/// Karşılama formunun ve giriş/onay sayfalarının üst bandı: tanıtım sayfalarının
/// dilinde düz mor zemin, hilal ve parıltılar (karar: 12 Aralık 2026, Batuhan).
/// Karşılamada Ragi sağ altta el sallar, solda adın yazdığı eğik kapak durur.
/// Giriş ve onay ebeveyn sayfası olduğu için Ragi'siz. Altında sayfanın kâğıdı
/// yuvarlak omuzlarla bandın üstüne biner (`MPPaperLip`).
struct IntroSceneBand: View {
    var welcome = false
    var height: CGFloat = 220
    /// Kapakta yazacak ad; `nil` kapak yok.
    var coverName: String?
    var coverLit = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @State private var appeared = false

    private var shown: Bool { appeared || reduceMotion || holdsStill }

    var body: some View {
        ZStack(alignment: .bottom) {
            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height
                ZStack(alignment: .topLeading) {
                    MP.C.introPurple
                    IntroMoon(diameter: min(h * 0.34, 110))
                        .rotationEffect(.degrees(-14))
                        .position(x: welcome ? w * 0.56 : w * 0.78, y: h * 0.42)
                    ForEach(Array(sparkles.enumerated()), id: \.offset) { index, spot in
                        IntroSparkle()
                            .fill(index.isMultiple(of: 2) ? MP.C.introStar : MP.C.introPaper)
                            .frame(width: spot.2, height: spot.2)
                            .position(x: w * spot.0, y: h * spot.1)
                    }
                    if welcome {
                        if let coverName {
                            IntroBookCard(name: coverName, width: typeSize.isAccessibilitySize ? 60 : 96)
                                .scaleEffect(coverLit ? 1.06 : 1)
                                .rotationEffect(.degrees(shown ? -8 : -24))
                                .scaleEffect(shown ? 1 : 0.5)
                                .opacity(shown ? 1 : 0)
                                .position(x: w * 0.24, y: h * 0.58)
                        }
                        let ragi: CGFloat = typeSize.isAccessibilitySize ? 96 : min(h * 0.72, 190)
                        MascotImage(mascot: .waving, width: ragi)
                            .offset(x: shown ? 0 : ragi)
                            .position(x: w - ragi * 0.42, y: h - ragi / 0.87 / 2 + MPRadius.sheet * 0.6)
                    }
                }
                .frame(width: w, height: h)
                .clipped()
            }
            MPPaperLip(fill: MPColor.backgroundKid)
        }
        .frame(height: height)
        .animation(reduceMotion ? nil : MP.M.pop, value: appeared)
        .animation(MP.M.gated(MP.M.base), value: coverLit)
        .task { appeared = true }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var sparkles: [(CGFloat, CGFloat, CGFloat)] {
        [(0.08, 0.3, 14), (0.36, 0.22, 20), (0.7, 0.18, 12), (0.92, 0.36, 16), (0.46, 0.7, 12)]
    }
}
