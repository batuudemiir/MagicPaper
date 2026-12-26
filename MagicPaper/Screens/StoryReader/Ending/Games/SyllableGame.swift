import Foundation

/// Heceden köprü: kelimenin heceleri taş olur, çocuk sırayla suya koyar, arkadaş geçer.
struct SyllableGame: Equatable {
    let words: [[String]]
    let seed: Int
    private(set) var index = 0
    /// Suya konan taşlar, konuş sırasıyla.
    private(set) var placed: [Int] = []

    init(words: [String], seed: Int) {
        // Kısa kelime önce.
        self.words = words.map(TurkishSyllables.split).sorted { $0.count < $1.count }
        self.seed = seed
    }

    var syllables: [String] { words[index] }
    var isWordDone: Bool { placed.count == syllables.count }
    var isLast: Bool { index == words.count - 1 }
    var isDone: Bool { isLast && isWordDone }

    /// Tepsideki sıra: taşın yeri. Kelimenin kendi sırasıyla gelmez.
    var tray: [Int] {
        let n = syllables.count, turn = 1 + abs(seed % (n - 1))
        return (0..<n).map { ($0 + turn) % n }
    }

    /// Sıradaki hecenin taşı; aynı hece iki kez geçiyorsa ("gaga") ilki.
    var next: Int? {
        guard !isWordDone else { return nil }
        return syllables.indices.first { !placed.contains($0) && syllables[$0] == syllables[placed.count] }
    }

    /// Doğru taşsa yerine oturur. Oturmuş taşta `nil`.
    mutating func put(_ stone: Int) -> Bool? {
        guard !isWordDone, syllables.indices.contains(stone), !placed.contains(stone) else { return nil }
        guard syllables[stone] == syllables[placed.count] else { return false }
        placed.append(stone)
        return true
    }

    mutating func nextWord() {
        guard isWordDone, !isLast else { return }
        index += 1
        placed = []
    }
}
