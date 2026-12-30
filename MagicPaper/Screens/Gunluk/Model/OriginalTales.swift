import UIKit

// MARK: - MagicPaper Original (spec 2026-11-12)
//
// Uzaktan akışın kendi masalları Masallar'da klasiklerin okuyucusuyla okunur.
// Kişiselleştirilmez; her çocuk aynı metni okur.

extension FeedOriginal {
    /// Masalın klasik biçimi. Kapak adı `original:<slug>:<özetin başı>`:
    /// kapak değişince ad da değişir, eski görsel önbellekte kalmaz.
    var classicTale: ClassicTale {
        ClassicTale(
            id: id, slug: slug, title: title, origin: .orijinal, byline: "Original",
            ageMin: ageMin, ageMax: ageMax, minutes: minutes, summary: summary,
            shelves: mode == "bedtime" ? [.orijinal, .uyku] : [.orijinal],
            cover: OriginalCovers.name(slug: slug, sha256: cover.sha256), coverFocus: .center,
            attribution: "MagicPaper Original.", coverCredit: "Kapak: MagicPaper.",
            soft: ClassicText(pages: pages, illustrations: art?.map {
                ClassicPageIllustration(asset: OriginalPages.name(slug: slug, sha256: $0.sha256),
                                        altText: $0.altText, picture: $0.picture)
            }), classic: nil, seriesID: nil, episode: nil)
    }
}

/// İnen resimli masalın sayfaları (`RemoteContentStore.originalFileURL`).
/// Okuyucu `asset:` adını önce burada arar.
enum OriginalPages {
    static let prefix = "original-file:"

    static func name(slug: String, sha256: String) -> String { "\(prefix)\(slug):\(sha256.prefix(12))" }

    static func url(for name: String, store: RemoteContentStore = RemoteContentStore()) -> URL? {
        guard name.hasPrefix(prefix) else { return nil }
        let parts = name.dropFirst(prefix.count).split(separator: ":")
        guard parts.count == 2 else { return nil }
        return store.originalFileURL(slug: String(parts[0]), sha256: String(parts[1]))
    }
}

/// Original kapakları asset kataloğunda değil, cihazda: resimli masalınki sayfalarıyla
/// (`originalFileURL`), öbürlerininki kendi klasöründe (`originalCoverURL`).
enum OriginalCovers {
    static let prefix = "original:"
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 32
        cache.totalCostLimit = 24 * 1024 * 1024
        return cache
    }()

    static func name(slug: String, sha256: String) -> String { "\(prefix)\(slug):\(sha256.prefix(12))" }

    static func slug(in name: String) -> String? {
        guard name.hasPrefix(prefix) else { return nil }
        return name.dropFirst(prefix.count).split(separator: ":").first.map(String.init)
    }

    static func image(named name: String, store: RemoteContentStore = RemoteContentStore()) -> UIImage? {
        guard let slug = slug(in: name) else { return nil }
        if let hit = cache.object(forKey: name as NSString) { return hit }
        let digest = name.split(separator: ":").last.map(String.init) ?? ""
        guard let image = UIImage(contentsOfFile: store.originalFileURL(slug: slug, sha256: digest).path)
            ?? UIImage(contentsOfFile: store.originalCoverURL(slug: slug).path) else { return nil }
        if let cg = image.cgImage {
            cache.setObject(image, forKey: name as NSString, cost: cg.bytesPerRow * cg.height)
        }
        return image
    }
}

/// Okuyucunun main-actor dışı sorguları için Original masalların kapak adları.
/// `RemoteContentService.originals` her değiştiğinde güncellenir.
enum OriginalIndex {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var covers: [UUID: String] = [:]

    static func update(_ originals: [FeedOriginal]) {
        let map = Dictionary(originals.map { ($0.id, OriginalCovers.name(slug: $0.slug, sha256: $0.cover.sha256)) },
                             uniquingKeysWith: { first, _ in first })
        lock.lock(); covers = map; lock.unlock()
    }

    static func cover(for id: UUID) -> String? {
        lock.lock(); defer { lock.unlock() }
        return covers[id]
    }
}
