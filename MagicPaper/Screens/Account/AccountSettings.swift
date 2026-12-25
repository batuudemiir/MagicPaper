import SwiftUI

/// Ayarlar · Hesap satırları (FAZ 16): who is signed in, the sync, sign out.
struct AccountStatusRows: View {
    @Environment(\.locale) private var interfaceLocale
    @ObservedObject private var account = AccountService.shared
    var onSignOut: () -> Void

    var body: some View {
        if let signedIn = account.account {
            Button { Task { await account.sync.syncNow() } } label: {
                MPListRow(systemImage: "person", tone: .lav,
                          title: AccountCopy.signedIn(with: signedIn.provider), subtitle: syncLine) {
                    if account.sync.status == .syncing {
                        MPPenScribble(width: 28)
                    }
                }
            }
            .buttonStyle(MPPressStyle(.highlight))
            .accessibilityElement(children: .combine)
            .accessibilityHint("Eşitlemek için dokun")
            MPRowDivider(area: .parent)
            ParentRowButton(systemImage: "rectangle.portrait.and.arrow.right", tone: .gray,
                            title: AccountCopy.signOut, action: onSignOut)
        } else {
            ParentRowButton(systemImage: "person", tone: .yellow, title: AccountCopy.notSignedIn,
                            subtitle: AccountCopy.deferFootnote, action: { account.deferredSignIn = false })
        }
    }

    private var syncLine: String {
        switch account.sync.status {
        case .idle: return AccountCopy.syncIdle
        case .syncing: return AccountCopy.syncing
        case .offline: return AccountCopy.syncOffline
        case .failed: return AccountCopy.syncFailed
        case .synced(let date):
            return MPAppLanguage.interfaceFormat("Son eşitleme %@", locale: interfaceLocale, date.formatted(.dateTime.hour().minute().locale(interfaceLocale)))
        }
    }
}

/// "Çıkış yap" onayı: ebeveyn alanında içerik boyunda sistem sheet'i.
struct AccountSignOutSheet: View {
    @ObservedObject private var account = AccountService.shared
    var onClose: () -> Void
    @State private var working = false
    @State private var message: String?
    @State private var contentHeight: CGFloat = 0

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: MPSpacing.lg) {
                Text(LocalizedStringKey(AccountCopy.signOut)).mpText(.section).foregroundStyle(MPColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(LocalizedStringKey(AccountCopy.signOutBody)).mpText(.body).foregroundStyle(MPColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let message {
                    Text(LocalizedStringKey(message)).mpText(.footnote).foregroundStyle(MPColor.statusDanger)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(spacing: MPSpacing.xs) {
                    MPButton(title: AccountCopy.signOut, kind: .danger, fullWidth: true, isLoading: working) {
                        working = true
                        message = nil
                        Task {
                            do {
                                try await account.signOut()
                                working = false
                                onClose()
                            } catch {
                                message = AccountCopy.message(for: error)
                                working = false
                            }
                        }
                    }
                    MPButton(title: "Vazgeç", kind: .ghost, action: onClose).disabled(working)
                }
            }
            .padding(MPSpacing.xl)
            .mpMeasureHeight($contentHeight)
        }
        .scrollBounceBehavior(.basedOnSize)
        .interactiveDismissDisabled(working)
        .mpSheet(.fitted(contentHeight), area: .parent)
    }
}

/// 39 · Hesabı sil (`HesapSil`), FAZ 16 §4, Apple 5.1.1(v): neyin silineceği,
/// önce PDF indirme yolu, "SİL" yazarak onay ve silmenin ilerleyişi.
/// Tasarımdaki ses kaydı ve paylaşım bağlantısı satırları yalnızca o
/// özellikler açıkken görünür (FAZ 18).
struct AccountDeletionSheet: View {
    @Environment(\.locale) private var interfaceLocale
    @ObservedObject private var account = AccountService.shared
    @ObservedObject private var profiles = ProfileManager.shared
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    var onClose: () -> Void
    @State private var step: AccountService.DeletionStep?
    @State private var message: String?
    @State private var typed = ""
    @State private var exportFile: MPExportFile?
    @State private var isExporting = false

    private var confirmWord: String { MPAppLanguage.interfaceText("SİL", locale: interfaceLocale) }
    private var confirmed: Bool {
        typed.trimmingCharacters(in: .whitespaces).uppercased(with: interfaceLocale) == confirmWord
    }

    private var lines: [String] {
        guard account.deletionIncludesFamily else {
            return ["Hesabın ve aile üyeliğin", "Aileye eklediğin kendi ses kayıtların"]
        }
        let profilesCount = profiles.profiles.count
        let storiesCount = storyManager.stories.count
        var out = [
            profilesCount == 1 ? MPAppLanguage.interfaceText("1 çocuk profili ve kahramanı", locale: interfaceLocale)
                : MPAppLanguage.interfaceFormat("%@ çocuk profili ve kahramanları", locale: interfaceLocale, String(profilesCount)),
            storiesCount == 1 ? MPAppLanguage.interfaceText("1 masal, seriler ve okuma ilerlemesi", locale: interfaceLocale)
                : MPAppLanguage.interfaceFormat("%@ masal, seriler ve okuma ilerlemesi", locale: interfaceLocale, String(storiesCount))
        ]
        if FamilyFeatureAccess.isEnabled(.voiceRecording) { out.append("Kendi sesinle yaptığın kayıtlar") }
        if FamilyFeatureAccess.isEnabled(.shareLink) { out.append("Paylaşım bağlantıları") }
        return out
    }

    var body: some View {
        VStack(spacing: 0) {
            MPParentHeader(title: AccountCopy.deleteAccount, onBack: step == nil ? onClose : nil)
                .padding(.horizontal, MPSpacing.screenH)
                .padding(.top, MPSpacing.lg)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: MPSpacing.xl) {
                    MPIcon("trash", size: 30, weight: .semibold)
                        .foregroundStyle(MPColor.statusDanger)
                        .frame(width: 64, height: 64)
                        .background(MPColor.statusDangerSoft, in: RoundedRectangle(cornerRadius: MPRadius.tile, style: .continuous))
                        .accessibilityHidden(true)
                    Text(LocalizedStringKey(account.deletionIncludesFamily ? "Hesap ve aile verileri silinecek" : "Hesabın silinecek")).mpText(.page).foregroundStyle(MPColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)

                    MPCard(area: .parent, padding: MPSpacing.lg) {
                        VStack(alignment: .leading, spacing: MPSpacing.md) {
                            ForEach(lines, id: \.self) { line in
                                HStack(spacing: MPSpacing.md) {
                                    MPIcon("xmark", size: 14, weight: .bold)
                                        .foregroundStyle(MPColor.statusDanger)
                                        .accessibilityHidden(true)
                                    Text(LocalizedStringKey(line)).mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                                }
                            }
                        }
                    }

                    Text("Aboneliğin App Store üzerinden ayrıca iptal edilmeli. Silmeden önce masalları PDF olarak indirebilirsin.")
                        .mpText(.footnote).fontWeight(.regular)
                        .foregroundStyle(MPColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if !storyManager.stories.isEmpty {
                        Button(LocalizedStringKey(isExporting ? "PDF hazırlanıyor" : "Önce masalları indir"), action: exportBook)
                            .mpText(.cardTitle)
                            .foregroundStyle(MPColor.actionPrimary)
                            .disabled(isExporting || step != nil)
                            .frame(minHeight: MPSize.minTouchParent)
                    }

                    MPTextField(label: MPAppLanguage.interfaceFormat("Onaylamak için %@ yaz", locale: interfaceLocale, confirmWord), placeholder: confirmWord,
                                text: $typed, isError: confirmed)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .disabled(step != nil)

                    Text(LocalizedStringKey(account.deletionIncludesFamily
                        ? AccountCopy.deleteAccountBody
                        : "Ailenin profilleri ve masalları ailede kalır. Bu cihazdaki aile verileri kaldırılır. Devam etmek için yeniden giriş yapman gerekir."))
                        .mpText(.footnote).fontWeight(.regular)
                        .foregroundStyle(MPColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let step {
                        HStack(spacing: MPSpacing.sm) {
                            MPPenScribble(width: 28)
                            Text(LocalizedStringKey(AccountCopy.deletionStep(step))).mpText(.supporting).foregroundStyle(MPColor.textPrimary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if let message {
                        Text(LocalizedStringKey(message)).mpText(.footnote).foregroundStyle(MPColor.statusDanger)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, MPSpacing.xl)
                .padding(.vertical, MPSpacing.lg)
            }

            VStack(spacing: MPSpacing.xs) {
                MPButton(title: AccountCopy.deleteConfirm, kind: .danger, fullWidth: true, isLoading: step != nil) {
                    guard confirmed, step == nil else { return }
                    message = nil
                    step = .reauthenticating
                    Task {
                        do {
                            try await account.deleteAccount { step = $0 }
                        } catch {
                            step = nil
                            switch error as? AccountError {
                            case .cancelled:
                                message = "Yeniden giriş iptal edildi."
                            case .reauthenticationFailed:
                                message = "Yeniden giriş doğrulanamadı. Tekrar deneyebilirsin."
                            case .offline:
                                message = AccountCopy.offlineMessage
                            default:
                                message = AccountCopy.deleteFailed
                            }
                        }
                    }
                }
                .disabled(!confirmed || step != nil || isExporting)
                MPButton(title: "Vazgeç", kind: .ghost, action: onClose).disabled(step != nil)
            }
            .padding(.horizontal, MPSpacing.xl)
            .padding(.vertical, MPSpacing.md)
        }
        .background(MPColor.backgroundParent.ignoresSafeArea())
        .interactiveDismissDisabled(step != nil)
        .sheet(item: $exportFile) { file in ShareSheet(items: [file.url]) }
    }

    private func exportBook() {
        guard !isExporting else { return }
        isExporting = true
        let snapshot = storyManager.stories
        Task.detached(priority: .userInitiated) {
            let url = await MPStoryPDF.makePDF(stories: snapshot, fileName: "magicpaper-masallar.pdf")
            await MainActor.run {
                isExporting = false
                if let url { exportFile = MPExportFile(url: url) }
            }
        }
    }
}
