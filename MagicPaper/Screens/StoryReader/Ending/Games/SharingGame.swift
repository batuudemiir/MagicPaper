import Foundation

/// Böğürtlen sofrası: altı böğürtlen üç tabağa, sonra dört böğürtlen dört tabağa eşit bölünür.
struct SharingGame: Equatable {
    enum Outcome: Equatable {
        /// Konan tabaktaki sayı.
        case placed(Int)
        /// Kâse boş ama tabaklar eşit değil; en az olan tabak.
        case uneven(least: Int)
        case equal
    }

    static let rounds = [(seats: 3, berries: 6), (seats: 4, berries: 4)]

    private(set) var round = 0
    /// Her böğürtlenin tabağı; kâsedeyse `nil`.
    private(set) var berries: [Int?] = Array(repeating: nil, count: 6)

    var seats: Int { Self.rounds[round].seats }
    var isLast: Bool { round == Self.rounds.count - 1 }
    var isEqual: Bool { !berries.contains(nil) && Set((0..<seats).map(count)).count == 1 }
    var isDone: Bool { isLast && isEqual }

    func count(_ seat: Int) -> Int { berries.filter { $0 == seat }.count }

    /// Kâsenin en üstündeki.
    var top: Int? { berries.lastIndex { $0 == nil } }
    func top(of seat: Int) -> Int? { berries.lastIndex { $0 == seat } }

    private var least: Int { (0..<seats).min { count($0) < count($1) } ?? 0 }
    private var most: Int { (0..<seats).max { count($0) < count($1) } ?? 0 }

    mutating func put(_ berry: Int, on seat: Int) -> Outcome? {
        guard !isEqual, berries.indices.contains(berry), (0..<seats).contains(seat), berries[berry] != seat else { return nil }
        berries[berry] = seat
        if isEqual { return .equal }
        return berries.contains(nil) ? .placed(count(seat)) : .uneven(least: least)
    }

    /// Kâseye geri döner.
    mutating func takeBack(_ berry: Int) -> Bool {
        guard !isEqual, berries.indices.contains(berry), berries[berry] != nil else { return false }
        berries[berry] = nil
        return true
    }

    /// Bekleyen çocukta: azı olana kâseden, kâse boşsa çoğu olandan bir tane.
    mutating func help() -> Outcome? {
        guard let berry = top ?? top(of: most) else { return nil }
        return put(berry, on: least)
    }

    /// Yeni arkadaş gelir, kâse yeniden dolar.
    mutating func nextRound() {
        guard isEqual, !isLast else { return }
        round += 1
        berries = Array(repeating: nil, count: Self.rounds[round].berries)
    }
}
