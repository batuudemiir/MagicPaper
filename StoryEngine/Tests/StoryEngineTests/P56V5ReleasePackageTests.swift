import Foundation
import XCTest
@testable import StoryEngine

/// Yayın kapısı (1 Aralık 2026): v5, v4 kitaplarının yayın adı. Yükleyici
/// `productionEnabled: true` paketi yalnız bu adla ve bu adla yalnız onu kabul
/// eder; v1-v4 eskisi gibi reddeder. Çizim onayı pakette açılmaz.
final class P56V5ReleasePackageTests: XCTestCase {
    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    private func payload(_ version: String) throws -> Data {
        try Data(contentsOf: root.appendingPathComponent("Content/Pilots/five-friends-56-runtime-\(version)/payload.json"))
    }

    private func load(_ object: [String: Any]) throws -> P56Package {
        let bytes = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        return try P56PackageLoader.load(payload: bytes, expectedSHA256: P56Digest.sha256(bytes))
    }

    private func object(_ version: String) throws -> [String: Any] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: payload(version)) as? [String: Any])
    }

    func testActivePinIsTheV5ReleasePackage() throws {
        let bytes = try payload("v5")
        XCTAssertEqual(P56PinnedSource.packageVersion, "five-friends-56-runtime-v5")
        XCTAssertEqual(P56Digest.sha256(bytes), P56PinnedSource.sha256)
        let package = try P56PackageLoader.load(payload: bytes, expectedSHA256: P56PinnedSource.sha256)
        XCTAssertTrue(package.productionEnabled)
        XCTAssertEqual(package.sourceReference,
                       P56SourceReference(packageVersion: "five-friends-56-runtime-v5", payloadSHA256: P56PinnedSource.sha256))
        XCTAssertEqual(package.books.count, 90)
        XCTAssertNotNil(package.safetyReview)
    }

    private struct Correction: Decodable { let bookID: String; let page: Int; let before: String; let after: String }
    private struct Corrections: Decodable { let corrections: [Correction] }

    /// v5 = v4 + yayın başlığı + çocuk güvenliği okumasının dört sayfa
    /// düzeltmesi (1 Aralık 2026). Başka hiçbir kitap ya da sayfa değişmez.
    func testV5IsV4WithOnlyTheReleaseHeaderAndApprovedPageFixes() throws {
        let v5 = try payload("v5"), v4 = try payload("v4")
        XCTAssertEqual(P56Digest.sha256(v4), P56PinnedSource.v4SHA256)
        let fixes = try JSONDecoder().decode(Corrections.self, from: Data(contentsOf: root.appendingPathComponent(
            "Content/Pilots/five-friends-56-runtime-v5/text-corrections.json"))).corrections
        XCTAssertEqual(fixes.count, 4)
        let release = try P56PackageLoader.load(payload: v5, expectedSHA256: P56PinnedSource.sha256)
        let pilot = try P56PackageLoader.load(payload: v4, expectedSHA256: P56PinnedSource.v4SHA256)
        XCTAssertFalse(pilot.productionEnabled)
        XCTAssertEqual(release.books.map(\.id), pilot.books.map(\.id))
        let fixed = Set(fixes.map { "\($0.bookID)#\($0.page)" })
        for (new, old) in zip(release.books, pilot.books) {
            XCTAssertEqual(new.titleTemplate, old.titleTemplate)
            for (newPage, oldPage) in zip(new.pages, old.pages) {
                if let fix = fixes.first(where: { $0.bookID == new.id && $0.page == newPage.number }) {
                    XCTAssertEqual(oldPage.parentText, fix.before)
                    XCTAssertEqual(newPage.parentText, fix.after)
                    XCTAssertEqual(newPage.templateID, oldPage.templateID)
                    XCTAssertNotEqual(newPage.templateSHA256, oldPage.templateSHA256)
                } else {
                    XCTAssertEqual(newPage, oldPage, "\(new.id) s\(newPage.number) değişmemeli")
                }
            }
            if !fixed.contains(where: { $0.hasPrefix(new.id + "#") }) { XCTAssertEqual(new, old) }
        }
        let texts = release.books.flatMap(\.pages).map(\.parentText).joined(separator: "\n")
        for banned in ["Birini Deniz’e uzattı", "biri Deniz’e.", "Deniz’in avucuna koydu", "Tarçın de oradaydı"] {
            XCTAssertFalse(texts.contains(banned), banned)
        }
    }

    /// Düzeltilen sayfa adı taşımıyorsa kanıtın atfı önceki sayfaya geçer;
    /// birleştirme her düzeltilen kitapta çocuğun adını doğru işler.
    func testCorrectedBooksComposeForAnyName() throws {
        let package = try P56PackageLoader.load(payload: payload("v5"), expectedSHA256: P56PinnedSource.sha256)
        for id in ["pilot56_book_a2_fox_event03_v1", "pilot56_book_a2_bear_v1",
                   "pilot56_book_a3_bear_v1", "pilot56_book_a3_bear_event03_v1"] {
            let book = try XCTUnwrap(package.books.first { $0.id == id })
            let story = try P56StoryComposer(package: package).compose(P56Request(
                childID: "v5-fix", name: "İrem", age: 5, seed: 3, mode: book.mode,
                companionID: book.companionID, forcedStructure: book.structureID,
                recentBookIDs: package.books.filter { $0.id != id }.map(\.id)))
            XCTAssertEqual(story.bookID, id)
            XCTAssertFalse(story.pages.contains { $0.text.contains("Deniz") })
        }
    }

    func testOnlyTheReleaseNameMayCarryProductionEnabled() throws {
        XCTAssertNoThrow(try load(object("v5")))
        for (version, production) in [("v4", true), ("v5", false)] {
            var raw = try object(version)
            raw["productionEnabled"] = production
            XCTAssertThrowsError(try load(raw), "\(version) productionEnabled=\(production) reddedilir")
        }
        var renamed = try object("v4")
        renamed["packageVersion"] = "five-friends-56-runtime-v5"
        XCTAssertThrowsError(try load(renamed), "v5 adı productionEnabled=false ile kabul edilmez")
        for version in ["v1", "v2", "v3"] {
            var raw = try object(version)
            raw["productionEnabled"] = true
            XCTAssertThrowsError(try load(raw), "\(version) hâlâ yalnız pilot")
        }
    }

    func testReleaseStillRequiresSafetyReviewAndNeverApprovesArt() throws {
        var art = try object("v5"); art["artApproved"] = true
        XCTAssertThrowsError(try load(art), "çizim onayı pakette açılmaz")
        var noReview = try object("v5"); noReview["safetyReview"] = NSNull()
        XCTAssertThrowsError(try load(noReview))
        var partial = try object("v5")
        var review = try XCTUnwrap(partial["safetyReview"] as? [String: Any])
        var books = try XCTUnwrap(review["books"] as? [[String: Any]])
        books.removeLast(); review["books"] = books; partial["safetyReview"] = review
        XCTAssertThrowsError(try load(partial), "her kitap incelenmiş olmalı")
    }

    func testContentBaseMapsOnlyTheExactReleasePin() {
        let release = P56SourceReference(packageVersion: P56PinnedSource.packageVersion, payloadSHA256: P56PinnedSource.sha256)
        XCTAssertEqual(P56PinnedSource.contentBase(of: release),
                       P56SourceReference(packageVersion: "five-friends-56-runtime-v4", payloadSHA256: P56PinnedSource.v4SHA256))
        let other = P56SourceReference(packageVersion: P56PinnedSource.packageVersion,
                                       payloadSHA256: String(repeating: "a", count: 64))
        XCTAssertEqual(P56PinnedSource.contentBase(of: other), other, "başka bir v5 v4 sayılmaz")
        let v4 = P56SourceReference(packageVersion: "five-friends-56-runtime-v4", payloadSHA256: P56PinnedSource.v4SHA256)
        XCTAssertEqual(P56PinnedSource.contentBase(of: v4), v4)
    }
}
