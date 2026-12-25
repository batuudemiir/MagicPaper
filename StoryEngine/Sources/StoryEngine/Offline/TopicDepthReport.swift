import Foundation

/// Hep aynı konuyu seçen çocuğun ne kadar tekrar okuduğu, konu × yaş
/// (24 Aralık 2026, `docs/superpowers/specs/2026-12-24-masal-havuzu-design.md`).
///
/// `CoverageReport` bir konunun açık olup olmadığını söyler, bu rapor açık
/// konunun derin olup olmadığını. Bütün ölçüm `.mostProtective` ile yapılır:
/// çocukların aldığı ayar odur.
public struct TopicDepthReport: Sendable {

    public struct Cell: Sendable, Equatable {
        public let topic: ContentID
        public let band: AgeBand
        /// Konu adımında gösteriliyor mu.
        public let isOffered: Bool
        public let mechanisms: Int
        /// Satırlarının yarısı tanıdık olan ilk masal, çocuklar arasında en erken.
        public let firstHalfFamiliar: Int
        /// 10-20. masallarda daha önce okunmuş satır oranı.
        public let lateFamiliar: Double
        /// İlk okunuşta, konunun dünyası ya da mesleği için yazılmış satır
        /// taşıyan sayfa sayısı, masal başına ortalama.
        public let worldPages: Double
        public let failures: Int

        public var key: String { "\(band) \(topic.rawValue)" }
    }

    public let cells: [Cell]

    public static func measure(
        catalog: ContentCatalog, children: Int = 2, stories: Int = 30
    ) -> TopicDepthReport {
        let worldLines = Set(catalog.templates.flatMap(\.variants)
            .filter { !$0.settingTags.isEmpty || !$0.occupationRequire.isEmpty }
            .map(\.id))
        return TopicDepthReport(cells: catalog.storyTopics.flatMap { topic in
            AgeBandResolver.bands.map { band in
                cell(topic, band, catalog: catalog, worldLines: worldLines,
                     children: children, stories: stories)
            }
        })
    }

    private static func cell(
        _ topic: CatalogStoryTopic, _ band: AgeBand, catalog: ContentCatalog,
        worldLines: Set<ContentID>, children: Int, stories: Int
    ) -> Cell {
        func intent(_ seed: String, topic id: ContentID?) -> OfflineStoryIntent {
            OfflineStoryIntent(
                childName: "Yeliz", seed: seed, mode: topic.mode, ageBand: band,
                subOption: id?.rawValue, safety: .mostProtective)
        }
        let selector = BlueprintSelector(), binder = OfflineContentBinder()
        let probe = intent("depth", topic: topic.id)
        let mechanisms = Set(selector.admissible(catalog: catalog, intent: probe).blueprints
            .filter { (try? binder.bind(blueprint: $0, catalog: catalog, intent: probe)) != nil }
            .map(\.mechanismKey))
        let isOffered = selector
            .availableTopics(catalog: catalog, intent: intent("depth", topic: nil))
            .contains { $0.id == topic.id }
        // Kapalı konuyu kimse okumuyor; ölçülecek dizi yok.
        guard isOffered else {
            return Cell(topic: topic.id, band: band, isOffered: false, mechanisms: mechanisms.count,
                        firstHalfFamiliar: 0, lateFamiliar: 0, worldPages: 0, failures: 0)
        }
        let sequence = ReadingSequenceReport.measure(
            catalog: catalog, band: band, children: children, stories: stories,
            topic: topic.id, safety: .mostProtective)
        let first = (0..<20).compactMap {
            try? OfflineStoryComposer().compose(catalog: catalog, intent: intent("first-\($0)", topic: topic.id))
        }
        let pages = first.reduce(0) { sum, story in
            sum + story.pages.filter { !worldLines.isDisjoint(with: $0.variantIDs) }.count
        }
        return Cell(
            topic: topic.id, band: band, isOffered: true, mechanisms: mechanisms.count,
            firstHalfFamiliar: sequence.firstHalfFamiliar.min() ?? 0,
            lateFamiliar: sequence.familiar(9..<20),
            worldPages: first.isEmpty ? 0 : Double(pages) / Double(first.count),
            failures: sequence.failures)
    }

    /// Test günlüğünde okunacak tablo.
    public var table: String {
        (["konu | yaş | açık | mekanizma | yarı tanıdık | 10-20 tanıdık | dünya sayfası"] + cells.map {
            "\($0.topic.rawValue) | \($0.band) | \($0.isOffered ? "evet" : "HAYIR") | \($0.mechanisms) | "
                + "\($0.firstHalfFamiliar) | " + String(format: "%.2f | %.1f", $0.lateFamiliar, $0.worldPages)
        }).joined(separator: "\n")
    }
}
