import SwiftUI

/// "Giriş ve hesap" (24 Aralık 2026): Büyükler için'in kapısı, oturum, gizlilik ve
/// silme. Silmenin tek yeri burası; Gizlilik ve veri buraya gönderir.
struct ParentAccountView: View {
    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var account = AccountService.shared
    @ObservedObject private var access = ParentAccess.shared
    let onBack: () -> Void

    @State private var changesCode = false
    @State private var confirmDelete = false
    @State private var confirmClear = false
    /// Haftalık özet (FAZ 18): sunucudaki ayar; açılışta okunur.
    @State private var weeklyEmail = false

    var body: some View {
        ParentWorldPage("Giriş ve hesap", prop: .sign, sky: .bear, onBack: onBack) {
            accessSection
            ParentSection(title: "Hesap") {
                AccountStatusRows(onSignOut: { app.router.sheet = .signOut })
                if showsWeeklyEmail {
                    MPRowDivider(area: .parent)
                    ParentToggleRow(systemImage: "envelope", tone: .sky, title: WeeklyEmailCopy.title,
                                    subtitle: WeeklyEmailCopy.subtitle(enabled: weeklyEmail, email: account.accountEmail,
                                                                       isFounder: account.isFounder),
                                    isOn: Binding(get: { weeklyEmail }, set: setWeeklyEmail))
                        .disabled(!account.isFounder || account.accountEmail == nil)
                }
                MPRowDivider(area: .parent)
                ParentRowButton(systemImage: "hand.raised", tone: .mint, title: "Gizlilik ve veri",
                                subtitle: "Ne tuttuğumuz, nasıl koruduğumuz") { app.router.parentRoute = .privacy }
            }
            // Giriş yapılmışken yalnız cihazı silmek eşitlemeyle geri gelirdi; gerçek
            // silme hesabınki (FAZ 16).
            MPGroupedList(area: .parent) {
                ParentRowButton(systemImage: "trash", title: account.account != nil ? AccountCopy.deleteAccount : "Tüm verileri sil",
                                subtitle: account.account != nil ? AccountCopy.deleteAccountRow
                                                                 : "Masallar ve profiller cihazdan kaldırılır",
                                isDestructive: true) {
                    if account.account != nil { confirmDelete = true } else { confirmClear = true }
                }
            }
            .roomRise()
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
            Button("Sil", role: .destructive) { LocalDataEraser.eraseFamilyData(keepingOnboarding: true) }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Masallar, profiller ve okuma ilerlemen cihazdan kaldırılır. Bu işlem geri alınamaz.")
        }
        .task {
            guard showsWeeklyEmail, account.isFounder, let familyID = account.familyID else { return }
            weeklyEmail = (try? await FirestoreWeeklyEmailRemote().isEnabled(familyID: familyID)) ?? false
        }
    }

    // MARK: - Giriş

    /// Tepenin kapısı: Face ID ve büyük şifresi (23 Aralık 2026).
    private var accessSection: some View {
        let kind = access.biometry.kind
        return ParentSection(title: "Büyükler için kapısı") {
            if kind != .none {
                ParentToggleRow(systemImage: kind.symbol, tone: .mint, title: "\(kind.name) ile aç",
                                subtitle: access.usesBiometry ? "Tanımazsa büyük şifren sorulur" : "Büyük şifrenle açılır",
                                isOn: Binding(get: { access.usesBiometry }, set: setBiometry))
                MPRowDivider(area: .parent)
            }
            ParentRowButton(systemImage: "lock", tone: .lav, title: "Büyük şifresini değiştir",
                            subtitle: "Kapının dört rakamı") { changesCode = true }
        }
    }

    /// Açmadan önce bir kez denenir; tanımayan telefonda açık kalmaz.
    private func setBiometry(_ on: Bool) {
        guard on else { return access.setUsesBiometry(false) }
        Task { @MainActor in
            if await access.biometry.authenticate() == .passed { access.setUsesBiometry(true) }
        }
    }

    // MARK: - Haftalık özet (bayrakta)

    private var showsWeeklyEmail: Bool { FamilyFeatureAccess.isEnabled(.weeklyEmail) && account.account != nil }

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
}

#Preview("Giriş ve hesap") {
    ParentAccountView(onBack: {})
        .environmentObject(MPAppState())
}
