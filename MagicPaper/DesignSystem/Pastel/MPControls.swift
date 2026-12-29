// MPControls.swift
// Chips, segmented control, switch style, text field, checkbox.
// Screens: Yarat 2 (ton chips), Okuma ayarları (segment), İçerik güvenliği (segment, chips, switch),
// Profil oluşturma (text field, yaş chips), Ebeveyn onayı (checkbox).

import SwiftUI

/// Selectable pill. Selected: purple fill, white text. Unselected: white, kid border.
struct MPChip: View {
    let title: String
    var systemImage: String? = nil
    var isSelected: Bool = false
    var style: Style = .solid
    /// Çocuk akışında `MPSize.chipHeightKid`.
    var height: CGFloat = MPSize.chipHeight
    let action: () -> Void

    /// `night`: mor gece yüzeyinde seçili çip sarı dolar, kenar çizilmez.
    enum Style { case solid, dashed, night }

    @Environment(\.pageInk) private var ink
    /// Gece kâğıdındaki çip: koyu kart, açık yazı; seçili olan açık dolar.
    private var onNightPaper: Bool { ink.isNight && style == .solid }

    private var selectedFill: Color { onNightPaper ? ink.action : style == .night ? MP.C.introYellow : MPColor.actionPrimary }
    private var selectedText: Color { onNightPaper ? MP.C.Meadow.ink : style == .night ? MPColor.textPrimary : MPColor.textOnAction }

    var body: some View {
        Button(action: action) {
            HStack(spacing: MPSpacing.xxs) {
                if let systemImage { MPIcon(systemImage, size: 14, weight: .bold).accessibilityHidden(true) }
                Text(LocalizedStringKey(title)).mpText(.supporting)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(isSelected ? selectedText : (style == .dashed ? ink.muted : style == .night ? MPColor.textPrimary : ink.title))
            .padding(.horizontal, MPSpacing.lg)
            .padding(.vertical, MPSpacing.xs)
            // En büyük yazı boyutunda çip uzar, metin kesilmez.
            .frame(minHeight: height)
            .background(isSelected ? selectedFill : (style == .dashed ? Color.clear : onNightPaper ? ink.card : MPColor.backgroundSurface),
                        in: RoundedRectangle(cornerRadius: height / 2, style: .continuous))
            .overlay {
                if style != .night, !onNightPaper {
                    RoundedRectangle(cornerRadius: height / 2, style: .continuous).strokeBorder(isSelected ? MPColor.actionPrimary : (style == .dashed ? MPColor.borderDashed : MPColor.borderKid),
                                           style: StrokeStyle(lineWidth: 1.5, dash: style == .dashed ? [5, 4] : []))
                }
            }
        }
        .buttonStyle(MPPressStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// Sarmalanan satır: mevcut `MPFlowLayout` (Screens/MPWrapRow.swift) kullanılır.

/// Pill segmented control. Kid area track = border kid tone, parent area track = #E7E9EE.
struct MPSegmented<Value: Hashable>: View {
    let options: [(Value, String)]
    @Binding var selection: Value
    var track: Color = MPColor.segmentTrack
    /// Gece yüzeyi (Uyku modu): seçili dolgu ve yazı renkleri değişir.
    var selectedFill: Color = MPColor.actionPrimary
    var selectedText: Color = MPColor.textOnAction
    var text: Color = MPColor.textPrimary
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // En büyük yazı boyutlarında seçenekler alt alta: kelime bölünmez.
        (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: MPSpacing.xxs))
                                      : AnyLayout(HStackLayout(spacing: MPSpacing.xxs))) {
            ForEach(options, id: \.0) { value, label in
                let on = value == selection
                Button { withAnimation(MPMotion.spring) { selection = value } } label: {
                    Text(LocalizedStringKey(label)).mpText(.supporting)
                        .foregroundStyle(on ? selectedText : text)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, MPSpacing.xs)
                        .padding(.vertical, MPSpacing.xxs)
                        .frame(maxWidth: .infinity, minHeight: MPSize.segmentHeight)
                        .background(on ? selectedFill : .clear,
                                    in: RoundedRectangle(cornerRadius: MPSize.segmentHeight / 2, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(MPSpacing.xxs)
        .background(track, in: RoundedRectangle(cornerRadius: (MPSize.segmentHeight + MPSpacing.sm) / 2, style: .continuous))
    }
}

/// Anahtarın çizimi. Kapalıyken koyu kenar ve koyu düğme: açık gri dolgu kâğıdın
/// üstünde 1,4:1 kalıyordu (24 Aralık 2026). Açıkken mor dolgu, beyaz düğme.
struct MPSwitchTrack: View {
    let isOn: Bool

    var body: some View {
        Capsule()
            .fill(isOn ? MPColor.actionPrimary : MPColor.backgroundSurface)
            .overlay { if !isOn { Capsule().strokeBorder(MPColor.textSecondary, lineWidth: 2) } }
            .frame(width: 52, height: 30)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(isOn ? MPColor.backgroundSurface : MPColor.textSecondary)
                    .frame(width: isOn ? 24 : 18, height: isOn ? 24 : 18)
                    .mpShadow(.control)
                    .padding(isOn ? MPSpacing.xxs : MPSpacing.xs)
            }
    }
}

/// Toggle tint = action purple; off = outlined track. Satırın tamamı çevirir.
struct MPSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { withAnimation(MPMotion.spring) { configuration.isOn.toggle() } } label: {
            HStack {
                configuration.label
                Spacer(minLength: 12)
                MPSwitchTrack(isOn: configuration.isOn)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(configuration.isOn ? "Açık" : "Kapalı")
    }
}

/// 52 pt rounded field. Kid: sunken lilac border; parent: #E2E5EA border.
struct MPTextField: View {
    let label: String?
    let placeholder: String
    @Binding var text: String
    var helper: String? = nil
    var isError: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let label { Text(LocalizedStringKey(label)).mpText(.cardTitle).foregroundStyle(MPColor.textPrimary) }
            TextField(LocalizedStringKey(placeholder), text: $text)
                .font(MPTextStyle.button.font).fontWeight(.bold)
                .padding(.horizontal, MPSpacing.lg)
                .padding(.vertical, MPSpacing.xs)
                // Büyük yazıda kutu da büyür.
                .frame(minHeight: MPSize.inputHeight)
                .background(MPColor.backgroundSurface, in: RoundedRectangle(cornerRadius: MPRadius.input))
                .overlay(RoundedRectangle(cornerRadius: MPRadius.input).strokeBorder(isError ? MPColor.statusDanger : MPColor.borderKid, lineWidth: 1.5))
            if let helper { Text(LocalizedStringKey(helper)).mpText(.footnote).foregroundStyle(isError ? MPColor.statusDanger : MPColor.textSecondary) }
        }
    }
}

/// Onay işaretinin kalem yolu: 26 pt'lik kutuya göre.
private struct CheckStroke: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + rect.width * 0.27, y: rect.minY + rect.height * 0.5))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.44, y: rect.minY + rect.height * 0.69))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.76, y: rect.minY + rect.height * 0.3))
        return path
    }
}

/// Square check (26 pt, radius 8). Used for consent and book story picker.
struct MPCheckbox: View {
    @Binding var isOn: Bool
    let label: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            isOn.toggle()
            if isOn { MPHaptics.selection() }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(isOn ? MPColor.actionPrimary : MPColor.backgroundSurface)
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(isOn ? MPColor.actionPrimary : MPColor.borderDashed, lineWidth: 2.5))
                    .overlay {
                        // İşareti dokunuştan sonra kalem çizer (23 Aralık 2026).
                        CheckStroke()
                            .trim(from: 0, to: isOn ? 1 : 0)
                            .stroke(MP.C.introPaper, style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
                            .opacity(isOn ? 1 : 0)
                            .animation(reduceMotion ? nil : MP.M.pen(0.32), value: isOn)
                    }
                    .frame(width: 26, height: 26)
                Text(LocalizedStringKey(label)).mpText(.footnote).foregroundStyle(MPColor.textPrimary).multilineTextAlignment(.leading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}
