import SwiftUI

/// Okuyucu bir kapaktan açılınca kapağın sırtından dönüp altındaki sayfayı
/// göstermesi (hareket seti, 3. aşama). Akşam daha yavaş, kapağın altından
/// sıcak bir ışık sızar. Süs: dokunuşu almaz, VoiceOver görmez.
struct ReaderOpeningCover: View {
    let art: MPBookCover.Art
    let theme: MP.ReadTheme
    let evening: Bool
    let run: Int

    private var seconds: Double { CoverOpenMotion.seconds(evening: evening) }

    var body: some View {
        MPClock(run: run, seconds: seconds, waits: true) { t in
            let f = CoverOpenMotion.frame(at: t / seconds)
            GeometryReader { geo in
                let width = min(geo.size.width * 0.78, geo.size.height * 0.7 / MPBookCover.aspect)
                ZStack {
                    theme.paper
                        .opacity(1 - f.turn)
                    if evening {
                        RadialGradient(colors: [MPWorldTone.yellow.soft.opacity(0.55), MPWorldTone.yellow.soft.opacity(0)],
                                       center: .center, startRadius: 0, endRadius: geo.size.height * 0.6)
                            .opacity(f.glow)
                    }
                    MPBookCover(art: art, width: width)
                        .rotation3DEffect(.degrees(-115 * f.turn), axis: (x: 0, y: 1, z: 0),
                                          anchor: .leading, perspective: 0.45)
                        .scaleEffect(f.scale)
                        .opacity(f.opacity)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
