import Foundation

/// Damla: çocuk parmağını taşta tutup üç damlayı bekler. Parmak kalkınca damla olduğu
/// yerde durur, hiçbir şey kaybolmaz.
struct DropGame: Equatable {
    /// Üç damlanın süreleri, saniye; toplam 24.
    let waits: [Double]
    private(set) var fallen = 0
    /// Asılı damla, 0...1.
    private(set) var growth = 0.0
    private(set) var isWaiting = false
    /// Kısa dokunuşla başladı: parmak kalksa da bekler.
    private(set) var isLocked = false
    /// Yeni damla görünmeden önce kalan ara.
    private var pause = 0.0
    private var pressedAt: Double?
    /// Bu basış kilidi açtı: parmak kalkınca yeniden kilitlenmez.
    private var unlocked = false

    static let shortTap: Double = 0.35
    static let gap: Double = 1.1

    init(seed: Int) { waits = [[6, 8, 10], [8, 6, 10], [7, 9, 8]][abs(seed % 3)] }

    var isDone: Bool { fallen == waits.count }

    mutating func press(at t: Double) {
        guard !isDone, pressedAt == nil else { return }
        pressedAt = t
        unlocked = isLocked
        isWaiting = !isLocked
        isLocked = false
    }

    mutating func release(at t: Double) {
        guard let start = pressedAt else { return }
        pressedAt = nil
        guard !isDone, isWaiting else { return }
        isLocked = t - start < Self.shortTap && !unlocked
        isWaiting = isLocked
    }

    /// Basılı tutamayan ve VoiceOver kullanan çocuk için tek düğme.
    mutating func toggle() {
        guard !isDone else { return }
        isWaiting.toggle()
        isLocked = isWaiting
    }

    /// Zaman geçti; bu anda bir damla düştüyse `true`.
    mutating func advance(_ dt: Double) -> Bool {
        guard isWaiting, !isDone, dt > 0 else { return false }
        if pause > 0 {
            pause -= dt
            return false
        }
        growth += dt / waits[fallen]
        guard growth >= 1 else { return false }
        growth = 0
        fallen += 1
        pause = Self.gap
        if isDone { (isWaiting, isLocked) = (false, false) }
        return true
    }
}
