import XCTest
import CryptoKit
import StoryEngine
@testable import MagicPaper

/// Serves canned responses by path. No real network in tests.
final class StubContentProtocol: URLProtocol {
    nonisolated(unsafe) static var responses: [String: (status: Int, body: Data)] = [:]
    nonisolated(unsafe) static var requests: [URL] = []
    /// İsteklerin kendisi: ağ kısıtları başlıkta değil, istekte durur.
    nonisolated(unsafe) static var asked: [URLRequest] = []
    private static let lock = NSLock()

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else { return }
        Self.lock.lock()
        Self.requests.append(url)
        Self.asked.append(request)
        Self.lock.unlock()
        guard let response = Self.responses[url.path] else {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        let http = HTTPURLResponse(url: url, statusCode: response.status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: http, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: response.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubContentProtocol.self]
        return URLSession(configuration: configuration)
    }
}

/// The publisher's side, as a test plays it.
struct TestPublisher {
    let privateKey = Curve25519.Signing.PrivateKey()
    var publicKeyBase64: String { privateKey.publicKey.rawRepresentation.base64EncodedString() }

    func sign(_ data: Data) -> Data {
        Data(try! privateKey.signature(for: data).base64EncodedString().utf8)
    }

    static func story(_ title: String, day: String = "2026-10-01", age: String = "3-8",
                      category: DailyStoryCategory = .bedtime, id: UUID = UUID()) -> FeedStory {
        FeedStory(id: id, publishDate: day, title: title, category: category, ageRange: age, readingTime: 3,
                  content: "Bir zamanlar.", moralLesson: "Ders.", emoji: "⭐️")
    }

    static func feedData(version: Int, stories: [FeedStory], package: CatalogPackageRef? = nil,
                         schema: Int = ContentFeed.supportedSchemaVersion, originals: [FeedOriginal] = []) -> Data {
        let feed = ContentFeed(schemaVersion: schema, feedVersion: version, publishedAt: "2026-10-06",
                               stories: stories, catalogPackage: package, originals: originals)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try! encoder.encode(feed)
    }

    static let cover = Data([0xFF, 0xD8, 0xFF, 0xE0]) + Data(repeating: 3, count: 32)

    static func original(_ slug: String, cover: Data = TestPublisher.cover, day: String = "2026-10-01",
                         mode: String = "bedtime", id: UUID = UUID()) -> FeedOriginal {
        let digest = SHA256.hash(data: cover).map { String(format: "%02x", $0) }.joined()
        return FeedOriginal(id: id, slug: slug, title: "Fenerin Sesi", mode: mode, ageMin: 5, ageMax: 7,
                            minutes: 4, summary: "Lale feneri yakar.", characters: ["Lale"],
                            pages: ["Bir.", "İki.", "Üç."], publishDate: day,
                            cover: .init(path: "originals/\(slug).jpg", sha256: digest))
    }

    /// Her sayfasının kendi resmi olan masal, sunulacak dosyalarıyla.
    static func pictureBook(_ slug: String, day: String = "2026-10-01", seed: UInt8 = 1, id: UUID = UUID())
        -> (tale: FeedOriginal, files: [String: Data]) {
        func digest(_ data: Data) -> String { SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() }
        let cover = Data([0xFF, 0xD8, 0xFF, 0xE0, 0, seed])
        var tale = original(slug, cover: cover, day: day, id: id)
        var files = [tale.cover.path: cover]
        tale.art = tale.pages.indices.map { index in
            let data = Data([0xFF, 0xD8, 0xFF, 0xE0, UInt8(index + 1), seed])
            let path = "originals/\(slug)/page-\(String(format: "%02d", index + 1))-\(digest(data).prefix(12)).jpg"
            files[path] = data
            return .init(path: path, sha256: digest(data), altText: "Sayfa \(index + 1).",
                         picture: .init(ink: .dark, text: .top, textEdge: 0.4, focusX: 0.5))
        }
        return (tale, files)
    }

    static func reference(for package: Data, version: String = "2.1.1") -> CatalogPackageRef {
        let digest = SHA256.hash(data: package).map { String(format: "%02x", $0) }.joined()
        return CatalogPackageRef(version: version, schemaVersion: ContentPackage.currentSchemaVersion,
                                 path: "catalog/\(version).json", sha256: digest)
    }
}

/// Test packages built from the app's own bundled content.
enum TestPackages {
    static let bundled: ContentCatalogLoader.Result = try! ContentCatalogLoader().load()

    /// The bundled sources at version 2.1.1, optionally with a pilot blueprint broken.
    static func newer(breakWeight: Bool = false) -> Data {
        var sources = ContentPackage.bundledSources()
        func edit(_ index: Int, _ change: (inout [String: Any]) -> Void) {
            var object = try! JSONSerialization.jsonObject(with: sources.libraries[index].data) as! [String: Any]
            change(&object)
            sources.libraries[index] = .init(name: sources.libraries[index].name,
                                             data: try! JSONSerialization.data(withJSONObject: object))
        }
        edit(0) { $0["version"] = "2.1.1" }
        if breakWeight {
            edit(1) { pilot in
                var blueprints = pilot["blueprints"] as! [[String: Any]]
                blueprints[0]["aggregateWeight"] = -1
                pilot["blueprints"] = blueprints
            }
        }
        return try! ContentPackage.build(version: "2.1.1", libraries: sources.libraries, beats: sources.beats)
    }
}

@MainActor
final class RemoteContentTests: XCTestCase {

    private let publisher = TestPublisher()
    private var directory: URL!
    private var store: RemoteContentStore!
    private var defaults: UserDefaults!
    private var suite = ""
    private let root = "https://content.test/content/"

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("RemoteContentTests-\(UUID())")
        store = RemoteContentStore(directory: directory)
        suite = "RemoteContentTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
        StubContentProtocol.responses = [:]
        StubContentProtocol.requests = []
        StubContentProtocol.asked = []
    }

    override func tearDown() async throws {
        store.eraseAll()
        defaults.removePersistentDomain(forName: suite)
    }

    // MARK: - Helpers

    private var config: RemoteContentConfig { RemoteContentConfig.make(base: root, key: publisher.publicKeyBase64)! }

    private func service(now: @escaping () -> Date = Date.init, isBundled: @escaping (UUID) -> Bool = { _ in false },
                         hasRoom: @escaping () -> Bool = { true }) -> RemoteContentService {
        RemoteContentService(config: config, store: store, session: StubContentProtocol.session(),
                             defaults: defaults, now: now, bundledCatalog: { TestPackages.bundled },
                             isBundled: isBundled, hasRoom: hasRoom)
    }

    private func serve(_ feed: Data, signature: Data? = nil) {
        StubContentProtocol.responses["/content/feed.json"] = (200, feed)
        StubContentProtocol.responses["/content/feed.json.sig"] = (200, signature ?? publisher.sign(feed))
    }

    private func serve(package: Data, at reference: CatalogPackageRef) {
        StubContentProtocol.responses["/content/" + reference.path] = (200, package)
    }

    private func resolver() -> CatalogSourceResolver {
        CatalogSourceResolver(store: store, key: config.key, history: CatalogSnapshotStore(root: directory.appendingPathComponent("History")))
    }

    // MARK: - Configuration

    func testNoKeyMeansNoRemoteContent() async {
        XCTAssertNil(RemoteContentConfig.make(base: root, key: ""))
        XCTAssertNil(RemoteContentConfig.make(base: root, key: "not-a-key"))
        let disabled = RemoteContentService(config: nil, store: store, session: StubContentProtocol.session(),
                                            defaults: defaults, bundledCatalog: { nil })
        let outcome = await disabled.refresh()
        XCTAssertEqual(outcome, .disabled)
        XCTAssertTrue(StubContentProtocol.requests.isEmpty)
    }

    func testPlainHTTPIsRefused() {
        XCTAssertNil(RemoteContentConfig.make(base: "http://content.test/content", key: publisher.publicKeyBase64))
        XCTAssertNil(RemoteContentConfig.make(base: "https://content.test/content?u=1", key: publisher.publicKeyBase64))
        XCTAssertEqual(config.feedURL.absoluteString, "https://content.test/content/feed.json")
    }

    func testTheShippedInfoPlistHasNoKeyYet() {
        // Until the publisher's key is put in, the app takes no remote content.
        let key = Bundle.main.object(forInfoDictionaryKey: RemoteContentConfig.signingKeyKey) as? String
        XCTAssertNotNil(key, "Info.plist must declare the key, even empty")
    }

    // MARK: - Feed

    func testASignedFeedIsKept() async {
        serve(TestPublisher.feedData(version: 1, stories: [TestPublisher.story("A")]))
        let content = service()

        let outcome = await content.refresh()

        XCTAssertEqual(outcome, .updated(feedVersion: 1))
        XCTAssertEqual(content.feed?.stories.map(\.title), ["A"])
        XCTAssertEqual(store.feed(key: config.key)?.feedVersion, 1)
    }

    func testTheRequestsCarryNothingAboutTheFamily() async {
        serve(TestPublisher.feedData(version: 1, stories: [TestPublisher.story("A")]))
        await service().refresh()
        XCTAssertFalse(StubContentProtocol.requests.isEmpty)
        for url in StubContentProtocol.requests {
            XCTAssertNil(url.query, "\(url)")
        }
    }

    func testATamperedFeedIsRefused() async {
        let signed = TestPublisher.feedData(version: 1, stories: [TestPublisher.story("A")])
        let altered = TestPublisher.feedData(version: 1, stories: [TestPublisher.story("B")])
        serve(altered, signature: publisher.sign(signed))

        let outcome = await service().refresh()

        XCTAssertEqual(outcome, .failed)
        XCTAssertNil(store.feed(key: config.key))
    }

    func testAFeedSignedWithAnotherKeyIsRefused() async {
        let data = TestPublisher.feedData(version: 1, stories: [TestPublisher.story("A")])
        serve(data, signature: TestPublisher().sign(data))
        let outcome = await service().refresh()
        XCTAssertEqual(outcome, .failed)
    }

    func testANewerSchemaIsRefused() async {
        serve(TestPublisher.feedData(version: 1, stories: [], schema: ContentFeed.supportedSchemaVersion + 1))
        let outcome = await service().refresh()
        XCTAssertEqual(outcome, .failed)
    }

    func testAnOlderFeedIsNotReplayed() async {
        serve(TestPublisher.feedData(version: 5, stories: [TestPublisher.story("Yeni")]))
        let content = service()
        await content.refresh()

        serve(TestPublisher.feedData(version: 4, stories: [TestPublisher.story("Eski")]))
        let outcome = await content.refresh()

        XCTAssertEqual(outcome, .unchanged)
        XCTAssertEqual(store.feed(key: config.key)?.feedVersion, 5)
        XCTAssertEqual(content.feed?.stories.map(\.title), ["Yeni"])
    }

    func testOfflineTheLastFeedIsRead() async {
        serve(TestPublisher.feedData(version: 1, stories: [TestPublisher.story("A")]))
        await service().refresh()

        StubContentProtocol.responses = [:]
        let relaunched = service()
        let outcome = await relaunched.refresh()

        XCTAssertEqual(outcome, .failed)
        XCTAssertEqual(relaunched.feed?.stories.map(\.title), ["A"])
    }

    func testOneUnreadableStoryDoesNotTakeTheFeedDown() throws {
        var object = try JSONSerialization.jsonObject(
            with: TestPublisher.feedData(version: 1, stories: [TestPublisher.story("A"), TestPublisher.story("B")])
        ) as! [String: Any]
        var stories = object["stories"] as! [[String: Any]]
        stories[1]["category"] = "a-category-from-the-future"
        object["stories"] = stories
        let data = try JSONSerialization.data(withJSONObject: object)

        let feed = try ContentFeed.verified(data, signature: publisher.sign(data), key: config.key)
        XCTAssertEqual(feed.stories.map(\.title), ["A"])
    }

    func testDuplicateStoriesAreRefused() {
        let id = UUID()
        let data = TestPublisher.feedData(version: 1, stories: [TestPublisher.story("A", id: id),
                                                                TestPublisher.story("B", id: id)])
        XCTAssertThrowsError(try ContentFeed.verified(data, signature: publisher.sign(data), key: config.key))
    }

    func testAPackagePathOutsideTheCatalogFolderIsRefused() {
        for path in ["../secret.json", "https://elsewhere.test/x.json", "catalog/../x.json", "catalog/x.json?u=1",
                     "catalog/2.1.1.json/../../x", "catalog\\2.1.1.json", "catalog/%2e%2e/2.1.1.json"] {
            let reference = CatalogPackageRef(version: "2.1.1", schemaVersion: 1, path: path,
                                              sha256: String(repeating: "a", count: 64))
            let data = TestPublisher.feedData(version: 1, stories: [], package: reference)
            XCTAssertThrowsError(try ContentFeed.verified(data, signature: publisher.sign(data), key: config.key), path)
        }
    }

    func testForegroundRunsAreSpacedOut() async {
        serve(TestPublisher.feedData(version: 1, stories: [TestPublisher.story("A")]))
        var now = Date(timeIntervalSince1970: 1_800_000_000)
        let content = service(now: { now })

        let first = await content.refreshIfDue()
        XCTAssertEqual(first, .updated(feedVersion: 1))
        now += 10 * 60
        let soon = await content.refreshIfDue()
        XCTAssertEqual(soon, .skipped)
        now += RemoteContentService.minimumInterval
        let later = await content.refreshIfDue()
        XCTAssertEqual(later, .unchanged)
    }

    // MARK: - Catalog package

    func testANewerPackageIsStagedAndUsedFromTheNextLaunch() async throws {
        let package = TestPackages.newer()
        let reference = TestPublisher.reference(for: package)
        serve(TestPublisher.feedData(version: 1, stories: [], package: reference))
        serve(package: package, at: reference)

        await service().refresh()

        XCTAssertNotNil(store.stagedPackage)
        XCTAssertNil(store.activePackage, "Nothing changes under a running session")

        let resolved = try resolver().resolve()
        XCTAssertTrue(resolved.fromPackage)
        XCTAssertEqual(resolved.result.catalog.version, "2.1.1")
        XCTAssertEqual(resolved.result.report.source, .remotePackage("2.1.1"))
        XCTAssertNil(store.stagedPackage)
        XCTAssertNotNil(store.activePackage)
    }

    func testAPackageThatIsNotThePublishedOneIsNotStaged() async {
        let package = TestPackages.newer()
        let reference = TestPublisher.reference(for: package)
        serve(TestPublisher.feedData(version: 1, stories: [], package: reference))
        var altered = package
        altered.append(contentsOf: Data(" ".utf8))
        serve(package: altered, at: reference)
        let content = service()

        await content.refresh()
        XCTAssertNil(store.stagedPackage)

        // A stale cache, not a bad package: the right body is taken next run.
        serve(package: package, at: reference)
        await content.refresh()
        XCTAssertNotNil(store.stagedPackage)
    }

    func testARefusalIsRememberedForThisBuildOnly() async {
        let package = TestPackages.newer(breakWeight: true)
        let reference = TestPublisher.reference(for: package)
        serve(TestPublisher.feedData(version: 1, stories: [], package: reference))
        serve(package: package, at: reference)
        await service().refresh()

        XCTAssertEqual(defaults.stringArray(forKey: RemoteContentService.rejectedPackagesKey),
                       [RemoteContentService.buildNumber + ":" + reference.sha256])
    }

    func testAnOversizedFeedIsRefused() async {
        serve(Data(repeating: 32, count: RemoteContentService.maxFeedBytes + 1))
        let outcome = await service().refresh()
        XCTAssertEqual(outcome, .failed)
    }

    func testAStoryWithABadlyWrittenDayIsSkipped() throws {
        var object = try JSONSerialization.jsonObject(
            with: TestPublisher.feedData(version: 1, stories: [TestPublisher.story("A"), TestPublisher.story("B")])
        ) as! [String: Any]
        var stories = object["stories"] as! [[String: Any]]
        stories[1]["publishDate"] = "2026-9-1"
        object["stories"] = stories
        let data = try JSONSerialization.data(withJSONObject: object)

        let feed = try ContentFeed.verified(data, signature: publisher.sign(data), key: config.key)
        XCTAssertEqual(feed.stories.map(\.title), ["A"])
    }

    func testABrokenPackageIsNotStaged() async throws {
        let package = TestPackages.newer(breakWeight: true)
        let reference = TestPublisher.reference(for: package)
        serve(TestPublisher.feedData(version: 1, stories: [], package: reference))
        serve(package: package, at: reference)

        await service().refresh()

        XCTAssertNil(store.stagedPackage)
        let resolved = try resolver().resolve()
        XCTAssertFalse(resolved.fromPackage)
        XCTAssertEqual(resolved.result.catalog.version, TestPackages.bundled.catalog.version)
    }

    func testARefusedPackageIsNotDownloadedAgain() async {
        let package = TestPackages.newer(breakWeight: true)
        let reference = TestPublisher.reference(for: package)
        serve(TestPublisher.feedData(version: 1, stories: [], package: reference))
        serve(package: package, at: reference)
        let content = service()
        await content.refresh()

        StubContentProtocol.requests = []
        await content.refresh()

        XCTAssertFalse(StubContentProtocol.requests.contains { $0.path.hasSuffix(reference.path) })
    }

    func testAPackageThatFailedToDownloadIsTriedAgain() async {
        let package = TestPackages.newer()
        let reference = TestPublisher.reference(for: package)
        serve(TestPublisher.feedData(version: 1, stories: [], package: reference))
        let content = service()
        await content.refresh()
        XCTAssertNil(store.stagedPackage)

        serve(package: package, at: reference)
        await content.refresh()
        XCTAssertNotNil(store.stagedPackage)
    }

    func testWithdrawingThePackageGivesTheBundleBack() async throws {
        let package = TestPackages.newer()
        let reference = TestPublisher.reference(for: package)
        serve(TestPublisher.feedData(version: 1, stories: [], package: reference))
        serve(package: package, at: reference)
        let content = service()
        await content.refresh()
        XCTAssertTrue(try resolver().resolve().fromPackage)

        serve(TestPublisher.feedData(version: 2, stories: [], package: nil))
        await content.refresh()

        XCTAssertNil(store.activePackage)
        XCTAssertFalse(try resolver().resolve().fromPackage)
    }

    func testAnActivePackageTheFeedDoesNotNameIsDropped() throws {
        let package = TestPackages.newer()
        let feed = TestPublisher.feedData(version: 1, stories: [],
                                          package: TestPublisher.reference(for: TestPackages.newer(breakWeight: true)))
        try store.saveFeed(feed, signature: publisher.sign(feed))
        try store.stage(package)

        let resolved = try resolver().resolve()

        XCTAssertFalse(resolved.fromPackage)
        XCTAssertNil(store.activePackage)
    }

    func testWithoutAKeyTheBundleServesEvenWithAPackageOnDisk() throws {
        let package = TestPackages.newer()
        let feed = TestPublisher.feedData(version: 1, stories: [], package: TestPublisher.reference(for: package))
        try store.saveFeed(feed, signature: publisher.sign(feed))
        try store.stage(package)

        let resolved = try CatalogSourceResolver(store: store, key: nil, history: CatalogSnapshotStore(root: directory.appendingPathComponent("History"))).resolve()
        XCTAssertFalse(resolved.fromPackage)
    }

    // MARK: - MagicPaper Original

    func testAFeedWithoutOriginalsStillReads() throws {
        let json = #"{"schemaVersion":1,"feedVersion":3,"publishedAt":"2026-10-06","stories":[]}"#
        XCTAssertEqual(try JSONDecoder().decode(ContentFeed.self, from: Data(json.utf8)).originals, [])
    }

    func testAMalformedOriginalIsDroppedNotTheFeed() throws {
        let good = TestPublisher.original("fener")
        var object = try JSONSerialization.jsonObject(
            with: TestPublisher.feedData(version: 1, stories: [], originals: [good])) as! [String: Any]
        var originals = object["originals"] as! [[String: Any]]
        var bad = originals[0]
        bad["slug"] = "../kacak"
        bad["id"] = UUID().uuidString
        originals.append(bad)
        object["originals"] = originals
        let feed = try JSONDecoder().decode(ContentFeed.self, from: JSONSerialization.data(withJSONObject: object))
        XCTAssertEqual(feed.originals.map(\.slug), ["fener"])
    }

    func testOriginalCoversAreDownloadedAndVerified() async {
        let original = TestPublisher.original("fener")
        serve(TestPublisher.feedData(version: 1, stories: [], originals: [original]))
        StubContentProtocol.responses["/content/originals/fener.jpg"] = (200, TestPublisher.cover)
        let content = service()

        await content.refresh()

        XCTAssertEqual(content.originals.map(\.slug), ["fener"])
        XCTAssertEqual(store.originalCover(slug: "fener"), TestPublisher.cover)
    }

    func testAnOriginalWhoseCoverDoesNotMatchStaysHidden() async {
        serve(TestPublisher.feedData(version: 1, stories: [], originals: [TestPublisher.original("fener")]))
        StubContentProtocol.responses["/content/originals/fener.jpg"] = (200, Data([0xFF, 0xD8, 0x00]))
        let content = service()

        await content.refresh()

        XCTAssertEqual(content.originals, [])
        XCTAssertNil(store.originalCover(slug: "fener"))
    }

    func testAnOriginalLeavingTheFeedTakesItsCoverAlong() async {
        serve(TestPublisher.feedData(version: 1, stories: [], originals: [TestPublisher.original("fener")]))
        StubContentProtocol.responses["/content/originals/fener.jpg"] = (200, TestPublisher.cover)
        let content = service()
        await content.refresh()

        serve(TestPublisher.feedData(version: 2, stories: []))
        await content.refresh()

        XCTAssertEqual(content.originals, [])
        XCTAssertNil(store.originalCover(slug: "fener"))
    }

    func testStoredCoversServeOfflineFromTheNextLaunch() async {
        serve(TestPublisher.feedData(version: 1, stories: [], originals: [TestPublisher.original("fener")]))
        StubContentProtocol.responses["/content/originals/fener.jpg"] = (200, TestPublisher.cover)
        await service().refresh()

        StubContentProtocol.responses = [:]
        XCTAssertEqual(service().originals.map(\.slug), ["fener"])
    }

    // MARK: - İnen resimli masallar (30 Aralık 2026)

    private func serve(files: [String: Data]) {
        for (path, data) in files { StubContentProtocol.responses["/content/" + path] = (200, data) }
    }

    private func serve(_ version: Int, _ tales: [FeedOriginal]) {
        serve(TestPublisher.feedData(version: version, stories: [], originals: tales))
    }

    func testAPictureBookIsDownloadedOnceAndOpensOffline() async throws {
        let book = TestPublisher.pictureBook("fener")
        serve(1, [book.tale])
        serve(files: book.files)
        await service().refresh()

        // Uçak modu: hiçbir adres cevap vermiyor, uygulama yeniden açılıyor.
        StubContentProtocol.responses = [:]
        StubContentProtocol.requests = []
        let offline = service()
        XCTAssertEqual(offline.originals, [book.tale])
        await offline.refresh()
        XCTAssertEqual(offline.originals, [book.tale])
        for file in book.tale.files {
            let url = store.originalFileURL(slug: "fener", sha256: file.sha256)
            XCTAssertTrue(file.matches(try Data(contentsOf: url)))
        }

        // İnmiş masal yeniden istenmez.
        serve(1, [book.tale])
        serve(files: book.files)
        StubContentProtocol.requests = []
        await offline.refresh()
        XCTAssertFalse(StubContentProtocol.requests.contains { $0.path.hasSuffix(".jpg") })
    }

    func testAHalfDownloadedPictureBookStaysHiddenAndResumes() async {
        let book = TestPublisher.pictureBook("fener")
        serve(1, [book.tale])
        serve(files: book.files)
        let last = "/content/" + book.tale.art![2].path
        StubContentProtocol.responses[last] = nil
        let content = service()
        await content.refresh()
        XCTAssertEqual(content.originals, [])
        XCTAssertEqual(service().originals, [])

        serve(files: book.files)
        StubContentProtocol.requests = []
        await content.refresh()
        XCTAssertEqual(content.originals, [book.tale])
        XCTAssertEqual(StubContentProtocol.requests.map(\.path).filter { $0.hasSuffix(".jpg") }, [last])
    }

    func testABrokenPageHoldsBackOnlyItsOwnBook() async {
        let bad = TestPublisher.pictureBook("bozuk", day: "2026-10-02", seed: 1)
        let good = TestPublisher.pictureBook("saglam", day: "2026-10-01", seed: 2)
        serve(1, [bad.tale, good.tale])
        serve(files: bad.files)
        serve(files: good.files)
        StubContentProtocol.responses["/content/" + bad.tale.art![0].path] = (200, Data([0xFF, 0xD8]))
        let content = service()
        await content.refresh()
        XCTAssertEqual(content.originals, [good.tale])
        XCTAssertFalse(store.hasOriginalFile(slug: "bozuk", sha256: bad.tale.art![0].sha256))
    }

    func testAChangedBookKeepsItsOldPagesUntilTheNewOnesArrive() async {
        let id = UUID()
        let old = TestPublisher.pictureBook("fener", seed: 1, id: id)
        let new = TestPublisher.pictureBook("fener", seed: 2, id: id)
        serve(1, [old.tale])
        serve(files: old.files)
        let content = service()
        await content.refresh()

        serve(2, [new.tale])
        await content.refresh()
        XCTAssertEqual(content.originals, [old.tale])
        XCTAssertEqual(service().originals, [old.tale])

        serve(files: new.files)
        await content.refresh()
        XCTAssertEqual(content.originals, [new.tale])
        XCTAssertFalse(store.hasOriginalFile(slug: "fener", sha256: old.tale.cover.sha256))
    }

    func testAWithdrawnBookLeavesTheDevice() async {
        let book = TestPublisher.pictureBook("fener")
        serve(1, [book.tale])
        serve(files: book.files)
        let content = service()
        await content.refresh()

        serve(2, [])
        await content.refresh()
        XCTAssertEqual(content.originals, [])
        XCTAssertFalse(store.hasOriginalFile(slug: "fener", sha256: book.tale.cover.sha256))
    }

    func testABundledTaleIsNotDownloaded() async {
        let book = TestPublisher.pictureBook("fener")
        serve(1, [book.tale, TestPublisher.original("ninni")])
        serve(files: book.files)
        await service(isBundled: { _ in true }).refresh()
        XCTAssertFalse(StubContentProtocol.requests.contains { $0.path.hasSuffix(".jpg") })
    }

    func testAFullPhoneTakesNoPictureBooks() async {
        let book = TestPublisher.pictureBook("fener")
        serve(1, [book.tale])
        serve(files: book.files)
        let content = service(hasRoom: { false })
        await content.refresh()
        XCTAssertEqual(content.originals, [])
        XCTAssertFalse(StubContentProtocol.requests.contains { $0.path.hasSuffix(".jpg") })
    }

    func testPicturesAreAskedForOnlyOnFreeNetworks() async {
        let book = TestPublisher.pictureBook("fener")
        serve(1, [book.tale])
        serve(files: book.files)
        await service().refresh()
        let pictures = StubContentProtocol.asked.filter { $0.url!.path.hasSuffix(".jpg") }
        XCTAssertEqual(pictures.count, 4)
        XCTAssertTrue(pictures.allSatisfy { !$0.allowsExpensiveNetworkAccess && !$0.allowsConstrainedNetworkAccess })
        XCTAssertTrue(StubContentProtocol.asked.contains { $0.url!.path.hasSuffix("feed.json") && $0.allowsExpensiveNetworkAccess })
    }

    func testABookWithAMissingOrForeignPagePathIsDropped() {
        var short = TestPublisher.pictureBook("fener").tale
        short.art?.removeLast()
        XCTAssertFalse(short.isWellFormed)
        var foreign = TestPublisher.pictureBook("fener").tale
        foreign.art![0] = .init(path: "originals/../kacak.jpg", sha256: foreign.art![0].sha256,
                                altText: "Sayfa.", picture: foreign.art![0].picture)
        XCTAssertFalse(foreign.isWellFormed)
        XCTAssertTrue(TestPublisher.pictureBook("fener").tale.isWellFormed)
    }

    /// Okuyucuya kadar: inen masalın sayfası tam ekran düzende, resmi dosyadan açılır.
    func testADownloadedPageReachesTheReader() async throws {
        let picture = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 60)).jpegData(withCompressionQuality: 0.9) {
            UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 40, height: 60))
        }
        let slug = "deneme-\(UUID().uuidString.lowercased())"
        let shared = RemoteContentStore()
        let sha = SHA256.hash(data: picture).map { String(format: "%02x", $0) }.joined()
        try shared.saveOriginalFile(picture, slug: slug, sha256: sha)
        defer { try? FileManager.default.removeItem(at: shared.originalFileURL(slug: slug, sha256: sha).deletingLastPathComponent()) }

        var tale = TestPublisher.original(slug, cover: picture)
        tale.art = tale.pages.indices.map { _ in
            .init(path: "", sha256: sha, altText: "Kırmızı.", picture: .init(ink: .dark, text: .top))
        }
        let story = ClassicReading.story(for: tale.classicTale, narration: .soft, childID: nil, childName: "", savedPage: nil)
        let page = try XCTUnwrap(ReaderStory(from: story).leaves.compactMap(\.page).first)
        XCTAssertEqual(page.composition, .picture)
        let image = await ReaderImageLoader.shared.image(named: try XCTUnwrap(page.imageRef), targetPixelWidth: 60)
        XCTAssertNotNil(image)
        XCTAssertNotNil(OriginalCovers.image(named: tale.classicTale.cover))
    }
}
