import Foundation

/// Haftam (eski adı Okuma yolculuğum) sayfasının kararları (23 Kasım 2026, İrem; referans:
/// alışkanlık uygulamasının tracker ekranı, `design-preview/app/yolculuk.js`).
///
/// Kurallar (AGENTS.md ilke 7): seri sakin dille ("birlikte okudunuz"); okunmayan
/// gün başarısızlık değil boş daire; "zayıf", "az kaldı", geri sayım ya da
/// karşılaştırma yok. Yıldız katı asla düşmez; bir sonraki kata ilerleme
/// gösterilmez. Okuma süresi yok: çocuğa uygulamada geçen dakika gösterilmez,
/// o ebeveynin özetinde (24 Kasım 2026, Batuhan). Saf: servis okumaz, testte gün
/// ve saat verilir.
struct ReadingJourney: Equatable {
    struct Day: Equatable {
        /// "Pzt"
        let label: String
        /// Ayın günü, gelecek günlerde gösterilir.
        let dayOfMonth: Int
        let read: Bool
        let isToday: Bool
        let isFuture: Bool
        /// O gün okunan son masal; bilinmiyorsa boş.
        var story: String?
    }

    /// Bir masalın son okunduğu an.
    struct Read: Equatable {
        let title: String
        let date: Date
    }

    let days: [Day]
    let streak: Int
    let stars: Int

    static let dayLabels = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]

    var readDaysThisWeek: Int { days.filter(\.read).count }

    /// Bugün okundu mu: bugünün evinin ışığı.
    var hasReadToday: Bool { days.contains { $0.isToday && $0.read } }
    /// Hiç okunmamış: bütün evler hazır, soluk.
    var isBeforeFirstStory: Bool { stars == 0 && streak == 0 && readDaysThisWeek == 0 }

    /// Sahnenin altındaki söz.
    var streetTitle: String {
        if readDaysThisWeek > 0 { return "Bu hafta \(readDaysThisWeek) akşam okudun" }
        return isBeforeFirstStory ? "Evlerin hazır" : "Bu haftanın evleri hazır"
    }
    var streetNote: String? {
        guard readDaysThisWeek == 0 else { return nil }
        return isBeforeFirstStory ? "İlk masalını okuyunca bugünün penceresi yanar."
                                  : "Bugünün masalını okuyunca penceresi yanar."
    }

    static func make(week: [(date: Date, read: Bool)], streak: Int, stars: Int,
                     reads: [Read] = [], now: Date, calendar: Calendar = .current) -> ReadingJourney {
        let today = calendar.startOfDay(for: now)
        let days = week.enumerated().map { index, entry in
            let day = calendar.startOfDay(for: entry.date)
            return Day(label: dayLabels.indices.contains(index) ? dayLabels[index] : "",
                       dayOfMonth: calendar.component(.day, from: entry.date),
                       read: entry.read,
                       isToday: day == today,
                       isFuture: day > today,
                       story: entry.read ? lastStory(on: day, in: reads, calendar: calendar) : nil)
        }
        return ReadingJourney(days: days, streak: streak, stars: stars)
    }
}

extension ReadingJourney.Day {
    var fullName: String {
        ["Pzt": "Pazartesi", "Sal": "Salı", "Çar": "Çarşamba", "Per": "Perşembe",
         "Cum": "Cuma", "Cmt": "Cumartesi", "Paz": "Pazar"][label] ?? label
    }

    /// Evin balonu. Okunmayan gece eksik gibi söylenmez.
    var talk: (title: String, note: String) {
        if read { return (fullName, story ?? "O akşam masal okudun") }
        if isToday { return ("Bugün", "Masalını okuyunca ışığı yanar") }
        return (fullName, isFuture ? "Bu ev seni bekliyor" : "O gece ev uyudu")
    }

    var spoken: String {
        let name = isToday ? "\(fullName), bugün" : fullName
        if read { return [name, "okundu", story].compactMap { $0 }.joined(separator: ", ") }
        return isFuture ? name : "\(name), okunmadı"
    }
}

extension ReadingJourney {
    static func lastStory(on day: Date, in reads: [Read], calendar: Calendar = .current) -> String? {
        reads.filter { calendar.isDate($0.date, inSameDayAs: day) }.max { $0.date < $1.date }?.title
    }

    /// Hangi masal hangi gün okundu: kendi masalları ve klasikler.
    @MainActor
    static func reads(in stories: [Story]) -> [Read] {
        let own = stories.compactMap { story in story.lastReadAt.map { Read(title: story.title, date: $0) } }
        let classics = ClassicProgressStore.shared.entries.flatMap { id, entry -> [Read] in
            guard let tale = ClassicsLibrary.shared.tale(id) else { return [] }
            return [entry.openedAt, entry.finishedAt].compactMap { $0 }.map { Read(title: tale.title, date: $0) }
        }
        return own + classics
    }

    /// Açık çocuğun canlı verisiyle: okuma günleri (`MPStreak`) ve yıldız (`MPStars`).
    @MainActor
    static func live(for profile: UserProfile, now: Date = Date()) -> ReadingJourney {
        let streak = MPStreak.shared
        let stories = StoryGenerationManager.shared.stories
        let mine = stories.filter { $0.belongs(to: profile) }
        return make(week: streak.daysThisWeek,
                    streak: streak.currentStreak, stars: MPStars.score(for: profile, stories: stories),
                    reads: reads(in: mine), now: now)
    }
}
