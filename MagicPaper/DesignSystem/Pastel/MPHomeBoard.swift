import SwiftUI

// Ana sayfa yeni düzen (23 Kasım 2026, İrem; prototip `design-preview/app/home.js`,
// referans: alışkanlık uygulaması ekranı). Bilgi kartı ve mod
// karoları buradan; bu akşamın masalı 26 Aralık 2026'dan beri `HomeMeadow`.

// MARK: - Bilgi kartı

/// Başlıktaki üç karttan biri: ortalı simge karosu, ad, sayı ve birim.
struct HomeStatCard: View {
    let systemImage: String
    let tone: MPWorldTone
    let label: String
    let value: String
    let unit: String
    @Environment(\.pageInk) private var ink

    var body: some View {
        VStack(spacing: MPSpacing.xxs) {
            MPIconTile(systemImage: systemImage, tone: tone, size: MPSize.iconTile - MPSpacing.sm)
                .padding(.bottom, MPSpacing.xxs)
            Text(label).mpText(.footnote).fontWeight(.bold).foregroundStyle(ink.muted)
            Text(value).mpText(.section).foregroundStyle(ink.title).monospacedDigit()
            // Birim boşsa satır yok: "Yıldız / 2 / yıldız" tekrarı kalktı (9 Aralık incelemesi).
            if !unit.isEmpty { Text(unit).mpText(.footnote).foregroundStyle(ink.muted) }
        }
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .frame(maxWidth: .infinity)
        .padding(.vertical, MPSpacing.md)
        .padding(.horizontal, MPSpacing.xs)
        .mpKidSurface(ink.isNight ? ink.card : MPColor.backgroundSurface, edge: ink.isNight ? ink.cardEdge : MPWorldTone.lav.edge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(unit.isEmpty ? "\(label): \(value)" : "\(label): \(value) \(unit)")
    }
}

// MARK: - Mod satırı

/// "Yeni bir masal yaz" satırı: renkli simge karosu, mod adı, kısa sözü ve ok.
struct HomeModeRow: View {
    let mode: StoryMode
    var emphasized: Bool = false
    let action: () -> Void

    var body: some View {
        HomeListRow(systemImage: mode.symbol, tone: mode.tone, title: mode.title,
                    subtitle: emphasized ? "Bu akşam için önerilen" : mode.promise,
                    emphasized: emphasized,
                    accessibilityLabel: emphasized ? "\(mode.title), bu akşam için önerilen" : mode.title,
                    hint: "Masalda kimlerin olacağını seçmeye geçer", action: action)
    }
}

/// Ana sayfa ve menünün ortak satırı (23 Kasım 2026): renkli simge karosu, ad,
/// kısa açıklama ve çember içinde ok; zemin `surfaceSunken`.
struct HomeListRow: View {
    let systemImage: String
    let tone: MPWorldTone
    let title: String
    let subtitle: String
    var emphasized: Bool = false
    var accessibilityLabel: String? = nil
    var hint: String? = nil
    /// Menüde simge bir kez kendi hareketiyle kıpırdar.
    var iconMove: MPIconMove? = nil
    let action: () -> Void

    @Environment(\.pageInk) private var ink

    var body: some View {
        Button(action: action) {
            HStack(spacing: MPSpacing.md) {
                MPIconTile(systemImage: systemImage, tone: tone, size: MPSize.iconTile - MPSpacing.xxs)
                    .mpIconMove(iconMove)
                VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                    Text(LocalizedStringKey(title)).mpText(.cardTitle).foregroundStyle(ink.title)
                    Text(LocalizedStringKey(subtitle))
                        .mpText(.supporting).foregroundStyle(ink.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: MPSpacing.xs)
                MPIcon("chevron.right", size: MP.G.sm, weight: .semibold)
                    .foregroundStyle(ink.muted)
                    .frame(width: MPSize.circleButton - MPSpacing.sm, height: MPSize.circleButton - MPSpacing.sm)
                    .overlay(Circle().strokeBorder(ink.isNight ? ink.muted : MPColor.borderKid, lineWidth: 2))
                    .accessibilityHidden(true)
            }
            .padding(MPSpacing.md)
            .frame(minHeight: MPSize.choiceRowKid)
            .background(ink.isNight ? ink.card : MP.C.surfaceSunken, in: RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous))
            .overlay {
                if emphasized {
                    RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous)
                        .strokeBorder(MPColor.actionPrimary, lineWidth: 2)
                }
            }
        }
        .buttonStyle(MPPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(LocalizedStringKey(accessibilityLabel ?? title))
        .accessibilityHint(LocalizedStringKey(hint ?? ""))
    }
}

// MARK: - Mod karosu (27 Kasım 2026)

/// "Yeni bir masal yaz"ın resimli karosu: modun sahnesi (`ModeScene`: uyuyan ay,
/// büyüteç, balon) karonun üstünü doldurur, altında adı. Üçü yan yana; en büyük yazıda liste
/// satırına (`HomeModeRow`) döner. Okumayan çocuk modu resminden tanır.
struct HomeModeArtTile: View {
    let mode: StoryMode
    var emphasized: Bool = false
    var isNight: Bool = false
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.mpReaderZoom) private var zoom
    /// Dokununca resmin içi yakınlaşır ve öznesi kıpırdar; sayfa oradan büyür.
    @State private var entering = false

    static func zoomID(_ mode: StoryMode) -> String { "mode-\(mode)" }

    private func enter() {
        withAnimation(MP.M.gated(MP.M.slow)) { entering = true }
        _ = MPStampTap.run(still: reduceMotion || voiceOver, after: MP.M.modeOpen, stamp: {}, action: action)
        Task { @MainActor in
            // Sayfa açılınca arkada sessizce eski hâline döner.
            try? await Task.sleep(for: .seconds(1))
            withAnimation(MP.M.gated(MP.M.base)) { entering = false }
        }
    }

    var body: some View {
        Button(action: enter) {
            VStack(spacing: MPSpacing.sm) {
                ModeScene(mode: mode, stirred: entering)
                    .scaleEffect(entering && !reduceMotion ? 1.12 : 1)
                    .aspectRatio(Self.artRatio, contentMode: .fit)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: MPRadius.card, topTrailingRadius: MPRadius.card,
                                                      style: .continuous))
                Text(mode.title).mpText(.supporting).fontWeight(.bold).foregroundStyle(MPColor.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, MPSpacing.xs)
            }
            .padding(.bottom, MPSpacing.md)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .mpKidSurface(mode.tone.soft, edge: mode.tone.edge)
            .overlay {
                if emphasized {
                    RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous)
                        .strokeBorder(MPColor.actionPrimary, lineWidth: 2)
                }
            }
            .mpZoomSource(Self.zoomID(mode), in: zoom)
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel(emphasized ? "\(mode.title), bu akşam için önerilen" : mode.title)
        .accessibilityHint("Masalda kimlerin olacağını seçmeye geçer")
    }

    /// Resmin en/boy oranı.
    private static let artRatio: CGFloat = 1
}
