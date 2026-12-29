import Foundation

/// Önce ne oldu? Masalın üç resmi ipe asılır. Üçü de asılınca sıraya bakılır.
struct OrderGame: Equatable {
    enum Outcome: Equatable { case hung, mixed, done }

    static let count = 3

    /// Tepsideki yer: `tray[card]`.
    let tray: [Int]
    /// İpteki yerlerde duran kartlar; kartın numarası doğru yeridir.
    private(set) var line: [Int?] = Array(repeating: nil, count: OrderGame.count)

    init(seed: Int) {
        let orders = [[1, 2, 0], [2, 0, 1], [2, 1, 0], [0, 2, 1]]
        tray = orders[(seed % orders.count + orders.count) % orders.count]
    }

    var isFull: Bool { !line.contains(nil) }
    var isDone: Bool { line == (0..<Self.count).map { $0 } }
    var free: Int? { line.firstIndex { $0 == nil } }
    func slot(of card: Int) -> Int? { line.firstIndex { $0 == card } }

    /// Dolu yere asılan kart, oradakiyle yer değiştirir.
    mutating func hang(_ card: Int, at slot: Int) -> Outcome? {
        guard !isFull, (0..<Self.count).contains(card), line.indices.contains(slot), line[slot] != card else { return nil }
        let from = self.slot(of: card), other = line[slot]
        if let from { line[from] = other }
        line[slot] = card
        return isDone ? .done : isFull ? .mixed : .hung
    }

    mutating func takeDown(_ card: Int) {
        guard !isFull, let slot = slot(of: card) else { return }
        line[slot] = nil
    }

    /// Yerinde olmayanlar tepsiye iner.
    mutating func dropMisplaced() {
        guard isFull else { return }
        for slot in line.indices where line[slot] != slot { line[slot] = nil }
    }

    /// Sıradaki doğru kart ve yeri.
    var next: Int? { line.indices.first { line[$0] != $0 } }

    mutating func help() -> Outcome? {
        guard !isFull, let next else { return nil }
        return hang(next, at: next)
    }

    /// Okunan masaldan baştan, ortadan, sondan üç sayfa; aynı resim iki kez gelmez.
    /// `keys`: her sayfanın resmi, resimsizse `nil`.
    static func pages(from keys: [String?]) -> [Int] {
        var seen = Set<String>()
        let pages = keys.indices.filter { i in keys[i].map { seen.insert($0).inserted } ?? false }
        guard pages.count >= count else { return [] }
        return [pages[0], pages[pages.count / 2], pages[pages.count - 1]]
    }
}
