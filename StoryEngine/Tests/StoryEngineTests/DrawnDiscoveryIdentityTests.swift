import XCTest
@testable import StoryEngine

/// The app shows a drawing only while the object still has the identity it had when the
/// drawing was reviewed. The app tests that check this need a Mac; this one runs on Linux.
final class DrawnDiscoveryIdentityTests: XCTestCase {
    func testEveryDrawnDiscoveryKeepsItsReviewedIdentity() throws {
        struct Manifest: Decodable {
            struct Entry: Decodable {
                struct Asset: Decodable { let subjectID: String }
                let canonicalDiscoveryFingerprint: String
                let asset: Asset
            }
            let entries: [Entry]
        }
        // The newest wave is the one the app loads.
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { root.deleteLastPathComponent() }
        let url = root.appendingPathComponent(
            "MagicPaper/StoryEngineBridge/StoryArtResources/reviewed-discovery-art-wave6-v2.json")
        let entries = try JSONDecoder().decode(Manifest.self, from: Data(contentsOf: url)).entries
        XCTAssertEqual(entries.count, 54)
        let objects = try ContentCatalogLoader().load().catalog.objects
        let changed = try entries.filter { entry in
            let object = try XCTUnwrap(objects.first { $0.id.rawValue == entry.asset.subjectID })
            return AuthoredSourceFingerprint.make(sources: [], discovery: object) != entry.canonicalDiscoveryFingerprint
        }.map(\.asset.subjectID)
        XCTAssertEqual(changed, [], "These objects lose their drawing in the app")
    }
}
