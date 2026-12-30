import SwiftUI

/// "Ses ve titreşim" (24 Aralık 2026). Okuyucunun Aa panelinde ses ayarı yok
/// (25 Aralık 2026); "Kim okusun?" da buraya geçti.
struct ParentSoundView: View {
    @EnvironmentObject private var settings: MPSettingsStore
    let onBack: () -> Void

    var body: some View {
        ParentWorldPage("Ses ve titreşim", prop: .bell, sky: .cat, onBack: onBack) {
            ParentSection(title: "Uygulama") {
                ParentToggleRow(systemImage: "music.note", tone: .peach, title: "Sesler",
                                subtitle: "Sayfa çevrilince, masal bitince ve rozet kazanınca kısa sesler. Uyku vaktinde çalmaz.",
                                isOn: $settings.sounds)
                MPRowDivider(area: .parent)
                ParentToggleRow(systemImage: "hand.tap", tone: .lav, title: "Titreşim",
                                subtitle: "Sayfa çevrilince ve düğmelerde hafif bir dokunuş",
                                isOn: $settings.haptics)
            }
            // Cihaz anlatıcısı kapalıyken gizli (`MPFeatures.deviceNarration`).
            if MPFeatures.deviceNarration {
                ParentSection(title: "Sesli okuma") {
                    ParentToggleRow(systemImage: "speaker.wave.2", tone: .sky, title: "Kendiliğinden oku",
                                    subtitle: "Masal açılınca sayfalar sesli okunur", isOn: $settings.readAloud)
                    MPRowDivider(area: .parent)
                    MPListRow(systemImage: "speedometer", tone: .mint, title: "Okuma hızı") { EmptyView() }
                        .accessibilityElement(children: .combine)
                    MPSegmented(options: MPSpeechRate.allCases.map { ($0, $0.label) },
                                selection: Binding(get: { settings.speechRate },
                                                   set: { settings.speechRate = $0 }))
                        .padding(.horizontal, MPSpacing.md)
                        .padding(.bottom, MPSpacing.md)
                }
            }
            if FamilyFeatureAccess.isEnabled(.voiceRecording) {
                ParentSection(title: "Kim okusun?") {
                    MPSegmented(options: [(false, "Masal anlatıcısı"), (true, "Ailenin sesi")],
                                selection: $settings.familyVoice)
                        .padding(MPSpacing.md)
                }
            }
        }
    }
}

/// "Yıldız ve süsler" (Faz 9): sakin koleksiyon. Yıldız parayla alınmaz, alınan süs
/// kaybolmaz.
struct ParentStarsView: View {
    @EnvironmentObject private var settings: MPSettingsStore
    let onBack: () -> Void

    var body: some View {
        ParentWorldPage("Yıldız ve süsler", prop: .star, sky: .lilac, onBack: onBack) {
            MPGroupedList(area: .parent) {
                ParentToggleRow(systemImage: "sparkles", tone: .yellow, title: "Yıldızla süs alma",
                                subtitle: settings.collectionEnabled
                                    ? "Çocuk okuyarak kazandığı yıldızlarla kitaplığını süsler. Parayla yıldız yok."
                                    : "Kapalı. Masal çıkartmaları yine albüme girer.",
                                isOn: $settings.collectionEnabled)
                if settings.collectionEnabled {
                    MPRowDivider(area: .parent)
                    ParentToggleRow(systemImage: "tortoise", tone: .mint, title: "Kolay fiyatlar",
                                    subtitle: "Süsler yarı fiyat; küçük çocuk uzun süre biriktirmez",
                                    isOn: $settings.easyPrices)
                }
            }
            .roomRise()
        }
        .animation(MP.M.gated(MP.M.base), value: settings.collectionEnabled)
    }
}

#Preview("Ses ve titreşim") {
    ParentSoundView(onBack: {})
        .environmentObject(MPAppState())
        .environmentObject(MPSettingsStore.shared)
}
