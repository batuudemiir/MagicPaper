import Foundation
import BackgroundTasks
import OSLog
import StoryEngine

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.magicpaper.kids", category: "RemoteContent")

/// Fetches the content feed and catalog packages (FAZ 15).
///
/// Runs at launch, when the app comes back to the foreground (at most every
/// half hour), and as a background app refresh. Each run: download the feed
/// and its signature → verify → keep it if it is newer → if it names a package
/// this device does not have, download it, check its digest, load it through
/// the engine and stage it for the next launch.
///
/// Requests carry nothing about the family: no query, no cookies, no
/// identifiers — the same two static files for everyone. Content is never
/// logged; versions and outcomes are.
@MainActor
final class RemoteContentService: ObservableObject {
    static let shared = RemoteContentService()

    static let backgroundTaskIdentifier = "com.magicpaper.content-refresh"
    /// Foreground runs closer together than this are skipped.
    static let minimumInterval: TimeInterval = 30 * 60
    /// How long iOS is asked to wait before the next background refresh.
    static let backgroundInterval: TimeInterval = 6 * 60 * 60

    static let maxFeedBytes = 2 * 1024 * 1024
    static let maxPackageBytes = 16 * 1024 * 1024
    static let maxCoverBytes = 2 * 1024 * 1024
    /// Bir masalın aynı anda inen dosyası.
    static let parallelFiles = 4

    /// The last verified feed. `nil` before the first one arrives.
    @Published private(set) var feed: ContentFeed?
    /// Bütün dosyaları cihazda olan ve imzalı özete uyan MagicPaper Original masalları.
    @Published private(set) var originals: [FeedOriginal] = [] {
        didSet { OriginalIndex.update(originals) }
    }

    enum Outcome: Equatable {
        /// No key or address in this build.
        case disabled
        case skipped
        case unchanged
        case updated(feedVersion: Int)
        case failed
    }

    private let config: RemoteContentConfig?
    private let store: RemoteContentStore
    private let session: URLSession
    private let defaults: UserDefaults
    private let now: () -> Date
    private let bundledCatalog: @Sendable () -> ContentCatalogLoader.Result?
    /// Uygulamayla gelen masal akıştan indirilmez.
    private let isBundled: (UUID) -> Bool
    private let hasRoom: () -> Bool
    private var lastAttempt: Date?
    private var running: Task<Outcome, Never>?

    /// Package digests that were downloaded and refused. Not fetched again
    /// until a feed names a different one.
    static let rejectedPackagesKey = "mp.remoteContent.rejectedPackages"

    static var buildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
    }

    init(
        config: RemoteContentConfig? = RemoteContentConfig.current(),
        store: RemoteContentStore = RemoteContentStore(),
        session: URLSession = RemoteContentService.makeSession(),
        defaults: UserDefaults = .standard,
        now: @escaping () -> Date = Date.init,
        bundledCatalog: @escaping @Sendable () -> ContentCatalogLoader.Result? = { try? ContentCatalogLoader().load() },
        isBundled: @escaping (UUID) -> Bool = { ClassicsCatalog.bundled.tale($0) != nil },
        hasRoom: @escaping () -> Bool = RemoteContentStore.deviceHasRoom
    ) {
        self.config = config
        self.store = store
        self.session = session
        self.defaults = defaults
        self.now = now
        self.bundledCatalog = bundledCatalog
        self.isBundled = isBundled
        self.hasRoom = hasRoom
        if let key = config?.key { feed = store.feed(key: key) }
        originals = Self.verifiedOriginals((feed?.originals ?? []).filter { !isBundled($0.id) }, store: store)
        // didSet init içindeki atamada çalışmaz.
        OriginalIndex.update(originals)
    }

    nonisolated static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 60
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }

    private var foregroundInterval: TimeInterval {
        #if DEBUG
        // `-mp.debug.contentRefreshInterval 5`: try a republish in the simulator,
        // where background refresh does not run.
        let override = defaults.double(forKey: "mp.debug.contentRefreshInterval")
        if override > 0 { return override }
        #endif
        return Self.minimumInterval
    }

    // MARK: - Running

    /// The foreground entry point: skipped if a run happened recently.
    @discardableResult
    func refreshIfDue() async -> Outcome {
        if let lastAttempt, now().timeIntervalSince(lastAttempt) < foregroundInterval { return .skipped }
        return await refresh()
    }

    /// One run. Concurrent callers share it.
    @discardableResult
    func refresh() async -> Outcome {
        if let running { return await running.value }
        let task = Task { await self.run() }
        running = task
        let outcome = await task.value
        running = nil
        return outcome
    }

    /// The background task ran out of time: stop downloading.
    func cancelRunning() {
        running?.cancel()
    }

    private func run() async -> Outcome {
        guard let config else { return .disabled }
        lastAttempt = now()

        let fresh: ContentFeed
        let data: Data
        let signature: Data
        do {
            async let feedBytes = download(config.feedURL, limit: Self.maxFeedBytes)
            async let signatureBytes = download(config.signatureURL, limit: 4 * 1024)
            (data, signature) = try await (feedBytes, signatureBytes)
            fresh = try ContentFeed.verified(data, signature: signature, key: config.key)
        } catch {
            // Offline is the ordinary case for this; the stored feed serves.
            logger.notice("İçerik akışı alınamadı: \(Self.brief(error), privacy: .public)")
            return .failed
        }

        var outcome = Outcome.unchanged
        let stored = store.feed(key: config.key)
        if fresh.feedVersion > (stored?.feedVersion ?? Int.min) {
            do {
                try store.saveFeed(data, signature: signature)
                MPRemoteFlags.save(fresh.flags)
                feed = fresh
                outcome = .updated(feedVersion: fresh.feedVersion)
                logger.info("İçerik akışı \(fresh.feedVersion, privacy: .public) alındı")
            } catch {
                logger.error("🛑 İçerik akışı yazılamadı")
                return .failed
            }
        } else if fresh.feedVersion < (stored?.feedVersion ?? Int.min) {
            logger.notice("Eski içerik akışı (\(fresh.feedVersion, privacy: .public)) geri çevrildi")
        }

        await syncPackage((feed ?? stored)?.catalogPackage, config: config)
        await syncOriginals((feed ?? stored)?.originals ?? [], config: config)
        return outcome
    }

    /// Brings the staged package in line with what the feed names.
    private func syncPackage(_ reference: CatalogPackageRef?, config: RemoteContentConfig) async {
        guard let reference else {
            // The publisher took the package back: the bundle serves again.
            store.removeStaged()
            store.removeActive()
            return
        }
        if let staged = store.stagedPackage {
            if reference.matches(staged) { return }
            // Superseded before it was ever used.
            store.removeStaged()
        }
        if let active = store.activePackage, reference.matches(active) { return }
        var rejected = defaults.stringArray(forKey: Self.rejectedPackagesKey) ?? []
        let rejectionKey = Self.buildNumber + ":" + reference.sha256
        guard !rejected.contains(rejectionKey),
              reference.schemaVersion == ContentPackage.currentSchemaVersion else { return }

        let package: Data
        do {
            package = try await download(config.url(for: reference), limit: Self.maxPackageBytes)
        } catch {
            // Retried on the next run.
            logger.notice("İçerik paketi indirilemedi: \(Self.brief(error), privacy: .public)")
            return
        }

        let bundled = bundledCatalog
        let verdict: String? = await Task.detached(priority: .utility) {
            guard reference.matches(package) else { return "digest" }
            guard let loaded = try? ContentCatalogLoader().load(package: package) else { return "load" }
            guard let bundled = bundled() else { return "bundle" }
            let verdict = RemoteCatalogPolicy.evaluate(package: loaded, bundled: bundled)
            return verdict == .accept ? nil : String(describing: verdict)
        }.value

        if let verdict {
            logger.notice("İçerik paketi \(reference.version, privacy: .public) geri çevrildi: \(verdict, privacy: .public)")
            // A body that does not hash right may be a cache in the way, not
            // the package: tried again next run. A package this engine read
            // and refused stays refused — until an app update, which may read it.
            if verdict != "digest" {
                rejected = Array((rejected + [rejectionKey]).suffix(20))
                defaults.set(rejected, forKey: Self.rejectedPackagesKey)
            }
            return
        }
        do {
            try store.stage(package)
            logger.info("İçerik paketi \(reference.version, privacy: .public) bir sonraki açılışta kullanılacak")
        } catch {
            logger.error("🛑 İçerik paketi yazılamadı")
        }
    }

    /// Akıştaki masallardan cihazda okunabilenler. Resimli masalın yeni hali tamam
    /// değilse cihazdaki eski hali okunur.
    nonisolated static func verifiedOriginals(_ list: [FeedOriginal], store: RemoteContentStore) -> [FeedOriginal] {
        let installed = Dictionary(store.installedOriginals.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return list.compactMap { original in
            guard original.art != nil else {
                return store.originalCover(slug: original.slug).map(original.matches) == true ? original : nil
            }
            if store.hasAllFiles(of: original) { return original }
            return installed[original.id].flatMap { store.hasAllFiles(of: $0) ? $0 : nil }
        }
    }

    /// Akıştaki Original'lerin dosyaları. Uygulamayla gelen masallar atlanır.
    private func syncOriginals(_ list: [FeedOriginal], config: RemoteContentConfig) async {
        let list = list.filter { !isBundled($0.id) }
        await syncOriginalCovers(list.filter { $0.art == nil }, config: config)
        originals = Self.verifiedOriginals(list, store: store)
        await syncPictureBooks(list, config: config)
    }

    /// Her Original'in kapağı: yoksa ya da özeti tutmuyorsa indirilir.
    /// Özeti tutmayan indirme saklanmaz; masal gizli kalır, sonraki çalışmada
    /// yeniden denenir.
    private func syncOriginalCovers(_ list: [FeedOriginal], config: RemoteContentConfig) async {
        store.removeOriginalCovers(keeping: Set(list.map(\.slug)))
        for original in list {
            if let local = store.originalCover(slug: original.slug), original.matches(local) { continue }
            do {
                let data = try await download(config.contentRoot.appendingPathComponent(original.cover.path),
                                              limit: Self.maxCoverBytes)
                guard original.matches(data) else {
                    logger.notice("Original kapağı özete uymadı: \(original.slug, privacy: .public)")
                    continue
                }
                try store.saveOriginalCover(data, slug: original.slug)
            } catch {
                logger.notice("Original kapağı indirilemedi: \(Self.brief(error), privacy: .public)")
            }
        }
    }

    /// Resimli masallar bir kez iner ve cihazda kalır; internetsiz okunur. Yalnız
    /// ücretsiz sayılan bağlantıda (Wi-Fi) iner, hücreselde ve Az Veri modunda
    /// beklenir. Yarım kalan masal sonraki çalışmada kaldığı dosyadan sürer.
    private func syncPictureBooks(_ list: [FeedOriginal], config: RemoteContentConfig) async {
        let ids = Set(list.map(\.id))
        // Akıştan çıkan masal cihazdan da gider.
        var installed = store.installedOriginals.filter { ids.contains($0.id) }
        let books = list.filter { $0.art != nil }.sorted { ($0.publishDate, $0.slug) > ($1.publishDate, $1.slug) }
        store.removeOriginalFiles(keeping: books + installed)

        for book in books where !installed.contains(book) {
            if !store.hasAllFiles(of: book) {
                guard hasRoom() else {
                    logger.notice("Masal resimleri için yer yok; sonra denenecek")
                    break
                }
                switch await fetchFiles(of: book, config: config) {
                case .complete: break
                case .broken: continue
                case .offline: return finishPictureBooks(installed, in: list)
                }
            }
            installed.removeAll { $0.id == book.id }
            installed.append(book)
            finishPictureBooks(installed, in: list)
        }
        finishPictureBooks(installed, in: list)
        // Yenisi tamamlanan masalların eski resimleri.
        store.removeOriginalFiles(keeping: books + installed)
    }

    /// İnen masal hemen rafa çıkar, öbürleri beklenmez.
    private func finishPictureBooks(_ installed: [FeedOriginal], in list: [FeedOriginal]) {
        if installed != store.installedOriginals {
            do { try store.saveInstalledOriginals(installed) } catch { logger.error("🛑 İnen masallar yazılamadı") }
        }
        let ready = Self.verifiedOriginals(list, store: store)
        if ready != originals { originals = ready }
    }

    private enum BookFetch { case complete, broken, offline }

    /// Bir masalın eksik dosyaları, dörder dörder.
    private func fetchFiles(of book: FeedOriginal, config: RemoteContentConfig) async -> BookFetch {
        var seen: Set<String> = []
        let missing = book.files.filter {
            !store.hasOriginalFile(slug: book.slug, sha256: $0.sha256) && seen.insert($0.sha256).inserted
        }
        var broken = false
        for start in stride(from: 0, to: missing.count, by: Self.parallelFiles) {
            let batch = missing[start..<min(start + Self.parallelFiles, missing.count)]
            let results = await withTaskGroup(of: BookFetch.self) { group in
                for file in batch {
                    group.addTask { await self.fetch(file, slug: book.slug, config: config) }
                }
                return await group.reduce(into: [BookFetch]()) { $0.append($1) }
            }
            if results.contains(.offline) || Task.isCancelled { return .offline }
            if results.contains(.broken) { broken = true }
        }
        return broken ? .broken : .complete
    }

    private func fetch(_ file: FeedOriginal.Cover, slug: String, config: RemoteContentConfig) async -> BookFetch {
        do {
            let data = try await download(config.contentRoot.appendingPathComponent(file.path),
                                          limit: Self.maxCoverBytes, freeNetworkOnly: true)
            guard file.matches(data) else {
                logger.notice("Masal resmi özete uymadı: \(slug, privacy: .public)")
                return .broken
            }
            try store.saveOriginalFile(data, slug: slug, sha256: file.sha256)
            return .complete
        } catch {
            logger.notice("Masal resmi indirilemedi: \(Self.brief(error), privacy: .public)")
            // Yayında eksik dosya yalnız o masalı bekletir; bağlantı yoksa öbürleri de denenmez.
            let code = (error as? URLError)?.code
            return code == .badServerResponse || code == .dataLengthExceedsMaximum ? .broken : .offline
        }
    }

    /// A failure in a few words: the code, not the whole error with its URL.
    private static func brief(_ error: Error) -> String {
        if let rejection = error as? ContentFeed.Rejection { return "\(rejection)" }
        if let url = error as? URLError { return "URLError \(url.code.rawValue)" }
        return String(describing: type(of: error))
    }

    /// `freeNetworkOnly`: hücresel ağda, kişisel erişim noktasında ve Az Veri modunda indirmez.
    private func download(_ url: URL, limit: Int, freeNetworkOnly: Bool = false) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpShouldHandleCookies = false
        if freeNetworkOnly {
            request.allowsExpensiveNetworkAccess = false
            request.allowsConstrainedNetworkAccess = false
        }
        let (data, response) = try await LimitedDownload(limit: limit).run(request, configuration: session.configuration)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return data
    }

    // MARK: - Background refresh

    /// Must run before launch finishes (`AppDelegate`).
    nonisolated static func registerBackgroundRefresh() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: backgroundTaskIdentifier, using: nil) { task in
            guard let task = task as? BGAppRefreshTask else { return task.setTaskCompleted(success: false) }
            scheduleBackgroundRefresh()
            let completion = BackgroundCompletion(task)
            task.expirationHandler = {
                Task { @MainActor in RemoteContentService.shared.cancelRunning() }
                completion.finish(success: false)
            }
            Task { @MainActor in
                let outcome = await RemoteContentService.shared.refresh()
                completion.finish(success: outcome != .failed)
            }
        }
    }

    /// Asks iOS for the next background refresh. iOS decides when, if ever.
    nonisolated static func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: backgroundTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: backgroundInterval)
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            logger.notice("Arka plan yenilemesi planlanamadı: \(String(describing: error), privacy: .public)")
        }
    }
}

/// Tells iOS a background task is over — once, whichever comes first: the
/// run finishing or the time running out.
private final class BackgroundCompletion: @unchecked Sendable {
    private let task: BGTask
    private let lock = NSLock()
    private var finished = false

    init(_ task: BGTask) { self.task = task }

    func finish(success: Bool) {
        lock.lock()
        defer { lock.unlock() }
        guard !finished else { return }
        finished = true
        task.setTaskCompleted(success: success)
    }
}

/// One download that stops the moment it passes `limit` — refused before it
/// fills memory, not after. Cancelling the calling task cancels the request.
private final class LimitedDownload: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private let limit: Int
    private let lock = NSLock()
    private var buffer = Data()
    private var response: URLResponse?
    private var continuation: CheckedContinuation<(Data, URLResponse), Error>?
    private var overflow = false

    init(limit: Int) { self.limit = limit }

    func run(_ request: URLRequest, configuration: URLSessionConfiguration) async throws -> (Data, URLResponse) {
        let session = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let task = session.dataTask(with: request)
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                lock.lock()
                self.continuation = continuation
                lock.unlock()
                task.resume()
            }
        } onCancel: {
            task.cancel()
        }
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        lock.lock()
        self.response = response
        let tooLarge = response.expectedContentLength > Int64(limit)
        if tooLarge { overflow = true }
        lock.unlock()
        completionHandler(tooLarge ? .cancel : .allow)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        lock.lock()
        buffer.append(data)
        let tooLarge = buffer.count > limit
        if tooLarge { overflow = true }
        lock.unlock()
        if tooLarge { dataTask.cancel() }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        lock.lock()
        let continuation = self.continuation
        self.continuation = nil
        let result: Result<(Data, URLResponse), Error>
        if overflow {
            result = .failure(URLError(.dataLengthExceedsMaximum))
        } else if let error {
            result = .failure(error)
        } else if let response {
            result = .success((buffer, response))
        } else {
            result = .failure(URLError(.badServerResponse))
        }
        lock.unlock()
        continuation?.resume(with: result)
    }
}
