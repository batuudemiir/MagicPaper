import Foundation

/// `Documents/StoryEngine/Games/<çocuk>.json`. Okunamayan dosya boş geçmiştir: oyun yine gelir.
struct StoryGameHistoryStore {
    private let subdirectory: String

    init(subdirectory: String = "Games") { self.subdirectory = subdirectory }

    private func url(for child: UUID) -> URL? {
        StoryEngineStorage.directory(subdirectory)?.appendingPathComponent("\(child.uuidString).json")
    }

    func history(for child: UUID) -> StoryGameHistory {
        guard let url = url(for: child), let data = try? Data(contentsOf: url),
              let found = try? StoryEngineStorage.makeDecoder().decode(StoryGameHistory.self, from: data) else { return StoryGameHistory() }
        return found
    }

    func record(_ game: StoryGame, story: UUID, for child: UUID) {
        guard let url = url(for: child) else { return }
        var history = history(for: child)
        history.add(game, story: story)
        // Yazılamazsa yalnızca sıradaki oyun yinelenebilir.
        if let data = try? StoryEngineStorage.makeEncoder().encode(history) { try? StoryEngineStorage.write(data, to: url) }
    }

    /// Profil silinince.
    func delete(for child: UUID) {
        if let url = url(for: child) { try? FileManager.default.removeItem(at: url) }
    }

    /// "Tüm verileri sil": klasörün tamamı.
    func eraseAll() {
        if let folder = StoryEngineStorage.directory(subdirectory) { try? FileManager.default.removeItem(at: folder) }
    }
}
