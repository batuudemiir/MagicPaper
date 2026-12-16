import SwiftUI

/// 31 · Ebeveyn · Güvenlik (`IcerikGuvenligi`).
///
/// 8 Aralık 2026 (Batuhan): "Korku ve gerilim" ve "Kaçınılacak konular"
/// kartları kalktı. Masallar zaten yaşa göre yazılıyor; her çocuk en korumacı
/// ayarla okur (`UserProfile.effectiveSafety` = `.mostProtective`). Sayfada
/// akşam ve koleksiyon ayarları kaldı.
///
/// 14 Kasım 2026: sekme değil, "Büyükler için" sayfasından itilen alt sayfa.
/// Günlük okuma süresi ve uyku saati o sayfaya taşındı (`ParentReadingRules`);
/// masal onayı kalktı, masallar yazılır yazılmaz kitaplığa girer.
///
/// Prototipteki "Serbest metin" yok: masallar serbest metin olmadan yazılıyor
/// (karar 7 Ekim 2026). "Ölüm ve kayıp" bir seçenek değil: hiçbir masalda yok.
struct ParentSafetyView: View {
    @EnvironmentObject private var app: MPAppState
    @EnvironmentObject private var settings: MPSettingsStore
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    /// "Büyükler için" sayfasından itilir (14 Kasım 2026); "Geri" oraya döner.
    var onBack: (() -> Void)? = nil

    init(onBack: (() -> Void)? = nil) { self.onBack = onBack }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: MPSpacing.section) {
                MPParentHeader(title: "Masal güvenliği", subtitle: "Masallar iki kez kontrol edilir", onBack: onBack)

                // Faz 11: akşam ritüeli. "Konuşalım" ipucu kartı kalktı (9 Aralık
                // incelemesi): aynı cümle anahtarın altında yazıyor, TipKit kartı
                // sayfanın dilinden ayrı duruyordu.
                ParentSection(title: "Akşam ve birlikte okuma") {
                    ParentToggleRow(systemImage: "checklist", tone: .lav, title: "Akşam sırası",
                                    subtitle: settings.bedtimeRoutine
                                        ? "Uyku saatinde diş, pijama, masal, ışık sırası görünür."
                                        : "Kapalı",
                                    isOn: $settings.bedtimeRoutine)
                    MPRowDivider(area: .parent)
                    ParentToggleRow(systemImage: "bubble.left.and.bubble.right", tone: .mint,
                                    title: "Konuşalım soruları",
                                    subtitle: settings.talkPrompts
                                        ? "Okurken birkaç sayfada size bir soru önerilir. Cevabı yok, kaydedilmez."
                                        : "Kapalı",
                                    isOn: $settings.talkPrompts)
                }

                // Faz 9: sakin koleksiyon. Yıldız parayla alınmaz, alınan süs kaybolmaz.
                ParentSection(title: "Yıldız ve koleksiyon") {
                    ParentToggleRow(systemImage: "sparkles", tone: .yellow, title: "Yıldızla süs alma",
                                    subtitle: settings.collectionEnabled
                                        ? "Çocuk okuyarak kazandığı yıldızlarla kitaplığını süsler. Parayla yıldız yok."
                                        : "Kapalı. Masal çıkartmaları yine albüme girer.",
                                    isOn: $settings.collectionEnabled)
                    MPRowDivider(area: .parent)
                    ParentToggleRow(systemImage: "tortoise", tone: .mint, title: "Kolay fiyatlar",
                                    subtitle: "Süsler yarı fiyat; küçük çocuklar için uzun biriktirme olmaz.",
                                    isOn: $settings.easyPrices)
                }

                HStack(alignment: .top, spacing: MPSpacing.sm) {
                    Image(systemName: "checkmark.shield")
                        .font(.mp(.footnote))
                        .foregroundStyle(MPColor.statusSuccess)
                        .accessibilityHidden(true)
                    Text("Masallar cihazda, çocuklar için yazılmış parçalardan kurulur. Her masal gösterilmeden önce bir kez daha kontrol edilir.")
                        .mpText(.footnote)
                        .foregroundStyle(MPColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, MPSpacing.xs)

                // 9 Aralık 2026 (Batuhan): Patikadaşlar'da çocuk masal dünyasında
                // tilkinin burnuna, baykuşun tüyüne dokunuyor. Metin değişmedi;
                // ebeveyne gerçek hayattaki kuralı hatırlatan not.
                HStack(alignment: .top, spacing: MPSpacing.sm) {
                    Image(systemName: "pawprint")
                        .font(.mp(.footnote))
                        .foregroundStyle(MPColor.textSecondary)
                        .accessibilityHidden(true)
                    Text("Masallarda orman hayvanları çocuğun arkadaşıdır ve ona dokunmasına izin verir. Okuduktan sonra gerçek yabani hayvanlara dokunmadığımızı birlikte konuşabilirsiniz.")
                        .mpText(.footnote)
                        .foregroundStyle(MPColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, MPSpacing.xs)
            }
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.top, MPSpacing.lg)
            .padding(.bottom, MPSpacing.xxxl)
        }
        .background(MPColor.backgroundParent.ignoresSafeArea())
    }
}

#Preview("31 · Güvenlik") {
    ParentSafetyView()
        .environmentObject(MPAppState())
        .environmentObject(MPSettingsStore.shared)
}
