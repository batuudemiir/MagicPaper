import Foundation

/// Geldiğin yol: üç işaretin yanından geçilir, mendil düşer. Dönerken her ayrımda gelirken
/// görülen işaret seçilir. 3-4 yaşta tek ayrım var.
struct RetraceGame: Equatable {
    enum Mark: String, CaseIterable { case root, stone, nest, sign, mushroom }
    enum Phase: Equatable { case walking, noticing, choosing, done }

    /// Gidişte görülenler, sırayla.
    static let seen: [Mark] = [.root, .stone, .nest]

    /// Dönüşteki ayrımlar: soldaki ve sağdaki işaret.
    let forks: [[Mark]]
    private(set) var phase = Phase.walking
    /// Yanında durulan işaret; -1 yola çıkılmadı.
    private(set) var at = -1
    private(set) var fork = 0
    /// Bu ayrımda bakılıp dönülen öbür yol.
    private(set) var tried: Mark?

    init(seed: Int, age: Int?) {
        let forks: [[Mark]] = [[.sign, .stone], [.root, .mushroom]]
        let chosen = (age ?? 5) < 5 ? [forks[1]] : forks
        self.forks = seed.isMultiple(of: 2) ? chosen : chosen.map { $0.reversed() }
    }

    var next: Mark? { phase == .walking ? Self.seen[at + 1] : nil }
    var right: Mark? { phase == .choosing ? forks[fork].first(where: Self.seen.contains) : nil }
    var isDone: Bool { phase == .done }

    mutating func walk() -> Mark? {
        guard let next else { return nil }
        at += 1
        if at == Self.seen.count - 1 { phase = .noticing }
        return next
    }

    /// Mendilin düştüğü anlaşıldı, dönülür.
    mutating func turnBack() {
        if phase == .noticing { phase = .choosing }
    }

    /// Gelirken görülen işaretse yol sürer; değilse geri dönülür, öbürü kalır.
    mutating func choose(_ mark: Mark) -> Bool? {
        guard phase == .choosing, forks[fork].contains(mark), mark != tried else { return nil }
        guard mark == right else {
            tried = mark
            return false
        }
        tried = nil
        if fork + 1 < forks.count { fork += 1 } else { phase = .done }
        return true
    }
}
