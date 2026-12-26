import StoryEngine

/// Masalın sonundaki tek kısa oyun (karar: 25 Aralık 2026, Batuhan: her masalın sonunda
/// bir oyun olsun). Hangi masala hangisi: `docs/superpowers/specs/2026-12-25-masal-oyunlari-design.md`.
enum StoryGame: String, CaseIterable, Equatable {
    /// Yol işareti: iki tahta yerine konur.
    case sign
    /// Damla: taşta beklenir.
    case drop
    /// Tık sesi nereden?
    case knock
    /// İki yandan bak.
    case twoSides
    /// Adım adım.
    case steps
    /// Geldiğin yol.
    case retrace
    /// Kâğıt sahne: çocuk masalı kendisi anlatır. Eşleşmesi olmayan her masalın oyunu.
    case paperStage
    /// Yorganı ört: uykuda.
    case blanket

    /// Yazılmış oyunlar. Kalanların masallarında o zamana kadar Kâğıt sahne çıkar.
    static let built: Set<StoryGame> = [.sign, .drop, .paperStage, .blanket]

    /// Gündüz tablosu: önce kitabın yapısı (Patikadaşlar, "A2"), sonra motorun ailesi.
    static func wanted(blueprintID: String?, family: NarrativeFamily?) -> StoryGame {
        switch blueprintID {
        case "A2": return .sign
        case "L3": return .drop
        case "L1": return .knock
        case "L2": return .twoSides
        case "A1": return .steps
        case "A3": return .retrace
        default: break
        }
        switch family {
        case .appeal: return .sign
        case .charge: return .drop
        case .unexplained: return .knock
        case .misreading: return .twoSides
        case .threshold: return .steps
        case .absence: return .retrace
        case nil: return .paperStage
        }
    }

    /// Çocuğun önüne gelecek oyun; hiçbir masal oyunsuz kalmaz.
    static func pick(blueprintID: String?, family: NarrativeFamily?, night: Bool) -> StoryGame {
        if night { return .blanket }
        let game = wanted(blueprintID: blueprintID, family: family)
        return built.contains(game) ? game : .paperStage
    }
}

/// Oyunun okuyucuya haberi: süre buna göre sayılır.
enum GameEvent { case started, finished, left }
