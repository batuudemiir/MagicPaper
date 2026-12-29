import SwiftUI
import UIKit

/// "Masal haritam"ın tepesi (karar: 26 Aralık 2026, Batuhan): yol tepenin üstünden geçer,
/// son üç yer yolun kenarında tabela olur, Tarçın seçili yerin önünde durur ve
/// dokunulan yere zıplar. Yeni yere iğne düşer. Gece Tarçın uyur.
struct StoryMapScene: View {
    /// Soldan sağa; `nil` henüz gidilmemiş yer.
    let signs: [StoryMapPlace?]
    let selectedID: String?
    let stage: RoomStage
    let isNight: Bool
    let freshID: String?
    let drops: Int
    let onSelect: (String) -> Void

    /// Tarçın'ın yürüyüşü: nereden nereye, kaçıncı.
    private struct Trip: Equatable {
        var from: CGFloat
        var to: CGFloat
        var run = 0
    }
    @State private var trip: Trip?
    @State private var hops: [Int: Int] = [:]
    @State private var move = 0

    private static let posts: [CGFloat] = [53, 141, 229]

    var body: some View {
        ZStack(alignment: .topLeading) {
            HillScenery(stage: stage, isNight: isNight,
                        trees: [.init(x: 94, scale: 0.62), .init(x: 188, scale: 0.7, leaf: 1)])
            road
            ForEach(Array(signs.enumerated()), id: \.offset) { index, place in sign(place, index) }
            friend
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .onChange(of: selectedID) { _, _ in walk() }
    }

    /// Seçili yerin direği; hiç yer yoksa yolun başı, seçili yer tabelada değilse son durduğu yer.
    private var target: CGFloat? {
        guard let selectedID else { return Self.posts[0] }
        return signs.firstIndex { $0?.id == selectedID }.map { Self.posts[$0] }
    }

    private func walk() {
        guard let target else { return }
        let here = trip?.to ?? target
        if here != target { trip = Trip(from: here, to: target, run: (trip?.run ?? 0) + 1) }
    }

    private var road: some View {
        Canvas { context, _ in
            let u = stage.unit
            let left = stage.middle - 141 * u, top = stage.crest
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: left + x * u, y: top + y * u) }
            var path = Path()
            // Uçlar geniş ekranda da kenara kadar uzar.
            path.move(to: CGPoint(x: min(0, left) - 40 * u, y: top + 72 * u))
            path.addLine(to: p(-20, 66))
            path.addCurve(to: p(141, 42), control1: p(60, 4), control2: p(90, 62))
            path.addCurve(to: p(310, 34), control1: p(196, 20), control2: p(220, 70))
            path.addLine(to: CGPoint(x: max(stage.width, p(310, 0).x) + 20 * u, y: top + 40 * u))
            var land = context
            land.clip(to: Path(ellipseIn: CGRect(x: stage.middle - stage.radius, y: top, width: 2 * stage.radius,
                                                 height: 2 * stage.radius)))
            land.stroke(path, with: .color(isNight ? MP.C.Pages.roadNight : MP.C.Pages.road),
                        style: StrokeStyle(lineWidth: 22 * u, lineCap: .round))
            land.stroke(path, with: .color(isNight ? MP.C.Pages.dashNight : MP.C.Pages.dash),
                        style: StrokeStyle(lineWidth: 2.5 * u, lineCap: .round, dash: [7 * u, 9 * u]))
        }
        .frame(width: stage.width, height: stage.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - Tabela

    private func radius(_ index: Int) -> CGFloat { index == 1 ? 37 : 34 }

    @ViewBuilder
    private func sign(_ place: StoryMapPlace?, _ index: Int) -> some View {
        let foot = stage.at(Self.posts[index])
        let board = signDrawing(place, index)
            .sceneHop(hops[index, default: 0])
            .sceneArrival(0.25 + Double(index) * 0.12)
        if let place {
            Button {
                MPHaptics.tap()
                hops[index, default: 0] += 1
                if place.id == selectedID { move += 1 } else { onSelect(place.id) }
            } label: { board.contentShape(Rectangle()) }
                .buttonStyle(.plain)
                // Aynı yerler sahnenin altında ad ve sayıyla düğme olarak durur.
                .accessibilityHidden(true)
                .standing(at: CGPoint(x: foot.x, y: foot.y + 4 * stage.unit))
        } else {
            board.accessibilityHidden(true)
                .standing(at: CGPoint(x: foot.x, y: foot.y + 4 * stage.unit))
        }
    }

    private func signDrawing(_ place: StoryMapPlace?, _ index: Int) -> some View {
        let u = stage.unit, r = radius(index), p = MP.C.Pages.self
        let center = 94 + (index == 1 ? 4 : 0) as CGFloat
        return ZStack(alignment: .bottom) {
            Capsule().fill(isNight ? p.woodNight : p.wood).frame(width: 7 * u, height: (center - r + 8) * u)
            Circle().fill(MP.C.World.ground).frame(width: 2 * (r + 4) * u, height: 2 * (r + 4) * u)
                .offset(y: -(center - r - 4 - 3) * u)
            ZStack {
                Circle().fill(p.white)
                Group {
                    if let place {
                        PlacePicture(place: place)
                            .overlay { if isNight { p.veil } }
                    } else {
                        ZStack {
                            isNight ? p.roadNight : p.signEmpty
                            Text(verbatim: "?").mpText(.page).fontWeight(.bold)
                                .foregroundStyle(isNight ? p.signMarkNight : p.signMark)
                                .dynamicTypeSize(...DynamicTypeSize.large)
                                .accessibilityIdentifier("roomScene.label")
                        }
                    }
                }
                .frame(width: 2 * r * u, height: 2 * r * u)
                .clipShape(Circle())
            }
            .frame(width: 2 * (r + 4) * u, height: 2 * (r + 4) * u)
            .overlay { if let place, index == lastFilled { pin(place, r * u) } }
            .offset(y: -(center - r - 4) * u)
        }
        .frame(width: 2 * (r + 4) * u, height: (center + r + 4) * u, alignment: .bottom)
    }

    private var lastFilled: Int? { signs.lastIndex { $0 != nil } }

    /// Son gidilen yerin iğnesi. Yeni yerse bir kez yukarıdan düşer.
    private func pin(_ place: StoryMapPlace, _ r: CGFloat) -> some View {
        MPClock(run: place.id == freshID ? drops : 0, seconds: MP.M.PinBeat.total, waits: place.id == freshID) { t in
            let f = PinMotion.frame(at: t)
            PinDrawing().frame(width: 22 * stage.unit, height: 34 * stage.unit)
                .scaleEffect(x: 1, y: f.scaleY, anchor: .bottom)
                .offset(x: -r * 0.62, y: -r * 0.62 + f.lift)
                .opacity(t < MP.M.PinBeat.drop ? 0 : 1)
        }
    }

    // MARK: - Tarçın

    private var friend: some View {
        let u = stage.unit
        let trip = self.trip ?? Trip(from: target ?? Self.posts[0], to: target ?? Self.posts[0])
        return MPClock(run: trip.run, seconds: 0.75) { t in
            let way = MPCurve.part(t, from: 0.1, to: 0.65)
            let x = trip.from + (trip.to - trip.from) * CGFloat(MPCurve.easeInOut(way))
            let lift = trip.run > 0 ? CGFloat(sin(.pi * way)) * 70 * u : 0
            let foot = stage.at(x)
            ZStack(alignment: .topLeading) {
                GroundShadow(width: 34 * u * (1 - lift / (300 * u))).position(x: foot.x, y: foot.y + 12 * u)
                Group {
                    if isNight {
                        EndingHeroFigure(hero: .friend(.tarcin), height: 34 * u, mood: .asleep)
                    } else {
                        FriendFigure(friend: .tarcin, height: 66 * u, move: move, lively: !stage.isAway)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    MPHaptics.tap()
                    if !isNight { move += 1 }
                }
                .standing(at: CGPoint(x: foot.x, y: foot.y + 13 * u - lift))
            }
            .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        }
        .sceneArrival(0.7, anchor: UnitPoint(x: stage.at(trip.to).x / stage.width, y: (stage.crest + 16 * u) / stage.height))
        .accessibilityHidden(true)
        .onAppear { if self.trip == nil { self.trip = Trip(from: trip.to, to: trip.to) } }
    }
}

/// Yerin boyalı resmi, krem zeminde (çizimlerin arkası saydam); resmi yoksa dünyasının simgesi.
struct PlacePicture: View {
    let place: StoryMapPlace

    var body: some View {
        // Both catalog entries describe the same Fısıldayan Orman.
        let artID = place.id == "setting_whispering_forest_001" ? "setting_forest_001" : place.id
        ZStack {
            MP.C.Pages.road
            if let image = UIImage(named: "story_map_\(artID)") {
                Color.clear.overlay { Image(uiImage: image).resizable().scaledToFill() }.clipped()
            } else {
                MPIconTile(systemImage: place.world?.icon ?? "mappin", tone: place.world?.tone ?? .lav, size: 44)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct PinDrawing: View {
    var body: some View {
        Canvas { context, size in
            let c = context.placed(size.width / 2, size.height * 20 / 34, scaleX: size.width / 22)
            var drop = Path()
            drop.move(to: CGPoint(x: 0, y: 13))
            drop.addQuadCurve(to: CGPoint(x: -10, y: -9), control: CGPoint(x: -12, y: -1))
            drop.addArc(center: CGPoint(x: 0, y: -9), radius: 10, startAngle: .degrees(180), endAngle: .degrees(0),
                        clockwise: false)
            drop.addQuadCurve(to: CGPoint(x: 0, y: 13), control: CGPoint(x: 12, y: -1))
            c.fill(drop, with: .color(MP.C.Pages.pin))
            c.dot(0, -9, 4, MP.C.Pages.white)
        }
    }
}
