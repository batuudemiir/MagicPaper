import SwiftUI

/// Kalın ilerleme çubuğu: jöle gibi dolar, ucunda yıldız parlar.
struct JellyProgressBar: View {
    /// 0...1
    let progress: Double
    var tint: Color = MP.C.introPurple
    var track: Color = MP.C.World.ground

    private static let thickness: CGFloat = 14
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var spark = false

    var body: some View {
        GeometryReader { proxy in
            let fill = max(Self.thickness, proxy.size.width * min(max(progress, 0), 1))
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(tint)
                    .frame(width: fill)
                    .overlay(alignment: .top) {
                        Capsule().fill(MP.C.World.shine)
                            .frame(height: 3)
                            .padding(.horizontal, MP.S.x2)
                            .padding(.top, MP.S.x1 - 1)
                    }
                IntroSparkle()
                    .fill(MP.C.introPaper)
                    .frame(width: 26, height: 26)
                    .scaleEffect(spark ? 1 : 0)
                    .rotationEffect(.degrees(spark ? 90 : 0))
                    .offset(x: fill - 13)
            }
            .animation(reduceMotion ? MP.M.base : MP.M.Hill.jelly, value: progress)
        }
        .frame(height: Self.thickness)
        .task(id: progress) {
            guard !reduceMotion, progress > 0 else { return }
            withAnimation(MP.M.pop) { spark = true }
            do { try await Task.sleep(for: .milliseconds(450)) } catch { spark = false; return }
            withAnimation(MP.M.base) { spark = false }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("İlerleme")
        .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
    }
}

/// Konuşma balonu: kuyruğunun ucundan şişer, sözcükler sırayla düşer. Söz değişince
/// boyu yaylanır. Kuyruk sol altta, konuşana doğru.
struct WorldBubble: View {
    let text: String
    /// Kuyruğun balonun solundan uzaklığı; `nil` ise kuyruk yok.
    var tail: CGFloat? = 28
    var animated = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var open = false

    private var moving: Bool { animated && !reduceMotion }

    var body: some View {
        DroppingWords(text: text, animated: moving)
            .id(text)
            .transition(.opacity)
            .padding(.horizontal, MP.S.x4)
            .padding(.vertical, MP.S.x3)
            .background {
                BubbleShape(tail: tail)
                    .fill(MP.C.World.ground)
                    .offset(y: MP.E.widthLG)
                BubbleShape(tail: tail).fill(MP.C.introPaper)
            }
            .padding(.bottom, BubbleShape.tailHeight)
            .scaleEffect(open || !moving ? 1 : 0.02, anchor: .bottomLeading)
            .rotationEffect(.degrees(open || !moving ? 0 : -20), anchor: .bottomLeading)
            .opacity(open || !animated ? 1 : 0)
            .animation(moving ? MP.M.Hill.jelly : MP.M.base, value: text)
            .onAppear { withAnimation(moving ? MP.M.Hill.jelly : MP.M.base) { open = true } }
    }
}

private struct BubbleShape: Shape {
    static let tailHeight: CGFloat = 14
    let tail: CGFloat?

    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: MP.R.button, style: .continuous)
        guard let tail else { return path }
        let x = min(rect.minX + tail, rect.maxX - MP.R.button)
        path.move(to: CGPoint(x: x - 11, y: rect.maxY - 3))
        path.addLine(to: CGPoint(x: x + 13, y: rect.maxY - 3))
        path.addQuadCurve(to: CGPoint(x: x - 16, y: rect.maxY + Self.tailHeight),
                          control: CGPoint(x: x + 2, y: rect.maxY + Self.tailHeight * 0.6))
        path.addQuadCurve(to: CGPoint(x: x - 11, y: rect.maxY - 3), control: CGPoint(x: x - 9, y: rect.maxY + 6))
        path.closeSubpath()
        return path
    }
}

/// Sözcükler (iOS 18: harf harf) yukarıdan sırayla düşer. Yerleşim baştan kurulur,
/// satır kaymaz. iOS 17'de ve Hareketi Azalt'ta yalnızca belirir.
struct DroppingWords: View {
    let text: String
    var animated = true
    @Environment(\.locale) private var locale
    @State private var progress: Double = 0

    private var duration: Double { 0.4 + Double(text.count) * 0.012 }

    var body: some View {
        // Ad içeren cümle hazır gelir: anahtar değilse olduğu gibi yazılır.
        let words = Text(verbatim: MPAppLanguage.interfaceText(text, locale: locale))
        Group {
            if animated, #available(iOS 18.0, *) {
                words.textRenderer(DropRenderer(progress: progress))
            } else {
                words
            }
        }
        .mpText(.cardTitle)
        .foregroundStyle(MP.C.introInk)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .task {
            guard animated else { return }
            withAnimation(.linear(duration: duration)) { progress = 1 }
        }
    }
}

@available(iOS 18.0, *)
private struct DropRenderer: TextRenderer, Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        var slices: [Text.Layout.RunSlice] = []
        for line in layout { for run in line { for slice in run { slices.append(slice) } } }
        guard progress < 1, !slices.isEmpty else {
            for line in layout { context.draw(line) }
            return
        }
        // Her harf kendi payında iner; paylar üst üste biner.
        let share = 0.35
        for (i, slice) in slices.enumerated() {
            let begin = Double(i) / Double(slices.count) * (1 - share)
            let u = min(max((progress - begin) / share, 0), 1)
            guard u > 0 else { continue }
            let settle = 1 - pow(1 - u, 3)
            var glyph = context
            glyph.opacity = min(1, u * 3)
            glyph.translateBy(x: 0, y: -12 * (1 - settle))
            glyph.draw(slice)
        }
    }
}
