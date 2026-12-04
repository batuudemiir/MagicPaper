import Foundation
import XCTest
@testable import StoryEngine

/// Quality First: every authored book, both supported ages and four Turkish
/// name shapes. This exercises the real composer, not a copy of the renderer.
final class P56QualityMatrixTests: XCTestCase {
    func testMixedModeSurpriseAvoidsLastPlotInEachMode() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let bytes = try Data(contentsOf: root.appendingPathComponent("Content/Pilots/\(P56PinnedSource.packageVersion)/payload.json"))
        let package = try P56PackageLoader.load(payload: bytes, expectedSHA256: P56PinnedSource.sha256)
        let recent = P56Mode.allCases.compactMap { mode in package.books.first { $0.mode == mode } }
        let recentIDs = recent.map(\.id)
        let pool = P56Selection.unread(package.books, recent: recentIDs)
        let varied = P56Selection.varied(pool, recent: recentIDs, package: package)
        let extremeWeights = Dictionary(uniqueKeysWithValues: package.companions.enumerated().map {
            ($0.element.id, $0.offset == 0 ? Int.max : Int.min)
        })
        let boundedWeights = extremeWeights.mapValues { min(3, max(1, $0)) }
        for seed in 0..<20 {
            XCTAssertEqual(P56Selection.draw(pool, seed: UInt64(seed), weights: extremeWeights).id,
                           P56Selection.draw(pool, seed: UInt64(seed), weights: boundedWeights).id)
        }
        for last in recent {
            XCTAssertTrue(varied.contains { $0.mode == last.mode })
            XCTAssertFalse(varied.contains { $0.mode == last.mode && $0.structureID == last.structureID })
        }
    }

    func testPinnedBooksAcrossAgesAndNames() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("Content/Pilots/\(P56PinnedSource.packageVersion)/payload.json"))
        let package = try P56PackageLoader.load(payload: data, expectedSHA256: P56PinnedSource.sha256)
        let composer = P56StoryComposer(package: package)
        var samples = 0
        for book in package.books {
            for age in [5, 6] {
                for name in ["İrem", "Ece", "Işık", "Ali Can"] {
                    let request = P56Request(childID: "quality-fixture", name: name, age: age,
                        seed: 42, mode: book.mode, companionID: book.companionID,
                        forcedStructure: book.structureID)
                    do {
                        let story = try composer.composeFixture(book: book, request: request)
                        XCTAssertEqual(story.bookID, book.id)
                        XCTAssertEqual(story.companion.id, book.companionID)
                        XCTAssertEqual(story.pages.map(\.number), Array(1...8))
                        for page in story.pages {
                            XCTAssertFalse(page.text.contains("{{"), book.id)
                            XCTAssertFalse(page.text.contains("Deniz"), book.id)
                            XCTAssertEqual(page.provenance.renderedSHA256, P56Digest.sha256(Data(page.text.utf8)))
                        }
                        samples += 1
                    } catch {
                        XCTFail("\(book.id) age=\(age) name=\(name): \(error)")
                    }
                }
            }
        }
        XCTAssertEqual(samples, 720)
    }
}
