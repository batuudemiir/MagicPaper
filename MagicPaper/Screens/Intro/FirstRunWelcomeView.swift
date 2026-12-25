import SwiftUI

struct FirstRunWelcomeView: View {
    @Binding var isOnboardingComplete: Bool
    /// İlk görünüşte karar verilir; `introSeenKey` yazılınca değişmesin diye `State`.
    @State private var showIntro: Bool
    @State private var playsFilm: Bool

    init(isOnboardingComplete: Binding<Bool>) {
        _isOnboardingComplete = isOnboardingComplete
        #if DEBUG
        if MPDebugLaunch.isDemo {
            _showIntro = State(initialValue: false)
            _playsFilm = State(initialValue: false)
            return
        }
        #endif
        let intro = MPWelcome.shouldShowIntro(onboardingDone: isOnboardingComplete.wrappedValue,
                                              enabled: MPFeatures.animatedIntro)
        _showIntro = State(initialValue: intro)
        _playsFilm = State(initialValue: IntroFilm.playsNow(firstLaunch: intro))
    }

    var body: some View {
        // Film yalnız yeni kurulumda oynar ve açılış anının (yazı, düşen yıldız) yerine
        // geçer. Film yoksa o an eskisi gibi. Sonraki açılışların perdesi `LaunchSplashView`.
        IntroFilmStage(plays: playsFilm) {
            OnboardingView(isOnboardingComplete: $isOnboardingComplete, opening: showIntro && !playsFilm)
                // Film yarıda kapanırsa bir dahaki açılışta yeniden başlar.
                .onAppear { if showIntro { UserDefaults.standard.set(true, forKey: MPWelcome.introSeenKey) } }
        }
    }
}

/// Önce film, sonra karşılama. Ayarlar'daki "Onboarding dene" de aynı sahneyi kullanır.
struct IntroFilmStage<Welcome: View>: View {
    /// Film ekranda; tepe tamamen yükselince kalkar ki altında boşluk görünmesin.
    @State private var filmUp: Bool
    @State private var welcomeUp: Bool
    private let welcome: () -> Welcome

    init(plays: Bool, @ViewBuilder welcome: @escaping () -> Welcome) {
        _filmUp = State(initialValue: plays)
        _welcomeUp = State(initialValue: !plays)
        self.welcome = welcome
    }

    var body: some View {
        ZStack {
            if filmUp { IntroFilmView(onFinish: raiseWelcome) }
            if welcomeUp {
                welcome()
                    .transition(.risingHill)
                    .zIndex(1)
            }
        }
    }

    private func raiseWelcome() {
        withAnimation(MP.M.Hill.rise) { welcomeUp = true } completion: { filmUp = false }
    }
}
