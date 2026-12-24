import SwiftUI
import StoryEngine

// Seçimlere dünyanın cevabı: yayılan gök, doğan ay, uzayan filiz, kurulan çadır.

/// Gök: renk değişince yenisi `origin`'den kâğıt kenarlı bir daire olarak yayılır.
/// Hareketi Azalt'ta solarak değişir.
struct SpreadingSky: View {
    let color: Color
    var origin = UnitPoint(x: 0.5, y: 0.9)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var base: Color?
    @State private var turns = 0

    var body: some View {
        ZStack {
            // Zemin eski renge hemen geçer. Canlandırılmış bir değişimin içinde
            // solarak geçince, eski daire giderken gök bir an beyazlıyordu.
            Rectangle().fill(base ?? color).transaction { $0.animation = nil }
            if reduceMotion {
                Rectangle().fill(color).id(turns).transition(.opacity)
            } else if turns > 0 {
                SkyDisc(color: color, origin: origin).id(turns)
            }
        }
        .onChange(of: color) { old, _ in
            base = old
            if reduceMotion { withAnimation(MP.M.base) { turns += 1 } } else { turns += 1 }
        }
        .accessibilityHidden(true)
    }
}

private struct SkyDisc: View {
    let color: Color
    let origin: UnitPoint
    @State private var grown = false

    var body: some View {
        GeometryReader { geo in
            let reach = 2.3 * hypot(geo.size.width, geo.size.height)
            ScallopCircle()
                .fill(color)
                .frame(width: reach, height: reach)
                .scaleEffect(grown ? 1 : 0.001)
                .position(x: geo.size.width * origin.x, y: geo.size.height * origin.y)
        }
        .clipped()
        .allowsHitTesting(false)
        .onAppear { withAnimation(MP.M.page) { grown = true } }
    }
}

extension StoryMode {
    /// Tür seçilince gök bu renge döner.
    var worldSky: Color {
        switch self {
        case .bedtime: MP.C.introNight
        case .learning: MP.C.Creation.learningSky
        case .adventure: MP.C.Creation.adventureSky
        }
    }
}

/// Dünyanın cevabı: gece ay doğar, öğrenmede filiz uzar, macerada çadır kurulur.
/// Alt kenarı tepenin üstüdür; `size` boyudur.
struct WorldAnswer: View {
    let mode: StoryMode
    let size: CGFloat
    @State private var out = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            switch mode {
            case .bedtime:
                WorldMoon(size: size * 0.8)
                    .offset(y: -size * 0.45)
                    .offset(y: out || reduceMotion ? 0 : size)
            case .learning:
                SproutArt().frame(width: size * 0.8, height: size)
                    .scaleEffect(out || reduceMotion ? 1 : 0.02, anchor: .bottom)
            case .adventure:
                TentArt().frame(width: size * 1.1, height: size)
                    .scaleEffect(x: out || reduceMotion ? 1 : 1.3, y: out || reduceMotion ? 1 : 0.02, anchor: .bottom)
            }
        }
        .opacity(out ? 1 : 0)
        .onAppear { withAnimation(reduceMotion ? MP.M.base : MP.M.pop) { out = true } }
        .accessibilityHidden(true)
    }
}

/// Işık halkalı hilal.
struct WorldMoon: View {
    let size: CGFloat

    var body: some View {
        IntroMoon(diameter: size)
            .rotationEffect(.degrees(-14))
            .background {
                ZStack {
                    Circle().fill(MP.C.Creation.halo).frame(width: size * 1.9, height: size * 1.9)
                    Circle().fill(MP.C.Creation.halo).frame(width: size * 1.45, height: size * 1.45)
                }
            }
    }
}

private struct SproutArt: View {
    var body: some View {
        Canvas { context, size in
            let s = size.height / 104
            let foot = CGPoint(x: size.width / 2, y: size.height)
            var stem = Path()
            stem.move(to: foot)
            stem.addQuadCurve(to: CGPoint(x: foot.x, y: foot.y - 84 * s), control: CGPoint(x: foot.x - 5 * s, y: foot.y - 44 * s))
            context.stroke(stem, with: .color(MP.C.Creation.sproutStem), style: StrokeStyle(lineWidth: 6 * s, lineCap: .round))
            for (y, side, grow) in [(34.0, -1.0, 0.8), (52, 1, 1), (84, -1, 1.05), (84, 1, 1.05)] {
                var leaf = context
                leaf.translateBy(x: foot.x, y: foot.y - y * s)
                leaf.scaleBy(x: side * grow * s, y: grow * s)
                var path = Path()
                path.move(to: .zero)
                path.addQuadCurve(to: CGPoint(x: 34, y: -14), control: CGPoint(x: 12, y: -20))
                path.addQuadCurve(to: .zero, control: CGPoint(x: 24, y: 6))
                leaf.fill(path, with: .color(MP.C.Creation.sproutLeaf))
            }
        }
    }
}

private struct TentArt: View {
    var body: some View {
        Canvas { context, size in
            typealias C = MP.C.Creation
            var c = context
            let s = size.height / 96
            c.translateBy(x: size.width / 2, y: size.height)
            c.scaleBy(x: s, y: s)
            func shape(_ points: [CGPoint]) -> Path {
                var path = Path()
                path.addLines(points)
                path.closeSubpath()
                return path
            }
            var poles = Path()
            for side in [-1.0, 1.0] {
                poles.move(to: CGPoint(x: -5 * side, y: -92))
                poles.addLine(to: CGPoint(x: 4 * side, y: -80))
            }
            c.stroke(poles, with: .color(C.tentPole), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            let tip = CGPoint(x: 0, y: -84)
            c.fill(shape([tip, CGPoint(x: 50, y: 0), CGPoint(x: -50, y: 0)]), with: .color(C.tent))
            for side in [-1.0, 1.0] {
                c.fill(shape([tip, CGPoint(x: 50 * side, y: 0), CGPoint(x: 30 * side, y: 0)]), with: .color(C.tentStripe))
            }
            var door = Path()
            door.move(to: CGPoint(x: 0, y: -54))
            door.addQuadCurve(to: CGPoint(x: 17, y: 0), control: CGPoint(x: 5, y: -20))
            door.addLine(to: CGPoint(x: -17, y: 0))
            door.addQuadCurve(to: CGPoint(x: 0, y: -54), control: CGPoint(x: -5, y: -20))
            c.fill(door, with: .color(C.tentInside))
            c.fill(Path(ellipseIn: CGRect(x: -5, y: -14, width: 10, height: 10)), with: .color(MP.C.introStar))
        }
    }
}

/// Arkadan dönen ışınlar (Masal hazır, gündüz).
struct WorldRays: Shape {
    var count = 12

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        var path = Path()
        for i in 0..<count {
            let a = 2 * Double.pi * Double(i) / Double(count), half = Double.pi / Double(count) / 2
            path.move(to: c)
            path.addLine(to: CGPoint(x: c.x + r * cos(a - half), y: c.y + r * sin(a - half)))
            path.addLine(to: CGPoint(x: c.x + r * cos(a + half), y: c.y + r * sin(a + half)))
            path.closeSubpath()
        }
        return path
    }
}

// MARK: - Kitap

/// Çocuğun kitabı şimdiye kadarki cevaplarla: önce arkadaşın yüzü, sonra türün
/// resmi, köşede konunun çıkartması, yazılırken kapağa giren arkadaş.
struct CreationBook: View {
    /// Etiketteki söz: "Elif'in".
    let label: String
    let actor: WorldActor?
    let mode: StoryMode?
    /// Konunun simgesi; `nil` çıkartma yok.
    let sticker: String?
    let width: CGFloat
    var thickness: CGFloat = 0
    /// Arkadaşın kapakta belirişi, 0...1.
    var inside: CGFloat = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var height: CGFloat { GrowingBook<EmptyView>.height(width: width) }

    var body: some View {
        GrowingBook(label: label, width: width, color: actor?.color ?? MP.C.introPurple, thickness: thickness) {
            ZStack {
                // Gök de arkadaşın rengi: kapak bir ton koyu durur, kenarı kaybolmaz.
                if mode == nil { MP.C.World.ground }
                if let actor, mode == nil {
                    WorldActorFace(actor: actor, size: width * 0.5)
                        .padding(MP.S.x1 / 2)
                        .background(MP.C.introPaper, in: Circle())
                        .offset(x: width * 0.03, y: height * 0.14)
                }
                if let mode {
                    Image(decorative: mode.sceneAsset)
                        .resizable()
                        .scaledToFill()
                        .frame(width: width, height: height)
                        .clipped()
                        .transition(reduceMotion ? .opacity : .coverReveal)
                }
                if inside > 0.01, let actor { cast(actor) }
            }
            .frame(width: width, height: height)
        }
        .overlay {
            if let sticker {
                TopicSticker(symbol: sticker, size: width * 0.4)
                    .rotationEffect(.degrees(8))
                    .position(x: width * 0.89, y: height * 0.87)
                    .transition(reduceMotion ? .opacity : .scale(scale: 1.6).combined(with: .opacity))
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private func cast(_ actor: WorldActor) -> some View {
        switch actor {
        case .friend(let friend):
            BookFriend(friend: friend, bookWidth: width).scaleEffect(inside, anchor: .bottom)
        case .family, .medal, .surprise:
            VStack {
                Spacer(minLength: 0)
                WorldActorFigure(actor: actor, height: height * 0.42, lively: false).scaleEffect(inside, anchor: .bottom)
            }
            .padding(.bottom, MP.S.x1)
        }
    }
}

private struct CoverRevealShape: Shape {
    var amount: CGFloat
    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let r = max(0, amount) * hypot(rect.width, rect.height)
        return Path(ellipseIn: CGRect(x: rect.midX - r, y: rect.midY - r, width: 2 * r, height: 2 * r))
    }
}

private struct CoverReveal: ViewModifier {
    let amount: CGFloat
    func body(content: Content) -> some View { content.clipShape(CoverRevealShape(amount: amount)) }
}

extension AnyTransition {
    /// Resim kapağa konduğu yerden daire olarak açılır.
    static var coverReveal: AnyTransition {
        .modifier(active: CoverReveal(amount: 0), identity: CoverReveal(amount: 1))
    }
}

/// Konunun yuvarlak çıkartması.
struct TopicSticker: View {
    let symbol: String
    let size: CGFloat

    var body: some View {
        MPIcon(symbol, size: size * 0.54, weight: .bold)
            .foregroundStyle(MP.C.introPurple)
            .frame(width: size, height: size)
            .background(MP.C.introPaper, in: Circle())
            .background { Circle().fill(MP.C.World.ground).offset(y: MP.S.x1 / 2) }
            .accessibilityHidden(true)
    }

    /// "Fark etmez"in çıkartması.
    static let any = "star.fill"
}

/// Harfleri sırayla zıplayan dünya başlığı; söz değişince yeniden gelir.
struct WorldTitle: View {
    let text: String
    var color: Color = MP.C.introInk
    var style: MPTextStyle = .cover
    var delay: Double = 0

    var body: some View {
        Letters(text: text, delay: delay)
            .id(text)
            .mpText(style)
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .accessibilityAddTraits(.isHeader)
    }

    private struct Letters: View {
        let text: String
        let delay: Double
        @State private var run = 0

        var body: some View {
            MPClock(run: run, seconds: delay + Double(text.count) * MP.M.SealBeat.letterGap + 0.8, waits: true) { t in
                MPPopText(text: Text(LocalizedStringKey(text)), time: t - delay)
            }
            .onAppear { run = 1 }
        }
    }
}
