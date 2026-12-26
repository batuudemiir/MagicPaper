import Foundation

/// Yıldızları uyut: beş yıldız dokundukça gözünü kapatır. Ses ve kutlama yok.
struct StarsGame: Equatable {
    static let count = 5

    /// Uyuyan yıldızlar, uyuma sırasıyla.
    private(set) var asleep: [Int] = []

    var isDone: Bool { asleep.count == Self.count }

    /// Yıldızın kaçıncı uyuduğu, 1'den.
    func order(of star: Int) -> Int? { asleep.firstIndex(of: star).map { $0 + 1 } }

    mutating func close(_ star: Int) {
        guard (0..<Self.count).contains(star), !asleep.contains(star) else { return }
        asleep.append(star)
    }

    /// Dokunulmayan yıldız kendi uyur.
    mutating func help() {
        if let star = (0..<Self.count).first(where: { !asleep.contains($0) }) { close(star) }
    }
}
