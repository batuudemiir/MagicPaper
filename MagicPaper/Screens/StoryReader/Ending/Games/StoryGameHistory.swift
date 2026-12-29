import Foundation

/// Bir çocuğa hangi masalın sonunda hangi oyunun geldiği, eskiden yeniye. Yalnız sıradaki
/// oyunu seçmek için; cihazdan çıkmaz, puan ya da süre tutmaz.
struct StoryGameHistory: Codable, Equatable {
    struct Entry: Codable, Equatable {
        let story: UUID
        let game: StoryGame
    }

    private(set) var entries: [Entry] = []

    var days: [Entry] { entries.filter { !$0.game.isNight } }
    var nights: [Entry] { entries.filter(\.game.isNight) }

    /// Kaç masal geriye kadar tutulur.
    static let limit = 300

    init() {}

    mutating func add(_ game: StoryGame, story: UUID) {
        entries.append(Entry(story: story, game: game))
        entries.removeFirst(max(0, entries.count - Self.limit))
    }

    /// Artık olmayan bir oyunun satırı atlanır, geçmişin geri kalanı durur.
    init(from decoder: Decoder) throws {
        struct Row: Decodable { let story: UUID?, game: String? }
        let box = try decoder.container(keyedBy: CodingKeys.self)
        entries = (try box.decodeIfPresent([Row].self, forKey: .entries) ?? []).compactMap { row in
            guard let story = row.story, let game = row.game.flatMap(StoryGame.init(rawValue:)) else { return nil }
            return Entry(story: story, game: game)
        }
    }

    private enum CodingKeys: String, CodingKey { case entries }
}
