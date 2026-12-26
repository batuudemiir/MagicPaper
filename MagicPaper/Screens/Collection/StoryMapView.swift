import SwiftUI

/// Masal haritası (Faz 10): çocuğun masallarda gittiği yerler. Her yer adı, kaç masal
/// ve orada tanıştığı yol arkadaşlarıyla durur. Gidilmemiş yerlerin adları ilk
/// tamamlanan masalla açılır.
struct StoryMapPlace: Identifiable, Equatable {
    let id: String
    let name: String
    let world: MP.World?
    let storyCount: Int
    let friends: [String]
    /// Orada en son okunan masal ve okunduğu an.
    var lastVisit: Date?
    var lastStoryID: UUID?
    var visited: Bool { storyCount > 0 }
}

enum StoryMapModel {
    /// Gidilen yerler önce (en çok gidilen başta), sonra gidilmemişler katalog sırasıyla.
    static func places(stories: [Story],
                       catalog: [(id: String, place: StoryMemory.Place, tags: [String])],
                       companionName: (String) -> String?) -> [StoryMapPlace] {
        let finished = stories.filter { $0.isFinished }
        var visited: [StoryMapPlace] = []
        var unvisited: [StoryMapPlace] = []
        for entry in catalog {
            let here = finished.filter { $0.origin?.settingID == entry.id }
            var friends: [String] = []
            for story in here {
                if let id = story.origin?.companionID, let name = companionName(id), !friends.contains(name) {
                    friends.append(name)
                }
            }
            let last = here.max { ($0.lastReadAt ?? $0.createdAt) < ($1.lastReadAt ?? $1.createdAt) }
            let place = StoryMapPlace(id: entry.id, name: entry.place.name,
                                      world: MP.World.from(settingTags: entry.tags),
                                      storyCount: here.count, friends: friends,
                                      lastVisit: last.map { $0.lastReadAt ?? $0.createdAt }, lastStoryID: last?.id)
            if place.visited { visited.append(place) } else { unvisited.append(place) }
        }
        return visited.sorted { $0.storyCount > $1.storyCount } + unvisited
    }

    /// Yolun kenarındaki tabelalar, soldan sağa: son gidilen en sağda. Boş kalanlar `nil`.
    static func signs(_ places: [StoryMapPlace], count: Int = 3) -> [StoryMapPlace?] {
        let recent = places.filter(\.visited)
            .sorted { ($0.lastVisit ?? .distantPast) > ($1.lastVisit ?? .distantPast) }
            .prefix(count).reversed()
        return Array(recent) + Array(repeating: nil, count: count - recent.count)
    }
}

struct StoryMapView: View {
    let profile: UserProfile

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.ragiHoldsStill) private var holdsStill
    @State private var selectedID: String?
    /// Son gelişten beri ilk kez gidilen yer: iğnesi bir kez düşer.
    @State private var freshID: String?
    @State private var drops = 0
    @State private var isNight = KidNight.isNight()
    @State private var scroll = HillScroll()

    private static let scene: CGFloat = 136
    private var ink: HomeInk { HomeInk(isNight: isNight) }

    private func dropFreshPin() {
        let visited = places.filter(\.visited).map(\.id)
        let key = "mp_mapSeen_" + profile.id.uuidString
        let seen = UserDefaults.standard.stringArray(forKey: key)
        UserDefaults.standard.set(visited, forKey: key)
        // İlk açılışta eski yerler yeni sayılmaz; tek yer varsa o ilk yolculuktur.
        let fresh = seen.map { old in visited.first { !old.contains($0) } } ?? (visited.count == 1 ? visited.first : nil)
        guard let fresh, !reduceMotion, !holdsStill else { return }
        freshID = fresh
        Task { @MainActor in
            drops += 1
            try? await Task.sleep(for: .seconds(MP.M.PinBeat.hit))
            MPHaptics.tap()
            if !isNight { MPSound.play(.page) }
        }
    }

    private var places: [StoryMapPlace] {
        let service = OfflineStoryService.shared
        return StoryMapModel.places(stories: storyManager.stories.filter { $0.belongs(to: profile) },
                                    catalog: service.allPlaces(),
                                    companionName: { service.companionName(id: $0) })
    }

    private var hasFinishedStory: Bool {
        storyManager.stories.contains { $0.belongs(to: profile) && $0.isFinished }
    }

    var body: some View {
        let all = places
        let visited = all.filter(\.visited)
        let signs = StoryMapModel.signs(all)
        let selected = visited.first { $0.id == selectedID } ?? signs.compactMap { $0 }.last
        HillPaperPage(sky: .kid(MP.C.Pages.map, isNight: isNight, scene: Self.scene),
                      sceneHeight: Self.scene, apron: 62, rises: true, scroll: scroll) {
            HillPageHeader(title: "Masal haritam", isNight: isNight) { app.router.closeKidPage() }
        } scene: { stage in
            StoryMapScene(signs: signs, selectedID: selected?.id, stage: stage, isNight: isNight,
                          freshID: freshID, drops: drops) { selectedID = $0 }
        } content: {
            if let selected {
                words(selected)
                visitedGrid(visited, selected: selected)
            } else {
                // Bitmiş masal var ama yeri haritada değil (beş arkadaşın evi, uyku odası):
                // "ilk masalını bitirince" demek yanlış olur (9 Aralık incelemesi).
                HillWords(title: hasFinishedStory ? "İlk yolculuğun bitti" : "Yol buradan başlıyor",
                          note: hasFinishedStory
                              ? "Bir macera ya da öğrenme masalında gittiğin yer yolun kenarında açılır."
                              : "İlk masalını bitirince gittiğin yer yolun kenarında açılır.") {
                    HillMainButton(title: "Masal yaz") { app.startStoryCreation() }
                }
            }
            unvisitedWorlds(all.filter { !$0.visited })
        }
        .mpKidNight($isNight)
        .onAppear(perform: dropFreshPin)
    }

    /// Düğme o yerdeki son masalı baştan açar: çocuk oraya gerçekten geri döner.
    private func words(_ place: StoryMapPlace) -> some View {
        let count = place.storyCount == 1 ? "Burada bir masalın geçti." : "Burada \(place.storyCount) masalın geçti."
        let friends = place.friends.isEmpty ? nil
            : "\(place.friends.count == 1 ? "Yol arkadaşın" : "Yol arkadaşların"): \(place.friends.joined(separator: ", "))"
        return HillWords(title: place.name, note: [count, friends].compactMap { $0 }.joined(separator: "\n")) {
            if let story = storyManager.stories.first(where: { $0.id == place.lastStoryID }) {
                HillMainButton(title: "Buraya yeniden gidelim") { app.read(story, fromStart: true) }
                    .accessibilityHint("\(story.title) masalını açar")
            }
        }
    }

    private func visitedGrid(_ visited: [StoryMapPlace], selected: StoryMapPlace) -> some View {
        VStack(alignment: .leading, spacing: MPSpacing.md) {
            MPSectionHeader(title: "\(visited.count) yere gittin")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MPSpacing.md, alignment: .top),
                                     count: typeSize.isAccessibilitySize ? 1 : 2),
                      spacing: MPSpacing.lg) {
                ForEach(visited) { place in
                    Button {
                        MPHaptics.tap()
                        selectedID = place.id
                        scroll.go()
                    } label: { tile(place, isSelected: place.id == selected.id) }
                        .buttonStyle(MPPressStyle())
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(place.id == selected.id ? [.isButton, .isSelected] : .isButton)
                }
            }
        }
    }

    private func tile(_ place: StoryMapPlace, isSelected: Bool) -> some View {
        VStack(alignment: .leading, spacing: MPSpacing.xxs) {
            Color.clear.aspectRatio(1.25, contentMode: .fit)
                .overlay { PlacePicture(place: place) }
                .clipShape(RoundedRectangle(cornerRadius: MPRadius.md, style: .continuous))
                .padding(.bottom, MPSpacing.xxs)
            Text(place.name).mpText(.cardTitle).foregroundStyle(ink.title)
            Text(place.storyCount == 1 ? "1 masal" : "\(place.storyCount) masal")
                .mpText(.footnote).foregroundStyle(ink.muted)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(MPSpacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .mpEdge(fill: ink.card, edge: ink.cardEdge, radius: MPRadius.card, width: MP.E.widthLG)
        .overlay {
            RoundedRectangle(cornerRadius: MPRadius.card, style: .continuous)
                .strokeBorder(isSelected ? ink.action : .clear, lineWidth: MP.E.width)
        }
    }

    /// Gidilmemiş yerler dünya başına tek satır (9 Aralık incelemesi: on sekiz aynı gri
    /// kutu). Yer adları ilk masalla açılır.
    @ViewBuilder
    private func unvisitedWorlds(_ unvisited: [StoryMapPlace]) -> some View {
        let groups = Dictionary(grouping: unvisited) { $0.world }
        let order = unvisited.reduce(into: [MP.World?]()) { if !$0.contains($1.world) { $0.append($1.world) } }
        if !unvisited.isEmpty {
            VStack(alignment: .leading, spacing: MPSpacing.md) {
                MPSectionHeader(title: "Seni bekleyen yerler")
                ForEach(order, id: \.self) { world in
                    let count = groups[world]?.count ?? 0
                    HStack(spacing: MPSpacing.md) {
                        MPIconTile(systemImage: world?.icon ?? "mappin", tone: world?.tone ?? .lav, size: 44, filled: false)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                            Text(world?.name ?? "Başka yerler").mpText(.cardTitle).foregroundStyle(ink.title)
                            Text("\(count) yer").mpText(.footnote).foregroundStyle(ink.muted)
                        }
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
