import Foundation

/// Yorganı ört: çocuk yorganı çeker, sonra feneri söndürür. Ses ve kutlama yok.
struct NightGame: Equatable {
    private(set) var isCovered = false
    private(set) var isLampOut = false

    /// Bu kadar çekilen yorgan kendisi örtülür; azı geri düşer.
    static let enough: Double = 0.35

    mutating func release(pulled: Double) {
        if pulled >= Self.enough { isCovered = true }
    }

    mutating func tapBlanket() { isCovered = true }

    mutating func putOutLamp() {
        if isCovered { isLampOut = true }
    }

    /// Bekleyen çocukta yorgan kendiliğinden örtülür. Feneri hep çocuk söndürür: okuyucuyu o kapatır.
    mutating func help() { isCovered = true }
}

/// Yorganın yeri: parmağın altında, ya da bırakıldığı yerden sonuna giderken.
struct EndingCover: Equatable {
    /// Parmak çekerken 0...1.
    var held: Double?
    var from = 0.0
    var to = 0.0
    var since: Date?

    static let seconds: Double = 1.25

    func value(at now: Date, lively: Bool) -> Double {
        if let held { return min(1, max(0, held)) }
        guard lively, let since else { return to }
        let u = min(1, max(0, now.timeIntervalSince(since) / Self.seconds))
        return from + (to - from) * u * u * (3 - 2 * u)
    }

    /// Bırakıldı: bulunduğu yerden örtülür ya da geri düşer.
    mutating func settle(covered: Bool, at now: Date) {
        from = value(at: now, lively: true)
        held = nil
        to = covered ? 1 : 0
        since = now
    }
}
