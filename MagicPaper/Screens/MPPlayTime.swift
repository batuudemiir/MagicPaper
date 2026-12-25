import Foundation

/// Bugün masal oyununda geçen süre, çocuk başına (25 Aralık 2026). Günlük sınırdan
/// düşer ama okuma sayılmaz: okuma dakikası ve okuma günü `MPStreak`'tedir.
enum MPPlayTime {
    static let keyPrefix = "mp_playTime_"

    static func seconds(for child: UUID?, defaults: UserDefaults = .standard, now: Date = Date(),
                        calendar: Calendar = .current) -> Double {
        guard let saved = defaults.dictionary(forKey: key(child)),
              let day = saved["day"] as? Date, calendar.isDate(day, inSameDayAs: now) else { return 0 }
        return saved["seconds"] as? Double ?? 0
    }

    static func add(_ seconds: Double, for child: UUID?, defaults: UserDefaults = .standard, now: Date = Date(),
                    calendar: Calendar = .current) {
        guard seconds >= 1 else { return }
        let total = self.seconds(for: child, defaults: defaults, now: now, calendar: calendar) + seconds
        defaults.set(["day": now, "seconds": total] as [String: Any], forKey: key(child))
    }

    static func erase(for child: UUID, in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: key(child))
    }

    private static func key(_ child: UUID?) -> String { keyPrefix + (child?.uuidString ?? "device") }
}

/// Okuyucunun saati: aynı anda ya okuma ya oyun sayılır, ikisi birden değil.
struct ReaderClock {
    enum Activity { case reading, playing }

    private(set) var activity: Activity?
    private var since = Date.distantPast

    mutating func start(_ activity: Activity, at now: Date) {
        self.activity = activity
        since = now
    }

    /// Duran işin süresi; saat zaten duruyorsa `nil`.
    mutating func stop(at now: Date) -> (activity: Activity, seconds: Double)? {
        guard let activity else { return nil }
        self.activity = nil
        return (activity, max(0, now.timeIntervalSince(since)))
    }

    /// Süren okumanın henüz yazılmamış süresi.
    func unsavedReading(at now: Date) -> Double {
        activity == .reading ? max(0, now.timeIntervalSince(since)) : 0
    }
}

/// Günün süresi oyun oynanırken dolarsa oyun yarıda kesilmez.
enum LimitDuringGame {
    /// Oyunun tamamlanması için verilen en uzun süre, saniye.
    static let grace: Double = 120

    enum Answer { case endNow, wait, letFinish }

    /// `overBy`: sınır dolalı kaç saniye oldu.
    static func answer(playing: Bool, finished: Bool, overBy: Double) -> Answer {
        if finished { return .letFinish }
        return playing && overBy < grace ? .wait : .endNow
    }
}
