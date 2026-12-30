import SwiftUI

/// Kelime kartları (karar: 30 Aralık 2026, Batuhan: "make simple"): üstte tek kart, altında
/// sıradaki. Yana kaydırınca ya da düğmeye basınca kart gider, alttaki öne gelir.
struct WordDeck: View {
    let words: [MPVocabulary.CollectedWord]
    @Binding var index: Int
    /// Okunan kelime.
    let speakingID: String?
    let onListen: (MPVocabulary.CollectedWord) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var drag: CGFloat = 0
    @State private var width: CGFloat = 340
    @State private var leaving = false

    static func after(_ index: Int, count: Int) -> Int { count > 0 ? (index + 1) % count : 0 }
    /// Kart ne kadar kayınca gider.
    static let reach: CGFloat = 70

    var body: some View {
        VStack(spacing: MPSpacing.xxl) {
            ZStack(alignment: .top) {
                if words.count > 1 {
                    let next = Self.after(index, count: words.count)
                    WordCard(item: words[next], tone: next, isSpeaking: false) {}
                        .scaleEffect(0.95 + 0.05 * min(1, abs(drag) / max(width, 1)))
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
                WordCard(item: words[index], tone: index, isSpeaking: speakingID == words[index].id) { onListen(words[index]) }
                    .id(words[index].id)
                    .transition(.identity)
                    .offset(x: drag)
                    .rotationEffect(.degrees(Double(drag / max(width, 1)) * 14), anchor: .bottom)
                    // En büyük yazıda sayfa kayar; kart parmağı tutmaz, düğme yeter.
                    .mpGesture(swipe, including: words.count > 1 && !typeSize.isAccessibilitySize ? .all : .subviews,
                               simultaneous: true) {
                        // Sayfa kaydırması jesti keserse kart yan durmasın.
                        if drag != 0, !leaving { withAnimation(MP.M.gated(MP.M.spring)) { drag = 0 } }
                    }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            if words.count > 1 {
                MPButton(title: "Sıradaki kelime", kind: .secondary, size: .hero, fullWidth: true) { advance(-1) }
                    .frame(maxWidth: 420)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 16)
            .onChanged { value in
                guard !leaving, abs(value.translation.width) > abs(value.translation.height) || drag != 0 else { return }
                drag = value.translation.width
            }
            .onEnded { value in
                guard !leaving else { return }
                if abs(drag) > Self.reach {
                    advance(drag < 0 ? -1 : 1)
                } else {
                    withAnimation(MP.M.gated(MP.M.spring)) { drag = 0 }
                }
            }
    }

    private func advance(_ side: CGFloat) {
        guard !leaving, words.count > 1 else { return }
        MPHaptics.selection()
        MPSound.play(.page)
        guard !MP.M.reduceMotion else {
            drag = 0
            index = Self.after(index, count: words.count)
            return
        }
        leaving = true
        withAnimation(MP.M.base) { drag = side * width * 1.35 } completion: {
            var still = Transaction()
            still.disablesAnimations = true
            withTransaction(still) {
                index = Self.after(index, count: words.count)
                drag = 0
                leaving = false
            }
        }
    }
}

/// Bir kelime: kendisi, anlamı ve dinle düğmesi.
private struct WordCard: View {
    let item: MPVocabulary.CollectedWord
    let tone: Int
    let isSpeaking: Bool
    let onListen: () -> Void
    private let ink = HomeInk.day

    private static let height: CGFloat = 340

    var body: some View {
        let tones = MP.C.Pages.cards
        VStack(spacing: MPSpacing.lg) {
            Text(verbatim: item.word.term).mpText(.cover).foregroundStyle(ink.title)
                .mpPenUnderline(isSpeaking, color: ink.action)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: item.word.meaning).mpText(.body).foregroundStyle(ink.title)
            Spacer(minLength: MPSpacing.md)
            Button(action: onListen) {
                MPIcon("speaker.wave.2", size: MP.G.xl, weight: .semibold).foregroundStyle(MPColor.textOnAction)
                    .frame(width: 76, height: 76)
                    .background(ink.action, in: Circle())
            }
            .buttonStyle(MPPressStyle())
            .accessibilityLabel(isSpeaking ? "Sesi durdur" : "\(item.word.term) kelimesini dinle")
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(MPSpacing.xxl)
        .frame(maxWidth: .infinity, minHeight: Self.height)
        .background(tones[tone % tones.count], in: RoundedRectangle(cornerRadius: MPRadius.sheet, style: .continuous))
        .contentShape(Rectangle())
        .accessibilityElement(children: .contain)
    }
}
