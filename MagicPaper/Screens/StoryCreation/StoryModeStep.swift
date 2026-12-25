import SwiftUI
import StoryEngine

/// 19 · Yarat 1 (`SihirbazNerede`): bu akşam nasıl bir masal?
///
/// 7 Kasım 2026: moda dokununca geçilir, "Devam et" yok; "Bana sürpriz yap"
/// masalı doğrudan yazar. Konu ikinci adıma taşındı. İki çocuklu evde üstte tek
/// satır "İrem için ▾" (`CreationChildPicker`).
///
/// Sürpriz dördüncü bir mod değil: MagicPaper'ın üç moddan birini seçmesi
/// (`StoryModeResolver`), bu yüzden ayrı bir geri çağrı.
///
/// Kurulamayan bir mod gösterilmez: seçildiğinde hiçbir şey üretemeyecek
/// bir kart, verdiği sözü sessizce başka bir masala çevirir.
struct StoryModeStep: View {
    @Environment(\.locale) private var interfaceLocale

    let modes: [StoryMode]
    /// Uyku saatinde öne çıkan mod: ilk sırada ve vurgulu, diğerleri serbest
    /// (karar 15 Ekim 2026).
    var emphasized: StoryMode? = nil
    var childName: String = ""
    var profiles: [UserProfile] = []
    var authoredBands: [AgeBand] = []
    @Binding var selectedProfileID: UUID?
    let onChoose: (StoryMode) -> Void
    let onSurprise: () -> Void

    private var showsPicker: Bool {
        StoryCreationSteps.showsChildPicker(profileCount: profiles.count)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: MPSpacing.xxl) {
                VStack(alignment: .leading, spacing: MPSpacing.sm) {
                    if showsPicker {
                        CreationChildPicker(profiles: profiles, authoredBands: authoredBands,
                                            selectedID: $selectedProfileID)
                    }
                    CreationTitle(
                        // Seçici varken ad zaten hemen üstünde.
                        title: childName.isEmpty || showsPicker ? "Nasıl bir masal olsun?" : MPAppLanguage.interfaceFormat("%@ için nasıl bir masal?", locale: interfaceLocale, childName),
                        subtitle: "Birini seç, gerisini biz hazırlayalım.",
                        note: emphasized.map { MPAppLanguage.interfaceFormat("Bu akşam için önerimiz: %@.", locale: interfaceLocale, MPAppLanguage.interfaceText($0.title, locale: interfaceLocale)) }
                    )
                }

                VStack(spacing: MPSpacing.md) {
                    ForEach(StoryCreationSteps.shownModes(modes, emphasized: emphasized), id: \.self) { mode in
                        CreationChoiceRow(
                            title: MPAppLanguage.interfaceText(mode.title, locale: interfaceLocale),
                            subtitle: MPAppLanguage.interfaceText(mode.promise, locale: interfaceLocale),
                            isSelected: mode == emphasized,
                            accessibilityLabel: MPAppLanguage.interfaceText(mode.title, locale: interfaceLocale) + ". " + MPAppLanguage.interfaceText(mode.promise, locale: interfaceLocale),
                            advances: true,
                            action: {
                                MPHaptics.selection()
                                onChoose(mode)
                            },
                            leading: {
                                ModeScene(mode: mode)
                                    .frame(width: MPSize.minTouchKid, height: MPSize.minTouchKid)
                                    .clipShape(RoundedRectangle(cornerRadius: MPRadius.md, style: .continuous))
                            }
                        )
                    }
                }

                // Tek bir mod kaldıysa sürprizin seçeceği bir şey yok (K6).
                if StoryCreationSteps.showsSurprise(availableModes: modes) {
                    MPButton(title: "Bana sürpriz yap", systemImage: "wand.and.sparkles", kind: .ghost, fullWidth: true) {
                        MPHaptics.selection()
                        onSurprise()
                    }
                    .accessibilityHint("Bugünün masalını biz seçip yazalım.")
                }

                // Masal yazmanın ilk adımı: Ragi kalemiyle hazır (23 Ekim 2026).
                // Akışın tek Ragi'si; sonraki "Masalda kimler olsun?" sessiz.
                MascotSays(mascot: .pencil, text: "Sen seç, masalı birlikte yazalım!", mascotWidth: 72)
            }
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.top, MPSpacing.sm)
            .padding(.bottom, MPSpacing.xxxl)
        }
    }
}

// MARK: - Sunum

/// Modların ekrandaki karşılığı. Motor modun ne *olduğunu* bilir; nasıl
/// göründüğü uygulamanın işi.
extension StoryMode {
    /// Ekrandaki sıra (karar K5, 3 Ekim 2026). Motorun `allCases` sırası
    /// sürprizin eşitlik bozması için sabit kalır; kart, süzgeç ve ana sayfa
    /// sırası buradan okunur.
    static let displayOrder: [StoryMode] = [.bedtime, .learning, .adventure]

    var title: String {
        switch self {
        case .bedtime:   return "Uyku öncesi"
        case .learning:  return "Yeni şeyler öğrenelim"
        case .adventure: return "Maceraya çıkalım"
        }
    }

    var promise: String {
        switch self {
        case .learning:  return "Hayvanları, doğayı ya da gökyüzünü keşfedelim."
        case .adventure: return "Yeni bir yere gidelim, bir engeli birlikte aşalım."
        case .bedtime:   return "Günü sakin bir hikâyeyle kapatalım."
        }
    }

    var symbol: String {
        switch self {
        case .learning:  return "sparkles"
        case .adventure: return "tent"
        case .bedtime:   return "moon"
        }
    }

    /// Modun resminin (`ModeScene`) varlık adı; sonuna katman adı gelir.
    var sceneAsset: String {
        switch self {
        case .bedtime:   return "Scenes/mode-bedtime"
        case .learning:  return "Scenes/mode-learning"
        case .adventure: return "Scenes/mode-adventure"
        }
    }

    var accent: Color {
        switch self {
        case .learning:  return MP.C.brand
        case .adventure: return MP.C.play
        case .bedtime:   return MP.C.calm
        }
    }
}
