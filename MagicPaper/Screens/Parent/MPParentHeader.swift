import SwiftUI

/// Ebeveyn alanındaki her sayfanın tek üst satırı (Design law, Üst başlıklar).
///
/// - Kök sayfa ("Büyükler için"): `MPParentHeader(title:subtitle:)`. Büyük başlık, altında
///   hep aynı yerde iki düğme: "Ayarlar" ve "Çocuk modu" (24 Aralık 2026; Ayarlar önceden
///   sayfanın bazen başında, bazen sonunda bir satırdı). Çocuk moduna dönüş kapısızdır.
/// - Alt sayfa (Masal kitabı, Aile, Kendi sesin…): `MPParentHeader(title:subtitle:onBack:)`.
///   Solda "Geri", yanında küçük başlık. `onBack` nil ise geri düğmesi gizlenir
///   (ör. hesap silinirken), "Çocuk modu" alt sayfada hiç görünmez.
///
/// Yatay ve üst boşluğu sayfa verir (`MPSpacing.screenH`, `MPSpacing.lg`);
/// başlık kendi kenar boşluğunu eklemez.
struct MPParentHeader: View {
    @EnvironmentObject private var app: MPAppState

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Göğün üstündeki yazı rengi (`ParentWorldPage`); sakin sayfada yok.
    @Environment(\.parentHeaderInk) private var ink
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    let title: String
    var subtitle: String? = nil
    private let isRoot: Bool
    private let onBack: (() -> Void)?

    /// Kök sayfa: büyük başlık, "Ayarlar" ve "Çocuk modu".
    init(title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.isRoot = true
        self.onBack = nil
    }

    /// Alt sayfa: "Geri" + başlık.
    init(title: String, subtitle: String? = nil, onBack: (() -> Void)?) {
        self.title = title
        self.subtitle = subtitle
        self.isRoot = false
        self.onBack = onBack
    }

    var body: some View {
        Group {
            if !isRoot {
                // Büyük yazıda başlık satırlara bölünür; "Geri" ortada asılı kalmasın.
                HStack(alignment: dynamicTypeSize.isAccessibilitySize ? .top : .center, spacing: MPSpacing.md) {
                    if let onBack {
                        MPCircleButton(systemImage: "chevron.left", accessibilityLabel: "Geri", action: onBack)
                    }
                    titleBlock
                }
            } else {
                VStack(alignment: .leading, spacing: MPSpacing.md) {
                    titleBlock
                    // En büyük yazıda düğmeler alt alta: "Çocuk modu" yanına sığmaz.
                    (dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: MPSpacing.sm))
                                                         : AnyLayout(HStackLayout(spacing: MPSpacing.sm))) {
                        capsule("Ayarlar", icon: "gearshape") { app.router.parentRoute = .settings }
                            .accessibilityHint("Süre, uyku saati, sesler, abonelik ve hesap")
                        capsule("Çocuk modu", icon: "rectangle.portrait.and.arrow.right") {
                            app.router.leaveRoom(still: reduceMotion || voiceOver)
                        }
                        .accessibilityHint("Çocuğun kaldığı sayfaya döner")
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: MPSpacing.xxs) {
            Text(LocalizedStringKey(title))
                .mpText(isRoot ? .page : .section)
                .foregroundStyle(ink ?? MPColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(LocalizedStringKey(subtitle))
                    .mpText(.footnote)
                    .foregroundStyle(ink ?? MPColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func capsule(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label {
                Text(LocalizedStringKey(title))
            } icon: {
                MPIcon(icon, size: MP.G.sm, weight: .semibold)
            }
            .mpText(.footnote)
            .fontWeight(.heavy)
            .foregroundStyle(MPColor.textPrimary)
            .padding(.horizontal, MPSpacing.lg)
            .frame(minHeight: MPSize.minTouchParent)
            .background(MPColor.backgroundSurface, in: Capsule())
            .overlay(Capsule().strokeBorder(MPColor.borderParentControl, lineWidth: 1.5))
        }
        .buttonStyle(MPPressStyle())
    }
}

/// Ebeveyn alanındaki bir bölüm: başlık + gruplanmış kart.
struct ParentSection<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            MPSectionHeader(title: title, subtitle: subtitle, area: .parent)
            MPGroupedList(area: .parent) { content }
        }
        .roomRise()
    }
}

/// Ebeveyn alanında dokunulabilir satır: `MPListRow` + chevron, 44 pt.
struct ParentRowButton: View {
    let systemImage: String
    var tone: MPWorldTone = .lav
    let title: String
    var subtitle: String? = nil
    var isDestructive: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            MPListRow(systemImage: systemImage, tone: tone, title: title,
                      subtitle: subtitle, isDestructive: isDestructive)
                .frame(minHeight: MPSize.minTouchParent)
        }
        .buttonStyle(MPPressStyle(.highlight))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// Ebeveyn alanında anahtarlı satır.
struct ParentToggleRow: View {
    let systemImage: String
    var tone: MPWorldTone = .lav
    let title: String
    var subtitle: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        MPSwitchRow(systemImage: systemImage, tone: tone, title: title, subtitle: subtitle, isOn: $isOn)
    }
}
