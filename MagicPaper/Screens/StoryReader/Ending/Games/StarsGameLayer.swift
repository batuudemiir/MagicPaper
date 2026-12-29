import SwiftUI

/// Yıldızları uyut: uyuyan kahramanın üstünde beş uyanık yıldız. Dokunulan gözünü kapatır,
/// ekran biraz koyulaşır. Ses, titreşim ve kutlama yok; "İyi geceler" hep altta durur.
struct StarsGameLayer: View {
    let geometry: EndingGeometry
    let safeTop: CGFloat
    let heroHeight: Double
    let ready: Bool
    let lively: Bool
    @Binding var game: StarsGame

    @StateObject private var host = StoryGameHost()
    @Environment(\.scenePhase) private var scenePhase

    private var unit: CGFloat { geometry.unit }
    private var side: CGFloat { max(50 * unit, MPSize.minTouchHero * 0.8) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            MP.C.introNight.opacity(0.05 * Double(game.asleep.count))
                .animation(MP.M.slow, value: game.asleep)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            ForEach(0..<StarsGame.count, id: \.self) { star($0) }
        }
        .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        .opacity(ready ? 1 : 0)
        .animation(MP.M.slow, value: ready)
        .task(id: scenePhase == .active && ready) {
            host.speaks = false
            if scenePhase == .active, ready, !game.isDone { await host.watch() }
        }
        .onGameHelp(host) { withAnimation(MP.M.slow) { game.help() } }
        .onDisappear { host.close() }
    }

    /// Yıldızlar kahramanla ekranın üstü arasında; kenardakiler yanına iner.
    private func spot(_ i: Int) -> CGPoint {
        let head = geometry.highTop - CGFloat(heroHeight) * unit, half = MPSize.minTouchHero / 2
        let high = safeTop + half + MP.S.x9, low = max(high, head - half), span = low - high
        let y = [low + 34 * unit, high + span * 0.45, high, high + span * 0.6, low + 24 * unit][i]
        return CGPoint(x: geometry.size.width * [0.12, 0.32, 0.52, 0.71, 0.89][i], y: y)
    }

    private func star(_ i: Int) -> some View {
        let order = game.order(of: i), sleeps = order != nil
        return ZStack {
            Circle().fill(MP.C.introMoon.opacity(sleeps ? 0 : 0.13)).frame(width: side * 1.3, height: side * 1.3)
            PaperStar().fill(sleeps ? MP.C.World.trunkNight : MP.C.introMoon).frame(width: side, height: side)
            HStack(spacing: side * 0.12) {
                ForEach(0..<2, id: \.self) { _ in
                    if sleeps {
                        ClosedEye().stroke(MP.C.introPaper, style: StrokeStyle(lineWidth: MP.E.line, lineCap: .round))
                            .frame(width: side * 0.13, height: side * 0.06)
                    } else {
                        Circle().fill(MP.C.introInk).frame(width: side * 0.1, height: side * 0.1)
                    }
                }
            }
        }
        .overlay(alignment: .bottom) {
            if let order {
                Text(verbatim: "\(order)").mpText(.section).foregroundStyle(MP.ReadTheme.night.foreground)
                    .offset(y: side * 0.34)
            }
        }
        .gameNudge(!sleeps && host.nudge != .none && i == (0..<StarsGame.count).first { game.order(of: $0) == nil }, lively: lively)
        .frame(width: MPSize.minTouchHero, height: MPSize.minTouchHero)
        .contentShape(Rectangle())
        .onTapGesture { close(i) }
        .allowsHitTesting(ready && !sleeps)
        .gameButton("Uyanık yıldız. Uyut", hidden: !ready || sleeps) { close(i) }
        .position(spot(i))
    }

    private func close(_ i: Int) {
        host.touched()
        withAnimation(MP.M.slow) { game.close(i) }
    }
}

private struct ClosedEye: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: rect.midX, y: rect.maxY + rect.height))
        return path
    }
}
