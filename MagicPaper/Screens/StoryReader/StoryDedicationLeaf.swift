import SwiftUI

/// İthaf yaprağı: kapağı çevirince ilk görülen sessiz sayfa.
///
/// "Bu masal İrem için yazıldı. 16 Ekim 2026, Cuma akşamı." Süs yok, Ragi
/// yok; gerçek bir kitabın ithaf sayfası gibi bol boşluk ve iki satır.
/// Metin `StoryColophon`'dan gelir.
struct StoryDedicationLeaf: View {

    let dedication: StoryColophon.Dedication?
    let theme: MP.ReadTheme
    var readSize: MP.ReadSize = .normal
    var readerSides = ReaderSides()
    /// Okuyucu sonraki yaprağı önceden çizer; kalem yaprak gerçekten açılınca yazar.
    var isCurrent = true
    /// Bu okumada yazıldıysa yazı baştan yerindedir: aynı sayfa iki kez yazılmaz.
    var alreadyWritten = true
    var onWritten: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var writes = false
    @State private var dated = false

    /// Kalemi bekliyor mu: yaprak henüz açılmadı.
    private var waits: Bool { !alreadyWritten && !writes }

    var body: some View {
        ZStack {
            ReaderPaper(theme: theme)
            if let dedication {
                VStack(spacing: MP.S.x4) {
                    // Ritüel açılışı (15 Aralık 2026): her akşam aynı kapıdan girilir.
                    if let opening = dedication.opening {
                        line(Text(opening), delay: Beat.start, duration: Beat.opening)
                    }
                    line(Text(dedication.line).italic(), delay: lineStart(dedication), duration: Beat.line)
                    Text(dedication.date)
                        .font(MP.F.caption(.semibold))
                        .foregroundStyle(theme.muted)
                        .opacity(alreadyWritten || dated ? 1 : 0)
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, max(MP.S.screenGutter, max(readerSides.leading, readerSides.trailing) + MP.S.x4))
                .accessibilityElement(children: .combine)
            }
        }
        .task(id: isCurrent) { await write() }
    }

    private typealias Beat = MP.M.DedicationBeat

    private func lineStart(_ dedication: StoryColophon.Dedication) -> Double {
        dedication.opening == nil ? Beat.start : Beat.start + Beat.opening + Beat.gap
    }

    /// Markanın kalemi satırı yazar; Hareketi Azalt'ta satır yalnızca belirir.
    @ViewBuilder
    private func line(_ text: Text, delay: Double, duration: Double) -> some View {
        let styled: Text = text
            .font(MP.F.read(readSize.points))
            .tracking(ReaderText.noLigatures)
            .foregroundStyle(theme.foreground)
        Group {
            if writes && !alreadyWritten {
                MPPenWrittenText(text: styled, duration: duration, delay: delay)
            } else {
                styled.opacity(waits ? 0 : 1)
            }
        }
        .lineSpacing(readSize.lineSpacing)
    }

    private func write() async {
        guard isCurrent, !alreadyWritten, !writes, let dedication else { return }
        writes = true
        let end = reduceMotion ? 0 : lineStart(dedication) + Beat.line
        try? await Task.sleep(for: .seconds(end))
        withAnimation(MP.M.base) { dated = true }
        guard !Task.isCancelled else { return }
        try? await Task.sleep(for: .seconds(0.3))
        if !Task.isCancelled { onWritten() }
    }
}

#Preview("İthaf") {
    StoryDedicationLeaf(
        dedication: .init(line: "Bu masal İrem için yazıldı.", date: "16 Ekim 2026, Cuma akşamı"),
        theme: .light
    )
}

#Preview("İthaf · ritüel açılışı") {
    StoryDedicationLeaf(
        dedication: .init(line: "Bu masal İrem için yazıldı.", date: "15 Aralık 2026, Salı akşamı",
                          opening: "Bir varmış, bir yokmuş…"),
        theme: .light
    )
}
