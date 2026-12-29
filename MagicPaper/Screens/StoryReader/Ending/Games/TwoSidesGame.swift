import Foundation

/// İki yandan bak: dalın altındaki şey bir yandan ince uç, öbür yandan kıvrım görünür.
/// İki görüntü birleşince tek yaprak çıkar.
struct TwoSidesGame: Equatable {
    enum Side: CaseIterable { case left, right }

    /// -1 sağ yanı, 1 sol yanı gösterir.
    private(set) var turn = 0.0
    private(set) var seen: Set<Side> = []
    /// Resimler yan yana geldi, birleştirilebilir.
    private(set) var isPairing = false
    private(set) var isDone = false

    /// Bu kadar çevrilince o yan görülmüş sayılır.
    static let enough = 0.86

    var next: Side { seen.contains(.left) ? .right : .left }
    var hasBoth: Bool { seen.count == Side.allCases.count }

    /// Yeni bir yan göründüyse onu verir.
    mutating func turn(to value: Double) -> Side? {
        guard !hasBoth else { return nil }
        turn = min(1, max(-1, value))
        let side: Side? = turn > Self.enough ? .left : turn < -Self.enough ? .right : nil
        guard let side, seen.insert(side).inserted else { return nil }
        return side
    }

    mutating func look(_ side: Side) -> Side? { turn(to: side == .left ? 1 : -1) }

    mutating func pair() {
        guard hasBoth else { return }
        isPairing = true
        turn = 0
    }

    mutating func join() {
        if isPairing { isDone = true }
    }
}
