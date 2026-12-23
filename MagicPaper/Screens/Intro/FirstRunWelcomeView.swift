import SwiftUI

struct FirstRunWelcomeView: View {
    @Binding var isOnboardingComplete: Bool
    /// İlk görünüşte karar verilir; `introSeenKey` yazılınca değişmesin diye `State`.
    @State private var showIntro: Bool

    init(isOnboardingComplete: Binding<Bool>) {
        _isOnboardingComplete = isOnboardingComplete
        #if DEBUG
        if MPDebugLaunch.isDemo {
            _showIntro = State(initialValue: false)
            return
        }
        #endif
        _showIntro = State(initialValue: MPWelcome.shouldShowIntro(
            onboardingDone: isOnboardingComplete.wrappedValue,
            enabled: MPFeatures.animatedIntro
        ))
    }

    var body: some View {
        // Açılış anı (yazı, düşen yıldız) yalnız yeni kurulumda; sonra perdeyi
        // `LaunchSplashView` çizer.
        OnboardingView(isOnboardingComplete: $isOnboardingComplete, opening: showIntro)
            .onAppear { if showIntro { UserDefaults.standard.set(true, forKey: MPWelcome.introSeenKey) } }
    }
}
