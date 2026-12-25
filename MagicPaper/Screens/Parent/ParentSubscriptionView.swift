import SwiftUI

/// Açık aboneliğin ebeveyne söylenen hâli. Kaynağı mağazanın kaydı
/// (`RevenueCatManager.planDetail`); tarih bilinmiyorsa uydurulmaz.
struct MPPlanDetail: Equatable {
    enum Period: Equatable { case monthly, yearly }

    var period: Period?
    var date: Date?
    var renews: Bool
    var isTrial: Bool

    init(productID: String, date: Date?, renews: Bool, isTrial: Bool) {
        period = productID.contains("yearly") ? .yearly : productID.contains("monthly") ? .monthly : nil
        self.date = date
        self.renews = renews
        self.isTrial = isTrial
    }

    /// "Yıllık plan. Yenilenme: 3 Ocak 2027"
    var line: String {
        let plan: String? = switch period {
        case .monthly: "Aylık plan."
        case .yearly: "Yıllık plan."
        case nil: nil
        }
        return [plan, dateLine].compactMap { $0 }.joined(separator: " ")
    }

    private var dateLine: String {
        guard let date else { return "Abonelik açık" }
        let day = date.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "tr_TR")))
        if !renews { return "Son gün: \(day). Yenilenmeyecek." }
        return isTrial ? "Ücretsiz deneme bitişi: \(day)" : "Yenilenme: \(day)"
    }
}

/// "Abonelik" (24 Aralık 2026): hangi plan, ne zaman yenileniyor, nereden yönetilir,
/// satın alma nasıl geri yüklenir. Satış ekranı değil; planlar `PaywallView`'da.
struct ParentSubscriptionView: View {
    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var subscription = SubscriptionManager.shared
    @ObservedObject private var store = RevenueCatManager.shared
    @Environment(\.openURL) private var openURL
    let onBack: () -> Void

    @State private var isRestoring = false

    static let manageURL = URL(string: "https://apps.apple.com/account/subscriptions")!

    var body: some View {
        ParentWorldPage("Abonelik", prop: .chest, sky: .fox, onBack: onBack) {
            ParentSection(title: "Planın") {
                MPListRow(systemImage: "crown", tone: .yellow, title: planTitle, subtitle: planLine) { EmptyView() }
                    .accessibilityElement(children: .combine)
                MPRowDivider(area: .parent)
                if subscription.isPremium {
                    ParentRowButton(systemImage: "creditcard", tone: .lav, title: "Aboneliği yönet",
                                    subtitle: "Plan değiştirme ve iptal App Store'da") { openURL(Self.manageURL) }
                } else {
                    ParentRowButton(systemImage: "sparkles", tone: .lav, title: "Planlara bak",
                                    subtitle: "Premium'da neler açılıyor, fiyatı ne") { app.openPaywall() }
                }
                MPRowDivider(area: .parent)
                ParentRowButton(systemImage: "arrow.clockwise", tone: .sky,
                                title: isRestoring ? "Geri yükleniyor…" : "Satın alımları geri yükle",
                                subtitle: "Bu Apple hesabıyla daha önce aldığın aboneliği bulur", action: restore)
                    .disabled(isRestoring)
            }
        }
    }

    private var planTitle: String {
        subscription.isPremium ? subscription.subscriptionTier.displayName : "Ücretsiz plan"
    }

    private var planLine: String {
        if subscription.isPremium { return store.planDetail?.line ?? "Abonelik açık" }
        return subscription.hasUnseenLapse ? "Premium süren doldu" : "Temel masallar"
    }

    private func restore() {
        guard !isRestoring else { return }
        isRestoring = true
        store.restorePurchases { success, error in
            isRestoring = false
            if success {
                app.showToast("Satın alımlar geri yüklendi", symbol: "crown.fill", tone: .reward)
            } else if error != nil {
                app.showToast("Geri yüklenemedi. Bir daha deneyelim mi?", symbol: "xmark", tone: .danger)
            } else {
                app.showToast("Geri yüklenecek bir abonelik bulunamadı", symbol: "crown")
            }
        }
    }
}

#Preview("Abonelik") {
    ParentSubscriptionView(onBack: {})
        .environmentObject(MPAppState())
}
