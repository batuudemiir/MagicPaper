import SwiftUI

/// Bu masalın bitişiyle gelen nadir an. Aynı ekranda en çok bir tanesi:
/// seri, sonra ellinci masal; rozet ve kat ondan sonra kazanılanlar sırasında durur.
enum MPMilestone: Equatable {
    /// Serinin adı ve bölümlerin kapakları, birinciden sona.
    case series(title: String, covers: [MPBookCover.Art])
    case fiftieth(covers: [MPBookCover.Art])

    static let fiftiethCount = 50
    private static func fiftiethKey(_ child: UUID) -> String { "mp_fiftiethSeen_" + child.uuidString }

    /// `story` okuyucu açıldığındaki hâlidir: o an bitmişse bu bir tekrar okumadır.
    @MainActor
    static func reached(by story: Story, stories: [Story],
                        defaults: UserDefaults = .standard) -> MPMilestone? {
        guard !story.isFinished, let child = story.childProfileID else { return nil }
        let series = SeriesManager.shared
        // Önce seri aranır: serisiz masalda "Devam ettir" sorusunun kataloğu burada okunmaz.
        if let done = series.series(containing: story), series.endingState(for: story, atEnd: true) == .completed {
            let ids = [done.firstStoryID] + done.episodes.compactMap(\.storyID)
            let covers = ids.compactMap { id in stories.first { $0.id == id } }.map(LibraryShelfModel.coverArt)
            return .series(title: done.firstStoryTitle, covers: covers)
        }
        // Yalnızca kitaplıktaki masal sayılır: açık klasik ya da silinmiş kitap ellinciyi tetiklemez.
        guard stories.contains(where: { $0.id == story.id }) else { return nil }
        let others = stories.filter { $0.id != story.id && $0.childProfileID == child && $0.isFinished }
        guard others.count + 1 == fiftiethCount, !defaults.bool(forKey: fiftiethKey(child)) else { return nil }
        defaults.set(true, forKey: fiftiethKey(child))
        return .fiftieth(covers: (others.suffix(4) + [story]).map(LibraryShelfModel.coverArt))
    }
}
