import Foundation

/// Duvardaki gölge: fener yaklaştıkça gölge büyür. Boyu uzaklıkla gerçekten orantılı.
struct ShadowGame: Equatable {
    /// Gölgenin oturacağı boylar, kuklanın boyuna oran; sırası her okumada değişir.
    let targets: [Double]
    private(set) var round = 0
    /// Fenerin yeri: 0 uzakta, 1 kuklanın dibinde.
    private(set) var lamp = 0.45
    /// Gölge bu turun çizgisine oturdu.
    private(set) var isSettled = false
    private(set) var isDone = false

    static let far = 3.2, near = 0.55
    /// Bu kadar yakın bırakılan gölge oturur.
    static let reach = 0.2

    init(seed: Int) { targets = seed.isMultiple(of: 2) ? [2.35, 1.42] : [1.42, 2.35] }

    static func size(lamp: Double) -> Double { 1 + 1 / (far + (near - far) * lamp) }
    static func lamp(for size: Double) -> Double { (far - 1 / (size - 1)) / (far - near) }

    var size: Double { Self.size(lamp: lamp) }
    var target: Double { targets[round] }
    /// Bu tur gölge büyük mü isteniyor.
    var wantsBig: Bool { target > 1.9 }

    mutating func move(to place: Double) {
        guard !isSettled, !isDone else { return }
        lamp = min(1, max(0, place))
    }

    /// Fener bırakıldı; gölge çizgiye yakınsa oturur.
    mutating func release() -> Bool {
        guard !isSettled, !isDone, abs(size - target) < Self.reach else { return false }
        settle()
        return true
    }

    /// Küçük adım (VoiceOver); çizgiyi atlamaz, üstünde durur.
    mutating func step(_ by: Double) -> Bool {
        guard !isSettled, !isDone else { return false }
        let goal = Self.lamp(for: target), next = min(1, max(0, lamp + by))
        lamp = (lamp - goal) * (next - goal) <= 0 ? goal : next
        return release()
    }

    mutating func help() {
        guard !isSettled, !isDone else { return }
        settle()
    }

    private mutating func settle() {
        lamp = Self.lamp(for: target)
        isSettled = true
    }

    /// Sıradaki çizgi; kalmadıysa oyun biter.
    mutating func advance() {
        guard isSettled, !isDone else { return }
        if round + 1 < targets.count {
            round += 1
            isSettled = false
        } else {
            isDone = true
        }
    }
}
