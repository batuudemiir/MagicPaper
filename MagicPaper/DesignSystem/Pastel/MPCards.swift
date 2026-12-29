// MPCards.swift
// Surfaces and lists: card, grouped list rows (Ayarlar, Masal aksiyonları, Benim köşem),
// section header, icon tile, stat tile, badge card, pill badge.

import SwiftUI

enum MPArea { case kid, parent }

/// Kid card: white, radius 24, soft shadow. Parent card (`area: .parent`): white, radius 20, 1 pt #E7E9EE border, no shadow.
struct MPCard<Content: View>: View {
    var area: MPArea = .kid
    var padding: CGFloat = 16
    var background: Color = MPColor.backgroundSurface
    @ViewBuilder let content: Content
    /// Ebeveyn odasının tepe sayfasında kart kalın alt kenarlıdır (23 Aralık 2026).
    @Environment(\.isParentRoom) private var isRoom

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background, in: RoundedRectangle(cornerRadius: area == .kid ? MPRadius.card : 20))
            .overlay {
                if area == .parent { RoundedRectangle(cornerRadius: 20).strokeBorder(MPColor.borderParent, lineWidth: 1) }
            }
            .background {
                if area == .parent && isRoom {
                    RoundedRectangle(cornerRadius: 20).fill(MP.C.Room.edge).offset(y: MP.E.width)
                }
            }
            .modifier(KidShadow(on: area == .kid))
    }
}

private struct KidShadow: ViewModifier {
    let on: Bool
    func body(content: Content) -> some View { if on { content.mpShadow(.card) } else { content } }
}

/// 40–52 pt rounded square with a tinted SF Symbol. `filled` uses the pastel instead of white.
struct MPIconTile: View {
    let systemImage: String
    var tone: MPWorldTone = .lav
    var size: CGFloat = 40
    var filled: Bool = true
    var body: some View {
        MPIcon(systemImage, size: size * 0.5, weight: .semibold)
            .foregroundStyle(tone.deep)
            .frame(width: size, height: size)
            .background(filled ? tone.soft : MPColor.backgroundSurface, in: RoundedRectangle(cornerRadius: size * 0.35))
    }
}

/// List row: icon tile, title, optional subtitle, trailing accessory (chevron, switch, lock, text).
struct MPListRow<Trailing: View>: View {
    let systemImage: String
    var tone: MPWorldTone = .lav
    let title: String
    var subtitle: String? = nil
    var isDestructive: Bool = false
    @ViewBuilder var trailing: Trailing
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: MPSpacing.md) {
            // Süs: en büyük yazı boyutlarında metne yer açmak için gizlenir.
            if !typeSize.isAccessibilitySize {
                MPIcon(systemImage, size: 18, weight: .semibold)
                    .foregroundStyle(isDestructive ? MPColor.statusDanger : tone.deep)
                    .frame(width: 40, height: 40)
                    .background(isDestructive ? MPColor.statusDangerSoft : tone.soft, in: RoundedRectangle(cornerRadius: MPRadius.md))
                    .roomIconMove(systemImage)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(LocalizedStringKey(title)).mpText(.cardTitle).foregroundStyle(isDestructive ? MPColor.statusDanger : MPColor.textPrimary)
                if let subtitle { Text(LocalizedStringKey(subtitle)).mpText(.footnote).foregroundStyle(MPColor.textSecondary) }
            }
            Spacer(minLength: MPSpacing.sm)
            trailing
        }
        .padding(.horizontal, MPSpacing.md)
        .padding(.vertical, MPSpacing.md)
        .contentShape(Rectangle())
    }
}

extension MPListRow where Trailing == MPChevron {
    init(systemImage: String, tone: MPWorldTone = .lav, title: String, subtitle: String? = nil, isDestructive: Bool = false) {
        self.init(systemImage: systemImage, tone: tone, title: title, subtitle: subtitle, isDestructive: isDestructive) { MPChevron() }
    }
}

struct MPChevron: View {
    var body: some View { MPIcon("chevron.right", size: 15, weight: .semibold).foregroundStyle(MPColor.textChevron) }
}

/// Dokunulabilir liste satırı: `MPListRow` + basma davranışı, en az `MP.S.tapMin`.
/// VoiceOver satırı tek düğme olarak okur (başlık, alt satır). Sağ uç
/// verilmezse boş kalır; ilerleyen bir sayfa açıyorsa `MPChevron()` ver.
struct MPRowButton<Trailing: View>: View {
    let systemImage: String
    var tone: MPWorldTone = .lav
    let title: String
    var subtitle: String? = nil
    var isDestructive: Bool = false
    let action: () -> Void
    @ViewBuilder var trailing: Trailing

    var body: some View {
        Button(action: action) {
            MPListRow(systemImage: systemImage, tone: tone, title: title,
                      subtitle: subtitle, isDestructive: isDestructive) { trailing }
                .frame(minHeight: MP.S.tapMin)
        }
        .buttonStyle(MPPressStyle(.highlight))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// Anahtarlı liste satırı: dokunma alanı satırın tamamı. VoiceOver'da tek bir anahtar.
struct MPSwitchRow: View {
    let systemImage: String
    var tone: MPWorldTone = .lav
    let title: String
    var subtitle: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        Button { withAnimation(MPMotion.spring) { isOn.toggle() } } label: {
            MPListRow(systemImage: systemImage, tone: tone, title: title, subtitle: subtitle) {
                MPSwitchTrack(isOn: isOn)
            }
            .frame(minHeight: MPSize.minTouchParent)
        }
        .buttonStyle(MPPressStyle(.highlight))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(isOn ? "Açık" : "Kapalı")
    }
}

extension MPRowButton where Trailing == EmptyView {
    init(systemImage: String, tone: MPWorldTone = .lav, title: String, subtitle: String? = nil,
         isDestructive: Bool = false, action: @escaping () -> Void) {
        self.init(systemImage: systemImage, tone: tone, title: title, subtitle: subtitle,
                  isDestructive: isDestructive, action: action) { EmptyView() }
    }
}

/// Grouped rows inside one card (Ayarlar, Masal aksiyonları). Put `MPRowDivider(area:)` between rows.
/// (Kept iOS 17 compatible; on iOS 18 this can insert dividers automatically with `Group(subviews:)`.)
struct MPGroupedList<Content: View>: View {
    var area: MPArea = .kid
    @ViewBuilder let content: Content
    var body: some View {
        MPCard(area: area, padding: 4) { VStack(spacing: 0) { content } }
    }
}

struct MPRowDivider: View {
    var area: MPArea = .kid
    var body: some View {
        Rectangle().fill(area == .kid ? MPColor.borderKidDivider : MPColor.borderParentDivider).frame(height: 1).padding(.horizontal, MPSpacing.md)
    }
}

/// Bütün bölüm başlıklarının tek satırı (Design law, Bölüm başlığı; 22 Ekim 2026).
///
/// Çocuk alanında `title3`, ebeveyn alanında `headline`; aynı alandaki her
/// bölüm aynı sesle konuşur. İsteğe bağlı: altında kısa bir cümle, sağda
/// sayaç ("3 / 8") ya da "Tümü ›" bağlantısı, solda küçük bir simge, sağda
/// kendi denetimi (Kitaplık'taki sıralama). Başlık `isHeader` taşır;
/// VoiceOver bölümler arasında atlayabilir.
struct MPSectionHeader<Leading: View, Trailing: View>: View {
    let title: String
    var subtitle: String? = nil
    var area: MPArea = .kid
    /// Başlığın sağında küçük sayaç; bağlantıyla birlikte kullanılmaz.
    var note: String? = nil
    var noteSpoken: String? = nil
    var link: (title: String, action: () -> Void)? = nil
    /// Başlık yazısının yerine çizilen tek renkli logo (şablon görsel, başlığın
    /// rengiyle boyanır; gece kâğıdında açılır). VoiceOver `title`'ı okur.
    var titleArt: Image? = nil
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing
    /// Gece kâğıdında yazı açılır (`pageInk`).
    @Environment(\.pageInk) private var ink

    var body: some View {
        VStack(alignment: .leading, spacing: MPSpacing.xxs) {
            HStack(alignment: .firstTextBaseline, spacing: MPSpacing.sm) {
                leading
                if let titleArt {
                    MPSectionTitleArt(image: titleArt, label: title)
                } else {
                    Text(LocalizedStringKey(title))
                        .mpText(area == .kid ? .section : .section)
                        .foregroundStyle(ink.title)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: MPSpacing.sm)
                if let note {
                    Text(note).mpText(.supporting).monospacedDigit().foregroundStyle(ink.muted)
                        .accessibilityLabel(noteSpoken ?? note)
                }
                if let link {
                    Button(action: link.action) {
                        HStack(spacing: MPSpacing.xxs) {
                            Text(LocalizedStringKey(link.title)).mpText(.supporting)
                            MPIcon("chevron.right", size: MP.G.xs, weight: .bold)
                        }
                        .foregroundStyle(ink.action)
                        // Dokunma alanı büyük, başlık satırını uzatmaz.
                        .contentShape(Rectangle().inset(by: -MPSpacing.md))
                    }
                    .buttonStyle(MPPressStyle())
                }
                trailing
            }
            if let subtitle {
                Text(LocalizedStringKey(subtitle)).mpText(.footnote).foregroundStyle(ink.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// `MPSectionHeader.titleArt`: logo, bölüm başlığıyla birlikte Dynamic Type'la büyür.
private struct MPSectionTitleArt: View {
    let image: Image
    let label: String
    @ScaledMetric(relativeTo: .title2) private var height = MPSize.titleArt
    @Environment(\.pageInk) private var ink

    var body: some View {
        image
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(height: min(height, MPSize.titleArtMax))
            .foregroundStyle(ink.title)
            // "Tümü ›" logonun üst satırının ("MagicPaper") tabanına hizalanır.
            .alignmentGuide(.firstTextBaseline) { $0.height * 0.47 }
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isHeader)
    }
}

extension MPSectionHeader where Leading == EmptyView, Trailing == EmptyView {
    init(title: String, subtitle: String? = nil, area: MPArea = .kid, note: String? = nil,
         noteSpoken: String? = nil, link: (title: String, action: () -> Void)? = nil) {
        self.init(title: title, subtitle: subtitle, area: area, note: note, noteSpoken: noteSpoken,
                  link: link, leading: { EmptyView() }, trailing: { EmptyView() })
    }
}

extension MPSectionHeader where Leading == EmptyView {
    init(title: String, subtitle: String? = nil, area: MPArea = .kid,
         @ViewBuilder trailing: () -> Trailing) {
        self.init(title: title, subtitle: subtitle, area: area, leading: { EmptyView() }, trailing: trailing)
    }
}

extension MPSectionHeader where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil, area: MPArea = .kid, note: String? = nil,
         noteSpoken: String? = nil, link: (title: String, action: () -> Void)? = nil,
         @ViewBuilder leading: () -> Leading) {
        self.init(title: title, subtitle: subtitle, area: area, note: note, noteSpoken: noteSpoken,
                  link: link, leading: leading, trailing: { EmptyView() })
    }
}
/// Number tile: Benim köşem (yıldız, seri, masal) and Özet (okuma süresi, okunan masal).
struct MPStatTile: View {
    let systemImage: String
    var tone: MPWorldTone = .green
    let value: String
    var unit: String? = nil
    let label: String
    var area: MPArea = .kid
    var body: some View {
        MPCard(area: area, padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                MPIconTile(systemImage: systemImage, tone: tone, size: 34).accessibilityHidden(true)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    // Sayı da Dynamic Type ile büyür; etiket kesilmez, alt satıra iner.
                    Text(value).mpText(.page).foregroundStyle(MPColor.textPrimary).monospacedDigit()
                    if let unit { Text(unit).mpText(.footnote).foregroundStyle(MPColor.textSecondary) }
                }
                Text(label).mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Achievement badge (Benim köşem / Rozetlerim). Locked = grey with lock.
struct MPBadgeCard: View {
    let systemImage: String
    let title: String
    var tone: MPWorldTone = .lav
    var isUnlocked: Bool = true
    var body: some View {
        VStack(spacing: 8) {
            MPIcon(systemImage, size: 22, weight: .semibold)
                .foregroundStyle(isUnlocked ? tone.deep : MPColor.lockedIcon)
                .frame(width: 50, height: 50)
                .background(isUnlocked ? MPColor.backgroundSurface : MPColor.lockedCircle, in: Circle())
            // İki satırlık yer ayrılır: rozetler satırda eşit yükseklikte.
            Text(title).mpText(.footnote).multilineTextAlignment(.center)
                .lineLimit(2, reservesSpace: true)
                .foregroundStyle(isUnlocked ? MPColor.textPrimary : MPColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, MPSpacing.md)
        .padding(.horizontal, MPSpacing.xs)
        // Ana sayfanın kart dili (16 Ekim): büyük yüzey `card`, sert alt kenar.
        .mpKidSurface(isUnlocked ? tone.soft : MPColor.lockedFill,
                      edge: isUnlocked ? tone.edge : MPColor.lockedCircle)
        .overlay(alignment: .topTrailing) {
            if !isUnlocked { MPIcon("lock.fill", size: 12).foregroundStyle(MPColor.textSecondary).padding(MPSpacing.sm) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(isUnlocked ? "Kazanıldı" : "Kilitli")
    }
}

/// Banner for warnings inside the parent area ("2 masal onay bekliyor", "Korku seviyesi ayarının üstünde").
struct MPNotice: View {
    enum Kind { case info, success, warning, danger }
    let kind: Kind
    let text: String
    var systemImage: String? = nil
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if let systemImage { MPIcon(systemImage, size: 15, weight: .bold) }
            Text(text).mpText(.footnote)
        }
        .foregroundStyle(fg)
        .padding(.horizontal, MPSpacing.md).padding(.vertical, MPSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(bg, in: RoundedRectangle(cornerRadius: MPRadius.md))
    }
    private var fg: Color { switch kind { case .info: MPColor.textPrimary; case .success: MPColor.statusSuccess; case .warning: MPColor.textPrimary; case .danger: MPColor.statusDanger } }
    private var bg: Color { switch kind { case .info: MPColor.actionSoft; case .success: MPColor.statusSuccessSoft; case .warning: MPColor.statusWarningSoft; case .danger: MPColor.statusDangerSoft } }
}
