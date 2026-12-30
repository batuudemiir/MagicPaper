import Foundation
import CryptoKit

/// The content feed (FAZ 15): Günün masalı, the educational stories, and which
/// catalog package the engine should use — changed without an app update.
///
/// Read only after its signature has been checked (`ContentFeed.verified`).
/// What is on disk is the signed bytes, never a re-encoding, so the signature
/// can be checked again on every launch.
struct ContentFeed: Codable, Equatable {
    /// The feed format this app reads. A feed in a newer format is refused
    /// whole, and the last one this app could read stays.
    static let supportedSchemaVersion = 1

    let schemaVersion: Int
    /// Rises with every publish. A feed that is not newer than the stored one
    /// is not taken — an old, validly signed feed cannot be replayed.
    let feedVersion: Int
    let publishedAt: String
    let stories: [FeedStory]
    /// `nil` takes any downloaded package out of use: the bundle serves again.
    let catalogPackage: CatalogPackageRef?
    /// Uzaktan bayraklar (Faz 6): yalnızca `MPRemoteFlags.known` içindekiler okunur.
    let flags: [String: Bool]?
    /// MagicPaper Original masalları (spec 2026-11-12). Eski akışlarda yok: boş.
    let originals: [FeedOriginal]

    let weeklyPicks: FeedWeeklyPicks?

    enum CodingKeys: String, CodingKey {
        case schemaVersion, feedVersion, publishedAt, stories, catalogPackage, flags, originals, weeklyPicks
    }

    init(schemaVersion: Int = supportedSchemaVersion, feedVersion: Int, publishedAt: String,
         stories: [FeedStory], catalogPackage: CatalogPackageRef?, flags: [String: Bool]? = nil,
         originals: [FeedOriginal] = [], weeklyPicks: FeedWeeklyPicks? = nil) {
        self.schemaVersion = schemaVersion
        self.feedVersion = feedVersion
        self.publishedAt = publishedAt
        self.stories = stories
        self.catalogPackage = catalogPackage
        self.flags = flags
        self.originals = originals
        self.weeklyPicks = weeklyPicks
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
        feedVersion = try container.decode(Int.self, forKey: .feedVersion)
        publishedAt = try container.decode(String.self, forKey: .publishedAt)
        // One story this app cannot read — a category added later — is
        // skipped, not allowed to take the whole feed down with it.
        stories = try container.decode([Lossy<FeedStory>].self, forKey: .stories).compactMap(\.value)
        catalogPackage = try container.decodeIfPresent(CatalogPackageRef.self, forKey: .catalogPackage)
        // Okunamayan bayrak akışı düşürmez.
        flags = (try? container.decodeIfPresent([String: Bool].self, forKey: .flags)) ?? nil
        // Bozuk bir Original akışı düşürmez; aynı id ya da slug ikinci kez gelmez.
        let decoded = ((try? container.decodeIfPresent([Lossy<FeedOriginal>].self, forKey: .originals)) ?? nil)?
            .compactMap(\.value).filter(\.isWellFormed) ?? []
        let picks = try? container.decode(FeedWeeklyPicks.self, forKey: .weeklyPicks)
        weeklyPicks = picks.flatMap { $0.isWellFormed ? $0 : nil }
        var ids: Set<UUID> = []
        var slugs: Set<String> = []
        originals = decoded.filter { ids.insert($0.id).inserted && slugs.insert($0.slug).inserted }
    }

    enum Rejection: Error, Equatable {
        case badSignature
        case unreadable
        case unsupportedSchema(Int)
        case duplicateStory
        case badPackageReference
    }

    /// The feed, if `signature` is the publisher's over exactly these bytes and
    /// the content is something this app can use.
    static func verified(_ data: Data, signature: Data, key: ContentSigningKey) throws -> ContentFeed {
        guard key.isValid(signature, for: data) else { throw Rejection.badSignature }
        let feed: ContentFeed
        do {
            feed = try JSONDecoder().decode(ContentFeed.self, from: data)
        } catch {
            throw Rejection.unreadable
        }
        guard feed.schemaVersion == supportedSchemaVersion else {
            throw Rejection.unsupportedSchema(feed.schemaVersion)
        }
        guard Set(feed.stories.map(\.id)).count == feed.stories.count else { throw Rejection.duplicateStory }
        if let package = feed.catalogPackage, !package.isWellFormed { throw Rejection.badPackageReference }
        return feed
    }
}

struct FeedWeeklyPicks: Codable, Equatable {
    let startsAt: String
    let endsAt: String
    let ids: [UUID]

    /// Bir kez kurulur: pencere her masalın yetkisinde sorulur, kurmak pahalı.
    private static let dates = ISO8601DateFormatter()

    var window: Range<Date>? {
        guard let start = Self.dates.date(from: startsAt),
              let end = Self.dates.date(from: endsAt),
              start < end else { return nil }
        return start..<end
    }

    var isWellFormed: Bool {
        window != nil && (1...12).contains(ids.count) && Set(ids).count == ids.count
    }
}

/// Bir MagicPaper Original masalı. Yayıncının `OriginalFile`'ı ile aynı
/// alanlar; ikisini birlikte değiştirin. Metin akışta, kapak yanında:
/// `cover.path`'teki dosya `cover.sha256`'ya uymuyorsa masal gösterilmez.
struct FeedOriginal: Codable, Equatable {
    struct Cover: Codable, Equatable {
        let path: String
        let sha256: String
    }

    /// Tam sayfa resimli masalın bir sayfası (30 Aralık 2026). Dosya adı özetin
    /// başını taşır: resim değişince adresi de değişir.
    struct PageArt: Codable, Equatable {
        let path: String
        let sha256: String
        let altText: String
        let picture: StoryPagePicture
    }

    let id: UUID
    let slug: String
    let title: String
    /// `bedtime` | `learning` | `adventure`. Bilinmeyen mod masalı düşürmez.
    let mode: String
    let ageMin: Int
    let ageMax: Int
    let minutes: Int
    let summary: String
    let characters: [String]
    let pages: [String]
    /// `yyyy-MM-dd`; o günden önce gösterilmez.
    let publishDate: String
    let cover: Cover
    /// Boşsa masal yalnız metindir. Doluysa her sayfanın resmi vardır ve masal,
    /// kapağı ve bütün sayfaları cihaza inmeden görünmez.
    var art: [PageArt]? = nil

    /// Yayıncının yazdığı biçim: slug güvenli, kapak `originals/<slug>.jpg`.
    var isWellFormed: Bool {
        slug.range(of: #"^[a-z0-9]+(-[a-z0-9]+)*$"#, options: .regularExpression) != nil
            && cover.path == "originals/\(slug).jpg"
            && cover.sha256.count == 64 && cover.sha256.allSatisfy { $0.isHexDigit && !$0.isUppercase }
            && publishDate.range(of: #"^[0-9]{4}-[0-9]{2}-[0-9]{2}$"#, options: .regularExpression) != nil
            && !pages.isEmpty && ageMin <= ageMax && isArtWellFormed
    }

    private var isArtWellFormed: Bool {
        guard let art else { return true }
        return art.count == pages.count && art.enumerated().allSatisfy { index, page in
            page.sha256.count == 64 && page.sha256.allSatisfy { $0.isHexDigit && !$0.isUppercase }
                && page.path == "originals/\(slug)/page-\(String(format: "%02d", index + 1))-\(page.sha256.prefix(12)).jpg"
                && !page.altText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    /// Masalın cihazda durması gereken dosyaları: kapak, sonra sayfalar.
    var files: [Cover] { [cover] + (art ?? []).map { Cover(path: $0.path, sha256: $0.sha256) } }

    func matches(_ data: Data) -> Bool { cover.matches(data) }
}

extension FeedOriginal.Cover {
    func matches(_ data: Data) -> Bool {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() == sha256
    }
}

/// One ready-written story in the feed.
struct FeedStory: Codable, Equatable {
    let id: UUID
    /// `yyyy-MM-dd`, in the reader's own calendar day. A story is not shown
    /// before its day.
    let publishDate: String
    let title: String
    let category: DailyStoryCategory
    let ageRange: String
    let readingTime: Int
    let content: String
    let moralLesson: String
    let emoji: String

    enum CodingKeys: String, CodingKey {
        case id, publishDate, title, category, ageRange, readingTime, content, moralLesson, emoji
    }

    init(id: UUID, publishDate: String, title: String, category: DailyStoryCategory, ageRange: String,
         readingTime: Int, content: String, moralLesson: String, emoji: String) {
        self.id = id
        self.publishDate = publishDate
        self.title = title
        self.category = category
        self.ageRange = ageRange
        self.readingTime = readingTime
        self.content = content
        self.moralLesson = moralLesson
        self.emoji = emoji
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        publishDate = try container.decode(String.self, forKey: .publishDate)
        // Days are compared as text, so they must all be written one way.
        guard publishDate.range(of: #"^[0-9]{4}-[0-9]{2}-[0-9]{2}$"#, options: .regularExpression) != nil else {
            throw DecodingError.dataCorruptedError(forKey: .publishDate, in: container,
                                                   debugDescription: "not yyyy-MM-dd")
        }
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        category = try container.decode(DailyStoryCategory.self, forKey: .category)
        ageRange = try container.decode(String.self, forKey: .ageRange)
        readingTime = try container.decode(Int.self, forKey: .readingTime)
        content = try container.decode(String.self, forKey: .content)
        moralLesson = try container.decode(String.self, forKey: .moralLesson)
        emoji = try container.decode(String.self, forKey: .emoji)
    }

    func dailyStory(readOn date: Date?) -> DailyStory {
        DailyStory(id: id, title: title, category: category, ageRange: ageRange, readingTime: readingTime,
                   content: content, moralLesson: moralLesson, emoji: emoji,
                   isRead: date != nil, lastReadDate: date)
    }
}

/// Where the catalog package is and what it must hash to.
///
/// The digest is inside the signed feed, so the one signature covers the
/// package too: a package that does not hash to this is not the one published.
struct CatalogPackageRef: Codable, Equatable {
    let version: String
    let schemaVersion: Int
    /// Relative to the content root, under `catalog/`.
    let path: String
    /// Lowercase hex SHA-256 of the package bytes.
    let sha256: String

    /// Exactly what the publisher writes: `catalog/<x.y.z>.json`.
    var isWellFormed: Bool {
        path.range(of: #"^catalog/[0-9]+\.[0-9]+\.[0-9]+\.json$"#, options: .regularExpression) != nil
            && sha256.count == 64 && sha256.allSatisfy { $0.isHexDigit && !$0.isUppercase }
    }

    func matches(_ data: Data) -> Bool {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() == sha256
    }
}

/// Decodes a value or nothing, so one bad element does not fail an array.
private struct Lossy<Value: Decodable>: Decodable {
    let value: Value?
    init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
}

/// The publisher's public key. The private half never leaves the publisher's
/// machine (`Scripts/ContentPublisher keygen`).
struct ContentSigningKey {
    private let key: Curve25519.Signing.PublicKey

    init?(base64: String) {
        guard let raw = Data(base64Encoded: base64.trimmingCharacters(in: .whitespacesAndNewlines)),
              let key = try? Curve25519.Signing.PublicKey(rawRepresentation: raw) else { return nil }
        self.key = key
    }

    init(_ key: Curve25519.Signing.PublicKey) {
        self.key = key
    }

    /// `signature` is the base64 text the publisher writes next to the feed.
    func isValid(_ signature: Data, for data: Data) -> Bool {
        guard let text = String(data: signature, encoding: .utf8),
              let raw = Data(base64Encoded: text.trimmingCharacters(in: .whitespacesAndNewlines)) else { return false }
        return key.isValidSignature(raw, for: data)
    }
}
