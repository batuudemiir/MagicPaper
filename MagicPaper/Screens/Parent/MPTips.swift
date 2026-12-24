import SwiftUI
import TipKit

/// Ebeveyn alanının ipuçları (Faz 14, TipKit). En çok üç, yalnızca ebeveyn
/// alanında, haftada en fazla bir tane; çocuk alanında hiç ipucu yok.
/// Her biri yeni bir değeri bir kez anlatır, sonra bir daha görünmez.
enum MPTips {
    static func configure() {
        try? Tips.configure([.displayFrequency(.weekly)])
    }
}

/// Masal kitabı: yıllık sekmesi (Faz 12).
struct YearbookTip: Tip {
    var title: Text { Text("Yılın kitabı") }
    var message: Text? { Text("Yıllık sekmesi bu yılın bütün masallarını, gidilen yerleri ve dostları tek kitapta toplar.") }
    var image: Image? { Image(systemName: "calendar") }
}

/// Ayarlar: akıllı hatırlatma (Faz 14).
struct SmartReminderTip: Tip {
    var title: Text { Text("Sakin hatırlatma") }
    var message: Text? { Text("Masal okunan akşam hatırlatma gelmez. Gelen bildirim o akşamın masalını söyler.") }
    var image: Image? { Image(systemName: "bell") }
}

/// İpucu ebeveyn kartı gibi durur. Sistemin kendi görünümünde yazılar en büyük
/// yazı boyutunda tam büyümüyordu (24 Aralık 2026).
struct MPParentTipStyle: TipViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        MPCard(area: .parent) {
            HStack(alignment: .top, spacing: MPSpacing.md) {
                configuration.image?
                    .font(.mp(.section))
                    .foregroundStyle(MPColor.actionPrimary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                    configuration.title?.mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                    configuration.message?.mpText(.supporting).foregroundStyle(MPColor.textSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                Button { configuration.tip.invalidate(reason: .tipClosed) } label: {
                    MPIcon("xmark", size: MP.G.sm, weight: .semibold)
                        .foregroundStyle(MPColor.textSecondary)
                        .frame(width: MPSize.minTouchParent, height: MPSize.minTouchParent)
                        .contentShape(Rectangle())
                }
                .buttonStyle(MPPressStyle())
                .accessibilityLabel("İpucunu kapat")
            }
        }
    }
}
