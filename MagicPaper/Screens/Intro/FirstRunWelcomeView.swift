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
        } onWelcome: {
            // Film yarıda kapanırsa bir dahaki açılışta yeniden başlar.
            if showIntro { UserDefaults.standard.set(true, forKey: MPWelcome.introSeenKey) }
        }
    }
}

/// Önce film, sonra karşılama. Ayarlar'daki "Onboarding dene" de aynı sahneyi kullanır.
///
/// Karşılama film oynarken filmin altında kurulur, sonda yalnızca açılır: sonda
/// kurulduğunda ana iş parçacığı takılıyor, film donuyor ve geçiş çizilmiyordu.
/// Beklerken durağandır ve düğmesizdir (`introFilmPlaying`), selam yükselişle başlar.
///
/// Tepe biçiminde kesilen filmdir, karşılama değil: karşılama kesilince başla düğmesi
/// "Geç"ten sonra dokunulamaz görünüyordu (UI testi, 26 Aralık 2026).
struct IntroFilmStage<Welcome: View>: View {
    /// Film ekranda; tepe tamamen yükselince kalkar ki altında boşluk görünmesin.
    @State private var filmUp: Bool
    @State private var mounted: Bool
    @State private var risen: Bool
    private let welcome: () -> Welcome
    private let onWelcome: () -> Void

    init(plays: Bool, @ViewBuilder welcome: @escaping () -> Welcome, onWelcome: @escaping () -> Void = {}) {
        _filmUp = State(initialValue: plays)
        _mounted = State(initialValue: !plays)
        _risen = State(initialValue: !plays)
        self.welcome = welcome
        self.onWelcome = onWelcome
    }

    var body: some View {
        ZStack {
            if mounted {
                welcome()
                    .environment(\.introFilmPlaying, !risen)
                    .accessibilityHidden(!risen)
            }
            if filmUp {
                IntroFilmView(onFinish: raiseWelcome)
                    .clipShape(FilmAboveHill(progress: risen ? 1 : 0), style: FillStyle(eoFill: true))
                    .allowsHitTesting(!risen)
                    .accessibilityHidden(risen)
                    .zIndex(1)
            }
        }
        .onAppear { if risen { onWelcome() } }
        .task {
            // Film önce başlar; görüntü ayrı işlendiği için kurulum onu durdurmaz.
            guard !mounted else { return }
            try? await Task.sleep(for: .seconds(1.5))
            if !Task.isCancelled { mounted = true }
        }
    }

    private func raiseWelcome() {
        onWelcome()
        guard !mounted else { return rise() }
        // "Geç"e hemen basıldı: önce kurulup bir kare çizilsin, sonra yükselsin.
        mounted = true
        Task {
            try? await Task.sleep(for: .milliseconds(100))
            rise()
        }
    }

    private func rise() {
        withAnimation(MP.M.Hill.rise) { risen = true } completion: { filmUp = false }
    }
}

private struct IntroFilmPlayingKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// İntro filmi üstte: karşılama kurulu ama başlamadı, düğmeleri de yok.
    var introFilmPlaying: Bool {
        get { self[IntroFilmPlayingKey.self] }
        set { self[IntroFilmPlayingKey.self] = newValue }
    }
}
