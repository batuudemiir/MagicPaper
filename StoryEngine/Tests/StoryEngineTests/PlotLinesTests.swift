import XCTest
@testable import StoryEngine

/// Bir olay örgüsünün yalnızca kendisine yazılmış satırları
/// (`templates/plots`, 30 Aralık 2026).
///
/// Bu satırlar başka bir örgünün masalına karışırsa cümle olaya uymaz:
/// "Sahibi buraya döner" yalnızca bekleyen çocuğun masalında doğrudur.
final class PlotLinesTests: XCTestCase {

    private struct PlotFile: Decodable {
        struct Line: Decodable { let id: ContentID; let text: String; let lengthClass: String }
        let onlyBlueprints: [ContentID]
        let lengthClasses: [String: String]
        let variants: [Line]
    }

    private func plotFiles() throws -> [PlotFile] {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/StoryEngine/Resources/templates/plots")
        let paths = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        return try paths.map { try JSONDecoder().decode(PlotFile.self, from: Data(contentsOf: $0)) }
    }

    /// Kelime sınırları rapora girmiyor (`BeatCorpusLoader`), burada ölçülüyor.
    func testEveryPlotLineFitsItsWordBand() throws {
        let files = try plotFiles()
        XCTAssertEqual(files.count, 98)
        for file in files {
            for line in file.variants {
                let declared = try XCTUnwrap(file.lengthClasses[line.lengthClass], line.id.rawValue)
                let band = try XCTUnwrap(BeatCorpusLoader.WordBand.parse(declared))
                let words = line.text.split(whereSeparator: \.isWhitespace).count
                XCTAssertTrue(band.contains(words), "\(line.id.rawValue): \(words)")
            }
        }
    }

    func testPlotLinesStayInTheirOwnPlotAndEveryNewPlotIsRead() throws {
        let catalog = try ContentCatalogLoader().load().catalog
        let owners = catalog.templates.reduce(into: [ContentID: Set<ContentID>]()) { map, template in
            guard template.id.rawValue.hasPrefix("plot_") else { return }
            for variant in template.variants { map[variant.id] = Set(template.onlyBlueprints) }
        }
        let plots = owners.values.reduce(into: Set<ContentID>()) { $0.formUnion($1) }
        XCTAssertEqual(plots.count, 26)

        // Her örgü okunana kadar kendi yaşında aranır; yolda kurulan her
        // masalın örgüye özel satırları kendi örgüsünün olmalı.
        var read = Set<ContentID>()
        for plot in plots.sorted(by: { $0.rawValue < $1.rawValue }) where !read.contains(plot) {
            let blueprint = try XCTUnwrap(catalog.blueprints.first { $0.id == plot })
            search: for index in 0..<60 {
                for topic in catalog.storyTopics {
                    let intent = OfflineStoryIntent(
                        childName: "Yeliz", seed: "plot-\(index)", mode: topic.mode,
                        ageBand: blueprint.ageRange, subOption: topic.id.rawValue, safety: .mostProtective)
                    guard let story = try? OfflineStoryComposer().compose(catalog: catalog, intent: intent)
                    else { continue }
                    let own = story.pages.flatMap(\.variantIDs).compactMap { owners[$0] }
                    for owner in own { XCTAssertTrue(owner.contains(story.blueprintID), story.blueprintID.rawValue) }
                    guard plots.contains(story.blueprintID) else { continue }
                    XCTAssertFalse(own.isEmpty, story.blueprintID.rawValue)
                    read.insert(story.blueprintID)
                    if story.blueprintID == plot { break search }
                }
            }
        }
        XCTAssertEqual(plots.subtracting(read), [])
    }
}
