import SwiftUI

/// Masallar'ın tepesi (karar: 26 Aralık 2026, Batuhan): öne çıkan kitap ortada, sıradakiler
/// yanlarda, hepsi tepenin eğiminde. Dokunulan ya da kaydırılan kitap tepenin üstünden
/// ortaya gelir; ortadakine dokununca okuyucu ondan büyür. Kendiliğinden geçmez.
/// Kitabın adı ve düğmesi sahnenin altında; sahne VoiceOver'a gizlidir.
struct FeaturedBooksScene: View {
    let slides: [ClassicHeaderSlide]
    /// Sonsuz sıra: slayt `FeaturedOrder.slide(at:count:)`.
    @Binding var position: Int
    let stage: RoomStage
    let isNight: Bool
    let onRead: (ClassicTale) -> Void

    @EnvironmentObject private var app: MPAppState
    @Environment(\.mpReaderZoom) private var zoom

    static let width: CGFloat = 94
    private static let side: CGFloat = 56 / 94
    private static let step: CGFloat = 98

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillScenery(stage: stage, isNight: isNight, moonY: 26)
            if !slides.isEmpty {
                ForEach(FeaturedOrder.window(around: position, count: slides.count), id: \.self) { spot in
                    book(spot)
                }
            }
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance: 20).onEnded { drag in
            let x = drag.translation.width
            guard slides.count > 1, abs(x) > 34, abs(x) > abs(drag.translation.height) else { return }
            move(to: position + (x < 0 ? 1 : -1))
        })
        .accessibilityHidden(true)
    }

    private func move(to spot: Int) {
        MPHaptics.selection()
        if !isNight { MPSound.play(.page) }
        withAnimation(MP.M.gated(MP.M.Hill.settle)) { position = spot }
    }

    private func book(_ spot: Int) -> some View {
        let tale = slides[FeaturedOrder.slide(at: spot, count: slides.count)].tale
        let away = spot - position
        let isOn = away == 0
        let x = 141 + CGFloat(away) * Self.step
        let foot = stage.at(x)
        let scale = isOn ? 1 : Self.side
        return ZStack(alignment: .topLeading) {
            GroundShadow(width: Self.width * scale * stage.unit)
                .position(x: foot.x + 3 * stage.unit, y: foot.y + 4 * stage.unit)
            Button {
                if isOn {
                    MPHaptics.tap()
                    app.readerZoomID = tale.id
                    onRead(tale)
                } else {
                    move(to: spot)
                }
            } label: {
                HomeBook(art: .image(tale.cover, focus: tale.coverFocus), width: Self.width * stage.unit)
                    .mpZoomSource(tale.id.uuidString, in: isOn ? zoom : nil)
                    .contentShape(Rectangle())
            }
            .buttonStyle(MPPressStyle())
            .scaleEffect(scale, anchor: .bottom)
            .rotationEffect(.radians(stage.slope(x) * 1.4), anchor: .bottom)
            .sceneArrival(isOn ? 0.1 : 0.28)
            .standing(at: CGPoint(x: foot.x, y: foot.y + 5 * stage.unit))
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .opacity(FeaturedOrder.isShown(away, count: slides.count) ? 1 : 0)
        .allowsHitTesting(FeaturedOrder.isShown(away, count: slides.count))
        .zIndex(isOn ? 1 : 0)
    }
}

/// Öne çıkanların sonsuz sırası. Konum her tam sayı olabilir; slayt başa sarar.
enum FeaturedOrder {
    static func slide(at position: Int, count: Int) -> Int {
        guard count > 0 else { return 0 }
        return ((position % count) + count) % count
    }

    /// Çizilen konumlar: görünen üç kitap ve iki kenarda bekleyenler.
    static func window(around position: Int, count: Int) -> [Int] {
        count > 1 ? Array((position - 2)...(position + 2)) : [position]
    }

    /// İki slaytta sol yan boş kalır: aynı kitap iki yanda birden görünmez.
    static func isShown(_ away: Int, count: Int) -> Bool {
        count == 2 ? (0...1).contains(away) : abs(away) <= 1
    }
}
