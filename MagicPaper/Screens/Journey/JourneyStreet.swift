import SwiftUI

/// "Okuma yolculuğum"un tepesi (karar: 26 Aralık 2026, Batuhan): yedi gün, yedi ev.
/// Okunan günün penceresi yanar ve bacası tüter; okunmayan ev uyur, eksik görünmez.
/// Sırası gelmemiş gün soluktur. Bugünün evi büyük; okununca zıplar, ışığı yanar.
struct JourneyStreet: View {
    let days: [ReadingJourney.Day]
    /// Hiç okunmamış: bugün dışındaki evler soluk.
    let isFirst: Bool
    let stage: RoomStage
    let isNight: Bool
    /// Artınca bugünün evi zıplar ve ışığı yanar.
    let lit: Int

    @State private var talk: SceneTalk?
    @State private var hops: [Int: Int] = [:]

    private static let heights: [CGFloat] = [34, 42, 32, 40, 36, 38, 34]
    static let step: CGFloat = 36
    private static let todayScale: CGFloat = 1.28

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillScenery(stage: stage, isNight: isNight,
                        trees: [.init(x: 8, scale: 0.62), .init(x: 275, scale: 0.7, leaf: 1)])
            StreetSmoke(chimneys: chimneys, stage: stage)
            ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                house(day, index)
                label(day, index)
            }
            if lit > 0, !isNight, let today = days.firstIndex(where: \.isToday) {
                PaperBurst().id(lit)
                    .position(x: stage.at(x(today)).x, y: stage.crest - 52 * stage.unit)
            }
            SceneBalloonLayer(talk: $talk, stage: stage)
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Bu haftanın evleri")
    }

    private func x(_ index: Int) -> CGFloat { 141 + CGFloat(index - 3) * Self.step }

    private func scale(_ day: ReadingJourney.Day) -> CGFloat {
        stage.unit * (day.isToday ? Self.todayScale : 1)
    }

    private var chimneys: [CGPoint] {
        days.enumerated().filter(\.element.read).map { index, day in
            let p = stage.at(x(index)), s = scale(day)
            return CGPoint(x: p.x + 8 * s, y: p.y - (Self.heights[index % 7] + 13) * s)
        }
    }

    private func house(_ day: ReadingJourney.Day, _ index: Int) -> some View {
        let s = scale(day)
        let foot = stage.at(x(index))
        let tall = Self.heights[index % 7]
        return Button {
            MPHaptics.tap()
            if !isNight { MPSound.play(.twinkle) }
            hops[index, default: 0] += 1
            talk = SceneTalk(title: day.talk.title, note: day.talk.note,
                             point: CGPoint(x: foot.x, y: foot.y - (tall + 20) * s), run: hops[index, default: 0])
        } label: {
            // Işık yalnızca bugün yanarken oynar; öbür günler yerleşmiş hâlinde.
            MPClock(run: day.isToday ? lit : 0, seconds: MP.M.FaceBeat.total + 0.2) { t in
                HouseDrawing(height: tall, wall: wall(day, index), roof: roof(day),
                             light: day.read ? MPCurve.part(t, from: 0.45, to: 0.8) : 0, isNight: isNight)
                    .frame(width: 48 * s, height: 72 * s)
                    .mpHeld(day.isToday ? MPMoment.leap(at: t - 0.2) : .rest, anchor: .bottom)
            }
            .rotationEffect(.radians(stage.slope(x(index))), anchor: .bottom)
            .sceneHop(hops[index, default: 0])
            .frame(width: max(Self.step * stage.unit, MPSize.minTouchParent), height: 76 * stage.unit, alignment: .bottom)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.spoken)
        .sceneArrival(0.1 + Double(index) * 0.07)
        .standing(at: CGPoint(x: foot.x, y: foot.y + 6 * stage.unit))
        .zIndex(day.isToday ? 1 : 0)
    }

    private func label(_ day: ReadingJourney.Day, _ index: Int) -> some View {
        let foot = stage.at(x(index))
        return VStack(spacing: 0) {
            SceneLabel(text: day.label, isOn: day.isToday)
            Capsule().fill(HomeInk(isNight: isNight).action)
                .frame(width: 18 * stage.unit, height: MP.E.width)
                .opacity(day.isToday ? 1 : 0)
        }
        .accessibilityHidden(true)
        .position(x: foot.x, y: foot.y + 20 * stage.unit)
    }

    private func rests(_ day: ReadingJourney.Day) -> Bool { day.isFuture || (isFirst && !day.isToday) }

    private func wall(_ day: ReadingJourney.Day, _ index: Int) -> Color {
        let p = MP.C.Pages.self
        if rests(day) { return (isNight ? p.restHouseNight : p.restHouse)[0] }
        return MP.C.Room.houses[index % MP.C.Room.houses.count]
    }

    private func roof(_ day: ReadingJourney.Day) -> Color {
        let p = MP.C.Pages.self
        if rests(day) { return (isNight ? p.restHouseNight : p.restHouse)[1] }
        return isNight ? p.roofNight : p.roof
    }
}

/// Bir ev; tabanı tuvalin altından 5 birim yukarıda. `light` pencerenin yanışı, 0...1.
private struct HouseDrawing: View {
    let height: CGFloat
    let wall: Color
    let roof: Color
    let light: Double
    let isNight: Bool

    var body: some View {
        Canvas { context, size in
            let c = context.placed(size.width / 2, size.height - 5 * size.height / 72, scaleX: size.width / 48)
            let h: CGFloat = height, w: CGFloat = 26
            let eave: CGFloat = w / 2 + 3
            let left: (CGFloat, CGFloat) = (-eave, 1 - h), top: (CGFloat, CGFloat) = (0, -h - 13)
            let right: (CGFloat, CGFloat) = (eave, 1 - h)
            c.box(5, -h - 15, 5, 12, 1.5, roof)
            c.box(-w / 2, -h, w, h + 5, 4, wall)
            if isNight { c.box(-w / 2, -h, w, h + 5, 4, MP.C.Pages.wallNight) }
            c.box(w / 2 - 6, -h, 6, h + 4, 0, MP.C.Room.ink.opacity(0.08))
            c.shape([left, top, right], roof)
            c.line([left, top, right, left], roof, 3)
            for x in [-5.5, 5.5] as [CGFloat] {
                if isNight, light > 0 { c.dot(x, -h + 11, 8.5, MP.C.Room.light.opacity(0.28 * light)) }
                c.box(x - 3.8, -h + 7, 7.6, 9, 2.2, MP.C.Room.white)
                c.box(x - 3.8, -h + 7, 7.6, 9, 2.2, MP.C.Room.windowOff)
                if light > 0 {
                    c.placed(0, 0, alpha: light).box(x - 3.8, -h + 7, 7.6, 9, 2.2, MP.C.Room.light)
                    c.placed(0, 0, alpha: light).box(x - 0.5, -h + 7, 1, 9, 0, MP.C.Room.frameDark.opacity(0.5))
                }
            }
            c.box(-4.5, -13, 9, 14, 4.5, MP.C.Pages.door)
            c.dot(2, -6, 0.9, MP.C.Room.knob)
        }
    }
}

/// Okunan evlerin dumanı: ağır ağır yükselir. Hareketi Azalt'ta ve sahne ekrandan çıkınca yok.
private struct StreetSmoke: View {
    let chimneys: [CGPoint]
    let stage: RoomStage
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill

    var body: some View {
        if !chimneys.isEmpty, !reduceMotion, !holdsStill {
            TimelineView(.animation(minimumInterval: MP.M.RagiBeat.frame, paused: stage.isAway)) { timeline in
                Canvas { context, _ in
                    let t: Double = timeline.date.timeIntervalSinceReferenceDate, u: CGFloat = stage.unit
                    for (i, top) in chimneys.enumerated() {
                        for puff in 0..<3 {
                            let start: Double = Double(puff) / 3 + Double(i) * 0.17
                            let p = CGFloat((t * 0.32 + start).truncatingRemainder(dividingBy: 1))
                            let sway: CGFloat = 4 * u * sin(p * 5 + CGFloat(i))
                            let size: CGFloat = (2.4 + p * 3.2) * u
                            let fade: Double = 0.6 * Double(1 - p)
                            context.dot(top.x + sway, top.y - p * 24 * u, size, MP.C.Pages.smoke.opacity(fade))
                        }
                    }
                }
            }
            .frame(width: stage.width, height: stage.height)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}
