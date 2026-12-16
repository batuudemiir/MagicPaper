import SwiftUI
import StoryEngine

/// 02 · Karşılama (Faz 8, 11 Kasım 2026): tek ekran.
///
/// Üç parıltılı sayfa yerine tek, düz beyaz bir ekran: Ragi, markanın vaadi, güven
/// cümlesi, tek birincil düğme. Eski 2. sayfanın "uzay, korsanlar" vaadi motorda
/// olmadığı için kalktı. `MPGlowBackground` gradient olduğu için kullanılmaz.
///
/// "Önce masal" (`MPRemoteFlags.storyBeforeAccount`, hukuk onayına kadar kapalı):
/// açıkken çocuğun adı ve yaşı burada sorulur, ilk masal girişten önce yazılır.
/// Dönen ebeveyn "Hesabım var" ile ad sorulmadan girişe gider (`MPWelcome.signInFirstKey`).
/// Kapalıyken bugünkü sıra: karşılama → giriş → onay → profil → ilk masal.
struct OnboardingView: View {
    @Binding var isOnboardingComplete: Bool
    var storyFirstOverride: Bool? = nil
    var greetingDate: Date? = nil
    var replay: Bool = false
    var onReplayComplete: (() -> Void)? = nil

    @ObservedObject private var profileManager = ProfileManager.shared
    @ObservedObject private var settings = MPSettingsStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var name = ""
    @State private var nameStarted = false
    @State private var nameSettled = false
    @State private var coverLit = false
    @State private var lampLit = false
    @State private var starting = false
    @State private var welcomed = false
    @State private var band: AgeBand = AgeBandResolver.bands[1]
    /// "Önce masal": ilk masal karşılamanın içinde yazılır ve okunur (Batuhan,
    /// 15 Aralık 2026). Ana sayfa arkada görünmez; masal kapanınca hesap gelir.
    @State private var firstStoryChild: FirstStoryChild?
    @FocusState private var nameFocused: Bool
    @AccessibilityFocusState private var headingFocused: Bool

    private var storyFirst: Bool { storyFirstOverride ?? MPFeatures.storyBeforeAccount }

    private var greeting: String {
        let date = greetingDate ?? .now
        return IntroCopy.greeting(at: date, bedtime: MPBedtime.isBedtime(settings: settings, now: date))
    }

    var body: some View {
        GeometryReader { geometry in
            welcomeScroll(topInset: geometry.safeAreaInsets.top)
                .overlay {
                    if lampLit {
                        MPWorldTone.yellow.soft.opacity(0.83)
                            .ignoresSafeArea()
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }
                }
        }
    }

    private var coverName: String { trimmedName.isEmpty ? "…" : trimmedName }

    private func welcomeScroll(topInset: CGFloat) -> some View {
        ScrollView(showsIndicators: false) {
            IntroSceneBand(welcome: true, height: (typeSize.isAccessibilitySize ? 150 : 260) + topInset,
                           coverName: storyFirst ? coverName : nil, coverLit: coverLit)
            VStack(spacing: MPSpacing.xl) {
                VStack(spacing: MPSpacing.md) {
                    Text(LocalizedStringKey(greeting))
                        .font(MP.F.introDisplay(true))
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .foregroundStyle(MPColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("onboarding.heading")
                        .accessibilityFocused($headingFocused)
                    if storyFirst {
                        Text(LocalizedStringKey(IntroCopy.welcome))
                            .mpText(.body).foregroundStyle(MPColor.textSecondary)
                    } else {
                        Text("Kahramanı çocuğun olan masallar. Her akşam yeniden yazılır, kitaplığında kalır.")
                            .mpText(.body).foregroundStyle(MPColor.textSecondary)
                    }
                }
                .multilineTextAlignment(.center)

                if storyFirst { childFields }

                VStack(spacing: MPSpacing.sm) {
                    MPButton(title: storyFirst ? "Masalı yaz" : IntroCopy.start,
                             systemImage: storyFirst ? "wand.and.sparkles" : nil,
                             size: .hero, fullWidth: true, action: start)
                        .disabled(starting || (storyFirst && trimmedName.isEmpty))
                        .accessibilityIdentifier("onboarding.start")
                    Text(LocalizedStringKey(OnboardingCopy.trust))
                        .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                        .multilineTextAlignment(.center)
                    if storyFirst && !replay {
                        // Dönen ebeveyn adı yeniden yazmaz: çocuklar hesaptan gelir.
                        MPButton(title: OnboardingCopy.haveAccount, kind: .ghost, action: signInFirst)
                    }
                }
            }
            .padding(.top, MPSpacing.lg)
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.bottom, MPSpacing.xxl)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .ignoresSafeArea(.container, edges: .top)
        .task {
            await Task.yield()
            headingFocused = true
            guard !welcomed, !holdsStill else { return }
            welcomed = true
            MPSound.play(.welcome)
            do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
            MPSound.play(.ragi)
        }
        .onChange(of: trimmedName) { _, newName in
            guard storyFirst, !newName.isEmpty, !nameStarted else { return }
            nameStarted = true
            nameCue()
        }
        .task(id: trimmedName) {
            guard storyFirst, !trimmedName.isEmpty, !nameSettled else { return }
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
            nameSettled = true
            nameCue()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(MPColor.backgroundKid.ignoresSafeArea())
        .fullScreenCover(item: $firstStoryChild, onDismiss: finishAfterFirstStory) { child in
            OnboardingFirstStoryView(childName: child.name) { firstStoryChild = nil }
        }
    }

    // MARK: - Önce masal: ad ve yaş

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var childFields: some View {
        VStack(alignment: .leading, spacing: MPSpacing.lg) {
            MPTextField(label: nil, placeholder: "Çocuğun adı", text: $name)
                .focused($nameFocused)
                .accessibilityIdentifier("onboarding.childName")
                .textContentType(.givenName)
                .submitLabel(.done)
                .accessibilityLabel("Çocuğun adı")
            MPFlowLayout(spacing: MPSpacing.sm) {
                ForEach(offeredBands, id: \.self) { option in
                    MPChip(title: "\(option.lowerBound)-\(option.upperBound) yaş",
                           isSelected: option == chosenBand, height: MPSize.chipHeightKid) {
                        MPHaptics.selection()
                        band = option
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Yaş")
            if offeredBands.count < MPAgeRange.allCases.count {
                Text("Şimdilik \(offeredBands.first?.lowerBound ?? 3)-\(offeredBands.last?.upperBound ?? 6) yaş için masal yazıyoruz, "
                     + "daha büyük yaşların masalları hazırlanıyor.")
                    .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
            }
        }
    }

    /// Yalnızca masalı yazılmış bantlar (ProfileCreationView ile aynı kaynak):
    /// ilk masal, içeriği olmayan bir bant yüzünden hata ekranına düşmesin.
    private var offeredBands: [AgeBand] {
        MPAgeRange.authored(StoryChoiceSources.current.authoredBands()).map(\.band)
    }

    private var chosenBand: AgeBand {
        offeredBands.contains(band) ? band : (offeredBands.first ?? band)
    }

    private func nameCue() {
        MPSound.play(.name)
        guard !reduceMotion else { return }
        withAnimation(MP.M.gated(MP.M.base)) { coverLit = true }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(260))
            withAnimation(MP.M.gated(MP.M.base)) { coverLit = false }
        }
    }

    private func start() {
        guard !starting else { return }
        if replay {
            onReplayComplete?()
            return
        }
        guard storyFirst else { finish(); return }
        starting = true
        nameFocused = false
        MPSound.play(.lamp)
        MPHaptics.tap()
        if reduceMotion { finish(); return }
        withAnimation(MP.M.gated(MP.M.base)) { lampLit = true }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            finish()
        }
    }

    private func finish() {
        if storyFirst {
            // İlk masal burada, karşılamanın üstünde yazılır ve okunur.
            let profile = profileManager.createProfile(name: trimmedName, age: chosenBand.upperBound, profileType: .child)
            profileManager.switchProfile(to: profile)
            firstStoryChild = FirstStoryChild(name: profile.name)
            return
        }
        profileManager.completeOnboarding()
        isOnboardingComplete = true
    }

    /// İlk masal okundu, yarıda kapandı ya da geçildi: kapı hesap oluşturmaya geçer.
    private func finishAfterFirstStory() {
        lampLit = false
        starting = false
        MPWelcome.markFirstStoryDone()
        profileManager.completeOnboarding()
        isOnboardingComplete = true
    }

    private func signInFirst() {
        MPHaptics.tap()
        UserDefaults.standard.set(true, forKey: MPWelcome.signInFirstKey)
        profileManager.completeOnboarding()
        isOnboardingComplete = true
    }
}

private struct FirstStoryChild: Identifiable {
    let name: String
    var id: String { name }
}

/// "Önce masal"ın ilk masalı, baştan sona karşılamanın içinde: masal atölyesi,
/// "Masalı oku" ya da "Şimdilik geç", okuyucu. Uygulamanın kendi durumu henüz
/// yok; okuyucu bu ekranın kendi `MPAppState`'iyle açılır.
private struct OnboardingFirstStoryView: View {
    let childName: String
    let onClose: () -> Void

    @StateObject private var app = MPAppState()
    @ObservedObject private var settings = MPSettingsStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var story: Story?

    var body: some View {
        ZStack {
            if let story {
                // Okuyucu kapanınca (dismiss) bu örtü de kapanır.
                StoryReaderView(story: story, startingPage: 0)
                    .environmentObject(app)
                    .environmentObject(settings)
                    .transition(.opacity)
            } else {
                FirstRunView(childName: childName, beforeAccount: true, onFinish: { built in
                    guard let built else { onClose(); return }
                    // Masal sonu "Ana sayfaya dön" değil "Devam et" der: sırada hesap var.
                    app.readerInOnboarding = true
                    withAnimation(reduceMotion ? nil : MP.M.gated(MP.M.base)) { story = built }
                }, onSaveForLater: onClose)
                .transition(.opacity)
            }
        }
        .onDisappear {
            // Masal sonundaki "Bir masal daha": hesap ve onaydan sonra ikinci masal açılır.
            if case .create = app.afterReader {
                UserDefaults.standard.set(true, forKey: MPWelcome.continueAfterSignInKey)
            }
        }
    }
}

/// Karşılamanın güven cümlesi: yalnızca doğru olanlar (Faz 8).
enum OnboardingCopy {
    static let trust = "Reklam yok, satın alma çocuğa kapalı. Masallar cihazda yazılır."
    static let haveAccount = "Hesabım var, giriş yap"
}
