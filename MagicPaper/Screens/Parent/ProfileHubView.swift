import SwiftUI

/// Çocuk profil sayfası (Faz 7, 11 Kasım 2026). Ayarlar > Çocuk profilleri'nden
/// itilir; önceden sheet'ti ve sheet → push → sheet zinciri kuruyordu. Bir çocukla
/// ilgili her şey burada: ad ve yaş, Kahraman, Masal ailem, ilgi alanları,
/// masalları, kitap yapma, silme.
struct ProfileHubView: View {
    let profile: UserProfile

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var profileManager = ProfileManager.shared

    /// Silme onayı açıkken profille birlikte gidecek masal sayısı.
    @State private var pendingDeletionStoryCount: Int?

    var body: some View {
        ParentWorldPage(MPParentHeader(title: liveProfile.name, subtitle: "\(liveProfile.mpAgeRange.shortLabel) yaş",
                                       onBack: { app.router.parentRoute = nil }), sky: .lilac,
                        sceneHeight: ChildHouseScene.height) { stage in
            ChildHouseScene(name: liveProfile.name, colorIndex: liveProfile.mpColorIndex, ageRange: liveProfile.mpAgeRange,
                            avatarID: HeroLookStore().look(for: profile.id)?.avatar, stage: stage)
        } content: {
            ParentSection(title: "Profil") {
                ParentRowButton(systemImage: "pencil", title: "Ad, renk ve yaş") {
                    app.router.openProfileEdit(profile.id)
                }
                if IllustratedBookAccess.isEnabled() {
                    MPRowDivider(area: .parent)
                    ParentRowButton(systemImage: "sparkles", tone: .sky, title: "Kahraman",
                                    subtitle: "Görselli masallarda görünecek kahraman") {
                        app.router.parentRoute = .bookCharacter(profile.id)
                    }
                }
                MPRowDivider(area: .parent)
                // Arayüz kademesi (`KidLevel`): yaştan türer, ebeveyn değiştirir.
                ParentToggleRow(systemImage: "book", tone: .sky, title: "Kendi okuyor",
                                subtitle: "Açıkken ekranlar yazıyla, kapalıyken resimle seçilir.",
                                isOn: Binding(
                                    get: { liveProfile.effectiveReadsAlone },
                                    set: { profileManager.setReadsAlone($0, for: profile.id) }))
                MPRowDivider(area: .parent)
                ParentRowButton(systemImage: FamilyCharacterCopy.profileRowSymbol, tone: .pink,
                                title: FamilyCharacterCopy.profileRowTitle,
                                subtitle: FamilyCharacterCopy.profileRowDescription) {
                    app.router.parentRoute = .familyCharacters(profile.id)
                }
                MPRowDivider(area: .parent)
                ParentRowButton(systemImage: "calendar", tone: .peach, title: SpecialDayCopy.rowTitle,
                                subtitle: SpecialDayCopy.rowSubtitle) {
                    app.router.parentRoute = .specialDays(profile.id)
                }
                if ChildInterests.isShown(StoryChoiceSources.current.interestChoices()) {
                    MPRowDivider(area: .parent)
                    ParentRowButton(systemImage: InterestCopy.rowSymbol, tone: .green,
                                    title: InterestCopy.sectionTitle) {
                        app.router.sheet = .interests(profile.id)
                    }
                }
            }

            ParentSection(title: "Masallar") {
                ParentRowButton(systemImage: "bookmark", tone: .sky, title: "Bu çocuğun masalları") {
                    profileManager.switchProfile(to: profile)
                    app.router.enterChildMode()
                    app.router.tab = .library
                }
                MPRowDivider(area: .parent)
                ParentRowButton(systemImage: "book.closed", tone: .lav, title: "Kitap yap",
                                subtitle: "Masallardan basılabilir bir PDF") {
                    app.unlock(.pdfBook) {
                        profileManager.switchProfile(to: profile)
                        app.router.parentRoute = .bookExport
                    }
                }
            }

            collectionSection

            if profileManager.profiles.count > 1 {
                MPGroupedList(area: .parent) {
                    // Silme masalları da götürür ve geri alınamaz: satır sorar, onay siler.
                    ParentRowButton(systemImage: "trash", title: "Profili sil", isDestructive: true) {
                        pendingDeletionStoryCount = profileManager.storiesDeleted(with: profile).count
                    }
                }
            }
        }
        .confirmationDialog(
            "Profili sil",
            isPresented: Binding(
                get: { pendingDeletionStoryCount != nil },
                set: { if !$0 { pendingDeletionStoryCount = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(deleteButtonTitle, role: .destructive, action: deleteProfile)
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text(deletionMessage)
        }
    }

    /// Sayfa profilin bir kopyasıyla açılır; anahtar güncel değeri göstersin.
    private var liveProfile: UserProfile {
        profileManager.profiles.first { $0.id == profile.id } ?? profile
    }

    /// Çocuğun topladıkları tek satırda (24 Aralık 2026). Liste, kat ve harcamalar
    /// çocuğun kendi Profil sayfasında; burada salt okunur bir özet yeter.
    private var collectionSection: some View {
        let stories = StoryGenerationManager.shared.stories
        let stars = MPStars.score(for: profile, stories: stories)
        let stickers = MPStickerAlbum.stickers(for: profile, stories: stories).count
        let badges = MPBadgeStore().ledger(for: profile, stories: stories).earned.count
        return ParentSection(title: "Topladıkları") {
            MPListRow(systemImage: "star", tone: .yellow,
                      title: "\(stars) yıldız, \(stickers) çıkartma, \(badges) rozet",
                      subtitle: "Okuyarak kazanılır, parayla alınmaz. Hepsi çocuğun Profil sayfasında.") { EmptyView() }
                .accessibilityElement(children: .combine)
        }
    }

    private var deleteButtonTitle: String {
        (pendingDeletionStoryCount ?? 0) > 0 ? "Profili ve masalları sil" : "Profili sil"
    }

    private var deletionMessage: String {
        let count = pendingDeletionStoryCount ?? 0
        if count > 0 {
            return "\(profile.name) profili ve bu profile ait \(count) masal kalıcı olarak silinecek. Bu işlem geri alınamaz."
        }
        return "\(profile.name) profili kalıcı olarak silinecek. Bu işlem geri alınamaz."
    }

    private func deleteProfile() {
        pendingDeletionStoryCount = nil
        switch profileManager.deleteProfile(profile) {
        case .success:
            app.router.parentRoute = nil
            app.showToast("Profil silindi", symbol: "trash", tone: .danger)
        case .failure(.lastProfile):
            app.showToast("Son profil silinemez", symbol: "exclamationmark.triangle", tone: .danger)
        case .failure(.storiesCouldNotBeDeleted):
            app.showToast("Bazı masallar silinemedi. Tekrar deneyin.", symbol: "exclamationmark.triangle", tone: .danger)
        }
    }
}
