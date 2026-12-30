import UIKit

/// Sayfa çizimlerini yükler.
///
/// Eski okuyucu `FileManagerService.shared.loadImage`'ı doğrudan `body`'nin
/// içinden çağırıyordu: her gövde yeniden değerlendirmesinde ana iş parçacığında
/// senkron disk okuması ve tam çözünürlüklü kod çözme — üstelik 170×170 puntoya
/// çizmek için. Ve gövde her sayfa çevirmede yeniden değerlendiriliyordu, çünkü
/// ilerleme kaydı `StoryGenerationManager.stories`'i yayımlıyor.
///
/// Parmağı takip eden bir kıvrımda bu, projedeki en büyük performans riskiydi.
/// Burada üç şey değişir: kod çözme ana iş parçacığının dışına çıkar, sonuç
/// saklanır, ve görüntü çizileceği boyuta indirgenir.
actor ReaderImageLoader {

    static let shared = ReaderImageLoader()

    /// Tam sayfa resim her yerde aynı boyda istenir ki komşu sayfadan hazır gelsin;
    /// çizimin kendisi bundan küçüktür, büyütülmez.
    static let picturePixels: CGFloat = 2048

    /// `NSCache` kendi kilidini taşır; ilk karede eşzamanlı da okunur (`remembered`).
    private nonisolated(unsafe) let cache = NSCache<NSString, UIImage>()

    private init() {
        // Bir masalda aynı anda en çok üç yaprak canlıdır; sınır cömert. Tam sayfa resim
        // yaklaşık 10 MB: 32 MB'ta okunan sayfanın resmi atılıyor, çevrilirken sayfa bir an boşalıyordu.
        cache.countLimit = 12
        cache.totalCostLimit = 64 * 1024 * 1024
    }

    /// `fileName` için görüntü. Bulunamazsa `nil` — çağıran yer kâğıdı gösterir.
    func image(named fileName: String, targetPixelWidth: CGFloat) -> UIImage? {
        guard targetPixelWidth.isFinite, targetPixelWidth > 0, !Task.isCancelled else { return nil }
        let targetPixelWidth = min(targetPixelWidth.rounded(.up), 4096)
        let key = Self.key(fileName, targetPixelWidth)
        if let hit = cache.object(forKey: key) { return hit }

        // Explicit namespace: bundled art never falls through to private story files.
        if fileName.hasPrefix("asset:") {
            let name = String(fileName.dropFirst("asset:".count))
            // Cihaza inen resimli masal: dosya zaten özetiyle adlandırılmış.
            if let url = OriginalPages.url(for: name) {
                guard let page = ReaderImageLoader.downsample(url, to: targetPixelWidth) else { return nil }
                store(page, key: key)
                return page
            }
            guard !name.isEmpty, let original = UIImage(named: name) else { return nil }
            let longest = max(original.size.width, original.size.height)
            guard longest > 0 else { return nil }
            let ratio = min(max(targetPixelWidth, 1) / longest, 1)
            let size = CGSize(width: original.size.width * ratio, height: original.size.height * ratio)
            guard let thumbnail = original.preparingThumbnail(of: size) else { return nil }
            store(thumbnail, key: key)
            return thumbnail
        }

        guard let directory = FileManagerService.shared.getStoriesDirectoryURL() else {
            return nil
        }
        let url = directory.appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        guard let downsampled = ReaderImageLoader.downsample(url, to: targetPixelWidth) else {
            return nil
        }

        store(downsampled, key: key)
        return downsampled
    }

    /// New story spots use the exact bundle revision saved with the page.
    /// Checksum verification and decoding run on this actor, away from the view.
    func image(art: StoryPageArt, targetPixelWidth: CGFloat) -> UIImage? {
        guard art.isBundledSpot, targetPixelWidth.isFinite, targetPixelWidth > 0, !Task.isCancelled else { return nil }
        let targetPixelWidth = min(targetPixelWidth.rounded(.up), 4096)
        let key = Self.key(art, targetPixelWidth)
        if let hit = cache.object(forKey: key) { return hit }
        guard let url = StorySpotAssetResolver.url(for: art),
              let image = ReaderImageLoader.downsample(url, to: targetPixelWidth) else { return nil }
        store(image, key: key)
        return image
    }

    // MARK: - Bellekte olan

    /// Beklemeden: yalnızca bellekteyse. Sayfa başka bir yaprakta yeniden çizilirken
    /// (masal sonunun ilk karesi) çizim bir an kaybolmasın diye.
    nonisolated func remembered(named fileName: String, targetPixelWidth: CGFloat) -> UIImage? {
        guard targetPixelWidth.isFinite, targetPixelWidth > 0 else { return nil }
        return cache.object(forKey: Self.key(fileName, min(targetPixelWidth.rounded(.up), 4096)))
    }

    nonisolated func remembered(art: StoryPageArt, targetPixelWidth: CGFloat) -> UIImage? {
        guard targetPixelWidth.isFinite, targetPixelWidth > 0 else { return nil }
        return cache.object(forKey: Self.key(art, min(targetPixelWidth.rounded(.up), 4096)))
    }

    private static func key(_ fileName: String, _ width: CGFloat) -> NSString {
        "\(fileName)@\(Int(width.rounded(.up)))" as NSString
    }

    private static func key(_ art: StoryPageArt, _ width: CGFloat) -> NSString {
        "bundle:\(art.bundledFileName ?? ""):\(art.assetDigest ?? "")@\(Int(width.rounded(.up)))" as NSString
    }

    private func store(_ image: UIImage, key: NSString) {
        guard !Task.isCancelled, let cg = image.cgImage else { return }
        cache.setObject(image, forKey: key, cost: cg.bytesPerRow * cg.height)
    }

    /// Tam çözünürlüklü bir kareyi belleğe açmadan, çizileceği boyutta üretir.
    private static func downsample(_ url: URL, to pixelWidth: CGFloat) -> UIImage? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions) else {
            return nil
        }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: max(pixelWidth, 1)
        ] as CFDictionary

        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else {
            return nil
        }
        return UIImage(cgImage: thumbnail).preparingForDisplay() ?? UIImage(cgImage: thumbnail)
    }
}
