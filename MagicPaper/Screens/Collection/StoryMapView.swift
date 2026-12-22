import SwiftUI
import UIKit

/// Masal haritası (Faz 10): çocuğun masallarda gittiği yerler. Her yer bir iğne:
/// adı, kaç masal ve orada tanıştığı yol arkadaşları. Gidilmemiş yerler soluk
/// bir çizimle görünür; adları ilk tamamlanan masalla açılır.
struct StoryMapPlace: Identifiable, Equatable {
    let id: String
    let name: String
    let world: MP.World?
    let storyCount: Int
    let friends: [String]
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
            let place = StoryMapPlace(id: entry.id, name: entry.place.name,
                                      world: MP.World.from(settingTags: entry.tags),
                                      storyCount: here.count, friends: friends)
            if place.visited { visited.append(place) } else { unvisited.append(place) }
        }
        return visited.sorted { $0.storyCount > $1.storyCount } + unvisited
    }
}

struct StoryMapView: View {
    let profile: UserProfile

    @EnvironmentObject private var app: MPAppState
    @ObservedObject private var storyManager = StoryGenerationManager.shared
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Son gelişten beri ilk kez gidilen yer: iğnesi bir kez düşer.
    @State private var freshID: String?
    @State private var drops = 0

    private func dropFreshPin() {
        let visited = places.filter(\.visited).map(\.id)
        let key = "mp_mapSeen_" + profile.id.uuidString
        let seen = UserDefaults.standard.stringArray(forKey: key)
        UserDefaults.standard.set(visited, forKey: key)
        // İlk açılışta eski yerler yeni sayılmaz; tek yer varsa o ilk yolculuktur.
        let fresh = seen.map { old in visited.first { !old.contains($0) } } ?? (visited.count == 1 ? visited.first : nil)
        guard let fresh, !reduceMotion else { return }
        freshID = fresh
        Task { @MainActor in
            drops += 1
            try? await Task.sleep(for: .seconds(MP.M.PinBeat.hit))
            MPHaptics.tap()
            MPSound.play(.page)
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
        let visitedCount = all.filter(\.visited).count
        // Menü sayfalarının ortak çatısı (23 Kasım 2026): mor gök, beyaz tanıtım kartı.
        MPSkyPage(title: "Masal haritam", onBack: { app.router.closeKidPage() }) {
            if visitedCount > 0 {
                MPSkyIntro(mascot: .walking, headline: "\(visitedCount) yere gittin",
                           message: "Gittiğin her yer burada. Yeniden gidince seni hatırlarlar.", tone: .green)
            }
        } content: {
            if visitedCount == 0 && hasFinishedStory {
                // Bitmiş masal var ama yeri haritada değil (ör. beş arkadaşın evi,
                // uyku odası): "seni bekliyor" demek yanlış olur (9 Aralık incelemesi).
                MPStateView(mascot: .walking, title: "İlk yolculuğun bitti",
                            message: "Bir macera ya da öğrenme masalında gittiğin yer burada renklenir.") {
                    MPButton(title: "Masal yaz", systemImage: "wand.and.sparkles") { app.startStoryCreation() }
                }
            } else if visitedCount == 0 {
                MPStateView(mascot: .walking, title: "Haritan seni bekliyor",
                            message: "İlk masalını bitirdiğinde gittiğin yer burada renklenir.") {
                    MPButton(title: "Masal yaz", systemImage: "wand.and.sparkles") { app.startStoryCreation() }
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MPSpacing.md),
                                     count: typeSize.isAccessibilitySize ? 1 : 2),
                      spacing: MPSpacing.md) {
                ForEach(all.filter(\.visited)) { place in pin(place) }
            }
            unvisitedWorlds(all.filter { !$0.visited })
        }
        .onAppear(perform: dropFreshPin)
    }

    /// Gidilmemiş yerler tek tek soluk kutular değil, dünya başına tek satır
    /// (9 Aralık incelemesi: on sekiz aynı gri kutu). Yer adları ilk masalla açılır.
    @ViewBuilder
    private func unvisitedWorlds(_ unvisited: [StoryMapPlace]) -> some View {
        let groups = Dictionary(grouping: unvisited) { $0.world }
        let order = unvisited.reduce(into: [MP.World?]()) { if !$0.contains($1.world) { $0.append($1.world) } }
        if !unvisited.isEmpty {
            VStack(alignment: .leading, spacing: MPSpacing.sm) {
                Text("Seni bekleyen yerler").mpText(.section).foregroundStyle(MPColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(order, id: \.self) { world in
                    let count = groups[world]?.count ?? 0
                    HStack(spacing: MPSpacing.md) {
                        MPIconTile(systemImage: world?.icon ?? "mappin", tone: world?.tone ?? .lav, size: 44, filled: false)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: MPSpacing.xxs) {
                            Text(world?.name ?? "Başka yerler").mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                            Text(count == 1 ? "1 yer, henüz gidilmedi" : "\(count) yer, henüz gidilmedi")
                                .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.top, MPSpacing.md)
        }
    }

    @ViewBuilder
    private func pin(_ place: StoryMapPlace) -> some View {
        let tone = place.world?.tone ?? .lav
        do {
            VStack(alignment: .leading, spacing: MPSpacing.xs) {
                if place.id == freshID {
                    MPClock(run: drops, seconds: MP.M.PinBeat.total, waits: true) { t in
                        arrival(place, tone: tone, PinMotion.frame(at: t))
                    }
                } else {
                    illustration(place)
                }
                Text(place.name).mpText(.cardTitle).foregroundStyle(MPColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(place.storyCount == 1 ? "1 masal" : "\(place.storyCount) masal")
                    .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                if !place.friends.isEmpty {
                    Text(place.friends.joined(separator: ", "))
                        .mpText(.footnote).foregroundStyle(MPColor.textSecondary)
                        .lineLimit(2)
                }
            }
            .padding(MPSpacing.md)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .mpKidSurface(tone.soft, edge: tone.edge)
            .accessibilityElement(children: .combine)
        }
    }

    /// Yol noktaları çizilir, iğne saplanır, yer renklenir.
    private func arrival(_ place: StoryMapPlace, tone: MPWorldTone, _ f: PinFrame) -> some View {
        illustration(place)
            .saturation(f.color)
            .overlay {
                GeometryReader { geo in
                    let end = CGPoint(x: geo.size.width * 0.55, y: geo.size.height * 0.55)
                    PinTrail(end: end)
                        .trim(from: 0, to: f.path)
                        .stroke(tone.deep, style: StrokeStyle(lineWidth: MP.S.x1, lineCap: .round, dash: [1, MP.S.x3]))
                    MPIcon("mappin", size: MP.S.x9, weight: .bold)
                        .foregroundStyle(MPColor.actionPrimary)
                        .scaleEffect(x: 1, y: f.scaleY, anchor: .bottom)
                        .position(x: end.x, y: end.y - MP.S.x6)
                        .offset(y: f.lift)
                        .opacity(f.path < 1 ? 0 : 1)
                }
                .opacity(f.marks)
                .accessibilityHidden(true)
            }
    }

    private func illustration(_ place: StoryMapPlace) -> some View {
        // Both catalog entries describe the same Fısıldayan Orman.
        let artID = place.id == "setting_whispering_forest_001" ? "setting_forest_001" : place.id
        return Color.clear
            .aspectRatio(1.25, contentMode: .fit)
            .overlay {
                if let image = UIImage(named: "story_map_\(artID)") {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .saturation(place.visited ? 1 : 0)
                        .opacity(place.visited ? 1 : 0.4)
                } else {
                    MPIconTile(systemImage: place.world?.icon ?? "mappin",
                               tone: place.world?.tone ?? .lav, size: 44, filled: place.visited)
                }
            }
            .accessibilityHidden(true)
    }
}

/// Kartın sol altından yere kıvrılan yol.
private struct PinTrail: Shape {
    let end: CGPoint
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addCurve(to: end, control1: CGPoint(x: rect.width * 0.35, y: rect.height * 1.05),
                   control2: CGPoint(x: rect.width * 0.1, y: rect.height * 0.5))
        return p
    }
}
