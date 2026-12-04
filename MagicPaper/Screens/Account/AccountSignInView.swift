import SwiftUI
import AuthenticationServices

/// 05 · Giriş (`Giris`). Onboarding · **Giriş** (FAZ 16): Karşılama → Giriş → Ebeveyn onayı → Profil.
///
/// Both buttons sit behind the parental gate: signing in opens Apple's or
/// Google's own sheet, which in a Kids app is a parent-only door.
struct AccountSignInView: View {
    @ObservedObject private var account = AccountService.shared
    @ObservedObject private var profiles = ProfileManager.shared
    @State private var gateFor: SignInProvider?
    @State private var approvedProvider: SignInProvider?
    @State private var working: SignInProvider?
    @State private var message: String?
    @State private var wasOffline = false
    @AppStorage(MPWelcome.firstStoryDoneKey) private var firstStoryDone = false
    @AppStorage(MPWelcome.signInFirstKey) private var signInFirst = false

    /// "Önce masal": çocuk ilk masalını okudu, giriş şimdi geldi.
    private var afterFirstStory: Bool {
        MPRemoteFlags.value(.storyBeforeAccount, default: false) && firstStoryDone && !profiles.profiles.isEmpty
    }

    var body: some View {
        ZStack {
            // Düz beyaz zemin, karşılamayla aynı: arayüz yüzeyinde gradient yok.
            MPColor.backgroundKid.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: MPSpacing.xxl) {
                    VStack(spacing: MPSpacing.xl) {
                        Image("Brand/appIconLight")
                            .resizable().scaledToFit()
                            .frame(width: 128, height: 128)
                            .clipShape(RoundedRectangle(cornerRadius: MPRadius.hero, style: .continuous))
                            .mpShadow(.card)
                            .accessibilityHidden(true)
                        Image("Brand/wordmarkLight")
                            .resizable().scaledToFit()
                            .frame(maxWidth: 200)
                            .accessibilityLabel("MagicPaper")
                        VStack(spacing: MPSpacing.md) {
                            Text(LocalizedStringKey(AccountCopy.signInTitle))
                                .mpText(.page)
                                .foregroundStyle(MPColor.textPrimary)
                                .accessibilityAddTraits(.isHeader)
                            Text(LocalizedStringKey(afterFirstStory ? AccountCopy.afterFirstStoryBody : AccountCopy.signInBody))
                                .mpText(.body)
                                .foregroundStyle(MPColor.textSecondary)
                        }
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, MPSpacing.xxxl)

                    if wasOffline {
                        MPOfflineNotice(showsMascot: false)
                    }

                    VStack(spacing: MPSpacing.md) {
                        AppleSignInButton(isBusy: working != nil || approvedProvider != nil) { gateFor = .apple }
                            .frame(height: MPSize.buttonHeightAuth)
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel(LocalizedStringKey(AccountCopy.continueWithApple))

                        // Ürün kararı: Apple + Google (tasarımdaki "E-posta ile
                        // devam et" yerine). Aynı dış çizgili görünüm.
                        if account.googleAvailable {
                            MPButton(title: AccountCopy.continueWithGoogle, systemImage: "g.circle",
                                     kind: .outline, size: .auth, fullWidth: true) {
                                gateFor = .google
                            }
                            .disabled(working != nil || approvedProvider != nil)
                        }

                        if FirebaseBackend.emulatorHost != nil {
                            MPButton(title: AccountCopy.emulatorSignIn, kind: .secondary, size: .auth,
                                     fullWidth: true) {
                                Task { await signIn(.emulator) }
                            }
                            .disabled(working != nil || approvedProvider != nil)
                        }

                        if let message, !wasOffline {
                            Text(LocalizedStringKey(message))
                                .mpText(.footnote)
                                .foregroundStyle(MPColor.statusDanger)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityAddTraits(.updatesFrequently)
                        }

                        Text(.init(AccountCopy.signInFootnote))
                            .mpText(.footnote)
                            .foregroundStyle(MPColor.textSecondary)
                            .tint(MPColor.actionPrimary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, MPSpacing.xs)
                    }

                    // A device that already has its children need not wait for
                    // a connection to read tonight's story.
                    if wasOffline && !profiles.profiles.isEmpty {
                        VStack(spacing: MPSpacing.xs) {
                            MPButton(title: AccountCopy.deferSignIn, kind: .ghost) {
                                account.deferredSignIn = true
                            }
                            Text(LocalizedStringKey(AccountCopy.deferFootnote))
                                .mpText(.footnote)
                                .foregroundStyle(MPColor.textSecondary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    // "Hesabım var" yanlışlıkla seçildiyse karşılamaya, ad ve yaşa dönülür.
                    if signInFirst && profiles.profiles.isEmpty {
                        MPButton(title: AccountCopy.backToFirstStory, kind: .ghost) {
                            signInFirst = false
                            profiles.reopenOnboarding()
                        }
                    }
                }
                .padding(.horizontal, MPSpacing.xl)
                .padding(.bottom, MPSpacing.xxl)
            }
        }
        .fullScreenCover(item: $gateFor, onDismiss: {
            guard let provider = approvedProvider else { return }
            Task {
                approvedProvider = nil
                await signIn(provider)
            }
        }) { provider in
            ParentalGateView(onSuccess: {
                approvedProvider = provider
                gateFor = nil
            }, onCancel: {
                approvedProvider = nil
                gateFor = nil
            })
        }
    }

    private func signIn(_ provider: SignInProvider) async {
        guard working == nil else { return }
        working = provider
        message = nil
        defer { working = nil }
        do {
            try await account.signIn(with: provider)
        } catch {
            message = AccountCopy.message(for: error)
            wasOffline = (error as? AccountError) == .offline
        }
    }
}

extension SignInProvider: Identifiable {
    var id: String { rawValue }
}

/// Apple's own button (HIG requires it), driving our sign-in flow.
private struct AppleSignInButton: UIViewRepresentable {
    var isBusy: Bool
    var action: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(action: action) }

    func makeUIView(context: Context) -> ASAuthorizationAppleIDButton {
        let button = ASAuthorizationAppleIDButton(authorizationButtonType: .continue, authorizationButtonStyle: .black)
        button.cornerRadius = MPSize.buttonHeightAuth / 2
        button.addTarget(context.coordinator, action: #selector(Coordinator.tap), for: .touchUpInside)
        return button
    }

    func updateUIView(_ button: ASAuthorizationAppleIDButton, context: Context) {
        context.coordinator.action = action
        button.isEnabled = !isBusy
        button.alpha = isBusy ? 0.6 : 1
    }

    final class Coordinator: NSObject {
        var action: () -> Void
        init(action: @escaping () -> Void) { self.action = action }
        @objc func tap() { action() }
    }
}
