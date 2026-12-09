import Foundation

/// Ana sayfanın kararları (21 Kasım 2026, `docs/ANA_SAYFA_HAZIRLIK.md` A3, A4, C1).
///
/// Saf: girdiler ve saat verilir, ekranın göstereceği her şey döner. Servis
/// okumaz, diske yazmaz; bu yüzden testte saat ve takvim istenen ana kurulur.
/// Girdileri canlı servislerden toplayan ve değişince yenileyen katman
/// `HomeFeedStore`. "Bu akşam hangi masal" kuralının kendisi `MPTonight`'ta
/// kalır (widget ve Siri de onu okur); burada yalnızca ekrana çevrilir.
struct HomeFeed: Equatable {
    /// "Günaydın," … "İyi geceler,"; okul öncesi kademede görünüm göstermez.
    var greeting: String
    /// Bu akşamın kartı.
    var tonight: TonightState
    var featuredBookID: UUID?
    var resumeBook: MPTonight.Resume?
    /// Gece sahnesi: uyku saati ya da saat 20.00–06.00. Başlık yazısı açık
    /// renge, Ragi uykuya geçer.
    var isNight: Bool
    /// Başlık manzarasının zaman dilimi (3 Aralık 2026, Masal Çayırı).
    var scene: HomeScenePhase = .gunduz
    /// Yıldız puanı (`MPStars`); başlığın sağındaki satır.
    var stars: Int
    /// Üst üste okunan gün.
    var streak: Int
    /// "Devam eden seri" bölümü görünür mü.
    var hasSeriesCard: Bool
    /// Bu akşamın kartındaki kapak (A6): okumayan çocuk masalı kapağından tanır.
    var cover: MPBookCover.Art?
    /// Çocuğun kitaplığındaki masal sayısı (başlıktaki "Masallarım" kartı, 23 Kasım).
    var stories: Int = 0

    struct Inputs: Equatable {
        var tonight: MPTonight
        /// Bugün yeni masal yazılabilir mi (`MPAppState.canWriteNewStoryToday`).
        var canWriteNewStory: Bool
        var stars: Int
        var streak: Int
        var hasSeriesCard: Bool
        var cover: MPBookCover.Art? = nil
        var stories: Int = 0
    }

    static func make(_ inputs: Inputs, now: Date, calendar: Calendar = .current) -> HomeFeed {
        let tonight = state(for: inputs.tonight, canWrite: inputs.canWriteNewStory)
        var scene = HomeScenePhase.at(now, calendar: calendar)
        if case .bedtime = tonight { scene = .gece }
        let resumeBook: MPTonight.Resume?
        let featuredBookID: UUID?
        switch inputs.tonight {
        case .resume(let book):
            resumeBook = book
            featuredBookID = book.storyID
        case .unread(let daily), .reread(let daily):
            resumeBook = nil
            featuredBookID = daily.storyID
        case .readToday, .bedtime:
            resumeBook = nil
            featuredBookID = nil
        }
        return HomeFeed(greeting: greeting(at: now, calendar: calendar),
                        tonight: tonight,
                        featuredBookID: featuredBookID,
                        resumeBook: resumeBook,
                        isNight: scene == .gece,
                        scene: scene,
                        stars: inputs.stars,
                        streak: inputs.streak,
                        hasSeriesCard: inputs.hasSeriesCard,
                        cover: inputs.cover,
                        stories: inputs.stories)
    }

    /// `MPTonight` → kartın durumu.
    static func state(for tonight: MPTonight, canWrite: Bool) -> TonightState {
        switch tonight {
        case .bedtime(let bedtime):
            return .bedtime(time: bedtime.clockLabel)
        case .resume(let resume):
            return .resume(progress: resume.progress, title: resume.title,
                           meta: "Sayfa \(resume.page) / \(resume.pageCount)")
        case .unread(let daily):
            return .unread(title: daily.title, meta: "Günün masalı")
        case .reread(let daily):
            return .reread(title: daily.title, meta: "Günün masalı")
        case .readToday:
            return .readToday(canWrite: canWrite)
        }
    }

    // MARK: - Kapak (A6)

    /// Kartın kapağı. Yarım masal: Kitaplık'taki kapağı (`LibraryShelfModel`).
    /// Günün masalı: boyalı Original kapağı varsa o, yoksa kategorinin renginde
    /// başlık kapağı (dar kapakta ad yazılmaz, yalnızca simge; ad yanında).
    /// Uyku ve "bugün okudun" durumunda kart bir masal sunmaz: kapak yok.
    static func cover(for tonight: MPTonight, resume: Story?, daily: DailyStory?,
                      original: ClassicOriginalCover?) -> MPBookCover.Art? {
        switch tonight {
        case .resume:
            return resume.map(LibraryShelfModel.coverArt)
        case .unread, .reread:
            guard let daily else { return nil }
            if let original { return .image(original.cover, focus: original.coverFocus) }
            return .title(daily.title, tone: tone(for: daily.category), modeSymbol: nil,
                          worldSymbol: daily.category.mpSymbol)
        case .bedtime, .readToday:
            return nil
        }
    }

    /// Günlük masal kategorisinin pastel tonu (kapak zemini).
    static func tone(for category: DailyStoryCategory) -> MPWorldTone {
        switch category {
        case .bedtime:     return .lav
        case .morning:     return .yellow
        case .educational: return .sky
        case .values:      return .pink
        case .adventure:   return .peach
        case .nature:      return .green
        }
    }

    // MARK: - Selam

    /// Selamın değiştiği saatler: sahnenin saatleriyle aynı, 06, 10, 17, 20
    /// (3 Aralık 2026, Batuhan). Gündüz sahnesinde "Günaydın", gece
    /// sahnesinde "İyi akşamlar" yazmasın.
    static let greetingHours = HomeScenePhase.startHours

    /// Saate göre selam: akşam açılan bir masal uygulamasına "günaydın"
    /// demek, ürünün ne için var olduğunu bilmemek olurdu.
    static func greeting(at date: Date, calendar: Calendar = .current) -> String {
        switch HomeScenePhase.at(date, calendar: calendar) {
        case .sabah:  return "Günaydın,"
        case .gunduz: return "İyi günler,"
        case .aksam:  return "İyi akşamlar,"
        case .gece:   return "İyi geceler,"
        }
    }

    // MARK: - Bir sonraki değişim

    /// Sayfanın kendiliğinden değişeceği ilk an: yatma saati, sabah 05.00 ve
    /// gece yarısı (`MPTonight.nextChange`, widget da bunu kullanır), selamın
    /// ve sahnenin değiştiği saatler, ücretsiz masal hakkının yeniden açıldığı an.
    /// Geçmişteki ya da şimdiki an sayılmaz.
    static func nextChange(after now: Date, bedtime: MPTonight.Bedtime?, writeOpensAt: Date?,
                           calendar: Calendar = .current) -> Date {
        var marks = [MPTonight.nextChange(after: now, bedtime: bedtime, calendar: calendar)]
        let startOfDay = calendar.startOfDay(for: now)
        for dayOffset in 0...1 {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: startOfDay) else { continue }
            for hour in greetingHours {
                if let mark = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) { marks.append(mark) }
            }
        }
        if let writeOpensAt { marks.append(writeOpensAt) }
        return marks.filter { $0 > now }.min() ?? now.addingTimeInterval(60 * 60)
    }
}

/// Ana sayfa manzarasının zaman dilimi: Masal Çayırı'ndaki Buluşma Ağacı'nın
/// dört ışığı (3 Aralık 2026, Batuhan). Dört görsel aynı kadraj, 6:5.
///
/// - sabah 06.00–10.00: Patikadaşlar uyanıyor
/// - gündüz 10.00–17.00: ağacın altında birlikte kitap okuyorlar
/// - akşam 17.00–20.00: Böğürtlen masal anlatıyor
/// - gece 20.00–06.00: uyuyorlar, Yıldız nöbette
///
/// Uyku saati geldiyse saat ne olursa olsun gece (`HomeFeed.make`).
enum HomeScenePhase: String, CaseIterable, Equatable {
    case sabah, gunduz, aksam, gece

    /// Dilimlerin başladığı saatler; sayfa bu anlarda kendini yeniler.
    static let startHours = [6, 10, 17, 20]

    static func at(_ date: Date, calendar: Calendar = .current) -> HomeScenePhase {
        switch calendar.component(.hour, from: date) {
        case 6..<10:  return .sabah
        case 10..<17: return .gunduz
        case 17..<20: return .aksam
        default:      return .gece
        }
    }

    var asset: String {
        switch self {
        case .sabah:  return "Scenes/homeSceneMorning"
        case .gunduz: return "Scenes/homeSceneDay"
        case .aksam:  return "Scenes/homeSceneEvening"
        case .gece:   return "Scenes/homeSceneNight"
        }
    }
}
