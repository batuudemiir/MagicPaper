import SwiftUI

/// İlk açılışın sayfaları. `welcome` karşılama formudur (`OnboardingView`), diğer dördü
/// renkli tanıtım sayfaları (karar: 12 Aralık 2026, Batuhan: cesur renk, dev yazı, büyük Ragi).
enum IntroPage: Int, CaseIterable, Identifiable {
    case lamp, hero, narrator, forest, welcome

    var id: Int { rawValue }

    /// Tanıtım sayfaları (ilerleme çizgileri bunları sayar).
    static let story: [IntroPage] = [.lamp, .hero, .narrator, .forest]

    /// Sayfanın düz zemini. Sayfa değişince renk renge döner.
    var background: Color {
        switch self {
        case .lamp: MP.C.introPurple
        case .hero: MP.C.introYellow
        case .narrator: MP.C.introLilac
        case .forest: MP.C.introNight
        case .welcome: MPColor.backgroundKid
        }
    }

    /// Zemin üstündeki yazı ve çizgi rengi.
    var ink: Color {
        switch self {
        case .lamp, .forest: MP.C.introPaper
        case .hero, .narrator: MP.C.introInk
        case .welcome: MPColor.textPrimary
        }
    }

    /// Ragi'nin bu sayfadaki pozu; `nil` sahnede yok (lamba ve beşli sayfası).
    /// Beşli ile Ragi aynı karede durmaz (AGENTS.md, Ragi kuralı).
    var ragi: Mascot? {
        switch self {
        case .hero: .waving
        case .narrator: .reading
        case .lamp, .forest, .welcome: nil
        }
    }
}
