import SwiftUI

/// Yorganı ört: uyku yaprağının üstünde iki dokunuş. Çocuk yorganı çeker, sonra feneri
/// söndürür. Ses, titreşim ve kutlama yok; "İyi geceler" hep altta durur.
struct NightGameLayer: View {
    let geometry: EndingGeometry
    let heroHeight: Double
    /// Kahraman yerine yattı, yorgan çekilebilir.
    let ready: Bool
    let lively: Bool
    @Binding var game: NightGame
    @Binding var cover: EndingCover
    /// Fener söndü, ekran kararmaya hazır.
    let onLampOut: () -> Void

    @StateObject private var host = StoryGameHost()
    @State private var lamp: UIImage?
    @Environment(\.scenePhase) private var scenePhase

    private static let lantern = "mp-story-spot-old-lantern-r1"
    /// Yorganı sonuna kadar çeken parmak yolu, birimle.
    private static let way: CGFloat = 120

    private var unit: CGFloat { geometry.unit }
    private var middle: CGPoint { CGPoint(x: geometry.size.width / 2, y: geometry.highTop) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            lanternPicture
            if ready, !game.isCovered { blanket }
        }
        .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        .task { lamp = await StoryGameArt.load([Self.lantern], side: 300)[Self.lantern] }
        .task(id: Watch(active: scenePhase == .active && ready, covered: game.isCovered)) {
            host.speaks = false
            guard scenePhase == .active, ready, !game.isLampOut else { return }
            // Feneri hep çocuk söndürür: okuyucuyu o kapatır.
            host.helps = !game.isCovered
            await host.watch()
        }
        .onChange(of: host.nudge) { _, nudge in
            guard nudge == .help, !game.isCovered, cover.held == nil else { return }
            game.help()
            cover.settle(covered: true, at: Date())
        }
    }

    private struct Watch: Hashable { let active: Bool, covered: Bool }

    // MARK: - Yorgan

    /// Açık kitabın üstü: her yöne çekmek olur, dokunmak da örter.
    private var blanket: some View {
        Color.clear
            .frame(width: 236 * unit, height: max(CGFloat(heroHeight) * unit * 0.9, MPSize.minTouchHero))
            .contentShape(Rectangle())
            .mpGesture(DragGesture(minimumDistance: 0)
                .onChanged { value in
                    host.touched()
                    cover.held = Double(max(-value.translation.width, -value.translation.height, 0) / (Self.way * unit))
                }
                .onEnded { value in
                    let moved = hypot(value.translation.width, value.translation.height)
                    if moved < StoryGameSpace.tapSlop {
                        game.tapBlanket()
                    } else {
                        game.release(pulled: cover.held ?? 0)
                    }
                    cover.settle(covered: game.isCovered, at: Date())
                },
                settled: { if cover.held != nil { cover.settle(covered: game.isCovered, at: Date()) } })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Yorganı ört")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                game.tapBlanket()
                cover.settle(covered: true, at: Date())
            }
            .standing(at: CGPoint(x: middle.x, y: middle.y + 24 * unit))
    }

    // MARK: - Fener

    private var lanternPicture: some View {
        let on = !game.isLampOut
        // Uyuyanın kulağına değmez, ekranın kenarından da taşmaz.
        let side = min(128 * unit, geometry.size.width / 2 - 33 * unit)
        let foot = CGPoint(x: middle.x + side, y: middle.y - 128 * unit), tall = 54 * unit
        return ZStack(alignment: .topLeading) {
            ForEach(1..<4, id: \.self) { i in
                Circle().fill(MP.C.introMoon.opacity(0.08))
                    .frame(width: CGFloat(48 * i) * unit, height: CGFloat(48 * i) * unit)
                    .scaleEffect(on ? 1 : 0.2)
                    .opacity(on ? 1 : 0)
                    .position(x: foot.x, y: foot.y - tall * 0.45)
            }
            // Askı ipi ekranın kenarından gelir.
            Path { path in
                path.move(to: CGPoint(x: geometry.size.width + 4, y: foot.y - tall - 34 * unit))
                path.addQuadCurve(to: CGPoint(x: foot.x, y: foot.y - tall + 3 * unit),
                                  control: CGPoint(x: foot.x + 20 * unit, y: foot.y - tall - 36 * unit))
            }
            .stroke(MP.C.World.edgeLilac.opacity(0.6), style: StrokeStyle(lineWidth: 2 * unit, lineCap: .round))
            Button(action: putOut) {
                Group {
                    if let lamp { Image(uiImage: lamp).resizable().scaledToFit() } else { Color.clear }
                }
                .frame(width: tall, height: tall, alignment: .bottom)
                .brightness(on ? 0 : -0.35)
                .saturation(on ? 1 : 0.4)
                .gameNudge(game.isCovered && on && host.nudge != .none, lively: lively)
                .frame(minWidth: MPSize.minTouchHero, minHeight: MPSize.minTouchHero, alignment: .bottom)
                .contentShape(Rectangle())
            }
            .buttonStyle(MPPressStyle())
            .disabled(!game.isCovered || !on)
            .accessibilityLabel("Feneri söndür")
            .accessibilityHidden(!game.isCovered || !on)
            .standing(at: foot)
        }
        .animation(lively ? MP.M.slow : MP.M.base, value: on)
        .opacity(ready ? 1 : 0)
        .animation(MP.M.slow, value: ready)
    }

    private func putOut() {
        game.putOutLamp()
        guard game.isLampOut else { return }
        host.touched()
        Task {
            try? await Task.sleep(for: .seconds(MP.M.StoryGameBeat.lamp))
            onLampOut()
        }
    }
}
