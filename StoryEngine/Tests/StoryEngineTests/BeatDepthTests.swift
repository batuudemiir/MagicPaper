import XCTest
@testable import StoryEngine

/// Bir sayfanın kaç ayrı satırdan yazılabildiği (24 Aralık 2026,
/// `docs/superpowers/specs/2026-12-24-masal-havuzu-design.md`). İnce sayfa
/// aynı konuyu seven çocuğa birkaç masalda bir aynı cümleyi okutur; on iki
/// düz satır, ölçülen alt sınır.
final class BeatDepthTests: XCTestCase {

    /// Parti yazıldıkça "yaş beat uzunluk" buradan silinir. Boşaldığında kural
    /// bütün havuzda geçerlidir.
    private static let notYetWritten: Set<String> = [
        "3-4 first_attempt solo", "3-4 form_belief paired", "3-4 form_belief solo",
        "3-4 let_go paired", "3-4 meet_companion solo", "3-4 notice_anomaly paired",
        "3-4 patient_wait paired", "3-4 patient_wait solo", "3-4 receive_appeal paired",
        "3-4 receive_appeal solo", "3-4 restore paired", "3-4 restore solo", "3-4 tend solo",
    ]
    private static let startedBands: Set<String> = ["3-4"]

    private func plainLineCounts() throws -> [String: Int] {
        var counts: [String: Int] = [:]
        for template in try ContentCatalogLoader().load().catalog.templates {
            guard let band = template.ageBand, let beat = template.realizesBeat,
                  template.arc == .standard, template.onlyBlueprints.isEmpty,
                  template.id.rawValue.hasPrefix("corpus_") else { continue }
            for variant in template.variants {
                let key = "\(band) \(beat.rawValue) \(variant.lengthClass?.rawValue ?? "solo")"
                let isPlain = variant.settingTags.isEmpty && variant.occupationRequire.isEmpty
                counts[key, default: 0] += isPlain ? 1 : 0
            }
        }
        return counts
    }

    func testEveryAuthoredLengthOfABeatHasTwelvePlainLines() throws {
        let counts = try plainLineCounts()
        print(counts.filter { $0.value < 12 }.map { "\($0.key): \($0.value)" }.sorted().joined(separator: "\n"))
        for (key, count) in counts where Self.startedBands.contains(String(key.prefix { $0 != " " })) {
            if Self.notYetWritten.contains(key) {
                XCTAssertLessThan(count, 12, "\(key) tamamlandı, listeden sil")
            } else {
                XCTAssertGreaterThanOrEqual(count, 12, key)
            }
        }
        XCTAssertTrue(Self.notYetWritten.isSubset(of: counts.keys))
    }

    /// Ek, addan bağımsız doğru çıkmalı: ünlüyle biten, tek heceli, Türkçe
    /// harfli, uzun ve yabancı adlar.
    func testNewLinesAreCleanForHardNames() throws {
        let catalog = try ContentCatalogLoader().load().catalog
        let names = ["Işıl", "Ege", "Su", "Abdülkerim", "Zoë"]
        for band in AgeBandResolver.bands {
            for index in 0..<40 {
                let name = names[index % names.count]
                let story = try OfflineStoryComposer().compose(catalog: catalog, intent: OfflineStoryIntent(
                    childName: name, seed: "hard-\(index)", mode: index.isMultiple(of: 2) ? .adventure : .learning,
                    ageBand: band, safety: .mostProtective))
                XCTAssertTrue(story.isClean, "\(band) \(name) \(index)")
            }
        }
    }
}
