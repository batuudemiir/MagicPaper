import SwiftUI

/// Haftanın yedi evi (karar: 30 Aralık 2026, Batuhan: "make simple"). Okunan akşamın evi
/// renkli ve ışıklıdır; öbürleri soluk bekler, eksik görünmez. Bugünün masalı okununca evi
/// zıplar, renklenir, ışığı yanar. Dokununca ev zıplar, `onPick` o akşamı söyler.
struct WeekHouses: View {
    let days: [ReadingJourney.Day]
    /// Artınca bugünün evi zıplar ve ışığı yanar.
    let lit: Int
    let onPick: (ReadingJourney.Day) -> Void

    @State private var hops: [Int: Int] = [:]

    private static let heights: [CGFloat] = [48, 60, 44, 56, 50, 58, 46]
    private static let widest: CGFloat = 480

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(Array(days.enumerated()), id: \.offset) { index, day in house(day, index) }
        }
        .frame(maxWidth: Self.widest)
        .frame(maxWidth: .infinity)
        // Evler kâğıdın kenarına kadar gelir: her birine 48 punto dokunma yeri kalır.
        .padding(.horizontal, -MPSpacing.md)
        .overlay { if lit > 0 { PaperBurst().id(lit).allowsHitTesting(false) } }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Bu haftanın evleri")
    }

    private func house(_ day: ReadingJourney.Day, _ index: Int) -> some View {
        Button {
            MPHaptics.tap()
            MPSound.play(.twinkle)
            hops[index, default: 0] += 1
            onPick(day)
        } label: {
            VStack(spacing: MPSpacing.xs) {
                // Işık yalnızca bugün yanarken oynar; öbür günler yerleşmiş hâlinde.
                MPClock(run: day.isToday ? lit : 0, seconds: MP.M.FaceBeat.total + 0.2) { t in
                    HouseDrawing(height: Self.heights[index % 7],
                                 color: MP.C.Room.houses[index % MP.C.Room.houses.count],
                                 light: day.read ? MPCurve.part(t, from: 0.45, to: 0.8) : 0)
                        .aspectRatio(HouseDrawing.size.width / HouseDrawing.size.height, contentMode: .fit)
                        .mpHeld(day.isToday ? MPMoment.leap(at: t - 0.2) : .rest, anchor: .bottom)
                }
                .sceneHop(hops[index, default: 0])
                SceneLabel(text: day.label, isOn: day.isToday)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.spoken)
        .sceneArrival(0.1 + Double(index) * 0.07)
    }
}

/// Bir ev; tabanı tuvalin altından 5 birim yukarıda. `light` arttıkça ev renklenir, penceresi yanar (0...1).
private struct HouseDrawing: View {
    let height: CGFloat
    let color: Color
    let light: Double

    /// Tuvalin ölçüsü; ev ortada, çatısına ve zıplamasına pay var.
    static let size = CGSize(width: 40, height: 90)

    var body: some View {
        Canvas { context, size in
            let unit = size.width / Self.size.width
            let rest = context.placed(size.width / 2, size.height - 5 * unit, scaleX: unit)
            draw(rest, wall: MP.C.Pages.restHouse[0], roof: MP.C.Pages.restHouse[1], lamp: 0)
            if light > 0 { draw(rest.placed(0, 0, alpha: min(1, light * 2)), wall: color, roof: MP.C.Pages.roof, lamp: light) }
        }
    }

    private func draw(_ c: GraphicsContext, wall: Color, roof: Color, lamp: Double) {
        let h: CGFloat = height, w: CGFloat = 26
        let eave: CGFloat = w / 2 + 3
        let left: (CGFloat, CGFloat) = (-eave, 1 - h), top: (CGFloat, CGFloat) = (0, -h - 13)
        let right: (CGFloat, CGFloat) = (eave, 1 - h)
        c.box(5, -h - 15, 5, 12, 1.5, roof)
        c.box(-w / 2, -h, w, h + 5, 4, wall)
        c.box(w / 2 - 6, -h, 6, h + 4, 0, MP.C.Room.ink.opacity(0.08))
        c.shape([left, top, right], roof)
        c.line([left, top, right, left], roof, 3)
        for x in [-5.5, 5.5] as [CGFloat] {
            c.box(x - 3.8, -h + 7, 7.6, 9, 2.2, MP.C.Room.white)
            c.box(x - 3.8, -h + 7, 7.6, 9, 2.2, MP.C.Room.windowOff)
            if lamp > 0 {
                c.placed(0, 0, alpha: lamp).box(x - 3.8, -h + 7, 7.6, 9, 2.2, MP.C.Room.light)
                c.placed(0, 0, alpha: lamp).box(x - 0.5, -h + 7, 1, 9, 0, MP.C.Room.frameDark.opacity(0.5))
            }
        }
        c.box(-4.5, -13, 9, 14, 4.5, MP.C.Pages.door)
        c.dot(2, -6, 0.9, MP.C.Room.knob)
    }
}
