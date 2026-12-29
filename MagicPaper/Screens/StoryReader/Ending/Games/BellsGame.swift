import Foundation

/// Zil ezgisi: arkadaş 2, 3 ve 4 sesli ezgi çalar, çocuk tekrarlar; sonunda kendi ezgisini
/// kurar. Başka zil "yanlış" değildir: ezgi bir daha çalınır. 0 büyük ve kalın, 2 küçük ve ince.
struct BellsGame: Equatable {
    enum Phase: Equatable { case listening, playing, own, done }
    enum Answer: Equatable { case ignored, heard, tuneDone, again, note, ownDone }

    static let bells = 3
    /// Çocuğun kendi ezgisi bu kadar ses.
    static let ownLength = 6

    let tunes: [[Int]]
    private(set) var round = 0
    private(set) var phase = Phase.listening
    /// Bu turda sırasıyla çalınan sesler.
    private(set) var heard = 0
    /// Bu turda ezgi yeniden çalındı: sıradaki zil gösterilir.
    private(set) var showsNext = false
    private(set) var own: [Int] = []

    init(seed: Int) {
        tunes = seed.isMultiple(of: 2) ? [[0, 2], [0, 1, 2], [2, 1, 0, 1]] : [[2, 0], [1, 0, 2], [0, 2, 1, 2]]
    }

    var tune: [Int] { tunes[min(round, tunes.count - 1)] }
    var next: Int? { phase == .playing ? tune[heard] : nil }
    var isDone: Bool { phase == .done }

    /// Arkadaş ezgiyi çaldı, sıra çocukta.
    mutating func listened() {
        guard phase == .listening else { return }
        phase = .playing
        heard = 0
    }

    mutating func ring(_ bell: Int) -> Answer {
        switch phase {
        case .listening, .done: return .ignored
        case .own:
            own.append(bell)
            guard own.count == Self.ownLength else { return .note }
            phase = .done
            return .ownDone
        case .playing:
            guard bell == tune[heard] else {
                phase = .listening
                showsNext = true
                return .again
            }
            heard += 1
            guard heard == tune.count else { return .heard }
            round += 1
            showsNext = false
            phase = round < tunes.count ? .listening : .own
            return .tuneDone
        }
    }

    /// Uzun bekleyen çocuğun kısa ezgisi de ezgidir. Hiç çalmadıysa beklenir.
    mutating func endOwn() -> Bool {
        guard phase == .own, !own.isEmpty else { return false }
        phase = .done
        return true
    }
}
