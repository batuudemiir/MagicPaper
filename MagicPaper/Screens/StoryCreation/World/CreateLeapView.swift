import SwiftUI

/// "Masal yaz" dairesinin sıçrayışı: çubuktan kalkar, düştüğü yerden mor yayılır
/// ve ekranı kaplar. Sürerken dokunuş geçmez.
struct CreateLeapView: View {
    /// Dairenin ekrandaki yeri.
    let from: CGRect
    let onDone: () -> Void
    @State private var run = 0

    var body: some View {
        GeometryReader { geo in
            let origin = geo.frame(in: .global).origin
            let foot = CGPoint(x: from.midX - origin.x, y: from.midY - origin.y)
            let reach = 2.3 * hypot(geo.size.width, geo.size.height)
            MPClock(run: run, seconds: MP.M.CreateLeapBeat.total, waits: true) { t in
                let f = CreateLeap.frame(at: t)
                ZStack {
                    ScallopCircle()
                        .fill(MP.C.introPurple)
                        .frame(width: reach, height: reach)
                        .scaleEffect(max(0.001, f.spread))
                        .position(foot)
                    if f.spread == 0 {
                        MPIcon(KidTabBar.createSymbol, size: MP.G.lg, weight: .semibold, symbolOnly: true)
                            .foregroundStyle(MP.C.textOnBrand)
                            .rotationEffect(.degrees(360 * f.spin))
                            .frame(width: from.width, height: from.width)
                            .background(MP.C.brand, in: Circle())
                            .background { Circle().fill(MP.C.brandEdge).offset(y: MP.E.width) }
                            .scaleEffect(x: f.scaleX, y: f.scaleY)
                            .position(x: foot.x, y: foot.y - geo.size.height * 0.32 * f.lift)
                    }
                }
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .accessibilityHidden(true)
        .task {
            run = 1
            try? await Task.sleep(for: .seconds(MP.M.CreateLeapBeat.land))
            MPSound.play(.lamp)
            try? await Task.sleep(for: .seconds(MP.M.CreateLeapBeat.total - MP.M.CreateLeapBeat.land))
            onDone()
        }
    }
}

/// Sıçrayışın moru yeni ekranın üstünde kısaca solar.
struct CreateLeapCurtain: View {
    @State private var gone = false

    var body: some View {
        MP.C.introPurple
            .ignoresSafeArea()
            .opacity(gone ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear { withAnimation(MP.M.slow) { gone = true } }
    }
}
