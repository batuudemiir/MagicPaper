import SwiftUI

/// 32 · Ebeveyn · Ayarlar: konuların listesi (24 Aralık 2026, Batuhan).
///
/// Tepede çocukların evleri, altında her konu bir satır; satırın alt yazısı konunun
/// bugünkü değerini söyler, aramadan görülür. Ayarın kendisi konunun sayfasında
/// (`MPParentRoute`). Henüz altyapısı olmayan satırlar (Aile üyeleri, Kendi sesin)
/// `FamilyFeatureAccess` kapalıyken görünmez.
struct SettingsView: View {
    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var settings: MPSettingsStore
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @ObservedObject private var profileManager = ProfileManager.shared
    @ObservedObject private var subscription = SubscriptionManager.shared
    @ObservedObject private var account = AccountService.shared
    @State private var showOnboardingReplay = false
    @State private var interestChoices: [InterestChoice] = []
    @Environment(\.dynamicTypeSize) private var typeSize

    /// "Büyükler için" sayfasından itilir (14 Kasım 2026); "Geri" oraya döner.
    var onBack: (() -> Void)? = nil

    var body: some View {
        ParentWorldPage(MPParentHeader(title: "Ayarlar", onBack: onBack), sky: .hedgehog,
                        sceneHeight: ChildHousesScene.height, apron: ChildHousesScene.apron) { stage in
            ChildHousesScene(children: profileManager.profiles, stage: stage, line: profileLine,
                             onAdd: account.canWriteFamily ? { addProfile() } : nil) { child in
                app.router.parentRoute = .profileHub(child.id)
            }
        } content: {
            // Evlerin adları büyümez; en büyük yazıda çocuklar listede de durur.
            if typeSize.isAccessibilitySize { profilesSection }
            storySection
            if showsFamilySection { familySection }
            appSection
            if Self.showsOnboardingReplay {
                MPGroupedList(area: .parent) {
                    ParentRowButton(systemImage: "sparkles", title: "Onboarding dene") { showOnboardingReplay = true }
                }
                .roomRise()
            }
        }
        .fullScreenCover(isPresented: $showOnboardingReplay) {
            // Baştan sona dene: intro filmi, karşılama ve sorular. Profil açılmaz, masal
            // yazılmaz, hesap ve onay değişmez (`replay`).
            let film = IntroFilm.playsNow(firstLaunch: true)
            IntroFilmStage(plays: film) {
                OnboardingView(isOnboardingComplete: .constant(false), storyFirstOverride: true, opening: !film,
                               replay: true, onReplayComplete: { showOnboardingReplay = false })
            }
        }
        .onAppear { interestChoices = StoryChoiceSources.current.interestChoices() }
    }

    /// Deneme satırı yalnızca bizim kurulumlarda; App Store sürümünde yok.
    private static var showsOnboardingReplay: Bool {
        #if DEBUG
        return true
        #else
        return MPFeatures.isTestFlight
        #endif
    }

    // MARK: - Konular

    private var storySection: some View {
        ParentSection(title: "Masal zamanı") {
            topic(.evening, icon: "moon", tone: .lav, title: "Akşam", value: ParentSettingsSummary.evening(
                bedtime: settings.bedtime ? MPReminder.clockLabel(hour: settings.bedtimeHour, minute: settings.bedtimeMinute) : nil,
                reminder: settings.reminder ? MPReminder.clockLabel(hour: settings.reminderHour, minute: settings.reminderMinute) : nil))
            MPRowDivider(area: .parent)
            topic(.reading, icon: "book", tone: .peach, title: "Okuma", value: ParentSettingsSummary.reading(
                limits: settings.screenLimit ? profileManager.profiles.map { settings.limitMinutes(for: $0.id) } : [],
                size: settings.readSizeChosen ? settings.readSize.rawValue : nil))
            MPRowDivider(area: .parent)
            topic(.sound, icon: "speaker.wave.2", tone: .sky, title: "Ses ve titreşim",
                  value: ParentSettingsSummary.sound(sounds: settings.sounds, haptics: settings.haptics))
            MPRowDivider(area: .parent)
            topic(.stars, icon: "star", tone: .yellow, title: "Yıldız ve süsler",
                  value: settings.collectionEnabled ? "Yıldızla süs alma açık" : "Yıldızla süs alma kapalı")
        }
    }

    private var appSection: some View {
        ParentSection(title: "Hesap ve yardım") {
            topic(.subscription, icon: "crown", tone: .yellow, title: "Abonelik",
                  value: subscription.isPremium ? subscription.subscriptionTier.displayName : "Ücretsiz plan")
            MPRowDivider(area: .parent)
            topic(.account, icon: "person.crop.circle", tone: .lav, title: "Giriş ve hesap",
                  value: "Büyük şifresi, oturum, gizlilik, veri silme")
            MPRowDivider(area: .parent)
            topic(.support, icon: "message", tone: .mint, title: "Yardım", value: "Bize yaz, sık sorulanlar")
        }
    }

    private func topic(_ route: MPParentRoute, icon: String, tone: MPWorldTone, title: String, value: String) -> some View {
        ParentRowButton(systemImage: icon, tone: tone, title: title, subtitle: value) { app.router.parentRoute = route }
    }

    // MARK: - Çocuk profilleri

    private static let profileTones: [MPWorldTone] = [.green, .pink, .sky, .yellow, .lav, .mint]

    private var profilesSection: some View {
        ParentSection(title: "Çocuk profilleri") {
            ForEach(Array(profileManager.profiles.enumerated()), id: \.element.id) { index, profile in
                if index > 0 { MPRowDivider(area: .parent) }
                ParentRowButton(systemImage: "person",
                                tone: Self.profileTones[index % Self.profileTones.count],
                                title: profile.name,
                                subtitle: profileLine(profile)) {
                    app.router.parentRoute = .profileHub(profile.id)
                }
            }
            if account.canWriteFamily {
                MPRowDivider(area: .parent)
                ParentRowButton(systemImage: "plus", tone: .sky, title: "Profil ekle", action: addProfile)
            }
        }
    }

    /// İkinci çocuk abonelikle (20 Kasım 2026); ebeveyn odasında paywall.
    private func addProfile() {
        app.unlock(.multipleChildren, usage: .adding(existing: profileManager.profiles.count)) {
            app.router.showProfileAdd = true
        }
    }

    /// "5-6 yaş · Hayvanlar, Doğa" ya da ilgi alanı yoksa "5-6 yaş · 3 masal".
    private func profileLine(_ profile: UserProfile) -> String {
        let age = "\(profile.mpAgeRange.shortLabel) yaş"
        if ChildInterests.isShown(interestChoices) {
            let offered = Set(ChildInterests.offered(profile.interests, from: interestChoices))
            let names = interestChoices.filter { offered.contains($0.id) }.map(\.name)
            if !names.isEmpty { return "\(age) · \(names.joined(separator: ", "))" }
        }
        let count = storyManager.stories.filter { $0.isReadable && $0.belongs(to: profile) }.count
        return "\(age) · \(count) masal"
    }

    // MARK: - Aile ve ses (FAZ 18, bayrakta)

    private var showsFamilySection: Bool {
        FamilyFeatureAccess.isEnabled(.familyMembers) || FamilyFeatureAccess.isEnabled(.voiceRecording)
    }

    private var familySection: some View {
        ParentSection(title: "Aile ve ses") {
            if FamilyFeatureAccess.isEnabled(.familyMembers) {
                ParentRowButton(systemImage: "person.2", tone: .sky, title: "Aile üyeleri",
                                subtitle: account.isFounder ? "Davet et, birlikte okuyun" : (account.role.map { "\($0.title) olarak katıldın" } ?? "")) { app.router.parentRoute = .familyMembers }
            }
            if FamilyFeatureAccess.isEnabled(.familyMembers) && FamilyFeatureAccess.isEnabled(.voiceRecording) {
                MPRowDivider(area: .parent)
            }
            if FamilyFeatureAccess.isEnabled(.voiceRecording) {
                ParentRowButton(systemImage: "mic", tone: .lav, title: "Kendi sesin",
                                subtitle: VoiceCopy.settingsLine(VoiceRecordingStore.shared.recordedStoryCount)) { app.unlock(.ownVoice) { app.router.parentRoute = .voiceRecording } }
            }
        }
    }
}

/// Konu satırlarının alt yazısı: ayarın bugünkü değeri.
enum ParentSettingsSummary {
    static func evening(bedtime: String?, reminder: String?) -> String {
        "\(bedtime.map { "Uyku saati \($0)" } ?? "Uyku saati kapalı") · \(reminder.map { "Hatırlatma \($0)" } ?? "Hatırlatma kapalı")"
    }

    /// `limits`: çocukların günlük süreleri; sınır kapalıysa boş. `size` nil ise yaşa göre.
    static func reading(limits: [Int], size: String?) -> String {
        let time: String
        if let least = limits.min(), let most = limits.max() {
            time = least == most ? "Günde \(least) dakika" : "Günde \(least)-\(most) dakika"
        } else {
            time = "Süre sınırı yok"
        }
        return "\(time) · Yazı: \(size?.lowercased(with: Locale(identifier: "tr_TR")) ?? "yaşa göre")"
    }

    static func sound(sounds: Bool, haptics: Bool) -> String {
        switch (sounds, haptics) {
        case (true, true): "İkisi de açık"
        case (false, false): "İkisi de kapalı"
        case (true, false): "Sesler açık, titreşim kapalı"
        case (false, true): "Sesler kapalı, titreşim açık"
        }
    }
}

// MARK: - Gizlilik ve veri

/// Ne tuttuğumuz ve masalların nasıl yazıldığı. "Masal güvenliği"nin sözü 24 Aralık
/// 2026'da buraya geldi. Silme `ParentAccountView`'da; onay metninin gösterdiği yol
/// (Gizlilik ve veri > Hesabı sil) kırılmasın diye son satır oraya götürür.
struct PrivacyAndDataView: View {
    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var settings = MPSettingsStore.shared
    @ObservedObject private var account = AccountService.shared
    let onBack: () -> Void

    var body: some View {
        ParentWorldPage("Gizlilik ve veri", prop: .shield, sky: .cat, onBack: onBack) {
            // Güven bloğu (Faz 8): yalnızca doğru olanlar.
            note("Sözümüz", "Reklam yok. Masallar cihazda yazılır. Çocuğun verisi satılmaz, çocuk fotoğrafı toplanmaz. Profiller ve masallar cihazında ve yalnızca senin erişebildiğin ebeveyn hesabında saklanır.")
            note("Masallar nasıl yazılır", "Masallar çocuklar için yazılmış parçalardan, yaşa göre kurulur. Her masal gösterilmeden önce bir kez daha kontrol edilir.")
            // 9 Aralık 2026 (Batuhan): Patikadaşlar'da çocuk tilkinin burnuna,
            // baykuşun tüyüne dokunuyor; ebeveyne gerçek hayattaki kural.
            note("Masaldaki hayvanlar", "Masallarda orman hayvanları çocuğun arkadaşıdır ve ona dokunmasına izin verir. Okuduktan sonra gerçek yabani hayvanlara dokunmadığımızı birlikte konuşabilirsiniz.")

            // Anonim okuma bilgisi (FAZ 14). Kapatmak bekleyenleri de
            // siler. Çocuğun kendi okuma kaydı cihazda kalır.
            ParentSection(title: "Okuma bilgisi") {
                ParentToggleRow(systemImage: "eye.slash", tone: .gray, title: "Okuma bilgisini paylaş",
                                subtitle: "Hangi masalların bitirildiği; ad, yaş, hesap ve cihaz bilgisi olmadan. Kapatınca bekleyen bilgiler silinir.",
                                isOn: $settings.shareUsageData)
            }

            ParentSection(title: "Yasal") {
                ParentRowButton(systemImage: "shield", tone: .lav, title: "Gizlilik politikası") {
                    open("https://magicpaper-393a7-f2d31.web.app/privacy")
                }
                MPRowDivider(area: .parent)
                ParentRowButton(systemImage: "book", tone: .sky, title: "Kullanım koşulları") {
                    open("https://magicpaper-393a7-f2d31.web.app/terms")
                }
            }

            ParentSection(title: "Veriler") {
                ParentRowButton(systemImage: "trash", tone: .pink,
                                title: account.account != nil ? AccountCopy.deleteAccount : "Tüm verileri sil",
                                subtitle: "Giriş ve hesap sayfasının en altında", action: showDeletion)
            }
        }
    }

    private func note(_ title: String, _ text: String) -> some View {
        MPCard(area: .parent, padding: MPSpacing.lg) {
            VStack(alignment: .leading, spacing: MPSpacing.xs) {
                Text(LocalizedStringKey(title)).mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(LocalizedStringKey(text))
                    .mpText(.footnote).fontWeight(.regular)
                    .foregroundStyle(MPColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .roomRise()
    }

    /// Hesap sayfasından gelindiyse ona geri dönülür, üstüne ikincisi açılmaz.
    private func showDeletion() {
        if app.router.parentPath.dropLast().last == .account { onBack() } else { app.router.parentRoute = .account }
    }

    private func open(_ url: String) {
        guard let u = URL(string: url) else { return }
        UIApplication.shared.open(u)
    }
}
