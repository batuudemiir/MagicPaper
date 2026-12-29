import SwiftUI

/// "Yeni kelimelerim"in tepesi (karar: 26 Aralık 2026, Batuhan): tek ağaç, son altı kelime
/// yaprak olur. Dokununca dal sallanır, kelime okunur, anlamı altta açılır. Kelime yokken
/// ağaç tomurcukludur. Aynı kelimeler altta liste; sahne VoiceOver'a gizlidir.
struct WordTreeScene: View {
    let words: [MPVocabulary.CollectedWord]
    let selectedID: String?
    let stage: RoomStage
    let isNight: Bool
    /// Artınca ağaç sallanır (yaprağa ya da dinle düğmesine dokunuldu).
    let shakes: Int
    let onSelect: (MPVocabulary.CollectedWord) -> Void

    @State private var hops: [String: Int] = [:]

    /// Yaprakların yeri: ağacın dibinden, 282'lik tasarımda. İlk ve son yer ortada, dar.
    static let spots: [CGPoint] = [
        CGPoint(x: 0, y: -140), CGPoint(x: -56, y: -119), CGPoint(x: 58, y: -121),
        CGPoint(x: -66, y: -82), CGPoint(x: 66, y: -84), CGPoint(x: 0, y: -98),
    ]

    /// Son altı kelime. En kısa ikisi ortadaki dar yerlere gelir, yapraklar üst üste binmez.
    static func arrange(_ words: [MPVocabulary.CollectedWord]) -> [(spot: Int, word: MPVocabulary.CollectedWord)] {
        let recent = words.sorted { $0.date > $1.date }.prefix(spots.count)
        let byLength = recent.sorted { ($0.word.term.count, $0.id) < ($1.word.term.count, $1.id) }
        return zip([5, 0, 1, 2, 3, 4], byLength).map { (spot: $0, word: $1) }
    }

    var body: some View {
        let u = stage.unit
        let foot = CGPoint(x: stage.middle, y: stage.crest + 4 * u)
        ZStack(alignment: .topLeading) {
            HillScenery(stage: stage, isNight: isNight)
            TreeDrawing(isNight: isNight)
                .frame(width: 220 * u, height: 192 * u)
                .mpPose(on: shakes, seconds: MP.M.treeShake, anchor: .bottom, pose: Self.sway(at:))
                .sceneArrival(0.08)
                .standing(at: CGPoint(x: foot.x, y: foot.y + 8 * u))
            if words.isEmpty {
                ForEach(Array(Self.spots.enumerated()), id: \.offset) { index, spot in
                    Ellipse().fill(isNight ? MP.C.Pages.leafNight : MP.C.Pages.bud)
                        .frame(width: 12 * u, height: 18 * u)
                        .rotationEffect(.radians(0.3))
                        .sceneArrival(0.4 + Double(index) * 0.05, anchor: .center)
                        .position(x: foot.x + spot.x * u, y: foot.y + spot.y * u)
                }
            } else {
                ForEach(Self.arrange(words), id: \.word.id) { entry in leaf(entry.word, Self.spots[entry.spot], foot) }
            }
        }
        .frame(width: stage.width, height: stage.height, alignment: .topLeading)
        .accessibilityHidden(true)
    }

    private func leaf(_ item: MPVocabulary.CollectedWord, _ spot: CGPoint, _ foot: CGPoint) -> some View {
        let u = stage.unit, isOn = item.id == selectedID
        return Button {
            hops[item.id, default: 0] += 1
            onSelect(item)
        } label: {
            AtMostWide(limit: 104 * u) {
                Text(verbatim: item.word.term).mpText(.supporting).fontWeight(.heavy)
                    .foregroundStyle(MP.C.Meadow.ink)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    .accessibilityIdentifier("roomScene.label")
                    .padding(.horizontal, MPSpacing.md)
                    .frame(height: 28 * u)
            }
            .background {
                LeafShape().fill(isOn ? MP.C.Pages.leafOn : isNight ? MP.C.Pages.leafNight : MP.C.Pages.leaf)
            }
            .overlay(alignment: .top) {
                Capsule().fill(isNight ? MP.C.Pages.dashNight : MP.C.Pages.door)
                    .frame(width: 2.5 * u, height: 9 * u).offset(y: -7 * u)
            }
            .frame(minHeight: MPSize.minTouchParent)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .mpPose(on: hops[item.id, default: 0], seconds: MP.M.treeShake, anchor: .top, pose: Self.flutter(at:))
        .sceneArrival(0.35 + Double(abs(spot.x)) * 0.004, anchor: .top)
        .position(x: foot.x + spot.x * u, y: foot.y + (spot.y + 4) * u)
    }

    static func sway(at t: Double) -> MPPose {
        guard t > 0, t < MP.M.treeShake else { return .rest }
        return MPPose(angle: 0.035 * exp(-2.6 * t) * sin(11 * t))
    }

    static func flutter(at t: Double) -> MPPose {
        guard t > 0, t < MP.M.treeShake else { return .rest }
        let squeeze = 0.16 * exp(-4 * t) * sin(16 * t)
        return MPPose(scaleX: 1 + squeeze, scaleY: 1 - squeeze, angle: 0.4 * exp(-2.8 * t) * sin(13 * t))
    }
}

/// Uçları kıvrık yaprak.
private struct LeafShape: Shape {
    func path(in r: CGRect) -> Path {
        let h = r.height, k = min(h * 0.62, r.width / 2)
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.midY))
        p.addQuadCurve(to: CGPoint(x: r.minX + k, y: r.minY), control: CGPoint(x: r.minX + k * 0.2, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - k * 0.65, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.midY), control: CGPoint(x: r.maxX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX - k, y: r.maxY), control: CGPoint(x: r.maxX - k * 0.2, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + k * 0.65, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.midY), control: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// Ağaç; dibi tuvalin 8 birim üstünde, tepesine 180 birim yer var.
private struct TreeDrawing: View {
    let isNight: Bool

    /// Yaprak yığınları: renk, x, y, yarıçap.
    private static let crown: [(Int, CGFloat, CGFloat, CGFloat)] = [
        (0, -72, -4, 34), (0, 72, -8, 34), (1, -44, -40, 40), (1, 46, -42, 40), (0, 0, -20, 42),
        (2, 0, -60, 36), (2, -82, -26, 18), (2, 82, -32, 18),
    ]

    var body: some View {
        Canvas { context, size in
            let c = context.placed(size.width / 2, size.height * 184 / 192, scaleX: size.width / 220)
            let trunk = isNight ? MP.C.Pages.woodNight : MP.C.Pages.wood
            c.oval(0, 0, 60, 7, MP.C.World.ground)
            var branches = Path()
            branches.move(to: CGPoint(x: -6, y: -60))
            branches.addQuadCurve(to: CGPoint(x: -62, y: -96), control: CGPoint(x: -30, y: -92))
            branches.move(to: CGPoint(x: 6, y: -60))
            branches.addQuadCurve(to: CGPoint(x: 62, y: -98), control: CGPoint(x: 28, y: -90))
            c.stroke(branches, with: .color(trunk), style: StrokeStyle(lineWidth: 13, lineCap: .round))
            var stem = Path()
            stem.move(to: CGPoint(x: -34, y: 6))
            stem.addQuadCurve(to: CGPoint(x: -15, y: -50), control: CGPoint(x: -17, y: -8))
            stem.addLine(to: CGPoint(x: -10, y: -100))
            stem.addLine(to: CGPoint(x: 10, y: -100))
            stem.addLine(to: CGPoint(x: 15, y: -50))
            stem.addQuadCurve(to: CGPoint(x: 34, y: 6), control: CGPoint(x: 17, y: -8))
            stem.closeSubpath()
            c.fill(stem, with: .color(trunk))
            let leaves = isNight ? MP.C.Meadow.leavesNight : MP.C.Pages.crown
            for (tone, x, y, r) in Self.crown { c.dot(x * 0.95, -88 + y * 0.95, r * 0.95, leaves[tone % leaves.count]) }
        }
    }
}
