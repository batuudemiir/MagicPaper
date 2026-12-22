import SwiftUI

/// 07 · Çocuk profili + 08 · Neleri sever (`ProfilOlusturma`, `NeleriSever`).
/// Tasarımın yaş aralıkları (5-7, 8-10, 11-12) yerine motorun bantları
/// (3-4 / 5-6 / 7-8 / 9-10); ilgi seçimi isteğe bağlı, en fazla üç (FAZ 12).
/// MagicPaper çocuk fotoğrafı istemez ve saklamaz; kimlik bir harf madalyonudur.
///
/// `editing` verilirse aynı form mevcut profili düzenler (ebeveyn alanı, tek adım;
/// ilgi alanlarının kendi sayfası var).
struct ProfileCreationView: View {
    enum Mode { case first, addAnother }

    var mode: Mode = .first
    var onCreated: ((String) -> Void)? = nil
    var editing: UserProfile? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @ObservedObject private var profileManager = ProfileManager.shared

    @State private var name = ""
    @State private var colorIndex = 0
    @State private var ageRange: MPAgeRange = .r56
    @State private var interestChoices: [InterestChoice] = []
    @State private var interests: [String] = []

    /// `UserProfile.mpColor` ile aynı kümedir; indeks `UserDefaults`'ta
    /// saklandığı için iki taraf da `MP.C.avatarAccents` okumalı.
    private let palette: [Color] = MP.C.avatarAccents

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespaces)
    }

    /// 07 → 08. "Neleri sever" yalnızca katalog yeterince ilgi sunuyorsa
    /// (FAZ 12 eşiği) ikinci adım olur; yoksa 07'den profil oluşur.
    @State private var step = 1
    /// Sayfa yeniden göründüğünde kaydedilmemiş düzenleme sıfırlanmasın.
    @State private var seeded = false

    private var hasInterestStep: Bool { editing == nil && ChildInterests.isShown(interestChoices) }
    private var stepCount: Int { hasInterestStep ? 2 : 1 }
    private var title: String { mode == .first ? "Çocuk profili" : "Yeni profil" }

    var body: some View {
        VStack(spacing: 0) {
            if editing != nil {
                MPParentHeader(title: "Profili düzenle", onBack: { dismiss() })
                    .padding(.horizontal, MPSpacing.screenH)
                    .padding(.top, MPSpacing.lg)
            } else {
                MPTopBar(title: title, subtitle: stepCount > 1 ? "\(step) / \(stepCount)" : nil,
                         onBack: backAction) { EmptyView() }
                    .padding(.horizontal, MPSpacing.screenH)
            }

            ScrollView(showsIndicators: false) {
                Group {
                    if step == 1 { profileStep } else { interestStep }
                }
                .padding(.horizontal, MPSpacing.xl)
                .padding(.vertical, MPSpacing.lg)
            }

            VStack(spacing: MPSpacing.sm) {
                if step == 2 {
                    Text("\(interests.count) seçildi")
                        .mpText(.supporting)
                        .foregroundStyle(MPColor.textSecondary)
                        .accessibilityAddTraits(.updatesFrequently)
                }
                MPButton(title: editing == nil ? "Devam et" : "Kaydet", fullWidth: true) {
                    if editing != nil {
                        save()
                    } else if step == 1 && hasInterestStep {
                        withAnimation(MP.M.gated(MP.M.base)) { step = 2 }
                    } else {
                        create()
                    }
                }
                .disabled(trimmedName.isEmpty)
            }
            .padding(.horizontal, MPSpacing.xxxl)
            .padding(.vertical, MPSpacing.md)
        }
        .background((editing == nil ? MPColor.backgroundKid : MPColor.backgroundParent).ignoresSafeArea())
        .onAppear {
            interestChoices = StoryChoiceSources.current.interestChoices()
            if let editing, !seeded {
                seeded = true
                name = editing.name
                colorIndex = editing.mpColorIndex
                ageRange = editing.mpAgeRange
            }
        }
    }

    private var backAction: (() -> Void)? {
        if step == 2 { return { withAnimation(MP.M.gated(MP.M.base)) { step = 1 } } }
        return mode == .first ? nil : { dismiss() }
    }

    // MARK: 07 · Çocuk profili

    private var profileStep: some View {
        VStack(alignment: .leading, spacing: MPSpacing.xxl) {
            avatar
                .frame(maxWidth: .infinity)

            MPTextField(label: "Çocuğunun adı ne?", placeholder: "Örn. Elif",
                        text: $name,
                        helper: editing == nil ? "Masallarda bu isim geçecek" : "Yeni masallarda bu isim geçecek")
                .textInputAutocapitalization(.words)
                .onChange(of: name) { _, value in
                    if value.count > 20 { name = String(value.prefix(20)) }
                }

            colorPicker
            agePicker
            if editing != nil {
                characterGallery
            }
        }
    }

    private static let galleryCharacters = [
        (id: "tarcin", name: "Tarçın", animal: "Tilki"),
        (id: "kestane", name: "Kestane", animal: "Kirpi"),
        (id: "yildiz", name: "Yıldız", animal: "Baykuş"),
        (id: "simit", name: "Simit", animal: "Kedi"),
        (id: "bogurtlen", name: "Böğürtlen", animal: "Ayı")
    ]

    private var characterGallery: some View {
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: MPSpacing.sm, alignment: .top),
            count: typeSize.isAccessibilitySize ? 1 : 2
        )
        return VStack(alignment: .leading, spacing: MPSpacing.md) {
            Text("Masal karakterleri")
                .mpText(.cardTitle)
                .foregroundStyle(MPColor.textPrimary)
                .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: columns, spacing: MPSpacing.sm) {
                ForEach(Self.galleryCharacters, id: \.id) { character in
                    VStack(spacing: MPSpacing.xxs) {
                        Image(decorative: "profile_character_\(character.id)")
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: 120)
                            .frame(height: 120)
                        Text(character.name)
                            .mpText(.cardTitle)
                            .foregroundStyle(MPColor.textPrimary)
                        Text(character.animal)
                            .mpText(.footnote)
                            .foregroundStyle(MPColor.textSecondary)
                    }
                    .multilineTextAlignment(.center)
                    .padding(MPSpacing.sm)
                    .background(MPColor.backgroundSurface, in: RoundedRectangle(cornerRadius: MPRadius.card))
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private var avatar: some View {
        let color = palette[colorIndex]
        return ZStack {
            Ellipse()
                .fill(color.opacity(0.18))
                .frame(width: 150, height: 134)
                .rotationEffect(.degrees(-18))
            // Düzenlerken çocuğun seçtiği profil resmi (arkadaş yüzü) görünür;
            // yoksa adın baş harfi. Eskiden çocuk tarafında Tarçın, burada "İ"
            // vardı: aynı çocuğun iki resmi (9 Aralık incelemesi).
            if let editing, ProfileAvatar.named(HeroLookStore().look(for: editing.id)?.avatar) != nil {
                ProfilePhoto(avatarID: HeroLookStore().look(for: editing.id)?.avatar, size: 96)
                    .accessibilityHidden(true)
            } else if editing == nil {
                PaintedAvatar(name: trimmedName, color: color, size: 76).accessibilityHidden(true)
                    .mpShadow(.card)
            } else {
                // Ebeveyn düzenlemesi sakin kalır.
                MPAvatar(name: trimmedName, color: color, size: 76).accessibilityHidden(true)
                    .mpShadow(.card)
            }
        }
        .accessibilityHidden(true)
        .animation(MP.M.gated(MP.M.easeOut), value: colorIndex)
    }

    private var colorPicker: some View {
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            Text("Avatar rengi").mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
            HStack(spacing: MPSpacing.md) {
                ForEach(palette.indices, id: \.self) { i in
                    Button {
                        MPHaptics.selection()
                        colorIndex = i
                    } label: {
                        Circle()
                            .fill(palette[i])
                            .frame(width: 40, height: 40)
                            .padding(MPSpacing.xxs)
                            .overlay {
                                if colorIndex == i {
                                    Circle().strokeBorder(palette[i], lineWidth: 3)
                                }
                            }
                    }
                    .buttonStyle(MPPressStyle())
                    .accessibilityLabel("Avatar rengi \(i + 1)")
                    .accessibilityAddTraits(colorIndex == i ? .isSelected : [])
                }
                Spacer(minLength: 0)
            }
        }
    }

    /// Masal yazılmış bantlar; liste katalogdan gelir, buradan değil. Düzenlenen
    /// profilin bandı listede kalır: sunulmuyor diye sessizce değişmesin.
    private var offeredRanges: [MPAgeRange] {
        let authored = MPAgeRange.authored(StoryChoiceSources.current.authoredBands())
        guard let current = editing?.mpAgeRange, !authored.contains(current) else { return authored }
        return MPAgeRange.allCases.filter { authored.contains($0) || $0 == current }
    }

    /// Henüz masalı yazılmamış bantlar varsa ebeveyne söylenir.
    ///
    /// Sessizce dört chip'ten ikisini kaldırmak, ebeveyne 8 yaşındaki
    /// çocuğunun bu uygulamaya ait olmadığını düşündürür. Cümle eksiği değil
    /// sırayı anlatıyor: önce küçük yaşlar yazılıyor.
    private var ageNote: String? {
        offeredRanges.count < MPAgeRange.allCases.count
            ? "Şimdilik \(offeredRanges.first?.band.lowerBound ?? 3)-\(offeredRanges.last?.band.upperBound ?? 6) yaş için masal yazıyoruz, "
              + "daha büyük yaşların masalları hazırlanıyor."
            : nil
    }

    private var agePicker: some View {
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            Text("Yaş aralığı").mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
            MPWrapRow(spacing: MPSpacing.sm) {
                ForEach(offeredRanges) { range in
                    MPChip(title: range.title, isSelected: ageRange == range) {
                        MPHaptics.selection()
                        ageRange = range
                    }
                }
            }
            Text("Masalın dili ve uzunluğu yaşa göre ayarlanır.")
                .mpText(.footnote).fontWeight(.regular)
                .foregroundStyle(MPColor.textSecondary)
            if let ageNote {
                Text(ageNote)
                    .mpText(.footnote).fontWeight(.regular)
                    .foregroundStyle(MPColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        // Varsayılan 5-6, ama sunulmayan bir bant seçili kalmasın: liste
        // içerikten geldiği için varsayılanın da listede olduğu garanti değil.
        .onAppear {
            if !offeredRanges.contains(ageRange) {
                ageRange = offeredRanges.first ?? .r56
            }
        }
    }

    // MARK: 08 · Neleri sever

    private var interestStep: some View {
        VStack(alignment: .leading, spacing: MPSpacing.xl) {
            MascotSays(mascot: .curious,
                       text: "\(trimmedName) neleri sever? En fazla \(ChildInterests.maxSelection) tane seç.")
            InterestChipGrid(choices: interestChoices, selection: $interests, lively: true)
        }
    }

    private func save() {
        guard let editing else { return }
        let finalName = trimmedName
        // Renk önce: `updateProfile` yayınlayınca satırlar yeni rengi okusun.
        UserProfile.storeColorIndex(colorIndex, for: editing.id)
        profileManager.updateProfile(editing, name: finalName, age: editing.ageAfterEdit(to: ageRange))
        onCreated?(finalName)
        dismiss()
    }

    private func create() {
        let finalName = trimmedName
        // Use the returned profile rather than `profiles.last`, which is only
        // the one just created for as long as creation happens to append.
        let created = profileManager.createProfile(
            name: finalName,
            age: ageRange.representativeAge,
            profileType: .child,
            interests: ChildInterests.merging(stored: [], edited: interests, choices: interestChoices)
        )
        UserProfile.storeColorIndex(colorIndex, for: created.id)
        if mode == .addAnother {
            profileManager.switchProfile(to: created)
        }

        if mode == .first {
            // Akış 1: ana sayfada "{Ad} için hazırız" toast'ı gösterilir.
            // Yeni kurulumda örnek masal yok (17 Kasım 2026); bu çağrı yalnızca
            // eski cihazlarda kalmış örnek masalları yeni ada uyarlar.
            StoryGenerationManager.shared.adoptSampleStories(
                childName: finalName,
                childProfileID: created.id
            )
            UserDefaults.standard.set(finalName, forKey: MPWelcome.pendingKey)
        }

        onCreated?(finalName)
        if mode == .addAnother { dismiss() }
    }
}
