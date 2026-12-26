import Foundation
import StoryEngine

/// Masalın sonundaki tek kısa oyun (karar: 25 Aralık 2026, Batuhan: her masalın sonunda
/// bir oyun olsun; 26 Aralık: on yeni oyun, "Tık sesi" çıktı). Hangi masala hangisi:
/// `docs/superpowers/specs/2026-12-26-yeni-masal-oyunlari-design.md`.
enum StoryGame: String, CaseIterable, Equatable, Codable {
    /// Yol işareti: iki tahta yerine konur.
    case sign
    /// Damla: taşta beklenir.
    case drop
    /// İki yandan bak.
    case twoSides
    /// Adım adım.
    case steps
    /// Geldiğin yol.
    case retrace
    /// Zil ezgisi.
    case bells
    /// Duvardaki gölge.
    case shadow
    /// Kelebeğin kanadı.
    case butterfly
    /// Böğürtlen sofrası.
    case sharing
    /// Önce ne oldu? Masalın kendi resimleriyle.
    case order
    /// Heceden köprü. Masalın yeni kelimesiyle.
    case syllables
    /// Kâğıt sahne: çocuk masalı kendisi anlatır. Her masala, her yaşa uyar.
    case paperStage
    /// Yorganı ört: uykuda.
    case blanket
    /// Yıldızları uyut: uykuda.
    case stars

    /// Yazılmış oyunlar; öbürleri hiçbir masala seçilmez.
    static let built: Set<StoryGame> = [.sign, .drop, .twoSides, .steps, .retrace, .bells, .shadow, .paperStage, .blanket]

    var isNight: Bool { self == .blanket || self == .stars }

    // MARK: - Masalın kendi oyunu

    /// Patikadaşlar kitabının yapısına göre oyunu.
    private static let friends: [String: StoryGame] = ["A1": .steps, "A2": .sign, "A3": .retrace,
                                                       "L1": .bells, "L2": .twoSides, "L3": .drop]

    static func isFriendsBook(_ blueprintID: String?) -> Bool { blueprintID.map { friends[$0] != nil } ?? false }

    /// Önce kitabın yapısı (Patikadaşlar, "A2"), sonra motorun ailesi. `nil`: havuzdan gelir.
    static func own(blueprintID: String?, family: NarrativeFamily?) -> StoryGame? {
        if let blueprintID, let game = friends[blueprintID] { return game }
        switch family {
        case .appeal: return .sign
        case .charge: return .drop
        case .unexplained: return .shadow
        case .misreading: return .twoSides
        case .threshold: return .steps
        case .absence: return .retrace
        case nil: return nil
        }
    }

    // MARK: - Havuz

    /// Kendi oyunu olmayan masala uyanlar. Yaş bilinmiyorsa yalnız her yaşa uyanlar;
    /// Kâğıt sahne hep vardır, hiçbir masal oyunsuz kalmaz.
    static func pool(age: Int?, pictures: Int = 0, hasWord: Bool = false) -> [StoryGame] {
        var games: [StoryGame] = [.butterfly]
        if let age {
            if (3...7).contains(age) { games.append(.sharing) }
            if age >= 4 { games.append(.bells) }
            if age >= 5 { games.append(.shadow) }
            if age >= 4, pictures >= 3 { games.append(.order) }
            if age >= 5, hasWord { games.append(.syllables) }
        }
        return games.filter(built.contains) + [.paperStage]
    }

    // MARK: - Seçim

    /// Kendi oyunu bu kadar son masaldan birinde geldiyse yerine havuzdan seçilir.
    static let rest = 3

    /// Gündüz oyunu. `keepsOwn`: Patikadaşlar kitabı, oyunu o masalın işidir.
    static func day(own: StoryGame?, keepsOwn: Bool, pool: [StoryGame], story: UUID, history: StoryGameHistory) -> StoryGame {
        let own = own.flatMap { built.contains($0) ? $0 : nil }
        let before = history.days.last { $0.story == story }?.game
        if let own, keepsOwn {
            // Yeniden okunan kitapta kendi oyunu ile "Önce ne oldu?" sırayla gelir.
            return before == own && pool.contains(.order) ? .order : own
        }
        if let before, before == own || pool.contains(before) { return before }
        if let own, !history.days.suffix(rest).contains(where: { $0.game == own }) { return own }
        return leastSeen(of: pool.isEmpty ? [.paperStage] : pool, story: story, history: history)
    }

    /// Uykuda Yorganı ört ile Yıldızları uyut sırayla gelir.
    static func night(history: StoryGameHistory) -> StoryGame {
        history.nights.last?.game == .blanket && built.contains(.stars) ? .stars : .blanket
    }

    /// En uzun süredir görülmeyen; hiç görülmemişler arasında masalın kimliği seçer.
    private static func leastSeen(of pool: [StoryGame], story: UUID, history: StoryGameHistory) -> StoryGame {
        let fresh = pool.filter { game in !history.days.contains { $0.game == game } }
        guard fresh.isEmpty else {
            let bytes = withUnsafeBytes(of: story.uuid) { $0.reduce(0) { $0 + Int($1) } }
            return fresh[bytes % fresh.count]
        }
        func last(_ game: StoryGame) -> Int { history.days.lastIndex { $0.game == game } ?? -1 }
        return pool.min { last($0) < last($1) } ?? .paperStage
    }
}

/// Oyunun okuyucuya haberi: süre buna göre sayılır.
enum GameEvent { case started, finished, left }
