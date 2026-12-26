import Foundation

// Yeni ana sayfanın kararları (26 Aralık 2026, Batuhan). Saf: servis okumaz, saat verilir.

extension HomeScenePhase {
    /// `MP.C.Meadow` dizilerindeki yeri.
    var index: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}

/// Günün konuğu: beşliden biri, gün boyu aynı, ertesi gün sıradaki.
enum HomeGuest {
    /// - Parameter friends: bu çocuğa masal yazılabilen arkadaşlar; boşsa konuk yok.
    /// - Parameter childID: kardeşler aynı gün aynı konukla başlamasın diye sırayı kaydırır.
    static func ofTheDay(_ friends: [WorldFriend], childID: UUID?, on date: Date,
                         calendar: Calendar = .current) -> WorldFriend? {
        guard !friends.isEmpty else { return nil }
        let start = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let day = calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: date)).day ?? 0
        let shift = childID.map { id in withUnsafeBytes(of: id.uuid) { $0.reduce(0) { $0 + Int($1) } } } ?? 0
        let index = (day + shift) % friends.count
        return friends[index < 0 ? index + friends.count : index]
    }
}

/// "Devam et": yarım kitaplar ve süren seri tek listede.
enum HomeContinue {
    enum Row: Hashable { case book(UUID), series }

    /// Ana sayfada en çok iki satır; gerisi Kitaplık'ta.
    static let limit = 2

    /// Bölümü hazır seri hep listededir; bekleyen seri yalnızca yer kalırsa.
    /// - Parameter seriesReady: `nil` süren seri yok.
    static func rows(books: [UUID], seriesReady: Bool?, limit: Int = HomeContinue.limit) -> [Row] {
        var rows = books.map(Row.book)
        if let seriesReady { rows.insert(.series, at: seriesReady ? min(1, rows.count) : rows.count) }
        return Array(rows.prefix(limit))
    }
}

/// "Bir masal seç": haftanın seçkisi ve Originals tek rafta, bir ondan bir ondan.
enum HomeShelf {
    static let limit = 10

    static func mix<Item: Identifiable>(_ picks: [Item], _ originals: [Item], hiding hidden: Set<Item.ID> = [],
                                        limit: Int = HomeShelf.limit) -> [Item] {
        var seen = hidden
        var shelf: [Item] = []
        for i in 0..<max(picks.count, originals.count) {
            for list in [picks, originals] where i < list.count && seen.insert(list[i].id).inserted {
                shelf.append(list[i])
            }
        }
        return Array(shelf.prefix(limit))
    }
}

/// Bu akşamın kitabı gökten düşer, ezilir, oturur. Süreler saniye, uzaklık tasarım birimi.
enum HomeBookDrop {
    static let total = 1.4
    private static let landing = 0.34

    static func pose(at t: Double) -> (lift: Double, stretch: Double) {
        guard t < total else { return (0, 0) }
        guard t >= landing else {
            let u = max(0, t) / landing
            return (-300 * (1 - u * u), 0.08)
        }
        let v = t - landing
        return (0, -0.24 * exp(-v * 9) * sin(v * 24))
    }
}

/// Bu akşamın kartının metinleri (24 Kasım 2026): görünüm yalnızca çizer.
/// "Bugün okudun" sakin: masal bitirmek bir olay, kart yeni masal önermez,
/// kitaplığa çağırır (Batuhan). Yazmak isteyen mod karolarını kullanır.
struct HomeTonightCopy: Equatable {
    let eyebrow: String
    let title: String
    let tag: String
    let button: String
    let icon: String

    static func make(_ state: TonightState) -> HomeTonightCopy {
        switch state {
        case .resume(_, let title, let meta):
            .init(eyebrow: "Kaldığın yerden", title: title, tag: meta, button: "Kaldığın yerden oku", icon: "play.fill")
        case .unread(let title, let meta):
            .init(eyebrow: "Bu akşamın masalı", title: title, tag: meta, button: "Masalı oku", icon: "book")
        case .reread(let title, let meta):
            .init(eyebrow: "Sevdiğin masal", title: title, tag: meta, button: "Tekrar oku", icon: "book")
        case .readToday:
            .init(eyebrow: "Bugün okudun", title: "Yarın yeni bir masal var", tag: "Kitaplığın hazır",
                  button: "Kitaplığına bak", icon: "books.vertical")
        case .bedtime(let time):
            // Lucide ay (`MPIconMap`); "moon.fill" eşlemesizdi, düğmede boş yer kalıyordu.
            .init(eyebrow: "Saat \(time)", title: "Uyku masalı zamanı", tag: "Kısa ve sakin",
                  button: "Uyku masalı yaz", icon: "moon")
        }
    }
}
