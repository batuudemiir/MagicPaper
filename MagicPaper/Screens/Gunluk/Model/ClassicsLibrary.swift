import Foundation
import Combine

/// Günlük ekranlarının okuduğu tek yer (FAZ 20).
///
/// Katalog (`ClassicsCatalog`), çocuğun defteri (`ClassicProgressStore`) ve
/// günlük akışın kendi masalları (`DailyStoryManager`) burada birleşir.
/// Kurallar katalogda; burada yalnızca "bugün", "bu çocuk" ve "bu yaş".
@MainActor
final class ClassicsLibrary: ObservableObject {

    static let shared = ClassicsLibrary()

    let catalog: ClassicsCatalog
    let progress: ClassicProgressStore

    private let defaults: UserDefaults
    private let now: () -> Date
    private let calendar: Calendar
    private let currentAge: () -> Int?
    private let dailyStories: () -> [DailyStory]
    private let remoteWeeklyPicks: () -> FeedWeeklyPicks?
    private let remoteOriginals: () -> [FeedOriginal]
    /// Ana sayfa kartındaki günün masalı (Original); ücretsiz vitrine girer.
    private let todaysOriginal: () -> UUID?
    private var cancellables: Set<AnyCancellable> = []

    enum Key {
        static func today(_ childID: UUID) -> String { "mp_classicToday.\(childID.uuidString)" }
    }

    private let opensEveryTale: Bool

    init(
        catalog: ClassicsCatalog = .bundled,
        progress: ClassicProgressStore? = nil,
        defaults: UserDefaults = .standard,
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .current,
        currentAge: (() -> Int?)? = nil,
        dailyStories: (() -> [DailyStory])? = nil,
        remoteOriginals: (() -> [FeedOriginal])? = nil,
        todaysOriginal: (() -> UUID?)? = nil,
        remoteWeeklyPicks: (() -> FeedWeeklyPicks?)? = nil,
        opensEveryTale: Bool? = nil
    ) {
        self.opensEveryTale = opensEveryTale ?? Self.opensEveryTaleInThisBuild
        self.catalog = catalog
        self.progress = progress ?? .shared
        self.defaults = defaults
        self.now = now
        self.calendar = calendar
        self.currentAge = currentAge ?? { ProfileManager.shared.currentProfile?.age }
        self.dailyStories = dailyStories ?? { DailyStoryManager.shared.dailyStories }
        self.remoteWeeklyPicks = remoteWeeklyPicks ?? { RemoteContentService.shared.feed?.weeklyPicks }
        self.remoteOriginals = remoteOriginals ?? { RemoteContentService.shared.originals }
        self.todaysOriginal = todaysOriginal ?? { DailyStoryManager.shared.todaysPick?.id }
        // Abonelikler bütün alanlar atandıktan sonra: kapanış self'i yakalıyor.
        if remoteWeeklyPicks == nil {
            RemoteContentService.shared.$feed
                .sink { [weak self] _ in self?.objectWillChange.send() }
                .store(in: &cancellables)
        }
        if remoteOriginals == nil {
            // Kapaklar inince raflar yenilensin.
            RemoteContentService.shared.$originals
                .sink { [weak self] _ in self?.objectWillChange.send() }
                .store(in: &cancellables)
        }
        // Defter değişince ekranlar yenilensin.
        self.progress.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        MPFavorites.shared.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        LiveEntitlementService.shared.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    var age: Int? { currentAge() }

    // MARK: - Günün masalı

    /// Bugünün masalı. Gün içinde sabit: okununca başkasına geçmez.
    var todaysTale: ClassicTale? {
        let today = TodaysStoryPicker.day(now(), calendar: calendar)
        progress.reload()
        let key = progress.activeChildID.map(Key.today)
        let saved = key.flatMap { defaults.stringArray(forKey: $0) }
        let pinned = saved?.count == 2 && saved?.first == today
            ? saved?.last.flatMap(UUID.init(uuidString:)) : nil
        let started = Set(progress.entries.filter { $0.value.wasOpened }.map(\.key))
        guard let tale = catalog.todaysTale(day: today, age: age, read: progress.finishedIDs,
                                           pinned: pinned, started: started,
                                           // Günün masalı vitrinde sayılır: isInFreeShowcase'e sormak
                                           // todaysTale'i yeniden çağırır, sonsuz özyineleme olur.
                                           eligible: { self.canRecommend($0, inShowcase: true) }) else {
            return nil
        }
        if let key, pinned != tale.id {
            defaults.set([today, tale.id.uuidString], forKey: key)
        }
        return tale
    }

    func canRecommend(_ tale: ClassicTale) -> Bool {
        canRecommend(tale, inShowcase: nil)
    }

    /// `inShowcase` verilmezse vitrin durumu `isInFreeShowcase`'ten okunur.
    private func canRecommend(_ tale: ClassicTale, inShowcase: Bool?) -> Bool {
        guard age.map(tale.fits(age:)) ?? true,
              !catalog.file.pendingCovers.contains(tale.cover) else { return false }
        return LiveEntitlementService.shared.evaluate(
            .classicLibrary, usage: .classic(inShowcase: inShowcase ?? isInFreeShowcase(tale.id))).isAllowed
    }

    func unopenedRecommendation(excluding id: UUID? = nil) -> ClassicTale? {
        progress.reload()
        return catalog.todaysTale(day: TodaysStoryPicker.day(now(), calendar: calendar),
                                  age: age, read: [], pinned: nil, honorsFeatured: false) {
            $0.id != id && canRecommend($0) && progress.entries[$0.id]?.wasOpened != true
        }
    }

    var finishedRecommendation: ClassicTale? {
        let finished = progress.finishedIDs
        if let favorite = recentFavoriteIDs.lazy.compactMap(tale).first(where: {
            finished.contains($0.id) && !$0.isEpisode && canRecommend($0)
        }) { return favorite }
        return catalog.todaysTale(day: TodaysStoryPicker.day(now(), calendar: calendar),
                                  age: age, read: finished, pinned: nil, honorsFeatured: false) {
            finished.contains($0.id) && canRecommend($0)
        }
    }

    func canRecommend(_ daily: DailyStory) -> Bool {
        guard age.map(daily.matches(age:)) ?? true else { return false }
        return LiveEntitlementService.shared.evaluate(
            .classicLibrary, usage: .classic(inShowcase: isInFreeShowcase(daily.id))).isAllowed
    }

    private var recentFavoriteIDs: [UUID] {
        progress.reload()
        return progress.entries.filter { MPFavorites.shared.contains($0.key) }
            .sorted {
                if $0.value.openedAt != $1.value.openedAt { return $0.value.openedAt > $1.value.openedAt }
                return $0.key.uuidString < $1.key.uuidString
            }.map(\.key)
    }

    // MARK: - Kaldığın yerden

    struct InProgress: Identifiable, Equatable {
        let id: UUID
        let title: String
        let cover: String
        let coverFocus: ClassicFocus
        let fraction: Double
        let minutesLeft: Int
    }

    var continueReading: [InProgress] {
        progress.inProgress().compactMap { id, entry in
            if let tale = tale(id) {
                let left = max(1, Int((Double(tale.minutes) * (1 - entry.fraction)).rounded(.up)))
                return InProgress(id: id, title: tale.title, cover: tale.cover, coverFocus: tale.coverFocus,
                                  fraction: entry.fraction, minutesLeft: left)
            }
            if let original = original(id) {
                let left = max(1, Int((Double(original.story.readingTime) * (1 - entry.fraction)).rounded(.up)))
                return InProgress(id: id, title: original.story.title, cover: original.cover.cover,
                                  coverFocus: original.cover.coverFocus, fraction: entry.fraction, minutesLeft: left)
            }
            return nil
        }
    }

    // MARK: - Raflar

    func items(in shelf: ClassicShelf?, ageBand: MPAgeRange? = nil) -> [ClassicItem] {
        // İnen yeni masal kendi rafının sonunda kaybolmasın.
        var items = shelf == .orijinal ? originalItems(in: shelf) + catalog.items(in: shelf)
            : catalog.items(in: shelf) + originalItems(in: shelf)
        // Fablların ayrı rafı yok, hayvan masallarının yanında durur (30 Aralık 2026).
        if shelf == .hayvanlar {
            let here = Set(items.map(\.id))
            items += (catalog.items(in: .fabllar) + originalItems(in: .fabllar)).filter { !here.contains($0.id) }
        }
        guard let ageBand else { return items }
        return items.filter { $0.ageMin <= ageBand.band.upperBound && $0.ageMax >= ageBand.band.lowerBound }
    }

    /// Masallar sayfasının tepesindeki sıra: MagicPaper Originals.
    var featuredOriginals: [ClassicItem] { items(in: .orijinal) }

    /// Sayfanın altındaki bütün öbür masallar: önce haftanın seçkisi, sonra çizilmiş kapaklar.
    var otherTales: [ClassicItem] {
        let pending = Set(catalog.file.pendingCovers)
        let picks = weeklyPicks
        let first = Set(picks.map(\.id)), above = Set(featuredOriginals.map(\.id))
        let rest = items(in: nil).filter { !first.contains($0.id) }
        return (picks + rest.filter { !pending.contains($0.cover) } + rest.filter { pending.contains($0.cover) })
            .filter { !above.contains($0.id) }
    }

    /// Uzaktan akışın MagicPaper Original masalları: günü gelmiş, kapağı cihazda olan, en yeni önce.
    /// Uygulamayla gelenler katalogda (`ClassicsCatalog.items(in: .orijinal)`); aynı masal akışta da
    /// varsa katalogdaki kullanılır, iki kez görünmez. Uzaktan akış şimdilik kapalı (13 Kasım 2026).
    var originalTales: [ClassicTale] {
        let today = TodaysStoryPicker.day(now(), calendar: calendar)
        return remoteOriginals().filter { $0.publishDate <= today && catalog.tale($0.id) == nil }
            .sorted { ($0.publishDate, $0.slug) > ($1.publishDate, $1.slug) }
            .map(\.classicTale)
    }

    private func originalItems(in shelf: ClassicShelf?) -> [ClassicItem] {
        let tales = originalTales
        switch shelf {
        case nil: return tales.map(ClassicItem.tale)
        case .besDakika?: return tales.filter { $0.minutes <= 5 }.map(ClassicItem.tale)
        case let written?: return tales.filter { $0.shelves.contains(written) }.map(ClassicItem.tale)
        }
    }

    /// Katalogdaki ya da Original masal.
    func tale(_ id: UUID) -> ClassicTale? {
        catalog.tale(id) ?? originalTales.first { $0.id == id }
    }

    /// Tek masal, seri ya da inen Original.
    func item(_ id: UUID) -> ClassicItem? {
        catalog.item(id) ?? originalTales.first { $0.id == id }.map(ClassicItem.tale)
    }

    /// Arama inen masalları da bulur.
    func search(_ query: String) -> [ClassicItem] {
        let needle = ClassicsCatalog.fold(query)
        guard !needle.isEmpty else { return [] }
        let landed = originalTales.filter { ClassicsCatalog.fold($0.title).contains(needle) }.map(ClassicItem.tale)
        return landed + catalog.search(query)
    }

    var weeklyPicks: [ClassicItem] {
        guard let selection = remoteWeeklyPicks(),
              selection.window?.contains(now()) == true else { return catalog.weeklyPicks }
        let originals = originalTales
        let picks = selection.ids.compactMap { id in
            catalog.item(id) ?? originals.first(where: { $0.id == id }).map(ClassicItem.tale)
        }
        return picks.isEmpty ? catalog.weeklyPicks : picks
    }

    // MARK: - Ücretsiz vitrin

    /// Aynı ikili hem TestFlight'a hem App Store'a gider; kanal çalışırken okunur.
    static func opensEveryTale(channel: StoryRuntimeFlags.Channel) -> Bool { channel == .testFlight }

    /// DEBUG'da yalnız `mpOpenAllTales` açar, kanal sayılmaz.
    static var opensEveryTaleInThisBuild: Bool {
        #if DEBUG
        MPDebugLaunch.opensAllTales
        #else
        opensEveryTale(channel: StoryRuntimeFlags.currentChannel)
        #endif
    }

    /// Abonelik olmadan açılan masallar (karar: Batuhan 20 Kasım 2026):
    /// haftanın seçkisi ve Uyku vakti rafı. Vitrindeki bir serinin bütün
    /// bölümleri vitrindedir. Karar burada değil, `EntitlementPolicy`'de;
    /// bu yalnızca "bu masal vitrinde mi" sorusunun cevabı.
    ///
    /// Günün masalı da her zaman vitrinde (21 Kasım 2026, İrem;
    /// `docs/ANA_SAYFA_HAZIRLIK.md` A1): ana sayfa kartındaki Original ve
    /// Masallar'daki "Günün masalı" klasiği. Ritüel ücretsiz kalır; yoksa ana
    /// sayfanın tek birincil düğmesi çoğu gün kilit penceresi açıyordu.
    ///
    /// TestFlight kurulumunda bütün masallar açık (Batuhan, 29 Aralık 2026):
    /// o pakette satın alma çalışmıyor, kilit açılamazdı. App Store
    /// kurulumunda ve kanal anlaşılmadığında kilit aynen kalır.
    func isInFreeShowcase(_ id: UUID) -> Bool {
        if opensEveryTale { return true }
        if id == todaysOriginal() || id == todaysTale?.id { return true }
        let shelfItems = weeklyPicks + items(in: .uyku)
        if shelfItems.contains(where: { item in
            switch item {
            case .tale(let tale): return tale.id == id
            case .series(let series, _):
                return series.id == id || catalog.episodes(of: series.id).contains { $0.id == id }
            }
        }) { return true }
        return originals(in: .uyku).contains { $0.id == id }
    }

    // MARK: - Orijinal masallar (günlük akış)

    struct Original: Identifiable, Equatable {
        let story: DailyStory
        let cover: ClassicOriginalCover
        var id: UUID { story.id }
        var meta: String { "Orijinal" }
    }

    /// Kapağı olan akış masalları, rafıyla. Kapaksız masal Günlük'te
    /// gösterilmez: her kapak boyalı bir illüstrasyon (Rapunzel kuralı).
    func originals(in shelf: ClassicShelf) -> [Original] {
        dailyStories().compactMap { story in
            guard let cover = catalog.originalCover(feedID: story.id), cover.shelves.contains(shelf) else { return nil }
            return Original(story: story, cover: cover)
        }
    }

    func original(_ id: UUID) -> Original? {
        guard let story = dailyStories().first(where: { $0.id == id }),
              let cover = catalog.originalCover(feedID: id) else { return nil }
        return Original(story: story, cover: cover)
    }

    // MARK: - Bölümler

    struct EpisodeState: Equatable {
        enum Status: Equatable { case finished, current, unread }
        let status: Status
        let fraction: Double
    }

    func state(of episode: ClassicTale) -> EpisodeState {
        guard let entry = progress.entry(episode.id) else { return EpisodeState(status: .unread, fraction: 0) }
        if entry.isFinished { return EpisodeState(status: .finished, fraction: 1) }
        if entry.wasOpened { return EpisodeState(status: .current, fraction: entry.fraction) }
        return EpisodeState(status: .unread, fraction: 0)
    }

    /// Serinin devam edilecek bölümü: yarım kalan, yoksa ilk bitmemiş, hepsi
    /// bittiyse ilki.
    func nextEpisode(of seriesID: UUID) -> ClassicTale? {
        let episodes = catalog.episodes(of: seriesID)
        return episodes.first { state(of: $0).status == .current }
            ?? episodes.first { state(of: $0).status != .finished }
            ?? episodes.first
    }
}
