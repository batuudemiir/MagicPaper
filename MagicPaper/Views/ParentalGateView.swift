import SwiftUI

/// 28 · Ebeveyn kapısı (`EbeveynKapisi`): çocuk alanındaki her kapı bu ekrandır.
///
/// - `.door`: tepenin kapısı (karar: 23 Aralık 2026, Batuhan). Face ID ya da büyük
///   şifresi. "Büyükler için" odası, paylaşma, silme, dışa aktarma, profil ekleme.
/// - `.quiz`: yalnızca çarpma sorusu. Hesap daha yokken, girişten önce; şifre kurmaz.
struct ParentalGateView: View {
    enum Kind { case quiz, door }

    var kind: Kind = .door
    /// Kapıdan sonra odaya mı girilecek, yoksa bekleyen iş mi başlayacak.
    var entersRoom = false
    /// Profil'deki kapı kartının yeri; kapı oradan büyür.
    var card: CGRect? = nil
    var onSuccess: () -> Void
    var onCancel: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ParentDoorGate(entersRoom: entersRoom, card: card, asksOnly: kind == .quiz, onSuccess: onSuccess) {
            if let onCancel { onCancel() } else { dismiss() }
        }
    }
}

#Preview("28 · Giriş sorusu") {
    ParentalGateView(kind: .quiz, onSuccess: {})
}
