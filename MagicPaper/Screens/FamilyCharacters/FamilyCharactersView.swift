import SwiftUI
import StoryEngine

/// 14 · Masal ailem (`MasalAilem`): çocuğun tekrar eden karakterleri ve kaç
/// masalda göründükleri (FAZ 11). Profil'den açılır. Çocukta tepede kuklalar
/// (`FamilyHillScene`), altında seçilen kişi ve "Pamuk'la masal yaz", kişilerin iki
/// sütunu, en altta kahraman. Ebeveynde aynı liste kendi sayfasında. Bir masal tek bir
/// Masal ailem karakteri taşıdığı için seçim tek. Düzenleyici aynı katmanda açılır.
struct FamilyCharactersView: View {
    let profile: UserProfile

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @Environment(\.dynamicTypeSize) private var typeSize

    private enum Mode: Equatable {
        case list
        case adding
        case editing(FamilyCharacter)
    }

    @State private var mode: Mode = .list
    /// Görmek ve seçmek serbest; ekleme, düzenleme ve silme çocuk modunda
    /// ebeveyn kapısından geçer (karar 16 Ekim 2026, FAZ 11 kuralıyla uyumlu).
    @State private var characters: [FamilyCharacter] = []

    private let store = FamilyCharacterStore()
    private var source: any StoryChoiceSource { StoryChoiceSources.current }

    var body: some View {
        Group {
            switch mode {
            case .list:
                list
            case .adding:
                editor(nil)
            case .editing(let character):
                editor(character)
            }
        }
        .onAppear(perform: reload)
    }

    /// Masal ailem'e ekleme ve düzenleme kapıdan geçer: ad yazmak ve silmek
    /// ebeveynin işi. Kitap karakterinin görünüşü kapısız (14 Kasım 2026).
    /// Ebeveyn modunda doğrudan çalışır.
    private func guarded(_ action: @escaping () -> Void) {
        app.router.requestGate(then: action)
    }

    /// 14: bir masal tek bir Masal ailem karakteri taşır, seçim tek.
    @State private var selectedID: UUID?
    /// Az önce eklenen kişi: sahnede sıraya zıplar.
    @State private var joinedID: UUID?
    @State private var isNight = KidNight.isNight()
    @State private var scroll = HillScroll()

    private static let scene: CGFloat = 122
    private var isParent: Bool { app.router.isParentMode }
    private var ink: HomeInk { HomeInk(isNight: isNight && !isParent) }
    private var selected: FamilyCharacter? { characters.first { $0.id == selectedID } ?? characters.first }

    @ViewBuilder
    private var list: some View {
        if isParent {
            ParentWorldPage(FamilyCharacterCopy.screenTitle, subtitle: "Masallarında tekrar görünen karakterler",
                            prop: .family, sky: .fox, spacing: MPSpacing.xxl,
                            onBack: { app.router.closeKidPage() }) {
                people
                if let selected { selectedActions(selected) }
                hero
            }
        } else {
            HillPaperPage(sky: .kid(MP.C.Pages.family, isNight: isNight, scene: Self.scene),
                          sceneHeight: Self.scene, apron: 30, rises: true, scroll: scroll) {
                HillPageHeader(title: FamilyCharacterCopy.screenTitle, isNight: isNight) { app.router.closeKidPage() }
            } scene: { stage in
                FamilyHillScene(characters: characters, selectedID: selected?.id, joinedID: joinedID, stage: stage,
                                isNight: isNight) { selectedID = $0 }
            } content: {
                if let selected {
                    HillWords(title: "\(selected.name), \(FamilyCharacterCopy.yours(selected.relation))") {
                        VStack(spacing: MPSpacing.sm) {
                            HillMainButton(title: FamilyCharacterCopy.writeWith(selected.name)) { write(with: selected) }
                            editButton(selected)
                        }
                    }
                    people
                } else {
                    HillWords(title: FamilyCharacterCopy.emptyTitle, note: FamilyCharacterCopy.emptyDescription) {
                        HillMainButton(title: FamilyCharacterCopy.addFirst, action: add)
                    }
                }
                hero
            }
            .mpKidNight($isNight)
        }
    }

    private func write(with character: FamilyCharacter) {
        app.router.closeKidPage()
        app.startStoryCreation(family: character.id)
    }

    /// Ücretsizde bir kişi, fazlası abonelikle (20 Kasım 2026); var olanlar
    /// düzenlenebilir ve kalır.
    private func add() {
        app.unlock(.familyCast, usage: .adding(existing: characters.count)) { guarded { mode = .adding } }
    }

    private func editButton(_ character: FamilyCharacter) -> some View {
        Button { guarded { mode = .editing(character) } } label: {
            Text("Düzenle").mpText(.supporting).fontWeight(.bold).foregroundStyle(ink.action)
                .padding(.horizontal, MPSpacing.lg)
                .frame(minHeight: MPSize.minTouchParent)
                .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel("\(character.name) karakterini düzenle")
    }

    /// Ebeveyn sayfasında seçilen kişinin işleri, listenin altında.
    private func selectedActions(_ character: FamilyCharacter) -> some View {
        VStack(spacing: MPSpacing.sm) {
            MPButton(title: FamilyCharacterCopy.writeWith(character.name), systemImage: "wand.and.sparkles",
                     fullWidth: true) { write(with: character) }
            editButton(character)
        }
    }

    // MARK: - Kişiler

    private var people: some View {
        let kinds = source.familyAnimalKindChoices()
        let full = characters.count >= FamilyCharacter.maxPerChild
        return VStack(alignment: .leading, spacing: MPSpacing.md) {
            MPSectionHeader(title: isParent ? FamilyCharacterCopy.profileRowDescription : "Masal ailen")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MPSpacing.md),
                                     count: typeSize.isAccessibilitySize ? 1 : 2),
                      spacing: MPSpacing.md) {
                ForEach(characters) { card($0, kinds: kinds) }
                if !full { addTile }
            }
            if characters.isEmpty {
                Text(FamilyCharacterCopy.emptyDescription)
                    .mpText(.body).foregroundStyle(ink.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if full {
                Text(FamilyCharacterCopy.limitReached)
                    .mpText(.footnote).foregroundStyle(ink.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var addTile: some View {
        Button(action: add) {
            HStack(spacing: MPSpacing.sm) {
                MPIcon("plus", size: MP.G.md, weight: .bold)
                Text(FamilyCharacterCopy.addButton).mpText(.cardTitle)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(ink.action)
            .padding(MPSpacing.md)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .frame(minHeight: MPSize.choiceRowKid)
            .overlay(RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous)
                .strokeBorder(MP.C.Pages.slot, style: StrokeStyle(lineWidth: 2, dash: [6, 5])))
            .contentShape(Rectangle())
        }
        .buttonStyle(MPPressStyle())
    }

    private func card(_ character: FamilyCharacter, kinds: [FamilyAnimalKindChoice]) -> some View {
        let count = FamilyCharacterAppearances.count(of: character.id, in: storyManager.stories)
        let relation = FamilyCharacterCopy.relationLine(character.relation, kinds: kinds)
        let isSelected = selected?.id == character.id
        return Button {
            MPHaptics.selection()
            selectedID = character.id
            scroll.go()
        } label: {
            HStack(spacing: MPSpacing.md) {
                FamilyDollFace(doll: FamilyDoll(character), size: MPSize.iconTile)
                    .background(MPWorldTone.lav.soft, in: Circle())
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 0) {
                    Text(character.name).mpText(.cardTitle).foregroundStyle(ink.title)
                    Text(relation).mpText(.footnote).foregroundStyle(ink.muted)
                    if count > 0 {
                        Text(FamilyCharacterCopy.appearances(count)).mpText(.footnote).foregroundStyle(ink.muted)
                    }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(MPSpacing.md)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .frame(minHeight: MPSize.choiceRowKid)
            .mpEdge(fill: ink.card, edge: ink.cardEdge, radius: MPRadius.card, width: MP.E.widthLG)
            .overlay {
                RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous)
                    .strokeBorder(isSelected ? ink.action : .clear, lineWidth: MP.E.width)
            }
        }
        .buttonStyle(MPPressStyle())
        .accessibilityLabel(FamilyCharacterCopy.rowAccessibility(name: character.name, relation: relation, count: count))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityAction(named: "Düzenle") { guarded { mode = .editing(character) } }
    }

    // MARK: - Kahraman

    /// Çocuğun kendisi: her masalda. "Düzenle" kahraman düzenleyicisine gider.
    private var hero: some View {
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            MPSectionHeader(title: "Kahraman")
            HStack(spacing: MPSpacing.md) {
                // Profildeki resmin aynısı; seçilmediyse boş yer (24 Kasım 2026).
                ProfilePhoto(avatarID: HeroLookStore().look(for: profile.id)?.avatar, size: MPSize.iconTile)
                VStack(alignment: .leading, spacing: 0) {
                    Text(profile.name).mpText(.cardTitle).foregroundStyle(ink.title)
                    Text("Her masalda").mpText(.footnote).foregroundStyle(ink.muted)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if IllustratedBookAccess.isEnabled() {
                    MPButton(title: "Düzenle", kind: .secondary, size: .small) { app.router.openKidPage(.bookCharacter(profile.id)) }
                        .accessibilityLabel("Kahramanı düzenle")
                }
            }
            .padding(MPSpacing.md)
            .frame(minHeight: MPSize.choiceRowKid)
            .background(ink.isNight ? ink.card : MP.C.surfaceSunken,
                        in: RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous))
        }
    }

    private func editor(_ character: FamilyCharacter?) -> some View {
        FamilyCharacterEditor(
            childID: profile.id,
            childName: profile.name,
            editing: character,
            onClose: { mode = .list },
            onSaved: { saved in
                if character == nil { welcome(saved.id) }
                app.showToast(character == nil ? FamilyCharacterCopy.saved : FamilyCharacterCopy.updated)
                reload()
                mode = .list
            },
            onRemoved: {
                app.showToast(FamilyCharacterCopy.removed, symbol: "minus.circle")
                reload()
                mode = .list
            }
        )
    }

    /// Eklenen kişi seçili gelir ve sahnede sıraya zıplar.
    private func welcome(_ id: UUID) {
        joinedID = id
        selectedID = id
        Task { @MainActor in
            // Oynadıktan sonra düşer: listeye dönünce yeniden zıplamaz.
            try? await Task.sleep(for: .seconds(MP.M.joinTotal + 1))
            if joinedID == id { joinedID = nil }
        }
    }

    private func reload() {
        characters = store.characters(for: profile.id)
    }
}
