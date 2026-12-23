import SwiftUI

/// Okuyucu kapanınca kitabın uçuşu: kitap alt çubuktaki Kitaplık simgesine gider,
/// dünya peşinden küçülür ve aynı yerde kapanır. Masal yaz düğmesinden doğan
/// dünyanın (`CreateLeapView`) dönüşü; ilk karesi okuyucunun son karesiyle aynıdır.
struct EndingFlight: Equatable {
    let cast: EndingCast
    /// Tepenin o anki açısı.
    let turn: Double
    /// Yazı en büyük boylardaydı: tepe daha yukarıda.
    let large: Bool
}

struct EndingFlightView: View {
    let flight: EndingFlight
    /// Kitaplık simgesinin ekrandaki yeri.
    let target: CGRect
    /// Kitap simgeye girdi.
    let onLand: () -> Void
    let onDone: () -> Void

    private typealias Beat = MP.M.EndingHomeBeat
    @State private var start: Date?

    var body: some View {
        GeometryReader { geo in
            let origin = geo.frame(in: .global).origin
            let goal = CGPoint(x: target.midX - origin.x, y: target.midY - origin.y)
            let geometry = EndingGeometry(size: geo.size, large: flight.large)
            TimelineView(.animation(paused: start == nil)) { timeline in
                let t = start.map { max(0, timeline.date.timeIntervalSince($0)) } ?? 0
                scene(EndingMotion.homeFlight(t), t: t, goal: goal, geometry: geometry)
            }
        }
        .ignoresSafeArea()
        // Uçarken dokunuş alttaki ana sayfaya geçmez.
        .contentShape(Rectangle())
        .accessibilityHidden(true)
        .task {
            // Okuyucu altından çekilirken ilk kare durur.
            try? await Task.sleep(for: .seconds(0.08))
            start = Date()
            try? await Task.sleep(for: .seconds(Beat.land))
            onLand()
            try? await Task.sleep(for: .seconds(Beat.total - Beat.fly - Beat.land))
            onDone()
        }
    }

    private func scene(_ f: (path: Double, arc: Double, iris: Double, slide: Double), t: Double, goal: CGPoint,
                       geometry: EndingGeometry) -> some View {
        let size = geometry.size, unit = geometry.unit, slide = CGFloat(f.slide)
        let middle = CGPoint(x: size.width / 2, y: size.height / 2)
        let hole = CGPoint(x: middle.x + (goal.x - middle.x) * slide, y: middle.y + (goal.y - middle.y) * slide)
        let radius = hypot(size.width, size.height) * CGFloat(max(0, f.iris))
        let from = geometry.point(EndingMotion.earnedBook, top: geometry.earnedTop)
        let path = CGFloat(f.path)
        let foot = CGPoint(x: from.x + (goal.x - from.x) * path,
                           y: from.y + (goal.y + 10 * unit - from.y) * path - 150 * unit * CGFloat(f.arc))
        return ZStack(alignment: .topLeading) {
            ZStack {
                Rectangle().fill(flight.cast.earnedSky)
                HillWorld(top: geometry.earnedTop, turn: flight.turn, sky: .clear, hill: MP.C.World.hillPaper)
            }
            .mask { Circle().frame(width: radius * 2, height: radius * 2).position(hole) }
            if f.path < 1 {
                CreationBook(label: flight.cast.label, actor: flight.cast.hero.friend.map(WorldActor.friend),
                             mode: flight.cast.mode, sticker: nil, width: 66 * unit, thickness: 1)
                    .scaleEffect(CGFloat(EndingMotion.mix(1, 0.27, f.path)), anchor: .bottom)
                    .rotationEffect(.radians(0.05 - 0.5 * f.arc), anchor: .bottom)
                    .standing(at: foot)
            }
            if t > Beat.land {
                PaperBurst(kind: PaperKind(mode: flight.cast.mode)).scaleEffect(0.4).position(goal)
            }
        }
        .frame(width: size.width, height: size.height)
        .dynamicTypeSize(.large)
    }
}
