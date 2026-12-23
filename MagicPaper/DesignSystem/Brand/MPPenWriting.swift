import SwiftUI

// Markanın kalemi (18 Aralık 2026, Batuhan: "splashdaki kalem yazma efektini
// uygulamanın ana animasyonu yapmak istiyorum, farklı loadinglerde,
// yüklemelerde bu tarz bir marka kimliği"). Açılış perdesinde "MagicPaper"
// yazısını yazan kalem artık uygulamanın tek bekleme dili:
//
// - `MPHandwrittenWordmark`: logodaki yazı, kalemle yazılır (açılış perdesi).
// - `MPPenLoader`: aynı yazı döngüde yazılır; tam ekran ve bölüm beklemeleri.
// - `MPPenScribble`: küçük kalem karalaması; düğme içi ve satır içi beklemeler.
// - `MPPenWrittenText`: herhangi bir metni aynı kalemle yazar ("Masal yazılıyor").
//
// Hepsinin imzası aynı: yuvarlak uçlu çizgi ve ucunda yürüyen sarı parıltı
// (`IntroSparkle`). Sistem dönen çarkı (`ProgressView()`) yeni ekranda kullanılmaz.
// Reduce Motion'da kalem yürümez: yazı belirir, yavaşça nefes alır.

// MARK: - Renkler

/// Yazının renk takımı. "Magic" ve "Paper" logodaki gibi iki renk; yıldız ve
/// kalemin ucu sarı.
struct MPWordmarkTone: Equatable {
    let magic: Color
    let paper: Color
    let star: Color

    /// Mor ya da gece zeminde: logonun kendisi (beyaz + sarı).
    static let onColor = MPWordmarkTone(magic: MP.C.introPaper, paper: MP.C.introStar, star: MP.C.introStar)
    /// Kâğıt (beyaz, krem) zeminde: mor + koyu hardal; sarı yıldız.
    static let onPaper = MPWordmarkTone(magic: MP.C.introPurple, paper: MP.C.wordmarkPaperOnLight, star: MP.C.introStar)
}

// MARK: - Yazı

/// Logodaki "MagicPaper": "Magic" ve "Paper" iki renk; i'nin noktası yıldız.
/// Harfler dolgu, kalem harflerin orta çizgisini izleyen kalın bir maske
/// (`WordmarkPaths`, logodan `Tools/make_wordmark_paths.py` ile).
struct MPHandwrittenWordmark: View {
    /// 0...1, kalemin geldiği yer.
    let progress: CGFloat
    /// i'nin yıldızı kondu mu.
    let dotted: Bool
    let reduceMotion: Bool
    var tone: MPWordmarkTone = .onColor

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            ZStack(alignment: .topLeading) {
                ZStack {
                    WordmarkFill(polygons: WordmarkPaths.magic)
                        .fill(tone.magic, style: FillStyle(eoFill: true))
                    WordmarkFill(polygons: WordmarkPaths.paper)
                        .fill(tone.paper, style: FillStyle(eoFill: true))
                }
                .mask {
                    if reduceMotion {
                        Rectangle().opacity(progress)
                    } else {
                        WordmarkStrokes()
                            .trim(from: 0, to: progress)
                            .stroke(style: StrokeStyle(lineWidth: WordmarkPaths.penWidth * w,
                                                       lineCap: .round, lineJoin: .round))
                    }
                }

                if !reduceMotion {
                    MPPenTip(trail: WordmarkStrokes(), progress: progress, size: WordmarkPaths.penWidth * w * 0.7)
                        .fill(tone.star)
                        .opacity(progress > 0 && progress < 1 ? 1 : 0)
                }

                IntroSparkle()
                    .fill(tone.star)
                    .frame(width: WordmarkPaths.dotSize * w * 1.15, height: WordmarkPaths.dotSize * w * 1.15)
                    .scaleEffect(dotted ? 1 : 0)
                    .rotationEffect(.degrees(dotted ? 0 : -90))
                    .animation(reduceMotion ? .easeOut(duration: 0.2) : MP.M.pop, value: dotted)
                    .position(x: WordmarkPaths.dot.x * w, y: WordmarkPaths.dot.y * w)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Harflerin dış ve iç çizgileri; köşeler orta noktalardan geçen eğrilerle yumuşar.
private struct WordmarkFill: Shape {
    let polygons: [[CGPoint]]

    func path(in rect: CGRect) -> Path {
        let s = rect.width
        var path = Path()
        for poly in polygons where poly.count > 2 {
            let pts = poly.map { CGPoint(x: rect.minX + $0.x * s, y: rect.minY + $0.y * s) }
            path.move(to: Self.mid(pts[pts.count - 1], pts[0]))
            for i in 0..<pts.count {
                path.addQuadCurve(to: Self.mid(pts[i], pts[(i + 1) % pts.count]), control: pts[i])
            }
            path.closeSubpath()
        }
        return path
    }

    private static func mid(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
        CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }
}

/// Kalemin yolu: harflerin orta çizgileri, yazılış sırasıyla.
private struct WordmarkStrokes: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width
        var path = Path()
        for stroke in WordmarkPaths.strokes where !stroke.isEmpty {
            path.addLines(stroke.map { CGPoint(x: rect.minX + $0.x * s, y: rect.minY + $0.y * s) })
        }
        return path
    }
}

/// Kalemin ucundaki parıltı: verilen yolun `progress` kadarının vardığı yerde durur.
struct MPPenTip<Trail: Shape>: Shape {
    let trail: Trail
    var progress: CGFloat
    let size: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        guard progress > 0 else { return Path() }
        let drawn = trail.path(in: rect).trimmedPath(from: 0, to: min(progress, 1))
        guard let tip = drawn.currentPoint else { return Path() }
        return IntroSparkle().path(in: CGRect(x: tip.x - size / 2, y: tip.y - size / 2, width: size, height: size))
    }
}

// MARK: - Yükleme: yazı döngüde

/// Markanın yükleme göstergesi: "MagicPaper" kalemle yazılır, yıldız konar,
/// bir an durur, silinir ve yeniden yazılır. Bekleme sürdükçe döner.
///
/// Tam ekran beklemelerde ve bir bölümün içi dolarken. Düğme ve satır içinde
/// `MPPenScribble`. Zemine göre `tone`: mor/gece zeminde `.onColor`, kâğıtta `.onPaper`.
/// Reduce Motion: yazı durur, yavaşça nefes alır.
struct MPPenLoader: View {
    var width: CGFloat = 180
    var tone: MPWordmarkTone = .onPaper
    /// VoiceOver'ın okuduğu söz.
    var label: String = "Yükleniyor"

    /// Bir yazılış (sn). Açılış perdesinden (0,65 sn) sakin: bekleme bir an değil.
    static let writing: Double = 1.1
    /// Yıldız konduktan sonra yazı bu kadar durur (sn).
    static let rest: Double = 0.7

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var written: CGFloat = 0
    @State private var dotted = false
    @State private var faded = false

    var body: some View {
        MPHandwrittenWordmark(progress: written, dotted: dotted, reduceMotion: reduceMotion, tone: tone)
            .frame(width: width, height: width * WordmarkPaths.aspect)
            .opacity(faded ? (reduceMotion ? 0.55 : 0) : 1)
            .task(id: reduceMotion) { await loop() }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(LocalizedStringKey(label)))
            .allowsHitTesting(false)
    }

    private func loop() async {
        if reduceMotion {
            written = 1
            dotted = true
            withAnimation(MP.M.idle) { faded = true }
            return
        }
        while !Task.isCancelled {
            var reset = Transaction()
            reset.disablesAnimations = true
            withTransaction(reset) {
                written = 0
                dotted = false
                faded = false
            }
            do {
                try await Task.sleep(for: .milliseconds(60))
                withAnimation(MP.M.pen(Self.writing)) { written = 1 }
                try await Task.sleep(for: .milliseconds(Int(Self.writing * 1000) - 80))
                dotted = true
                try await Task.sleep(for: .milliseconds(Int(Self.rest * 1000)))
                withAnimation(MP.M.base) { faded = true }
                try await Task.sleep(for: .milliseconds(340))
            } catch { return }
        }
    }
}

// MARK: - Küçük bekleme: kalem karalaması

/// Kalemin küçük hali: el yazısı gibi halkalı bir çizgi soldan sağa yazılır,
/// ucunda sarı parıltı; biter, silinir, yeniden yazar. Düğmelerin "bekliyor"
/// hali ve satır içi beklemeler (eşitleme, silme adımları).
struct MPPenScribble: View {
    /// Çizginin rengi: düğmede yazının rengi.
    var color: Color = MPColor.actionPrimary
    var tip: Color = MP.C.introStar
    var width: CGFloat = 36

    static let writing: Double = 0.85

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var written: CGFloat = 0
    @State private var faded = false

    private var height: CGFloat { width * 0.42 }
    private var line: CGFloat { max(2, width * 0.075) }

    var body: some View {
        ZStack {
            ScribblePath()
                .trim(from: 0, to: written)
                .stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round))
            if !reduceMotion {
                MPPenTip(trail: ScribblePath(), progress: written, size: line * 3.2)
                    .fill(tip)
                    .opacity(written > 0 && written < 1 ? 1 : 0)
            }
        }
        .padding(line * 1.6)
        .frame(width: width + line * 3.2, height: height + line * 3.2)
        .opacity(faded ? (reduceMotion ? 0.45 : 0) : 1)
        .task(id: reduceMotion) { await loop() }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func loop() async {
        if reduceMotion {
            written = 1
            withAnimation(MP.M.idle) { faded = true }
            return
        }
        while !Task.isCancelled {
            var reset = Transaction()
            reset.disablesAnimations = true
            withTransaction(reset) {
                written = 0
                faded = false
            }
            do {
                try await Task.sleep(for: .milliseconds(40))
                withAnimation(.easeInOut(duration: Self.writing)) { written = 1 }
                try await Task.sleep(for: .milliseconds(Int(Self.writing * 1000) + 180))
                withAnimation(MP.M.easeOut) { faded = true }
                try await Task.sleep(for: .milliseconds(240))
            } catch { return }
        }
    }
}

/// Üç halkalı el yazısı çizgisi (uzatılmış sikloid): "ℓℓℓ" gibi.
private struct ScribblePath: Shape {
    func path(in rect: CGRect) -> Path {
        let loops = 3.0
        let a = 1.0, b = 1.9
        let tMax = loops * 2 * .pi
        let samples = 72
        func raw(_ t: Double) -> CGPoint { CGPoint(x: a * t - b * sin(t), y: -b * cos(t)) }
        let points = (0...samples).map { raw(tMax * Double($0) / Double(samples)) }
        let minX = points.map(\.x).min() ?? 0, maxX = points.map(\.x).max() ?? 1
        var path = Path()
        for (i, p) in points.enumerated() {
            let x = rect.minX + (p.x - minX) / (maxX - minX) * rect.width
            let y = rect.midY + p.y / (b * 2) * rect.height
            if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        return path
    }
}

// MARK: - Metni kalemle yazmak

/// Bir metni markanın kalemiyle yazar: harfler soldan sağa, satır satır
/// belirir; yazının vardığı yerde sarı parıltı yürür. Metnin yerleşimi baştan
/// kurulur, satırlar yazarken kaymaz.
///
/// Metin değişince yeniden yazması için çağıran `.id(metin)` verir.
/// iOS 17'de ve Reduce Motion'da metin yalnızca belirir.
struct MPPenWrittenText: View {
    let text: Text
    /// Kalemin baştan sona yürüme süresi (sn); tempo genişliğe göre eşit.
    var duration: Double = 0.8
    var delay: Double = 0
    var animated: Bool = true
    var tip: Color = MP.C.introStar
    var tipSize: CGFloat = 14

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: Double = 0
    @State private var shown = false

    private var moving: Bool { animated && !reduceMotion }

    var body: some View {
        if #available(iOS 18.0, *) {
            text
                .textRenderer(PenWriteRenderer(progress: moving ? progress : 1, tip: tip, tipSize: tipSize))
                .opacity(moving || shown ? 1 : 0)
                .task {
                    guard moving else {
                        withAnimation(MP.M.base) { shown = true }
                        return
                    }
                    if delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
                    if Task.isCancelled { return }
                    withAnimation(.linear(duration: duration)) { progress = 1 }
                }
        } else {
            text
                .opacity(shown ? 1 : 0)
                .onAppear { withAnimation(MP.M.base.delay(delay)) { shown = true } }
        }
    }
}

/// Metnin glif parçalarını genişliklerine göre sırayla çizer; yarım kalan
/// parçayı kalemin vardığı yere kadar kırpar ve oraya parıltıyı koyar.
@available(iOS 18.0, *)
private struct PenWriteRenderer: TextRenderer, Animatable {
    var progress: Double
    let tip: Color
    let tipSize: CGFloat

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    /// Parıltı satırın ucundan taşabilir; kırpılmasın.
    var displayPadding: EdgeInsets {
        EdgeInsets(top: tipSize, leading: tipSize, bottom: tipSize, trailing: tipSize)
    }

    func draw(layout: Text.Layout, in ctx: inout GraphicsContext) {
        ctx.translateBy(x: -layout.drift(padding: displayPadding.leading), y: 0)
        if progress >= 1 {
            for line in layout { ctx.draw(line) }
            return
        }
        var slices: [Text.Layout.RunSlice] = []
        for line in layout {
            for run in line {
                for slice in run { slices.append(slice) }
            }
        }
        let widths = slices.map { max($0.typographicBounds.rect.width, 0) }
        let total = widths.reduce(0, +)
        guard total > 0, progress > 0 else { return }

        var remaining = progress * total
        var tipAt: CGPoint?
        for (slice, width) in zip(slices, widths) {
            if remaining >= width {
                ctx.draw(slice)
                remaining -= width
                continue
            }
            let r = slice.typographicBounds.rect
            var partial = ctx
            partial.clip(to: Path(CGRect(x: r.minX, y: r.minY - r.height * 0.5,
                                         width: remaining, height: r.height * 2)))
            partial.draw(slice)
            tipAt = CGPoint(x: r.minX + remaining, y: r.midY)
            break
        }
        if let tipAt {
            let box = CGRect(x: tipAt.x - tipSize / 2, y: tipAt.y - tipSize / 2, width: tipSize, height: tipSize)
            ctx.fill(IntroSparkle().path(in: box), with: .color(tip))
        }
    }
}

#Preview("Marka kalemi") {
    VStack(spacing: MP.S.x8) {
        MPPenLoader()
        MPPenLoader(width: 220, tone: .onColor)
            .padding(MP.S.x6)
            .background(MP.C.introPurple, in: RoundedRectangle(cornerRadius: MP.R.card))
        MPPenScribble()
        MPButton(title: "Hazırlanıyor", fullWidth: true, isLoading: true) {}
        MPPenWrittenText(text: Text("Masal yazılıyor").font(MP.F.introDisplay(false)),
                         duration: 0.9, tip: MP.C.introStar, tipSize: 22)
            .id(UUID())
    }
    .padding()
}
