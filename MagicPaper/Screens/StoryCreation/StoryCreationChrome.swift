import SwiftUI

/// Masal yazma adımlarının ortak parçaları (22 Ekim 2026).
///
/// Adımlar iOS ayar ve kurulum ekranları gibi dizilir: solda büyük başlık,
/// altında tek cümle; seçenekler ızgara kart yerine tam genişlikte satır,
/// sağda yuvarlak seçim işareti. Seçilen satırın ikinci sorusu (konu) aynı
/// kartın içinde açılır. Altta tek birincil düğme.

/// Adımın başlığı: sola yaslı, altında tek cümle.
struct CreationTitle: View {
    let title: String
    var subtitle: String? = nil
    var note: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: MPSpacing.xs) {
            Text(LocalizedStringKey(title))
                .mpText(.page).foregroundStyle(MPColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(LocalizedStringKey(subtitle)).mpText(.body).foregroundStyle(MPColor.textSecondary)
            }
            if let note {
                Text(LocalizedStringKey(note)).mpText(.footnote).foregroundStyle(MPColor.actionPrimary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Seçenek satırı: solda görsel, ad ve tek satırlık söz, sağda seçim işareti.
/// Beyaz yüzey, ince kenar. Lavanta (`cardSoft`) seçimin rengidir: seçiliyken zemin
/// lavanta, kenar marka renginde ve işaret dolu (seçim yalnızca renkle belli
/// değil). `detail` yalnızca seçiliyken, aynı kartın içinde görünür.
struct CreationChoiceRow<Leading: View, Detail: View>: View {
    let title: String
    var subtitle: String? = nil
    let isSelected: Bool
    var accessibilityLabel: String? = nil
    /// Dokunuşu adımı geçen satır (mod seçimi): önce basılır, eylem vuruşta gelir.
    var advances = false
    let action: () -> Void
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var detail: () -> Detail

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var stamps = 0
    @State private var pending: Task<Void, Never>?

    private func press() {
        guard advances else { action(); return }
        pending = MPStampTap.run(still: reduceMotion || voiceOver, stamp: { stamps += 1 }, action: action)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: press) {
                HStack(spacing: MPSpacing.md) {
                    // Süs: en büyük yazı boyutlarında metne yer açar.
                    if !typeSize.isAccessibilitySize {
                        leading().accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                        Text(LocalizedStringKey(title)).mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                        if let subtitle {
                            Text(LocalizedStringKey(subtitle)).mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: MPSpacing.sm)
                    CreationCheckmark(isOn: isSelected)
                }
                .frame(maxWidth: .infinity, minHeight: MPSize.choiceRowKid, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(MPPressStyle())
            .accessibilityLabel(LocalizedStringKey(accessibilityLabel ?? title))
            .accessibilityAddTraits(isSelected ? .isSelected : [])

            if isSelected {
                detail()
                    .padding(.top, MPSpacing.md)
                    .transition(.opacity)
            }
        }
        .padding(MPSpacing.md)
        .background(isSelected ? MPColor.cardSoft : MPColor.backgroundSurface,
                    in: RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous)
                .strokeBorder(isSelected ? MPColor.actionPrimary : MPColor.borderKid,
                              lineWidth: isSelected ? 2 : 1)
        }
        .mpStamp(on: stamps)
        .onChange(of: isSelected) { _, on in if on && !advances { stamps += 1 } }
        .onDisappear { pending?.cancel() }
    }
}

extension CreationChoiceRow where Detail == EmptyView {
    init(title: String, subtitle: String? = nil, isSelected: Bool, accessibilityLabel: String? = nil,
         advances: Bool = false, action: @escaping () -> Void, @ViewBuilder leading: @escaping () -> Leading) {
        self.init(title: title, subtitle: subtitle, isSelected: isSelected,
                  accessibilityLabel: accessibilityLabel, advances: advances, action: action,
                  leading: leading, detail: { EmptyView() })
    }
}

/// Sağdaki yuvarlak seçim işareti (iOS listelerindeki gibi).
struct CreationCheckmark: View {
    let isOn: Bool

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(isOn ? MPColor.actionPrimary : MPColor.borderKid, lineWidth: 2)
                .background(Circle().fill(isOn ? MPColor.actionPrimary : .clear))
            if isOn {
                MPIcon("checkmark", size: MP.G.xs, weight: .bold)
                    .foregroundStyle(MPColor.textOnAction)
            }
        }
        .frame(width: MPSpacing.xl, height: MPSpacing.xl)
        .animation(MP.M.gated(MP.M.easeOut), value: isOn)
        .accessibilityHidden(true)
    }
}

/// Adımın altındaki tek birincil düğme.
struct CreationFooter<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.top, MPSpacing.sm)
            .padding(.bottom, MPSpacing.md)
            .background(MPColor.backgroundSurface)
    }
}

/// "İrem için ▾": masalın çocuğu, tek satır (7 Kasım 2026). Seçim akışa özeldir,
/// aktif profili değiştirmez.
struct CreationChildPicker: View {
    @Environment(\.locale) private var interfaceLocale
    let profiles: [UserProfile]
    var authoredBands: [AgeBand] = []
    @Binding var selectedID: UUID?

    private var selected: UserProfile? { profiles.first { $0.id == selectedID } }

    var body: some View {
        Menu {
            ForEach(profiles) { profile in
                Button {
                    MPHaptics.selection()
                    selectedID = profile.id
                } label: {
                    Text(line(for: profile))
                    if profile.id == selectedID { MPIcon("checkmark", size: MP.G.sm) }
                }
            }
        } label: {
            HStack(spacing: MPSpacing.xs) {
                if let selected {
                    MPAvatar(name: selected.name, color: selected.mpColor, size: MP.S.x6)
                        .accessibilityHidden(true)
                    Text(verbatim: MPAppLanguage.interfaceFormat("%@ için", locale: interfaceLocale, selected.name)).mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                }
                MPIcon("chevron.down", size: MP.G.sm, weight: .bold)
                    .foregroundStyle(MPColor.actionPrimary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: MP.S.tapMin)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(selected.map { MPAppLanguage.interfaceFormat("Masal %@ için", locale: interfaceLocale, $0.name) } ?? MPAppLanguage.interfaceText("Masal kimin için", locale: interfaceLocale))
        .accessibilityHint("Masalın çocuğunu değiştirir")
    }

    private func line(for profile: UserProfile) -> String {
        StoryCreationSteps.supportsAge(profile.age, authored: authoredBands)
            ? "\(profile.name), \(profile.age) yaş"
            : "\(profile.name), \(profile.age) yaş · hazırlanıyor"
    }
}
