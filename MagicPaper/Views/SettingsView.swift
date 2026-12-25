import SwiftUI
import TipKit
import StoreKit

/// 32 · Ebeveyn · Ayarlar (`Ayarlar`).
///
/// Tepede çocukların evleri (23 Aralık 2026), altında gruplanmış liste: aile ve
/// ses, bildirimler, giriş, destek. `accountOnly`: hesap ve silme. Çocuk profilleri eski "Çocuklar" sekmesinden
/// buraya geldi (FAZ 17). Henüz altyapısı olmayan satırlar (Aile üyeleri,
/// Kendi sesin, Haftalık özet) `FamilyFeatureAccess` kapalıyken görünmez.
struct SettingsView: View {
    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var settings: MPSettingsStore
    @Environment(\.requestReview) private var requestReview
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @ObservedObject private var profileManager = ProfileManager.shared
    @ObservedObject private var account = AccountService.shared
    @State private var showPrivacy = false
    @State private var showOnboardingReplay = false
    @State private var changesCode = false
    @ObservedObject private var access = ParentAccess.shared
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var confirmDelete = false
    @State private var confirmClear = false
    @State private var interestChoices: [InterestChoice] = []
    /// iOS bildirimi reddettiyse anahtar açık kalamaz; ekran bunu söylemek
    /// zorunda, yoksa ebeveyn açık bir anahtara bakıp hiç bildirim almaz.
    @State private var notificationsDenied = false
    /// Haftalık özet (FAZ 18): sunucudaki ayar; açılışta okunur.
    @State private var weeklyEmail = false

    /// "Büyükler için" sayfasından itilir (14 Kasım 2026); "Geri" oraya döner.
    var onBack: (() -> Void)? = nil

    private let accountOnly: Bool

    init(onBack: (() -> Void)? = nil, accountOnly: Bool = false) {
        self.onBack = onBack
        self.accountOnly = accountOnly
    }

    var body: some View {
        Group {
            if accountOnly { accountPage } else { settingsPage }
        }
        .navigationDestination(isPresented: $showPrivacy) {
            PrivacyAndDataView().toolbar(.hidden, for: .navigationBar)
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
        .fullScreenCover(isPresented: $changesCode) {
            ParentDoorGate(changesCode: true, onSuccess: {
                changesCode = false
                app.showToast("Büyük şifren değişti", symbol: "checkmark")
            }, onCancel: { changesCode = false })
        }
        .fullScreenCover(isPresented: $confirmDelete) {
            AccountDeletionSheet(onClose: { confirmDelete = false })
        }
        .confirmationDialog("Tüm verileri sil", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Sil", role: .destructive) {
                LocalDataEraser.eraseFamilyData(keepingOnboarding: true)
            }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Masallar, profiller ve okuma ilerlemen cihazdan kaldırılır. Bu işlem geri alınamaz.")
        }
        .onAppear { interestChoices = StoryChoiceSources.current.interestChoices() }
        // Ekranı açtığında gerçeği göster: izin Sistem Ayarları'ndan geri
        // alınmış olabilir ve bizim anahtarımız bunu bilmiyor.
        .task {
            guard FamilyFeatureAccess.isEnabled(.weeklyEmail), account.isFounder, let familyID = account.familyID else { return }
            weeklyEmail = (try? await FirestoreWeeklyEmailRemote().isEnabled(familyID: familyID)) ?? false
        }
        .task {
            guard settings.reminder else { return }
            notificationsDenied = await !MPReminder.isAuthorised()
        }
    }

    // MARK: - Sayfalar

    /// "Ayarlar": çocuklar tepede birer ev. Profil satırları yalnızca en büyük
    /// yazıda listede de durur.
    private var settingsPage: some View {
        ParentWorldPage(MPParentHeader(title: "Ayarlar", onBack: onBack), sky: .hedgehog,
                        sceneHeight: ChildHousesScene.height, apron: ChildHousesScene.apron) { stage in
            ChildHousesScene(children: profileManager.profiles, stage: stage, line: profileLine,
                             onAdd: account.canWriteFamily ? { addProfile() } : nil) { child in
                app.router.parentRoute = .profileHub(child.id)
            }
        } content: {
            if typeSize.isAccessibilitySize { profilesSection }
            if showsFamilySection { familySection }
            notificationsSection
            accessSection
            supportSection
            if MPFeatures.animatedIntro {
                MPGroupedList(area: .parent) {
                    ParentRowButton(systemImage: "sparkles", title: "Onboarding dene") { showOnboardingReplay = true }
                }
                .roomRise()
            }
        }
    }

    private var accountPage: some View {
        ParentWorldPage("Hesap", prop: .sign, sky: .bear, onBack: onBack) {
            accountSection.roomRise()
            deleteSection.roomRise()
        }
    }

    // MARK: - Giriş

    /// Tepenin kapısı: Face ID ve büyük şifresi (23 Aralık 2026).
    private var accessSection: some View {
        let kind = access.biometry.kind
        return ParentSection(title: "Giriş") {
            if kind != .none {
                ParentToggleRow(systemImage: kind.symbol, tone: .mint, title: "\(kind.name) ile aç",
                                subtitle: access.usesBiometry ? "Tanımazsa büyük şifren sorulur" : "Büyük şifrenle açılır",
                                isOn: Binding(get: { access.usesBiometry }, set: setBiometry))
                MPRowDivider(area: .parent)
            }
            ParentRowButton(systemImage: "lock", tone: .lav, title: "Büyük şifresini değiştir",
                            subtitle: "Büyükler için kapısının dört rakamı") { changesCode = true }
        }
    }

    /// Açmadan önce bir kez denenir; tanımayan telefonda açık kalmaz.
    private func setBiometry(_ on: Bool) {
        guard on else { return access.setUsesBiometry(false) }
        Task { @MainActor in
            if await access.biometry.authenticate() == .passed { access.setUsesBiometry(true) }
        }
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

    // MARK: - Bildirimler

    @ViewBuilder
    private var notificationsSection: some View {
        TipView(SmartReminderTip()).tipViewStyle(MPParentTipStyle())
        ParentSection(title: "Bildirimler") {
            ParentToggleRow(systemImage: "bell", tone: .yellow, title: "Masal saati hatırlatması",
                            subtitle: reminderDescription,
                            isOn: Binding(get: { settings.reminder && !notificationsDenied },
                                          set: setReminder))
            if notificationsDenied {
                MPRowDivider(area: .parent)
                ParentRowButton(systemImage: "exclamationmark.triangle", tone: .pink,
                                title: "Bildirimlere izin verilmedi",
                                subtitle: "Sistem Ayarları'ndan açabilirsin", action: openSystemSettings)
            } else if settings.reminder {
                MPRowDivider(area: .parent)
                MPListRow(systemImage: "clock", tone: .yellow, title: "Hatırlatma saati") {
                    DatePicker("Hatırlatma saati", selection: reminderTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .tint(MPColor.actionPrimary)
                }
            }
            if FamilyFeatureAccess.isEnabled(.weeklyEmail) && account.account != nil {
                MPRowDivider(area: .parent)
                ParentToggleRow(systemImage: "envelope", tone: .sky, title: WeeklyEmailCopy.title,
                                subtitle: WeeklyEmailCopy.subtitle(enabled: weeklyEmail, email: account.accountEmail,
                                                                   isFounder: account.isFounder),
                                isOn: Binding(get: { weeklyEmail }, set: setWeeklyEmail))
                    .disabled(!account.isFounder || account.accountEmail == nil)
            }
        }
    }

    /// Haftalık özeti açar ya da kapatır; adres hesabın e-postası.
    private func setWeeklyEmail(_ on: Bool) {
        guard account.isFounder, let familyID = account.familyID, let email = account.accountEmail else { return }
        let previous = weeklyEmail
        weeklyEmail = on
        Task { @MainActor in
            do {
                try await FirestoreWeeklyEmailRemote().set(enabled: on, email: email,
                                                           timeZone: TimeZone.current.identifier, familyID: familyID)
                if on { app.showToast("Pazar sabahları özet gelecek", symbol: "envelope") }
            } catch {
                weeklyEmail = previous
                app.showToast(FamilyCopy.failed, symbol: "xmark", tone: .danger)
            }
        }
    }

    private var reminderDescription: String {
        guard settings.reminder, !notificationsDenied else { return "Kapalı" }
        return "Akşamları \(MPReminder.clockLabel(hour: settings.reminderHour, minute: settings.reminderMinute)), masal okunan akşam gelmez"
    }

    /// DatePicker saat/dakika ile çalışır; sakladığımız şey iki sayı.
    private var reminderTime: Binding<Date> {
        Binding(
            get: {
                var c = DateComponents()
                c.hour = settings.reminderHour
                c.minute = settings.reminderMinute
                return Calendar.current.date(from: c) ?? Date()
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                settings.reminderHour = c.hour ?? 20
                settings.reminderMinute = c.minute ?? 30
                guard settings.reminder else { return }
                let (h, m, who) = (settings.reminderHour, settings.reminderMinute, childName)
                Task { @MainActor in
                    _ = await MPReminder.enable(hour: h, minute: m, childName: who)
                }
            }
        )
    }

    private var childName: String? { profileManager.currentProfile?.name }

    /// İzin tam burada isteniyor: ebeveyn ne için olduğunu okuyup anahtara
    /// dokunduğu anda.
    private func setReminder(_ on: Bool) {
        guard on else {
            settings.reminder = false
            MPReminder.disable()
            return
        }
        Task { @MainActor in
            let result = await MPReminder.enable(hour: settings.reminderHour,
                                                 minute: settings.reminderMinute,
                                                 childName: childName)
            switch result {
            case .scheduled:
                settings.reminder = true
                notificationsDenied = false
                app.showToast("Her akşam \(MPReminder.clockLabel(hour: settings.reminderHour, minute: settings.reminderMinute)) hatırlatılacak",
                              symbol: "bell")
            case .denied:
                settings.reminder = false
                notificationsDenied = true
            }
        }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    // MARK: - Hesap

    private var accountSection: some View {
        MPGroupedList(area: .parent) {
            AccountStatusRows(onSignOut: { app.router.sheet = .signOut })
            MPRowDivider(area: .parent)
            ParentRowButton(systemImage: "lock", tone: .gray, title: "Gizlilik ve veri",
                            subtitle: "Ne tuttuğumuz, nasıl sildiğimiz") { showPrivacy = true }
        }
    }

    // MARK: - Destek

    private var supportSection: some View {
        ParentSection(title: "Destek") {
            ParentRowButton(systemImage: "message", tone: .lav, title: "Yardım ve iletişim",
                            subtitle: "Bize yaz, sık sorulanlar, sürüm") { app.router.parentRoute = .support }
            MPRowDivider(area: .parent)
            ParentRowButton(systemImage: "star", tone: .yellow, title: "Uygulamayı değerlendir") {
                requestReview()
            }
        }
    }

    // MARK: - Hesabı sil

    /// Giriş yapılmışken yalnız cihazı silmek eşitlemeyle geri gelirdi; gerçek
    /// silme hesabınki (FAZ 16).
    private var deleteSection: some View {
        MPGroupedList(area: .parent) {
            ParentRowButton(systemImage: "trash", title: account.account != nil
                                ? "Hesabı sil" : "Tüm verileri sil",
                            subtitle: "Geri alınamaz", isDestructive: true) {
                if account.account != nil { confirmDelete = true } else { confirmClear = true }
            }
        }
    }


}

// MARK: - Gizlilik ve veri
//
// Tasarımda tek satır olarak geçiyor. Eski Ayarlar ekranındaki "tüm verileri
// sil" ve yasal bağlantılar App Store uyumluluğu için gerekli olduğundan
// bu satırın altına taşındı.

struct PrivacyAndDataView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var settings = MPSettingsStore.shared
    @ObservedObject private var account = AccountService.shared
    @State private var confirmClear = false
    @State private var confirmDelete = false

    var body: some View {
        ParentWorldPage("Gizlilik ve veri", prop: .chest, sky: .cat, onBack: { dismiss() }) {
            MPCard(area: .parent, padding: MPSpacing.lg) {
                VStack(alignment: .leading, spacing: MPSpacing.xs) {
                    // Güven bloğu (Faz 8): yalnızca doğru olanlar.
                    Text("Sözümüz").mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                    Text("Reklam yok. Masallar cihazda yazılır. Çocuğun verisi satılmaz, çocuk fotoğrafı toplanmaz. Profiller ve masallar cihazında ve yalnızca senin erişebildiğin ebeveyn hesabında saklanır. Her şeyi bu sayfadan silebilirsin.")
                        .mpText(.footnote).fontWeight(.regular)
                        .foregroundStyle(MPColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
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

            // Anonim okuma bilgisi (FAZ 14). Kapatmak bekleyenleri de
            // siler. Çocuğun kendi okuma kaydı cihazda kalır.
            ParentSection(title: "Okuma bilgisi") {
                ParentToggleRow(systemImage: "eye.slash", tone: .gray, title: "Okuma bilgisini paylaş",
                                subtitle: "Hangi masalların bitirildiği; ad, yaş, hesap ve cihaz bilgisi olmadan. Kapatınca bekleyen bilgiler silinir.",
                                isOn: $settings.shareUsageData)
            }

            ParentSection(title: "Veriler") {
                // Signed in, a device-only erase would come back with the
                // next sync: the real erase is the account's (FAZ 16).
                if account.account != nil {
                    ParentRowButton(systemImage: "trash", tone: .pink, title: AccountCopy.deleteAccount,
                                    subtitle: AccountCopy.deleteAccountRow) { confirmDelete = true }
                } else {
                    ParentRowButton(systemImage: "trash", tone: .pink, title: "Tüm verileri sil",
                                    subtitle: "Masallar ve profiller cihazdan kaldırılır") { confirmClear = true }
                }
            }
        }
        .fullScreenCover(isPresented: $confirmDelete) {
            AccountDeletionSheet(onClose: { confirmDelete = false })
        }
        // The account is gone: this screen and the parent area close with it.
        .onChange(of: account.account == nil) { _, signedOut in
            if signedOut && confirmDelete { confirmDelete = false; dismiss() }
        }
        .confirmationDialog("Tüm verileri sil", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Sil", role: .destructive, action: clearAll)
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Masallar, profiller ve okuma ilerlemen cihazdan kaldırılır. Bu işlem geri alınamaz.")
        }
    }

    private func open(_ url: String) {
        guard let u = URL(string: url) else { return }
        UIApplication.shared.open(u)
    }

    private func clearAll() {
        // One list of what "everything" is, shared with signing out and
        // deleting the account (FAZ 16).
        LocalDataEraser.eraseFamilyData(keepingOnboarding: true)
        dismiss()
    }
}
