import SwiftUI
import StoryEngine

/// Başlık + sağda büyük ses tekrar düğmesi. Cümle ekran açılınca bir kez
/// okunur (stüdyo kaydı varsa o); önceki cümle (arkadaşın tanıtımı) bitmeden başlamaz.
struct LittleSpokenTitle: View {
    /// Okunan cümle; başlık da onun metni.
    let line: MPVoiceLine

    var body: some View {
        HStack(alignment: .center, spacing: MPSpacing.md) {
            CreationTitle(title: line.text)
            MPCircleButton(systemImage: "speaker.wave.2.fill", accessibilityLabel: "Soruyu yeniden dinle",
                           size: MPSize.kidBackLarge) {
                MPSpeech.shared.speak(line)
            }
        }
        .task(id: line.key + line.text) {
            // Tanıtım cümlesi sürüyorsa soruyu onun üstüne söyleme (en çok ~4 sn bekle).
            for _ in 0..<20 where MPSpeech.shared.isSpeaking {
                try? await Task.sleep(for: .milliseconds(200))
            }
            guard !Task.isCancelled else { return }
            MPSpeech.shared.speak(line)
        }
    }
}

/// Bir arkadaşın büyük portre karosu. Dokununca büyür (Hareketi Azalt'ta
/// yalnızca çerçeve) ve adı altında.
struct LittleFriendTile: View {
    let name: String
    /// `nil`: Sürpriz karosu.
    let companionID: String?
    var isChosen = false
    /// Başka bir karo seçildi: bu karo geri çekilir.
    var isReceding = false
    /// Bu çocuğun henüz tanışmadığı arkadaş: köşede "Yeni" (27 Kasım 2026).
    var isNew = false
    var accessibilityLabel: String? = nil
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            VStack(spacing: MPSpacing.sm) {
                Group {
                    if let companionID {
                        MPCompanionPortrait(companionID: companionID, fallbackSymbol: "pawprint.fill",
                                            size: MPSize.littlePortrait)
                    } else {
                        MPIcon("wand.and.sparkles", size: MP.G.hero, weight: .semibold)
                            .foregroundStyle(MPWorldTone.yellow.deep)
                            .frame(width: MPSize.littlePortrait, height: MPSize.littlePortrait)
                            .accessibilityHidden(true)
                    }
                }
                Text(name).mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(MPSpacing.md)
            .frame(maxWidth: .infinity, minHeight: MPSize.minTouchHero * 2)
            .mpKidSurface(companionID == nil ? MPWorldTone.yellow.soft : MPWorldTone.lav.soft,
                          edge: companionID == nil ? MPWorldTone.yellow.edge : MPWorldTone.lav.edge)
            .overlay {
                RoundedRectangle(cornerRadius: MPRadius.tile, style: .continuous)
                    .strokeBorder(isChosen ? MPColor.actionPrimary : .clear, lineWidth: 4)
            }
            .overlay(alignment: .topTrailing) {
                if isNew {
                    Text(LittleCreationCopy.newFriendBadge).mpText(.footnote)
                        .foregroundStyle(MPColor.textPrimary)
                        .padding(.horizontal, MPSpacing.sm)
                        .padding(.vertical, MPSpacing.xxs)
                        .background(Capsule().fill(MPWorldTone.yellow.soft))
                        .overlay(Capsule().strokeBorder(MPWorldTone.yellow.edge, lineWidth: 1))
                        .padding(MPSpacing.sm)
                        .accessibilityHidden(true)
                }
            }
            // Seçilen büyür, diğerleri geri çekilir (yalnızca tanıtım okunurken).
            .scaleEffect(reduceMotion ? 1 : (isChosen ? 1.08 : (isReceding ? 0.94 : 1)))
            .opacity(isReceding ? MP.M.pressDim : 1)
            .animation(MP.M.gated(MP.M.spring), value: isChosen)
            .animation(MP.M.gated(MP.M.base), value: isReceding)
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel((accessibilityLabel ?? name) + (isNew ? ", \(LittleCreationCopy.newFriendBadge)" : ""))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

struct LittleCreationPage: View {
    let path: StoryCreationSteps.LittlePath
    let friends: [CompanionChoice]
    /// Seçilen arkadaş; Sürpriz'de `nil`.
    let friend: CompanionChoice?
    let modes: [StoryMode]
    var emphasized: StoryMode? = nil
    /// Bu çocuğun henüz masalını almadığı arkadaşlar ("Yeni").
    var newFriendIDs: Set<String> = []
    /// Seçilen arkadaşla (Sürpriz'de herhangi biriyle) her kitabı okunmuş
    /// modlar: kartta ebeveyne kısa not, motor en eski okunanı verir.
    var readAllModes: Set<StoryMode> = []
    var profiles: [UserProfile] = []
    var authoredBands: [AgeBand] = []
    @Binding var selectedProfileID: UUID?
    /// Masal ailem'den bu çocuğun masalına girebilenler (11 Aralık 2026, Batuhan):
    /// beşlinin yanında, Sürpriz'den önce.
    var family: [FamilyCharacter] = []
    /// `nil`: Sürpriz.
    let onChooseFriend: (String?) -> Void
    let onChooseMode: (StoryMode) -> Void
    var onChooseFamily: (UUID) -> Void = { _ in }
    /// Dokunulan karo; tanıtım okunurken ikinci dokunuş yok sayılır.
    @State private var tapped: String??
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: MPSpacing.md),
              count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    private func isChosenFriend(_ id: String?) -> Bool {
        tapped == .some(id)
    }

    /// Başka bir arkadaş seçildi, tanıtımı okunuyor.
    private func recedes(_ id: String?) -> Bool {
        tapped != nil && !isChosenFriend(id)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: MPSpacing.md) {
                MascotImage(mascot: .pencil, width: MPSize.minTouchHero)
                    .accessibilityHidden(true)
                if path.step == .friend { friendSection } else { modeSection }
            }
            .padding(.horizontal, MPSpacing.screenH)
            .padding(.vertical, MPSpacing.md)
        }
        .id(path.step)
    }

    // MARK: - 1 · Kim gelsin?

    private var friendSection: some View {
        VStack(alignment: .leading, spacing: MPSpacing.xl) {
            VStack(alignment: .leading, spacing: MPSpacing.sm) {
                if StoryCreationSteps.showsChildPicker(profileCount: profiles.count) {
                    CreationChildPicker(profiles: profiles, authoredBands: authoredBands,
                                        selectedID: $selectedProfileID)
                }
                LittleSpokenTitle(line: LittleCreationCopy.friendQuestion)
            }

            LazyVGrid(columns: columns, spacing: MPSpacing.md) {
                ForEach(StoryCreationSteps.orderedLittleFriends(friends)) { friend in
                    LittleFriendTile(name: friend.name, companionID: friend.id,
                                     isChosen: isChosenFriend(friend.id),
                                     isReceding: recedes(friend.id),
                                     isNew: newFriendIDs.contains(friend.id)) {
                        chooseFriend(friend.id, line: LittleCreationCopy.intro(for: friend.id, name: friend.name))
                    }
                }
                ForEach(family) { character in
                    LittleChoiceTile(
                        title: character.name,
                        systemImage: FamilyCharacterCopy.relationSymbol(character.relation.kind),
                        tone: .peach,
                        accessibilityLabel: "\(character.name), \(FamilyCharacterCopy.relation(character.relation.kind))"
                    ) {
                        guard tapped == nil else { return }
                        MPHaptics.selection()
                        onChooseFamily(character.id)
                    }
                }
                LittleFriendTile(name: "Sürpriz", companionID: nil, isChosen: isChosenFriend(nil),
                                 isReceding: recedes(nil),
                                 accessibilityLabel: "Sürpriz, arkadaşı biz seçelim") {
                    chooseFriend(nil, line: LittleCreationCopy.surpriseIntro)
                }
            }
        }
    }

    private func chooseFriend(_ id: String?, line: MPVoiceLine) {
        guard tapped == nil else { return }
        tapped = .some(id)
        MPHaptics.selection()
        MPSpeech.shared.speak(line)
        Task { @MainActor in
            // Karo büyüsün ve tanıtım başlasın; sonra sıradaki soru açılır.
            try? await Task.sleep(for: .seconds(reduceMotion ? MP.M.RagiBeat.reveal : 0.8))
            onChooseFriend(id)
            tapped = nil
        }
    }

    // MARK: - 2 · Ne yapalım?

    private var modeSection: some View {
        VStack(alignment: .leading, spacing: MPSpacing.xl) {
            LittleSpokenTitle(line: LittleCreationCopy.modeQuestion(friendName: friend?.name,
                                                                    companionID: friend?.id))
            VStack(spacing: MPSpacing.md) {
                ForEach(StoryCreationSteps.shownModes(modes, emphasized: emphasized), id: \.self) { mode in
                    modeCard(mode)
                }
            }
        }
    }

    private func modeCard(_ mode: StoryMode) -> some View {
        MPStampButton {
            MPHaptics.selection()
            onChooseMode(mode)
        } label: {
            HStack(spacing: MPSpacing.lg) {
                MPIcon(mode.symbol, size: MP.G.hero, weight: .semibold)
                    .foregroundStyle(mode.tone.deep)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                    Text(mode.title).mpText(.cardTitle)
                        .foregroundStyle(MPColor.textPrimary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if mode == emphasized {
                        Text("Bu akşam").mpText(.footnote).foregroundStyle(MPColor.actionPrimary)
                    }
                    if readAllModes.contains(mode) {
                        Text(LittleCreationCopy.readAllNote).mpText(.footnote)
                            .foregroundStyle(MPColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(MPSpacing.lg)
            .frame(maxWidth: .infinity, minHeight: MPSize.minTouchHero * 1.5)
            .mpKidSurface(mode.tone.soft, edge: mode.tone.edge)
            .contentShape(Rectangle())
        }
        .accessibilityLabel([mode.title, mode == emphasized ? "bu akşam için önerilen" : nil,
                             readAllModes.contains(mode) ? LittleCreationCopy.readAllNote : nil]
            .compactMap { $0 }.joined(separator: ", "))
    }
}
