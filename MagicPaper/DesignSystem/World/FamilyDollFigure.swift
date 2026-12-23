import SwiftUI

/// Masal ailem kuklası, tam boy. Alt kenarı ayağıdır; `FriendFigure`'ın eşi.
struct FamilyDollFigure: View {
    let doll: FamilyDoll
    let height: CGFloat
    /// Artınca kendi hareketini bir kez oynar.
    var move = 0
    /// 0 uyanık, 1 uyuyor: göz kapanır, baş düşer, hareket yavaşlar.
    var sleepy: CGFloat = 0
    var lively = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @State private var start = Date()
    @State private var moveStart: Date?

    private var moves: Bool {
        lively && !reduceMotion && !holdsStill && !ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: !moves)) { timeline in
            let now = timeline.date
            let t = now.timeIntervalSince(start)
            let pose = moves
                ? DollMotion.rest(doll.kind, t: t * (1 - Double(sleepy) * 0.75))
                    + DollMotion.move(doll.kind, z: moveStart.map { now.timeIntervalSince($0) } ?? -1)
                : DollPose()
            let open = (moves ? FriendMotion.eye(t: t, seed: Double(doll.look) * 0.23) : 1) * (1 - Double(sleepy) * 0.92)
            FamilyDollDrawing(doll: doll, pose: pose, open: open, sleepy: Double(sleepy))
                .frame(width: height * doll.aspect, height: height)
                .rotationEffect(.radians(pose.body.spin))
                .scaleEffect(x: 1 - pose.body.stretch * 0.7, y: 1 + pose.body.stretch, anchor: .bottom)
                .rotationEffect(.radians(pose.body.lean), anchor: .bottom)
                .offset(y: -pose.body.lift * height)
                .opacity(pose.alpha)
        }
        .onChange(of: move) { _, _ in moveStart = Date() }
        .accessibilityHidden(true)
    }
}

/// Kuklanın yuvarlak yüzü: yüz sırasında ve kitabın kapağında. Yazı gibi durur, oynamaz.
struct FamilyDollFace: View {
    let doll: FamilyDoll
    let size: CGFloat

    var body: some View {
        let face = doll.face
        let height = size / (2 * face.r)
        FamilyDollDrawing(doll: doll, pose: DollPose(), open: 1, sleepy: 0)
            .frame(width: height * doll.aspect, height: height)
            // Yüzün ortası yuvarlağın ortasına gelir.
            .offset(x: -face.x * height, y: -(face.y + 0.5) * height)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Şekiller; tuval çerçeveden taşabilir (kulak, kalkan kol), bu yüzden payı vardır.
private struct FamilyDollDrawing: View {
    let doll: FamilyDoll
    let pose: DollPose
    let open: Double
    let sleepy: Double

    private static let margin = 0.35

    var body: some View {
        GeometryReader { geo in
            let unit = geo.size.height
            let margin = unit * Self.margin
            Canvas { context, size in
                context.translateBy(x: size.width / 2, y: size.height - margin)
                context.scaleBy(x: unit, y: unit)
                for part in doll.parts { draw(part, in: context) }
            }
            .frame(width: geo.size.width + 2 * margin, height: unit + 2 * margin)
            .offset(x: -margin, y: -margin)
        }
    }

    private func draw(_ part: DollPart, in base: GraphicsContext) {
        var context = base
        let head = pose.body.head + sleepy * 0.12
        let angle: Double = switch part.bone {
        case .body: 0
        case .head, .eye: head
        case .fish: pose.body.head
        case .tail: doll.kind == .turtle ? 0 : pose.body.tail
        case .armLeft: pose.armLeft
        case .armRight: pose.armRight
        }
        // Kaplumbağada `tail` başın kabuğa çekilme payıdır.
        if doll.kind == .turtle, part.bone == .head || part.bone == .eye {
            context.translateBy(x: -0.42 * pose.body.tail, y: 0)
        }
        let pivot = doll.pivot(part.bone == .eye ? .head : part.bone)
        context.translateBy(x: pivot.x, y: pivot.y)
        context.rotate(by: .radians(angle))
        context.translateBy(x: -pivot.x, y: -pivot.y)
        let shading = GraphicsContext.Shading.color(MP.C.Doll.color(part.ink, doll: doll))

        switch part.shape {
        case .oval(let x, let y, let rx, let ry, let tilt):
            context.translateBy(x: x, y: y)
            context.rotate(by: .radians(tilt))
            // Göz kırpınca ince bir çizgi kalır.
            let tall = part.bone == .eye ? max(ry * open, 0.006) : ry
            context.fill(Path(ellipseIn: CGRect(x: -rx, y: -tall, width: rx * 2, height: tall * 2)), with: shading)
        case .blob(let points):
            context.fill(Self.closed(points), with: shading)
        case .stroke(let points, let width):
            context.stroke(Self.open(points), with: shading,
                           style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
    }

    private static func middle(_ a: DollPoint, _ b: DollPoint) -> CGPoint {
        CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }

    private static func closed(_ points: [DollPoint]) -> Path {
        Path { path in
            guard let first = points.first, let last = points.last else { return }
            path.move(to: middle(last, first))
            for (i, point) in points.enumerated() {
                path.addQuadCurve(to: middle(point, points[(i + 1) % points.count]), control: CGPoint(x: point.x, y: point.y))
            }
            path.closeSubpath()
        }
    }

    private static func open(_ points: [DollPoint]) -> Path {
        Path { path in
            guard let first = points.first, let last = points.last else { return }
            path.move(to: CGPoint(x: first.x, y: first.y))
            for i in points.indices.dropFirst().dropLast() {
                let end = i == points.count - 2 ? CGPoint(x: last.x, y: last.y) : middle(points[i], points[i + 1])
                path.addQuadCurve(to: end, control: CGPoint(x: points[i].x, y: points[i].y))
            }
            if points.count == 2 { path.addLine(to: CGPoint(x: last.x, y: last.y)) }
        }
    }
}

/// Renkler `MPTheme`'de; eşleme burada, çünkü tema widget hedefinde de derlenir.
extension MP.C.Doll {
    static func color(_ ink: DollInk, doll: FamilyDoll) -> Color {
        let i = doll.look
        let isBright = doll.kind == .bird || doll.kind == .fish
        switch ink {
        case .wood: return wood
        case .outfit: return outfit[i]
        case .outfitShade: return outfitShade[i]
        case .hair: return hair[i]
        case .fur: return doll.kind == .imaginary ? dream[i] : isBright ? bright[i] : fur[i]
        case .furShade: return doll.kind == .imaginary ? dreamShade[i] : isBright ? brightShade[i] : furShade[i]
        case .belly: return belly
        case .ink: return self.ink
        case .white: return white
        case .cheek: return cheek
        case .beak: return beak
        case .shell: return shell[i]
        case .shellShade: return shellShade[i]
        case .skin: return skin
        case .water: return water
        case .glass: return glass
        case .glow: return glow
        }
    }
}

#Preview("Masal ailem kuklaları") {
    ScrollView {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], spacing: 24) {
            ForEach(FamilyDoll.Kind.allCases, id: \.self) { kind in
                FamilyDollFigure(doll: FamilyDoll(kind: kind, look: 0), height: 150, move: 1)
            }
        }
    }
    .background(MP.C.World.lilac)
}
