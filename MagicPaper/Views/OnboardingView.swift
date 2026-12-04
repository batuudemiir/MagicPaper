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

    @ObservedObject private var profileManager = ProfileManager.shared
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var name = ""
    @State private var band: AgeBand = AgeBandResolver.bands[1]
    @FocusState private var nameFocused: Bool

    private var storyFirst: Bool { MPFeatures.storyBeforeAccount }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: MPSpacing.xl) {
                MascotImage(mascot: .onBook, width: typeSize.isAccessibilitySize ? 80 : 160)
                    .padding(.top, MPSpacing.xxl)
                    .accessibilityHidden(true)

                VStack(spacing: MPSpacing.md) {
                    Text("Her çocuğun kendi masal dünyası")
                        .mpText(.cover).foregroundStyle(MPColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(LocalizedStringKey(storyFirst ? "Adını söyle, ilk masalı birlikte yazalım. Kahramanı o olsun."
                                    : "Kahramanı çocuğun olan masallar. Her akşam yeniden yazılır, kitaplığında kalır."))
                        .mpText(.body).foregroundStyle(MPColor.textSecondary)
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

                if storyFirst { childFields }

                VStack(spacing: MPSpacing.sm) {
                    MPButton(title: storyFirst ? "Masalı yaz" : "Başlayalım",
                             systemImage: storyFirst ? "wand.and.sparkles" : nil,
                             size: .hero, fullWidth: true, action: start)
                        .disabled(storyFirst && trimmedName.isEmpty)
                    Text(LocalizedStringKey(OnboardingCopy.trust))
                        .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    if storyFirst {
                        // Dönen ebeveyn adı yeniden yazmaz: çocuklar hesaptan gelir.
                        MPButton(title: OnboardingCopy.haveAccount, kind: .ghost, action: signInFirst)
                    }
                }
            }
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.bottom, MPSpacing.xxl)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(MPColor.backgroundKid.ignoresSafeArea())
    }

    // MARK: - Önce masal: ad ve yaş

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var childFields: some View {
        VStack(alignment: .leading, spacing: MPSpacing.lg) {
            MPTextField(label: nil, placeholder: "Çocuğun adı", text: $name)
                .focused($nameFocused)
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
                    .fixedSize(horizontal: false, vertical: true)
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

    private func start() {
        MPHaptics.tap()
        if storyFirst {
            // İlk profil burada kurulur; ilk masal ContentView'da, karşılama adıyla açılır.
            let profile = profileManager.createProfile(name: trimmedName, age: chosenBand.upperBound, profileType: .child)
            profileManager.switchProfile(to: profile)
            UserDefaults.standard.set(profile.name, forKey: MPWelcome.pendingKey)
        }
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

/// Karşılamanın güven cümlesi: yalnızca doğru olanlar (Faz 8).
enum OnboardingCopy {
    static let trust = "Reklam yok, satın alma çocuğa kapalı. Masallar cihazda yazılır."
    static let haveAccount = "Hesabım var, giriş yap"
}
