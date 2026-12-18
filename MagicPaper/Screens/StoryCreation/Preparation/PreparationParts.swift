import SwiftUI

// 21 · Masal yazılıyor ekranının parçaları (16 Aralık 2026, Batuhan: "daha yeni
// bir yazılıyor sayfası", "onboardingde yaptığımız animasyonlara, efektlere
// benzer şekilde olabilir"). İlk açılışın dili: düz, doygun bir zemin, dev
// başlık, beyaz çıkartmalar hafif eğik yaylanarak gelir, büyük Ragi kenardan taşar.
//
// Sıra, metin ve süre yine `StoryPreparationScript`'te; buradakiler yalnızca
// adımları görünür kılar. Hepsi Reduce Motion'da çapraz geçişe döner.

// MARK: - Zemin

/// Ekranın zemini ve yazı rengi: masalın moduna göre ilk açılışın renklerinden biri.
struct PreparationPalette: Equatable {
    let background: Color
    let ink: Color
    /// Çıkartma simgelerinin rengi.
    let accent: Color
    let sparkle: Color
    /// Markanın kaleminin ucu (`MPPenWrittenText`): başlığı yazan parıltı.
    let pen: Color
    /// Kapak gelince altına yazılan "MagicPaper" imzasının renkleri.
    let wordmark: MPWordmarkTone

    static func of(_ facts: PreparationFacts?) -> PreparationPalette {
        if facts?.isBedtime == true || facts?.mode == .bedtime { return night }
        switch facts?.mode {
        case .adventure: return PreparationPalette(background: MP.C.introYellow, ink: MP.C.introInk,
                                                   accent: MP.C.introPurple, sparkle: MP.C.introPaper,
                                                   pen: MP.C.introPurple, wordmark: onLight)
        case .learning: return PreparationPalette(background: MP.C.introLilac, ink: MP.C.introInk,
                                                  accent: MP.C.introPurple, sparkle: MP.C.introPaper,
                                                  pen: MP.C.introPurple, wordmark: onLight)
        default: return PreparationPalette(background: MP.C.introPurple, ink: MP.C.introPaper,
                                           accent: MP.C.introPurple, sparkle: MP.C.introStar,
                                           pen: MP.C.introStar, wordmark: .onColor)
        }
    }

    private static let night = PreparationPalette(background: MP.C.introNight, ink: MP.C.introPaper,
                                                  accent: MP.C.introNight, sparkle: MP.C.introStar,
                                                  pen: MP.C.introStar, wordmark: .onColor)

    /// Sarı ve lila zeminde logo: "Magic" mor, "Paper" mürekkep, yıldız beyaz
    /// (sarı yıldız sarı zeminde kaybolur).
    private static let onLight = MPWordmarkTone(magic: MP.C.introPurple, paper: MP.C.introInk,
                                                star: MP.C.introPaper)
}

// MARK: - Hareket

/// Çıkartmanın gelişi: sırası gelince küçükten, düz açıdan eğikliğine yaylanır.
/// Hareketi Azalt'ta yerinde, eğik, yalnızca görünür olur.
struct PreparationPop: ViewModifier {
    let shown: Bool
    var tilt: Double = 0
    var delay: Double = 0
    let reduceMotion: Bool

    func body(content: Content) -> some View {
        content
            .scaleEffect(shown || reduceMotion ? 1 : 0.4)
            .rotationEffect(.degrees(shown || reduceMotion ? tilt : tilt - 18))
            .opacity(shown ? 1 : 0)
            .animation(reduceMotion ? MP.M.base : MP.M.pop.delay(delay), value: shown)
    }
}

extension View {
    func preparationPop(_ shown: Bool, tilt: Double = 0, delay: Double = 0, reduceMotion: Bool) -> some View {
        modifier(PreparationPop(shown: shown, tilt: tilt, delay: delay, reduceMotion: reduceMotion))
    }

    /// Satırın aşağıdan yükselerek gelişi; metin değişince yeniden yükselir.
    func preparationRise(reduceMotion: Bool) -> some View {
        transition(reduceMotion ? .opacity : .asymmetric(
            insertion: .offset(y: MP.S.x7).combined(with: .opacity),
            removal: .opacity))
    }
}

/// Parıltının yavaşça büyüyüp küçülmesi; Hareketi Azalt'ta durur.
private struct PreparationTwinkle: ViewModifier {
    let active: Bool
    let delay: Double
    @State private var big = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(big ? 1 : 0.6)
            .onAppear {
                guard active else { return }
                withAnimation(MP.M.idle.delay(delay)) { big = true }
            }
    }
}

/// Sahneye serpilmiş parıltılar. Konumlar sahneye orantılı, sabit.
struct PreparationSparkles: View {
    let palette: PreparationPalette
    let reduceMotion: Bool

    private static let spots: [(CGFloat, CGFloat, CGFloat)] = [
        (0.08, 0.06, 22), (0.5, 0.02, 14), (0.92, 0.1, 18), (0.04, 0.5, 14),
        (0.95, 0.46, 12), (0.12, 0.9, 18), (0.6, 0.97, 14)
    ]

    var body: some View {
        GeometryReader { geo in
            ForEach(Array(Self.spots.enumerated()), id: \.offset) { index, spot in
                IntroSparkle()
                    .fill(index.isMultiple(of: 3) ? palette.ink : palette.sparkle)
                    .frame(width: spot.2, height: spot.2)
                    .modifier(PreparationTwinkle(active: !reduceMotion, delay: Double(index) * 0.45))
                    .position(x: geo.size.width * spot.0, y: geo.size.height * spot.1)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Çıkartmalar

/// Beyaz kapsül çip: "Tilki Tarçın", "Yumuşak bir son", "Ragi okudu".
struct PreparationChip: View {
    let symbol: String
    let text: String
    let tint: Color

    var body: some View {
        HStack(spacing: MP.S.x2) {
            MPIcon(symbol, size: MP.G.md, weight: .bold)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Text(text)
                .mpText(.cardTitle)
                .foregroundStyle(MP.C.introInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, MP.S.x4)
        .padding(.vertical, MP.S.x3)
        .background(MP.C.introPaper, in: Capsule())
        .mpShadow(MP.Sh.lifted)
    }
}

/// Beyaz, hafif eğik kâğıt: üstte defterin adı ve sıra numarası, altında
/// masalın gerçek ilk cümlesi. Cümle yazılmadan önce yerini soluk satırlar
/// tutar; satırlar ve cümle aynı ölçüde kurulur, kâğıt büyüyüp küçülmez.
struct PreparationPaper: View {
    let facts: PreparationFacts?
    /// Yazma adımına gelindi mi.
    let isWriting: Bool
    var inkDuration: Double = MP.M.inkDuration

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Masal gelmeden yer tutan cümle; görünmez, yalnızca yüksekliği için.
    private static let placeholder = "Bir varmış bir yokmuş, evvel zaman içinde, kalbur saman içinde."

    private var sentence: String? {
        guard let facts, !facts.firstSentence.isEmpty else { return nil }
        return facts.firstSentence
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MP.S.x4) {
            HStack(alignment: .firstTextBaseline) {
                Text(facts.map(StoryPreparationScript.notebookTitle) ?? "Masal defteri")
                Spacer(minLength: MP.S.x3)
                if let facts { Text(StoryPreparationScript.shelfNumber(facts)) }
            }
            .mpText(.footnote)
            .fontWeight(.bold)
            .foregroundStyle(MP.C.introInk.opacity(0.6))
            .lineLimit(1)
            .accessibilityHidden(true)

            ZStack(alignment: .topLeading) {
                if isWriting, let sentence {
                    writtenSentence(sentence)
                        .transition(.opacity)
                } else {
                    sentenceText(sentence ?? Self.placeholder)
                        .hidden()
                        .overlay(alignment: .topLeading) { PendingLines() }
                        .accessibilityHidden(true)
                        .transition(.opacity)
                }
            }
        }
        .padding(MP.S.x6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MP.C.introPaper, in: RoundedRectangle(cornerRadius: MP.R.card, style: .continuous))
        .mpShadow(MP.Sh.lifted)
        .animation(MP.M.gated(MP.M.base), value: isWriting)
    }

    /// İlk cümle markanın kalemiyle yazılır: harfler soldan sağa belirir, ucunda
    /// sarı parıltı yürür (18 Aralık 2026, Batuhan: açılış perdesinin kalemi
    /// uygulamanın ana animasyonu). iOS 17'de eski harf harf mürekkep.
    @ViewBuilder
    private func writtenSentence(_ sentence: String) -> some View {
        if #available(iOS 18.0, *) {
            MPPenWrittenText(
                text: Text(sentence)
                    .font(MP.F.read(MP.ReadSize.normal.points))
                    .tracking(ReaderText.noLigatures)
                    .foregroundColor(MP.C.introInk),
                duration: inkDuration,
                tip: MP.C.introStar,
                tipSize: MP.S.x4
            )
            .lineSpacing(MP.ReadSize.normal.lineSpacing)
            .fixedSize(horizontal: false, vertical: true)
        } else {
            InkLine(text: sentence, duration: inkDuration, animated: !reduceMotion)
        }
    }

    private func sentenceText(_ text: String) -> some View {
        Text(text)
            .font(MP.F.read(MP.ReadSize.normal.points))
            .lineSpacing(MP.ReadSize.normal.lineSpacing)
            .tracking(ReaderText.noLigatures)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Yazılmayı bekleyen satırlar: markanın kalemi soluk lila satırları
/// yazar, siler, yeniden yazar; masal gelene kadar. Hareketi Azalt'ta
/// satırlar durur ve yavaşça nefes alır.
private struct PendingLines: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var written: CGFloat = 0
    @State private var faded = false

    /// Satırları bir kez yazma süresi (sn).
    private static let writing: Double = 1.8

    var body: some View {
        ZStack {
            PendingLinePath()
                .trim(from: 0, to: written)
                .stroke(MP.C.introLilac, style: StrokeStyle(lineWidth: MP.S.x3, lineCap: .round))
            if !reduceMotion {
                MPPenTip(trail: PendingLinePath(), progress: written, size: MP.S.x4)
                    .fill(MP.C.introStar)
                    .opacity(written > 0 && written < 1 ? 1 : 0)
            }
        }
        .opacity(faded ? 0.5 : 1)
        .task(id: reduceMotion) { await loop() }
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
                try await Task.sleep(for: .milliseconds(80))
                withAnimation(.linear(duration: Self.writing)) { written = 1 }
                try await Task.sleep(for: .milliseconds(Int(Self.writing * 1000) + 400))
                withAnimation(MP.M.base) { faded = true }
                try await Task.sleep(for: .milliseconds(300))
            } catch { return }
        }
    }
}

/// Üç satırın orta çizgileri, soldan sağa ve yukarıdan aşağıya.
private struct PendingLinePath: Shape {
    private static let widths: [CGFloat] = [1, 0.84, 0.56]

    func path(in rect: CGRect) -> Path {
        let inset = MP.S.x3 / 2
        let gap = MP.S.x4 + MP.S.x3
        var path = Path()
        for (i, width) in Self.widths.enumerated() {
            let y = rect.minY + MP.S.x2 + inset + CGFloat(i) * gap
            path.move(to: CGPoint(x: rect.minX + inset, y: y))
            path.addLine(to: CGPoint(x: rect.minX + max(rect.width * width - inset, inset + 1), y: y))
        }
        return path
    }
}

/// One sentence written letter by letter. The whole sentence is laid out from
/// the start (the unwritten part is clear), so lines never reflow as it grows.
/// With Reduce Motion it appears whole, by crossfade.
struct InkLine: View {
    let text: String
    var duration: Double = MP.M.inkDuration
    var animated: Bool = true

    @State private var written = 0

    private var attributed: AttributedString {
        let characters = Array(text)
        let count = animated ? min(written, characters.count) : characters.count
        var shown = AttributedString(String(characters.prefix(count)))
        shown.foregroundColor = MP.C.introInk
        var rest = AttributedString(String(characters.dropFirst(count)))
        rest.foregroundColor = .clear
        return shown + rest
    }

    var body: some View {
        Text(attributed)
            .font(MP.F.read(MP.ReadSize.normal.points))
            .lineSpacing(MP.ReadSize.normal.lineSpacing)
            .tracking(ReaderText.noLigatures)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(text)
            .task(id: text) {
                guard animated else { return }
                written = 0
                let characters = text.count
                guard characters > 0 else { return }
                let pause = duration / Double(characters)
                for step in 1...characters {
                    try? await Task.sleep(for: .seconds(pause))
                    if Task.isCancelled { return }
                    written = step
                }
            }
    }
}
