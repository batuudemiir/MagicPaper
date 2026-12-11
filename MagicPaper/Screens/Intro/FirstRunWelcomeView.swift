import SwiftUI

struct FirstRunWelcomeView: View {
    @Binding var isOnboardingComplete: Bool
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
        if showIntro {
            IntroFlowView {
                OnboardingView(isOnboardingComplete: $isOnboardingComplete)
            }
            .onAppear { UserDefaults.standard.set(true, forKey: MPWelcome.introSeenKey) }
        } else {
            OnboardingView(isOnboardingComplete: $isOnboardingComplete)
        }
    }
}
