import SwiftUI

/// Ebeveyn sekmesinin yığınına itilen sayfaların kabı (`MPParentRoute`).
/// Yığın: `ParentTabStack` (`ContentView`).
struct ParentRouteView: View {
    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var profileManager = ProfileManager.shared
    let route: MPParentRoute
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        switch route {
        case .bookExport:
            BookExportView(onClose: close)
        case .familyMembers:
            FamilyMembersView(onClose: close)
        case .voiceRecording:
            VoiceRecordingView(onClose: close)
        case .shareLink:
            ShareLinkView(onClose: close)
        case .familyCharacters(let id):
            if let profile = profile(id) { FamilyCharactersView(profile: profile) }
        case .bookCharacter(let id):
            // E4: kitap karakteri ayrı bir kimlik değil; kahraman düzenleyicisine gider.
            if let profile = profile(id) { HeroWardrobeView(profile: profile) }
        case .specialDays(let id):
            if let profile = profile(id) { SpecialDaysView(profile: profile) }
        case .profileHub(let id):
            if let profile = profile(id) { ProfileHubView(profile: profile) }
        case .settings:
            SettingsView(onBack: close)
        case .evening:
            ParentEveningView(onBack: close)
        case .reading:
            ParentReadingView(onBack: close)
        case .support:
            ParentSupportView(onBack: close)
        case .sound:
            ParentSoundView(onBack: close)
        case .stars:
            ParentStarsView(onBack: close)
        case .subscription:
            ParentSubscriptionView(onBack: close)
        case .account:
            ParentAccountView(onBack: close)
        case .privacy:
            PrivacyAndDataView(onBack: close)
        case .profileEdit(let id):
            if let profile = profile(id) {
                ProfileEditView(profile: profile, onBack: close) {
                    // Ev sevinirken "Geri"ye basıldıysa alttaki sayfa da kapanmasın.
                    // `dismiss`: bildirimle aynı anda yığını elle kısaltınca sayfa
                    // açık kalıyordu (26 Aralık 2026, simülatörde görüldü).
                    let isOpen = app.router.parentRoute == route
                    app.showToast("Profil güncellendi", symbol: "checkmark")
                    if isOpen { dismiss() }
                }
            }
        }
    }

    private func close() { app.router.parentRoute = nil }

    private func profile(_ id: UUID) -> UserProfile? {
        profileManager.profiles.first { $0.id == id }
    }
}
