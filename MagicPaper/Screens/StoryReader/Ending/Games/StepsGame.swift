import Foundation

/// Adım adım: ağaca yedi taş var. Yakın, orta ya da uzak taş seçilir, hepsi olur.
struct StepsGame: Equatable {
    static let stones = 7
    static let longest = 3

    private(set) var at = 0
    /// Basılan taşlar, sırayla.
    private(set) var path: [Int] = []

    var steps: Int { path.count }
    var isDone: Bool { at == Self.stones }
    /// Şimdi basılabilecek taşlar.
    var choices: ClosedRange<Int>? { isDone ? nil : (at + 1)...min(at + Self.longest, Self.stones) }

    /// Kaç taş ilerlediyse onu verir.
    mutating func step(to stone: Int) -> Int? {
        guard let choices, choices.contains(stone) else { return nil }
        let long = stone - at
        at = stone
        path.append(stone)
        return long
    }

    mutating func help() -> Int? { step(to: at + 1) }
}
