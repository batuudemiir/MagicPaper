// MPButtons.swift
// Buttons used across all 45 screens. One primary button per screen.
// Screens: every CTA ("Devam et", "Masalı yaz", "Onaylıyorum"), ghost links ("Şimdi değil"),
// circle buttons (back, close), secondary buttons ("Planlar", "Kopyala").

import SwiftUI

/// Roller: `docs/MARKA.md`. `outline` yalnızca giriş sağlayıcısı içindir.
/// `onArt`: renkli ya da resimli zemin üstünde yazı düğmesi (`ghost`'un açık yazılısı,
/// `MP.C.textOnArt`; 23 Kasım 2026, masal sonu).
/// `onColor`: ilk açılışın renkli sayfalarında beyaz yüzlü, mürekkep yazılı birincil düğme
/// (12 Aralık 2026); mor zeminde mor düğme kaybolur.
enum MPButtonKind { case primary, secondary, outline, ghost, danger, onArt, onColor }
/// `hero`: çocuk ekranının tek birincil düğmesi, 64 pt (Faz 7).
enum MPButtonSize { case regular, small, auth, hero }

struct MPButton: View {
    let title: String
    var systemImage: String? = nil
    /// Kendi renkleriyle çizilen marka işareti (asset adı), örn. Google'ın "G"si.
    /// Varsa `systemImage` yerine gelir.
    var brandImage: String? = nil
    var kind: MPButtonKind = .primary
    var size: MPButtonSize = .regular
    var fullWidth: Bool = false
    var isLoading: Bool = false
    /// Tepe dünyasının kabarık düğmesi (23 Aralık 2026): yuvarlak köşeli, kalın alt
    /// kenarlı; açılınca rengi alttan dolar. Yalnızca ilk açılış ve masal yazma akışı.
    var chunky: Bool = false
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if chunky {
            button.buttonStyle(MPChunkyPressStyle(edge: chunkyEdge))
        } else {
            button.buttonStyle(MPPressStyle(pressFeel))
        }
    }

    private var shape: AnyShape {
        chunky ? AnyShape(RoundedRectangle(cornerRadius: MP.R.button, style: .continuous)) : AnyShape(Capsule())
    }

    private var button: some View {
        Button(action: action) {
            HStack(spacing: MPSpacing.sm) {
                if isLoading {
                    // Markanın kalemi: düğme beklerken küçük bir karalama yazar.
                    MPPenScribble(color: foreground, width: 32)
                } else {
                    if let brandImage {
                        Image(brandImage)
                            .resizable()
                            .scaledToFit()
                            .frame(width: MPSize.brandMark, height: MPSize.brandMark)
                            .accessibilityHidden(true)
                    } else if let systemImage {
                        MPIcon(systemImage, size: 16, weight: .bold).accessibilityHidden(true)
                    }
                    label
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, size == .small ? MPSpacing.lg : 28)
            .padding(.vertical, MPSpacing.xs)
            // En büyük yazı boyutunda düğme uzar, etiket kesilmez.
            .frame(minHeight: height)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            // Küçük düğme satır içinde durur (seri bölümü "Oku"): 220 pt'lik taban
            // onu sıkıştırıp etiketi harf harf alt alta kırıyordu.
            .frame(minWidth: (kind == .primary || kind == .onColor) && !fullWidth && size != .small ? 220 : nil)
            .background { if chunky { chunkyFill } else { background } }
            .overlay(border)
            .clipShape(shape)
            // Küçük düğme görünürde küçük, dokunma alanı yine tam.
            .padding(.vertical, size == .small ? (MP.S.tapMin - MPSize.buttonHeightSmall) / 2 : 0)
            .contentShape(Rectangle())
        }
        .disabled(isLoading)
        .accessibilityLabel(LocalizedStringKey(title))
    }

    private var pressFeel: MPPressStyle.Feel {
        guard isEnabled else { return .sink }
        switch kind {
        case .primary: return .onEdge(MPColor.brandNight)
        case .onColor: return .onEdge(MP.C.edgeOnColor)
        default: return .sink
        }
    }

    private var chunkyEdge: Color {
        guard isEnabled else { return MP.C.World.edgeOff }
        switch kind {
        case .primary, .danger: return MPColor.brandNight
        default: return MP.C.edgeOnColor
        }
    }

    /// Kapalıyken düz gri; açılınca renk alttan dolar (Hareketi Azalt'ta solarak).
    private var chunkyFill: some View {
        ZStack {
            MPColor.actionDisabled
            Group {
                switch kind {
                case .primary: MPColor.actionPrimary
                case .danger: MPColor.statusDanger
                default: MP.C.introPaper
                }
            }
            .scaleEffect(x: 1, y: isEnabled || reduceMotion ? 1 : 0, anchor: .bottom)
            .opacity(isEnabled || !reduceMotion ? 1 : 0)
        }
        .animation(MP.M.gated(MP.M.slow), value: isEnabled)
    }

    @ViewBuilder private var label: some View {
        if size == .small {
            Text(LocalizedStringKey(title)).mpText(.supporting).fontWeight(.bold)
        } else {
            Text(LocalizedStringKey(title)).mpText(.button)
        }
    }

    private var height: CGFloat {
        switch size {
        case .small: MPSize.buttonHeightSmall
        case .auth: MPSize.buttonHeightAuth
        case .hero: MPSize.minTouchHero
        case .regular:
            switch kind {
            case .primary, .onColor: MPSize.buttonHeight
            case .ghost, .onArt: MP.S.tapMin
            case .secondary, .outline, .danger: MPSize.buttonHeightSecondary
            }
        }
    }

    private var foreground: Color {
        guard isEnabled else { return MPColor.textSecondary }
        return switch kind {
        case .primary, .danger: MPColor.textOnAction
        // İkincil düğme lavanta zeminde mor yazı (karar: 22 Ekim 2026, A).
        case .secondary, .outline, .ghost: MPColor.actionPrimary
        case .onArt: MP.C.textOnArt
        case .onColor: MP.C.introInk
        }
    }

    /// Devre dışı düz gri ve kenarsız: saydamlık altındaki zemini bulandırıyordu.
    @ViewBuilder private var background: some View {
        switch kind {
        case .ghost, .onArt: Color.clear
        case _ where !isEnabled: MPColor.actionDisabled
        case .primary: MPColor.actionPrimary
        case .danger: MPColor.statusDanger
        case .outline: MPColor.backgroundSurface
        case .secondary: MPColor.actionSoft
        case .onColor: MP.C.introPaper
        }
    }

    @ViewBuilder private var border: some View {
        switch kind {
        case .outline: Capsule().strokeBorder(MPColor.borderOutline, lineWidth: 2)
        default: EmptyView()
        }
    }
}

/// Kabarık düğmenin basışı: yüz kendi kalın kenarına oturur, bırakınca jöle gibi kalkar.
private struct MPChunkyPressStyle: ButtonStyle {
    let edge: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let held = configuration.isPressed && !reduceMotion
        return configuration.label
            .offset(y: held ? MP.E.widthLG : 0)
            .opacity(configuration.isPressed && reduceMotion ? MP.M.pressDim : 1)
            .background {
                RoundedRectangle(cornerRadius: MP.R.button, style: .continuous)
                    .fill(edge)
                    .offset(y: MP.E.widthLG + 1)
            }
            .animation(configuration.isPressed ? MP.M.press : MP.M.Hill.jelly, value: configuration.isPressed)
    }
}

/// 42 pt round icon button: back (chevron.left), close (xmark), lock, settings, favourite.
struct MPCircleButton: View {
    let systemImage: String
    let accessibilityLabel: String
    var size: CGFloat = MPSize.circleButton
    /// Görünen daireden büyük dokunma alanı (okul öncesi: en az 2×2 cm).
    var touch: CGFloat? = nil
    /// Yuvarlak düğme lavanta zeminde mor ikon, çerçevesiz (karar: 22 Ekim
    /// 2026, A; önceden beyaz, gri çerçeve, siyah ikon).
    var bordered: Bool = false
    var tint: Color = MPColor.actionPrimary
    /// Gece yüzeylerinde (Uyku modu) koyu dolgu.
    var fill: Color = MPColor.actionSoft
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            MPIcon(systemImage, size: size * 0.45, weight: .semibold)
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .background(fill, in: Circle())
                .overlay(Circle().strokeBorder(bordered ? MPColor.borderKid : .clear, lineWidth: 1.5))
                .contentShape(Circle().inset(by: -6 - ((touch ?? size) - size) / 2))
                .frame(width: touch, height: touch)
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel(LocalizedStringKey(accessibilityLabel))
    }
}

#Preview("Buttons") {
    VStack(spacing: 16) {
        MPButton(title: "Devam et") {}
        MPButton(title: "Masalı yaz", systemImage: "wand.and.sparkles") {}
        MPButton(title: "Planlar", kind: .secondary, fullWidth: true) {}
        MPButton(title: "Düzenle", kind: .secondary, size: .small) {}
        MPButton(title: "Şimdi değil", kind: .ghost) {}
        MPButton(title: "Onaylıyorum") {}.disabled(true)
        MPCircleButton(systemImage: "chevron.left", accessibilityLabel: "Geri") {}
    }
    .padding()
    .background(MPColor.backgroundKid)
}
