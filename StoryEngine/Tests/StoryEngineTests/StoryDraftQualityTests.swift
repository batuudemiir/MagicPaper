import XCTest
@testable import StoryEngine

final class StoryDraftQualityTests: XCTestCase {
    func testAgeAndModeQualityAcrossSupportedBands() throws {
        let catalog = try ContentCatalogLoader().load().catalog
        for band in AgeBandResolver.bands {
            for mode in StoryMode.allCases {
                let intent = OfflineStoryIntent(childName: "Yeliz", seed: "quality-\(band)-\(mode.rawValue)",
                                                mode: mode, ageBand: band)
                let draft = try OfflineStoryComposer().compose(catalog: catalog, intent: intent)
                let blueprint = try XCTUnwrap(catalog.blueprints.first { $0.id == draft.blueprintID })
                XCTAssertNil(StoryDraftQuality.defect(in: draft, blueprint: blueprint, intent: intent, catalog: catalog))
                if ProcessInfo.processInfo.environment["MP_EDITORIAL_SAMPLES"] == "1" {
                    let lines = draft.pages.map { "\($0.pageNumber). \($0.text)" }
                    print((["EDITORIAL \(band) \(mode.rawValue): \(draft.title)"] + lines).joined(separator: "\n"))
                }
                if mode == .bedtime {
                    let wrongMode = OfflineStoryIntent(childName: "Yeliz", seed: "wrong-mode",
                                                       mode: .adventure, ageBand: band)
                    XCTAssertNotNil(StoryDraftQuality.defect(in: draft, blueprint: blueprint, intent: wrongMode, catalog: catalog))
                }
                let wrongBand = try XCTUnwrap(AgeBandResolver.bands.first { $0 != band })
                let wrongAge = OfflineStoryIntent(childName: "Yeliz", seed: "wrong-age",
                                                 mode: mode, ageBand: wrongBand)
                XCTAssertNotNil(StoryDraftQuality.defect(in: draft, blueprint: blueprint, intent: wrongAge, catalog: catalog))
            }
        }
    }
}
