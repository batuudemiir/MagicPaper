// MPMascot.swift
// The raccoon mascot (brand kit). Rules (see docs/BRAND_AND_MASCOT.md):
// - at most one mascot per screen, never inside the parent area,
// - one feeling per screen, picked from the table below,
// - speech bubble copy is short, warm, second person, never blames.

import SwiftUI

enum Mascot: String, CaseIterable {
    // expressions (bust)
    case happy, curious, calm, sleepy, surprised, thinking
    // poses (full body)
    case onBook, waving, pencil, reading, sleeping, walking, front, threeQuarter
    /// Kollar havada, sevinçli (23 Kasım 2026, İrem'in getirdiği poz).
    case cheer

    /// Asset name inside Assets.xcassets/Brand.
    var assetName: String {
        switch self {
        case .happy: "Brand/mascotHappy"
        case .curious: "Brand/mascotCurious"
        case .calm: "Brand/mascotCalm"
        case .sleepy: "Brand/mascotSleepy"
        case .surprised: "Brand/mascotSurprised"
        case .thinking: "Brand/mascotThinking"
        case .onBook: "Brand/mascotOnBook"
        case .waving: "Brand/mascotWaving"
        case .pencil: "Brand/mascotPencil"
        case .reading: "Brand/mascotReading"
        case .sleeping: "Brand/mascotSleeping"
        case .walking: "Brand/mascotWalking"
        case .front: "Brand/mascotFront"
        case .threeQuarter: "Brand/mascotThreeQuarter"
        case .cheer: "Brand/mascotCheer"
        }
    }

    /// Where the prototype uses it (keep this mapping when adding screens).
    var usage: String {
        switch self {
        case .happy: "Rozetlerim"
        case .curious: "Ana sayfa dünya sorusu, Neleri sever"
        case .calm: "Ebeveyn onayı"
        case .sleepy: "Bildirim izni, Yıldız bitti"
        case .surprised: "Üretim başarısız"
        case .thinking: "İnternet yok"
        case .onBook: "Karşılama 1, Abonelik"
        case .waving: "Masal sonu, Okundu kartı, Kim okuyor?, Masal ailem"
        case .pencil: "Masal yazılıyor, İlk masal, Masallar \"Kahramanı sen ol\", Masal yaz (mod seçimi)"
        case .reading: "Boş kitaplık, Yeni kelimelerim"
        case .sleeping: "Uyku modu, Uyku kartı"
        case .walking: "Karşılama 3"
        case .front, .threeQuarter: "Yedek (rehber, pazarlama)"
        case .cheer: "Gündüz masal sonu, rozet anı, Okuma yolculuğum"
        }
    }
}

struct MascotImage: View {
    let mascot: Mascot
    var width: CGFloat
    /// Boşsa pozun doğal hareketi (`Mascot.defaultAct`).
    var act: RagiAct? = nil
    var body: some View {
        RagiPuppet(mascot: mascot, width: width, act: act ?? mascot.defaultAct)
            .accessibilityHidden(true)
    }
}

/// Dokununca tepki veren Ragi (karar: 23 Aralık 2026, Batuhan;
/// `docs/HAREKET_SETI.md`): sırayla zıplar, takla atar, gıdıklanır. Uyuyan Ragi
/// uyanmaz. Süs: VoiceOver'a gizli, hiçbir şey açmaz. Hareketi Azalt'ta yalnızca
/// ses ve dokunuş kalır. Düğme ya da kart içindeki Ragi `MascotImage` kalır.
struct MascotTouch: View {
    let mascot: Mascot
    var width: CGFloat
    var act: RagiAct? = nil

    @State private var reaction: RagiAct?
    @State private var touches = 0

    var body: some View {
        MascotImage(mascot: mascot, width: width, act: reaction ?? restingAct)
            .contentShape(Rectangle())
            .onTapGesture(perform: react)
    }

    /// Dokunulduktan sonra bir kerelik iş (sevinç) yeniden oynamaz.
    private var restingAct: RagiAct {
        let own = act ?? mascot.defaultAct
        return touches > 0 && RagiMotion.duration(own) > 0 ? .idle : own
    }

    private func react() {
        guard reaction == nil else { return }
        let options = mascot.touchReactions
        let next = options[touches % options.count]
        touches += 1
        reaction = next
        MPHaptics.tap()
        MPSound.play(.ragi)
        Task {
            try? await Task.sleep(for: .seconds(RagiMotion.duration(next)))
            reaction = nil
        }
    }
}

/// White bubble with a small tail on the lower left, pointing at the mascot.
struct SpeechBubble: View {
    let text: String
    var style: MPTextStyle = .cardTitle
    var body: some View {
        Text(LocalizedStringKey(text))
            .mpText(style)
            .foregroundStyle(MPColor.textPrimary)
            .padding(.horizontal, MPSpacing.lg).padding(.vertical, MPSpacing.md)
            .background(MPColor.backgroundSurface, in: RoundedRectangle(cornerRadius: 20))
            .overlay(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 3).fill(MPColor.backgroundSurface)
                    .frame(width: 14, height: 14).rotationEffect(.degrees(45)).offset(x: -6, y: -16)
            }
            .mpShadow(.control)
    }
}

/// Mascot + bubble row: "Bu gece hangi dünyaya gidelim?" on Ana sayfa, "Elif neleri sever?" on Neleri sever.
struct MascotSays: View {
    let mascot: Mascot
    let text: String
    var mascotWidth: CGFloat = 64
    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            MascotTouch(mascot: mascot, width: mascotWidth)
            SpeechBubble(text: text).padding(.bottom, MPSpacing.sm)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LocalizedStringKey(text))
    }
}

/// Empty and error states (Boş kitaplık, Üretim başarısız, Yıldız bitti, Bildirim izni):
/// pastel blob, mascot, title, one sentence, actions.
struct MPStateView<Actions: View, Extra: View>: View {
    let mascot: Mascot
    var tone: MPWorldTone = .lav
    let title: String
    let message: String
    @ViewBuilder var extra: Extra
    @ViewBuilder var actions: Actions

    var body: some View {
        VStack(spacing: 16) {
            ZStack(alignment: .bottom) {
                Ellipse().fill(tone.soft).frame(width: 200, height: 150)
                MascotTouch(mascot: mascot, width: 190).padding(.bottom, MPSpacing.md)
            }
            .frame(height: 200)
            Text(LocalizedStringKey(title)).mpText(.page).multilineTextAlignment(.center).foregroundStyle(MPColor.textPrimary)
            Text(LocalizedStringKey(message)).mpText(.body).multilineTextAlignment(.center).foregroundStyle(MPColor.textSecondary).frame(maxWidth: 300)
            extra
            VStack(spacing: 6) { actions }.padding(.top, MPSpacing.xs)
        }
        .padding(.horizontal, MPSpacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

extension MPStateView where Extra == EmptyView {
    init(mascot: Mascot, tone: MPWorldTone = .lav, title: String, message: String, @ViewBuilder actions: () -> Actions) {
        self.init(mascot: mascot, tone: tone, title: title, message: message, extra: { EmptyView() }, actions: actions)
    }
}

#Preview("State views") {
    MPStateView(mascot: .reading, tone: .lav, title: "Kitaplığın henüz boş", message: "İlk masalını yaz. Okuduğun masallar burada durur.") {
        MPButton(title: "İlk masalını yaz", systemImage: "wand.and.sparkles") {}
    }
    .background(MPColor.backgroundKid)
}
