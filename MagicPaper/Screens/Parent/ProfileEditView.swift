import SwiftUI

/// Ebeveyn odasında "Profili düzenle" (karar: 26 Aralık 2026, Batuhan, oynanabilir
/// taslak üzerinden): ad, renk ve yaş. Tepedeki ev her seçimi gösterir. "Kaydet"
/// yalnızca bir şey değişince açılır; geri kaydetmeden döner. Profil resmini çocuk
/// kendi Profil sayfasından seçer, ilgi alanlarının kendi sayfası var.
struct ProfileEditView: View {
    let profile: UserProfile
    let onBack: () -> Void
    let onSaved: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var name: String
    @State private var colorIndex: Int
    @State private var ageRange: MPAgeRange
    @State private var taps: [MPAgeRange: Int] = [:]
    @State private var cheers = 0
    @State private var saving = false

    private static let nameLimit = 20
    /// `MP.C.avatarAccents` sırasıyla.
    private static let colorNames = ["Pembe", "Sarı", "Yeşil", "Turuncu", "Lacivert", "Mor"]

    init(profile: UserProfile, onBack: @escaping () -> Void, onSaved: @escaping () -> Void) {
        self.profile = profile
        self.onBack = onBack
        self.onSaved = onSaved
        _name = State(initialValue: profile.name)
        _colorIndex = State(initialValue: profile.mpColorIndex)
        _ageRange = State(initialValue: profile.mpAgeRange)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }
    private var hasChanges: Bool {
        trimmedName != profile.name || colorIndex != profile.mpColorIndex || ageRange != profile.mpAgeRange
    }

    var body: some View {
        ParentWorldPage(MPParentHeader(title: "Profili düzenle", onBack: onBack), sky: .lilac,
                        sceneHeight: ChildHouseScene.height, spacing: MPSpacing.xl) { stage in
            ChildHouseScene(name: trimmedName, colorIndex: colorIndex, ageRange: ageRange,
                            avatarID: HeroLookStore().look(for: profile.id)?.avatar, stage: stage, cheers: cheers)
        } content: {
            MPTextField(label: "Çocuğun adı", placeholder: "Örn. Elif", text: $name,
                        helper: "Yeni masallarda bu isim geçecek")
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .onChange(of: name) { _, value in
                    if value.count > Self.nameLimit { name = String(value.prefix(Self.nameLimit)) }
                }
                .roomRise()
            colors.roomRise()
            ages.roomRise()
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            MPButton(title: "Kaydet", fullWidth: true, action: save)
                .disabled(trimmedName.isEmpty || !hasChanges || saving)
                .padding(.horizontal, MPSpacing.screenH)
                .padding(.vertical, MPSpacing.md)
                .background(MP.C.Room.paper)
        }
    }

    private func title(_ text: LocalizedStringKey) -> some View {
        Text(text).mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: - Renk

    private var colors: some View {
        VStack(alignment: .leading, spacing: MPSpacing.sm) {
            title("Rengi")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MPSpacing.xxs), count: MP.C.avatarAccents.count)) {
                ForEach(MP.C.avatarAccents.indices, id: \.self) { i in
                    let isOn = colorIndex == i
                    Button {
                        guard !isOn else { return }
                        MPHaptics.selection()
                        colorIndex = i
                    } label: {
                        Circle()
                            .fill(MP.C.avatarAccents[i])
                            .frame(width: 40, height: 40)
                            .scaleEffect(isOn ? 0.8 : 1)
                            .overlay { Circle().strokeBorder(isOn ? MPColor.actionPrimary : .clear, lineWidth: 3) }
                            .animation(MP.M.gated(MP.M.Hill.jelly), value: isOn)
                            .frame(maxWidth: .infinity, minHeight: MP.S.tapMin)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(MPPressStyle())
                    .accessibilityLabel(Text(LocalizedStringKey(Self.colorNames[i % Self.colorNames.count])))
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
    }

    // MARK: - Yaş

    private var offered: [MPAgeRange] {
        MPAgeRange.offered(StoryChoiceSources.current.authoredBands(), keeping: profile.mpAgeRange)
    }

    private var ages: some View {
        VStack(alignment: .leading, spacing: MPSpacing.sm) {
            title("Yaşı")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MPSpacing.sm),
                                     count: typeSize.isAccessibilitySize ? 2 : 4), spacing: MPSpacing.md) {
                ForEach(offered) { range in
                    let isOn = ageRange == range
                    Button {
                        guard !isOn else { return }
                        MPHaptics.selection()
                        ageRange = range
                        taps[range, default: 0] += 1
                    } label: {
                        Text(verbatim: range.shortLabel).mpText(.cardTitle)
                            .foregroundStyle(isOn ? MPColor.textOnAction : MPColor.textPrimary)
                            .frame(maxWidth: .infinity, minHeight: MP.S.tapMin)
                            .mpKidSurface(isOn ? MPColor.actionPrimary : MPColor.backgroundSurface,
                                          edge: isOn ? MP.C.Room.night : MPWorldTone.lav.edge, radius: MPRadius.input)
                            .mpPose(on: taps[range, default: 0], seconds: MP.M.HopBeat.total, anchor: .bottom,
                                    pose: MPMoment.hop(at:))
                    }
                    .buttonStyle(MPPressStyle())
                    .accessibilityLabel(Text(LocalizedStringKey(range.title)))
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            .padding(.bottom, MP.E.widthLG)
            Text("Masalın dili ve uzunluğu yaşa göre ayarlanır.")
                .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Kaydet

    private func save() {
        guard !saving else { return }
        saving = true
        // Renk önce: `updateProfile` yayınlayınca satırlar yeni rengi okusun.
        UserProfile.storeColorIndex(colorIndex, for: profile.id)
        ProfileManager.shared.updateProfile(profile, name: trimmedName, age: profile.ageAfterEdit(to: ageRange))
        MPHaptics.success()
        cheers += 1
        Task { @MainActor in
            // Ev sevinir, sayfa ondan sonra kapanır.
            if !reduceMotion { try? await Task.sleep(for: .seconds(MP.M.ProfileBeat.cheer)) }
            onSaved()
        }
    }
}
