import Foundation
import OSLog
import WidgetKit

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids", category: "Surfaces")

// MARK: - Bu akşamın masalı, uygulamanın verisiyle

/// `MPTonight`'ın girdileri, uygulamanın canlı verisinden (FAZ 19).
///
/// Ana sayfa kartı, widget'a yazılan kayıt ve Siri/widget bağlantısı aynı
/// girdileri buradan alır; "hangi masal" sorusunun tek cevabı olsun diye.
@MainActor
enum MPTonightSource {
    struct Resolved {
        let inputs: MPTonight.Inputs
        /// Yarım masal (okuyucuda açılır).
        let resumeStory: Story?
        /// Günün masalı (kendi okuyucusunda açılır).
        let daily: DailyStory?

        func tonight(at date: Date = Date()) -> MPTonight { MPTonight.resolve(inputs, now: date) }
    }

    /// Çocuğun rafındaki masallar: kitaplıkla aynı süzgeç (`MPStoryGate`).
    static func visibleStories(settings: MPSettingsStore? = nil,
                               library: StoryGenerationManager? = nil,
                               profiles: ProfileManager? = nil) -> [Story] {
        let profiles = profiles ?? .shared
        guard let profile = profiles.currentProfile else { return [] }
        return MPStoryGate.visible((library ?? .shared).stories)
            .filter { $0.isSolelyOwned(by: profile, among: profiles.profiles) }
    }

    static func current(settings: MPSettingsStore? = nil,
                        streak: MPStreak? = nil,
                        dailyManager: DailyStoryManager? = nil) -> Resolved {
        let settings = settings ?? .shared
        let streak = streak ?? .shared
        let dailyManager = dailyManager ?? .shared
        let stories = visibleStories(settings: settings)
        let personal = MPContinueReading.pick(from: stories)
        let classics = ClassicsLibrary.shared
        let catalog = classics.progress.inProgress(limit: .max).lazy.compactMap { id, entry -> MPTonight.ResumeCandidate? in
            let title: String
            let source: MPTonight.BookSource
            if let tale = classics.tale(id) {
                guard classics.canRecommend(tale) else { return nil }
                title = tale.title
                source = .catalog
            } else if let original = dailyManager.dailyStories.first(where: { $0.id == id }),
                      classics.canRecommend(original) {
                title = original.title
                source = .original
            } else {
                return nil
            }
            return .init(book: .init(source: source, storyID: id, title: title, page: (entry.resumePage ?? entry.page) + 1,
                                     pageCount: entry.pageCount, progress: entry.fraction),
                         lastReadAt: entry.openedAt)
        }.first
        let personalCandidate = personal.map {
            MPTonight.ResumeCandidate(book: resume(for: $0), lastReadAt: $0.lastReadAt)
        }
        let unreadPersonal = stories.first {
            $0.isReadable && !$0.pages.isEmpty && $0.lastReadPage == nil && $0.lastReadAt == nil
        }
        let daily = dailyManager.todaysPick
        let recommendedOriginal = ([daily].compactMap { $0 } + dailyManager.dailyStories).first {
            classics.canRecommend($0) && classics.progress.entry($0.id)?.wasOpened != true
        }
        let recommendation: MPTonight.Daily?
        if let unreadPersonal {
            recommendation = personalRecommendation(unreadPersonal)
        } else if let original = recommendedOriginal {
            recommendation = .init(title: original.title, minutes: original.readingTime,
                                   storyID: original.id, source: .original)
        } else if let tale = classics.unopenedRecommendation() {
            recommendation = .init(title: tale.title, minutes: tale.minutes, storyID: tale.id, source: .catalog)
        } else if let favorite = finishedFavorite(in: stories) {
            recommendation = personalRecommendation(favorite, reread: true)
        } else if let tale = classics.finishedRecommendation {
            recommendation = .init(title: tale.title, minutes: tale.minutes, storyID: tale.id,
                                   source: .catalog, isReread: true)
        } else {
            recommendation = nil
        }
        let inputs = MPTonight.Inputs(
            bedtime: settings.bedtime
                ? .init(hour: settings.bedtimeHour, minute: settings.bedtimeMinute) : nil,
            resume: MPTonight.ResumeCandidate.latest(personalCandidate, catalog),
            readToday: streak.readToday,
            daily: recommendation)
        return Resolved(inputs: inputs, resumeStory: personal, daily: daily)
    }

    private static func finishedFavorite(in stories: [Story]) -> Story? {
        stories.lazy.filter {
            $0.isReadable && $0.isFinished && MPFavorites.shared.contains($0.id)
        }.max {
            let lhs = $0.lastReadAt ?? $0.createdAt
            let rhs = $1.lastReadAt ?? $1.createdAt
            return lhs == rhs ? $0.id.uuidString > $1.id.uuidString : lhs < rhs
        }
    }

    private static func personalRecommendation(_ story: Story, reread: Bool = false) -> MPTonight.Daily {
        .init(title: story.title, minutes: story.mpReadingMinutes, storyID: story.id, isReread: reread)
    }

    static func resume(for story: Story) -> MPTonight.Resume {
        .init(storyID: story.id, title: story.title,
              page: min((story.resumePage ?? story.lastReadPage ?? 0) + 1, story.pages.count),
              pageCount: story.pages.count, progress: story.mpProgress)
    }

    /// 26 · Uyku modu'nun masalı: çocuğun en son okunan uyku masalı, yoksa
    /// günün masalı. İkisi de yoksa nil; çağıran Uyku öncesi modunda yeni
    /// bir masal açar.
    static func sleepSession(settings: MPSettingsStore? = nil,
                             dailyManager: DailyStoryManager? = nil) -> MPSleepSession? {
        let dailyManager = dailyManager ?? .shared
        if let story = visibleStories(settings: settings)
            .filter({ $0.mpMode == .bedtime })
            .max(by: { ($0.lastReadAt ?? $0.createdAt) < ($1.lastReadAt ?? $1.createdAt) }) {
            return MPSleepSession(story: story)
        }
        if let daily = dailyManager.todaysPick {
            return MPSleepSession(daily: daily)
        }
        return nil
    }
}

// MARK: - Widget kaydı

/// Widget'ların okuduğu kaydı yazar ve değiştiyse zaman çizelgelerini yeniler.
///
/// Uygulama arka plana giderken, çocuk değişince ve okuyucu ya da uyku
/// modu kapanınca çağrılır. Kayıt aynıysa hiçbir şey yapmaz.
@MainActor
enum MPSurfaceSync {
    static var store = MPSurfaceStore()

    static func refresh(now: Date = Date()) {
        let snapshot = snapshot(now: now)
        guard store.save(snapshot) else { return }
        WidgetCenter.shared.reloadAllTimelines()
        logger.debug("Widget kaydı yenilendi")
    }

    /// Aile verisi silinince (çıkış, hesap silme): widget'lar boş durumuna döner.
    static func erase() {
        store.erase()
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func snapshot(now: Date = Date(),
                         profiles: ProfileManager? = nil,
                         streak: MPStreak? = nil,
                         series: SeriesManager? = nil) -> MPSurfaceSnapshot {
        let streak = streak ?? .shared
        guard let child = (profiles ?? .shared).currentProfile else { return .empty }
        let tonight = MPTonightSource.current(streak: streak)
        return MPSurfaceSnapshot(
            hasChild: true,
            bedtime: tonight.inputs.bedtime,
            resume: tonight.inputs.resume,
            daily: tonight.inputs.daily,
            readDays: MPReadingWeek.recent(streak.readDays, now: now),
            series: seriesSnapshot(childID: child.id, manager: series ?? .shared))
    }

    static func seriesSnapshot(childID: UUID, manager: SeriesManager) -> MPSurfaceSnapshot.Series? {
        guard let open = manager.openSeries(for: childID),
              let state = manager.cardState(for: childID),
              let progress = manager.readProgress(for: childID) else { return nil }
        switch state {
        case .ready(_, let episode, let title):
            return .init(title: title, episode: episode, isReady: true, opensAt: nil,
                         read: progress.read, total: progress.total)
        case .waiting(let episode, let title):
            return .init(title: title, episode: episode, isReady: false,
                         opensAt: open.readMark(before: episode).flatMap(dayAfter),
                         read: progress.read, total: progress.total)
        case .locked(let episode, let title):
            // Widget satış yapmaz ve açılış günü vaat etmez.
            return .init(title: title, episode: episode, isReady: false, opensAt: nil,
                         read: progress.read, total: progress.total)
        }
    }

    /// Bir önceki bölümün okunduğu günün ertesi, okunduğu saat diliminde
    /// (`SeriesClock.dayHasPassed` ile aynı sınır).
    static func dayAfter(_ mark: SeriesReadMark) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: mark.timeZone) ?? .current
        return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: mark.at))
    }
}

// MARK: - Bekleyen bağlantı

/// Widget, Live Activity ya da Siri'nin açtığı yer, uygulama ona varana dek.
///
/// Uygulama giriş, onay ya da profil seçimindeyken gelen bağlantı bekler;
/// kök ekran (`ContentView`) açılınca işlenir.
@MainActor
final class MPSurfaceRouter: ObservableObject {
    static let shared = MPSurfaceRouter()
    @Published var pending: MPSurfaceLink?
}
