import UIKit

/// Tanıtımın büyük resimleri (beş arkadaşın portresi, orman kapağı) kaydırma
/// sırasında ilk kez çözülünce sayfa takılıyordu (16 Aralık 2026). Tanıtım
/// açılırken arka planda, gösterilecekleri ölçüde bir kez çözülür; hazır
/// değilse görünüm her zamanki gibi katalogdan okur.
@MainActor
final class IntroImageCache {
    static let shared = IntroImageCache()

    private var images: [String: UIImage] = [:]
    private var started: Set<String> = []

    func image(_ name: String) -> UIImage? { images[name] }

    /// - Parameter longestPixels: çözülen resmin uzun kenarı (piksel).
    func prewarm(_ names: [String], longestPixels: CGFloat) {
        let missing = names.filter { !started.contains($0) }
        guard !missing.isEmpty else { return }
        started.formUnion(missing)
        Task.detached(priority: .userInitiated) {
            var ready: [(String, UIImage)] = []
            for name in missing {
                guard let source = UIImage(named: name) else { continue }
                let pixels = CGSize(width: source.size.width * source.scale,
                                    height: source.size.height * source.scale)
                let factor = min(1, longestPixels / max(pixels.width, pixels.height, 1))
                let target = CGSize(width: (pixels.width * factor).rounded(),
                                    height: (pixels.height * factor).rounded())
                ready.append((name, source.preparingThumbnail(of: target) ?? source.preparingForDisplay() ?? source))
            }
            await MainActor.run {
                for (name, image) in ready { IntroImageCache.shared.images[name] = image }
            }
        }
    }
}

extension IntroImageCache {
    static let friendAssets = [
        "profile_character_tarcin", "profile_character_yildiz", "profile_character_bogurtlen",
        "profile_character_kestane", "profile_character_simit"
    ]
    static let coverAsset = "Covers/cover-world-orman"
}
