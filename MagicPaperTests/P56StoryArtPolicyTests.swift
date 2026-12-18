import XCTest
import CryptoKit
import UIKit
import StoryEngine
@testable import MagicPaper

@MainActor
final class P56StoryArtPolicyTests: XCTestCase {
    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    private func policy() throws -> P56StoryArtPolicy {
        let url = root.appendingPathComponent("MagicPaper/StoryEngineBridge/StoryArtResources/p56-story-art-v4.json")
        return try XCTUnwrap(P56StoryArtPolicy.load(data: Data(contentsOf: url),
                                                   expectedSHA256: P56StoryArtPolicy.resourceSHA256))
    }

    private func composed(bookID: String, name: String = "İrem", release: Bool = false) throws -> P56ComposedStory {
        let version = release ? P56PinnedSource.packageVersion : "five-friends-56-runtime-v4"
        let url = root.appendingPathComponent("Content/Pilots/\(version)/payload.json")
        let package = try P56PackageLoader.load(payload: Data(contentsOf: url),
                                                expectedSHA256: release ? P56PinnedSource.sha256 : P56StoryArtPolicy.payloadPin)
        let book = try XCTUnwrap(package.books.first { $0.id == bookID })
        return try P56StoryComposer(package: package).compose(.init(
            childID: "art-test", name: name, age: 5, seed: 7, mode: book.mode,
            companionID: book.companionID, forcedStructure: book.structureID,
            recentBookIDs: package.books.filter { $0.id != bookID }.map(\.id)))
    }

    private func bare(_ composed: P56ComposedStory) -> MagicPaper.Story {
        var story = P56StoryMapper.story(from: composed, childProfileID: UUID(), strategy: nil)
        for index in story.pages.indices { story.pages[index].art = nil }
        return story
    }

    private func changed<T: Codable>(_ value: T, _ mutation: (inout [String: Any]) -> Void) throws -> T {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(value)) as? [String: Any])
        mutation(&json)
        return try JSONDecoder().decode(T.self, from: JSONSerialization.data(withJSONObject: json))
    }

    func testReleasePolicyCoversEveryBookAndPersistsExactSource() throws {
        let policy = try XCTUnwrap(P56StoryArtPolicy.bundledRelease)
        XCTAssertEqual(policy.packageVersion, P56PinnedSource.packageVersion)
        XCTAssertEqual(policy.payloadSHA256, P56PinnedSource.sha256)
        XCTAssertEqual(policy.books.count, 90)
        XCTAssertEqual(policy.assets.count, 98)
        XCTAssertEqual(policy.rules.count, 321)
        let payload = try Data(contentsOf: root.appendingPathComponent(
            "Content/Pilots/\(P56PinnedSource.packageVersion)/payload.json"))
        let package = try P56PackageLoader.load(payload: payload, expectedSHA256: P56PinnedSource.sha256)
        let composer = P56StoryComposer(package: package)
        for book in package.books {
            for age in [5, 6] {
                let composed = try composer.compose(.init(
                    childID: "art-release-test", name: age == 5 ? "İrem" : "Deniz",
                    age: age, seed: 7, mode: book.mode, companionID: book.companionID,
                    forcedStructure: book.structureID,
                    recentBookIDs: package.books.filter { $0.id != book.id }.map(\.id)))
                XCTAssertEqual(composed.bookID, book.id)
                // Exercise the production mapper and automatic policy selection.
                let story = P56StoryMapper.story(from: composed, childProfileID: UUID(), strategy: nil)
                XCTAssertEqual(story.pages.map(\.text), composed.pages.map(\.text), book.id)
                XCTAssertEqual(story.origin?.contentSource?.p56Reference, composed.sourceReference)
                let pins = story.pages.compactMap(\.art)
                XCTAssertEqual(pins.count, 3, book.id)
                XCTAssertEqual(Set(pins.compactMap(\.assetDigest)).count, 3, book.id)
                XCTAssertTrue(pins.allSatisfy {
                    $0.isBundledSpot && $0.bindingPolicyVersion == 4
                        && $0.catalogVersion == P56PinnedSource.packageVersion
                }, book.id)
                for window in [0..<2, 2..<6, 6..<8] {
                    XCTAssertEqual(story.pages[window].compactMap(\.art).count, 1, book.id)
                }
                let restored = try JSONDecoder().decode(MagicPaper.Story.self, from: JSONEncoder().encode(story))
                XCTAssertEqual(restored.pages.map(\.art), story.pages.map(\.art))
                XCTAssertTrue(restored.pages.compactMap(\.art).allSatisfy(\.isBundledSpot))
            }
        }
    }

    func testReleasePolicyResourcesAndExactPinRouting() throws {
        let release = try XCTUnwrap(P56StoryArtPolicy.bundledRelease)
        let legacy = try XCTUnwrap(P56StoryArtPolicy.bundled)
        for asset in release.assets {
            let file = root.appendingPathComponent("MagicPaper/StoryEngineBridge/StoryArtResources/\(asset.fileName)")
            let bytes = try Data(contentsOf: file)
            XCTAssertEqual(P56StoryArtPolicy.digest(bytes), asset.digest, asset.assetID)
            XCTAssertNotNil(UIImage(data: bytes), asset.assetID)
            XCTAssertNotNil(StorySpotAssetResolver.validatedURL(fileName: asset.fileName, digest: asset.digest))
        }
        let bookID = try XCTUnwrap(release.books.first?.bookID)
        let v4 = try composed(bookID: bookID)
        let v5 = try composed(bookID: bookID, release: true)
        XCTAssertEqual(P56StoryArtPolicy.bundled(for: v4.sourceReference)?.packageVersion, legacy.packageVersion)
        XCTAssertEqual(P56StoryArtPolicy.bundled(for: v5.sourceReference)?.packageVersion, release.packageVersion)
        XCTAssertTrue(P56StoryArtBinder.bind(bare(v4), composed: v4, policy: release).pages.allSatisfy { $0.art == nil })
        let tampered: P56ComposedStory = try changed(v5) {
            var ref = $0["sourceReference"] as! [String: Any]
            ref["payloadSHA256"] = String(repeating: "0", count: 64)
            $0["sourceReference"] = ref
        }
        XCTAssertNil(P56StoryArtPolicy.bundled(for: tampered.sourceReference))
        XCTAssertTrue(P56StoryArtBinder.bind(bare(tampered), composed: tampered).pages.allSatisfy { $0.art == nil })
        var data = try Data(contentsOf: root.appendingPathComponent(
            "MagicPaper/StoryEngineBridge/StoryArtResources/p56-story-art-v5.json"))
        data.append(32)
        XCTAssertNil(P56StoryArtPolicy.load(data: data, expectedSHA256: P56StoryArtPolicy.releaseResourceSHA256))
    }

    func testReviewedRulesBindWithoutChangingTextOrSourceAndPersist() throws {
        let policy = try policy()
        let bookID = try XCTUnwrap(policy.rules.first?.bookID)
        let composed = try composed(bookID: bookID)
        let original = bare(composed)
        let bound = P56StoryArtBinder.bind(original, composed: composed, policy: policy)
        XCTAssertEqual(bound.pages.map(\.text), original.pages.map(\.text))
        XCTAssertEqual(bound.origin?.contentSource?.p56Reference, composed.sourceReference)
        let pins = bound.pages.compactMap(\.art)
        XCTAssertFalse(pins.isEmpty)
        XCTAssertLessThanOrEqual(pins.count, 3)
        XCTAssertTrue(pins.allSatisfy { $0.bindingPolicyVersion == 4 && $0.isBundledSpot })
        let restored = try JSONDecoder().decode(MagicPaper.Story.self, from: JSONEncoder().encode(bound))
        XCTAssertEqual(restored.pages.compactMap(\.art), pins)
        XCTAssertEqual(P56StoryArtBinder.bind(restored, composed: composed, policy: nil).pages.compactMap(\.art), pins)
        let reader = ReaderStory(from: restored).leaves.compactMap(\.page)
        XCTAssertEqual(reader.filter { $0.composition == .spot }.count, pins.count)
        XCTAssertTrue(reader.filter(\.hasIllustration).allSatisfy { $0.imageLabel?.isEmpty == false })
    }

    /// Yayın kapısı: v5 yayın paketi v4 kitaplarını taşır; v4 için incelenmiş
    /// çizim aynen bağlanır, kayıtlı çizim v4 ad alanında kalır.
    func testReleasePinBindsTheSameReviewedArtAsV4() throws {
        let policy = try policy()
        let bookID = try XCTUnwrap(policy.rules.first?.bookID)
        let pilot = try composed(bookID: bookID)
        let release = try composed(bookID: bookID, release: true)
        XCTAssertEqual(release.sourceReference.packageVersion, P56PinnedSource.packageVersion)
        XCTAssertEqual(release.pages.map(\.text), pilot.pages.map(\.text))
        let pilotArt = P56StoryArtBinder.bind(bare(pilot), composed: pilot, policy: policy).pages.map(\.art)
        let bound = P56StoryArtBinder.bind(bare(release), composed: release, policy: policy)
        XCTAssertFalse(bound.pages.compactMap(\.art).isEmpty)
        XCTAssertEqual(bound.pages.map(\.art), pilotArt)
        XCTAssertEqual(bound.origin?.contentSource?.p56Reference, release.sourceReference)
        XCTAssertTrue(bound.pages.compactMap(\.art).allSatisfy { $0.isBundledSpot && $0.catalogVersion == policy.packageVersion })
    }

    /// Çocuk güvenliği düzeltmesi alan kitapta (a3_bear_v1 s8) sayfa artık
    /// v4 ile aynı değil; v4 çizimi o kitaba v5'te bağlanmaz, v4'te bağlanır.
    func testCorrectedReleaseBookGetsNoV4Art() throws {
        let policy = try policy()
        let bookID = "pilot56_book_a3_bear_v1"
        XCTAssertTrue(policy.rules.contains { $0.bookID == bookID })
        let pilot = try composed(bookID: bookID)
        XCTAssertFalse(P56StoryArtBinder.bind(bare(pilot), composed: pilot, policy: policy).pages.compactMap(\.art).isEmpty)
        let release = try composed(bookID: bookID, release: true)
        XCTAssertTrue(P56StoryArtBinder.bind(bare(release), composed: release, policy: policy).pages.allSatisfy { $0.art == nil })
    }

    func testSoilBoundaryDetailFillsMiddleWithoutRepeatingOpening() throws {
        let policy = try policy()
        for companion in ["fox", "hedgehog", "cat"] {
            let story = try composed(bookID: "pilot56_book_a1_\(companion)_event03_v1", release: true)
            let bound = P56StoryArtBinder.bind(bare(story), composed: story, policy: policy)
            XCTAssertEqual(bound.pages.compactMap(\.art).count, 3)
            XCTAssertEqual(bound.pages[4].art?.bundledFileName, "v4_a1_soil_color_boundary_detail_r1.mpart")
            XCTAssertEqual(bound.pages.map(\.text), story.pages.map(\.text))
        }
    }

    func testIncompleteMarkerIsDistinctFromCompletedMarker() throws {
        let policy = try policy()
        for companion in ["fox", "bear"] {
            let story = try composed(bookID: "pilot56_book_a2_\(companion)_event02_v1", release: true)
            let bound = P56StoryArtBinder.bind(bare(story), composed: story, policy: policy)
            XCTAssertEqual(bound.pages.compactMap(\.art).count, 3)
            XCTAssertEqual(bound.pages[4].art?.bundledFileName, "v4_a2_marker_line_first_slot_r1.mpart")
            XCTAssertEqual(bound.pages[6].art?.bundledFileName, "v4_marker_parts_completed_arrow_r1.mpart")
        }
    }

    func testOwlAwakeClosingAndBalanceUseDistinctPoses() throws {
        let policy = try policy()
        let story = try composed(bookID: "pilot56_book_u3_owl_event02_v1", release: true)
        let bound = P56StoryArtBinder.bind(bare(story), composed: story, policy: policy)
        XCTAssertEqual(bound.pages.compactMap(\.art).count, 3)
        XCTAssertEqual(bound.pages[2].art?.bundledFileName, "v4_yildiz_one_foot_balance_r1.mpart")
        XCTAssertEqual(bound.pages[6].art?.bundledFileName, "v4_yildiz_awake_puffed_perch_r1.mpart")
        XCTAssertEqual(bound.pages.map(\.text), story.pages.map(\.text))
    }

    func testPayloadBookIdentityAndFullPageSourceMutationFailClosed() throws {
        let policy = try policy()
        let original = try composed(bookID: XCTUnwrap(policy.rules.first?.bookID))
        let mutations: [(inout [String: Any]) -> Void] = [
            { $0["bookID"] = "unknown-book" },
            { $0["age"] = 7 },
            { var ref = $0["sourceReference"] as! [String: Any]; ref["payloadSHA256"] = String(repeating: "0", count: 64); $0["sourceReference"] = ref },
            { var profile = $0["companion"] as! [String: Any]; profile["id"] = "wrong-companion"; $0["companion"] = profile },
            { var pages = $0["pages"] as! [[String: Any]]; pages[7]["text"] = "changed closing"; $0["pages"] = pages },
            { var pages = $0["pages"] as! [[String: Any]]; pages[1] = pages[0]; $0["pages"] = pages }
        ]
        for mutation in mutations {
            let altered: P56ComposedStory = try changed(original, mutation)
            XCTAssertTrue(P56StoryArtBinder.bind(bare(altered), composed: altered, policy: policy).pages.allSatisfy { $0.art == nil })
        }
        for field in ["templateID", "templateSHA256", "parentSourceID", "parentSHA256", "parentPointer", "renderedSHA256", "order"] {
            let altered: P56ComposedStory = try changed(original) { json in
                var pages = json["pages"] as! [[String: Any]]
                var trace = pages[7]["provenance"] as! [String: Any]
                if field == "order" { trace[field] = 1 } else { trace[field] = "changed-source" }
                pages[7]["provenance"] = trace
                json["pages"] = pages
            }
            XCTAssertTrue(P56StoryArtBinder.bind(bare(altered), composed: altered, policy: policy).pages.allSatisfy { $0.art == nil }, field)
        }
    }

    func testMissingPolicyExistingPicturesAndStoredTextArePreserved() throws {
        let policy = try policy()
        let composed = try composed(bookID: XCTUnwrap(policy.rules.first?.bookID))
        var story = bare(composed)
        XCTAssertTrue(P56StoryArtBinder.bind(story, composed: composed, policy: nil).pages.allSatisfy { $0.art == nil })
        for index in story.pages.indices { story.pages[index].imageFileName = "existing-\(index).png" }
        let preserved = P56StoryArtBinder.bind(story, composed: composed, policy: policy)
        XCTAssertEqual(preserved.pages.map(\.imageFileName), story.pages.map(\.imageFileName))
        XCTAssertTrue(preserved.pages.allSatisfy { $0.art == nil })
        story = bare(composed)
        story.pages[7].text += " changed"
        XCTAssertTrue(P56StoryArtBinder.bind(story, composed: composed, policy: policy).pages.allSatisfy { $0.art == nil })
    }

    func testEveryResourceHasExactBytesAndPolicyRejectsTampering() throws {
        let policy = try policy()
        for asset in policy.assets {
            let file = root.appendingPathComponent("MagicPaper/StoryEngineBridge/StoryArtResources/\(asset.fileName)")
            let bytes = try Data(contentsOf: file)
            XCTAssertEqual(P56StoryArtPolicy.digest(bytes), asset.digest, asset.assetID)
            XCTAssertNotNil(UIImage(data: bytes), asset.assetID)
            XCTAssertNotNil(StorySpotAssetResolver.validatedURL(fileName: asset.fileName, digest: asset.digest))
        }
        let file = root.appendingPathComponent("MagicPaper/StoryEngineBridge/StoryArtResources/p56-story-art-v4.json")
        var bytes = try Data(contentsOf: file)
        bytes.append(32)
        XCTAssertNil(P56StoryArtPolicy.load(data: bytes, expectedSHA256: P56StoryArtPolicy.resourceSHA256))
    }

    func testV4PinsRejectUnscopedOrMalformedPersistedMetadata() throws {
        let policy = try policy()
        let composed = try composed(bookID: XCTUnwrap(policy.rules.first?.bookID))
        let pin = try XCTUnwrap(P56StoryArtBinder.bind(bare(composed), composed: composed, policy: policy).pages.compactMap(\.art).first)
        XCTAssertTrue(pin.isBundledSpot)
        for (key, value) in [
            ("catalogVersion", "five-friends-56-runtime-v3"),
            ("styleRevision", "unreviewed"),
            ("sourceID", "legacy-asset"),
            ("bundledFileName", "../v4_bad.mpart"),
            ("assetDigest", "not-a-digest"),
            ("authoredSourceFingerprint", "not-a-proof")
        ] {
            let altered: StoryPageArt = try changed(pin) { $0[key] = value }
            XCTAssertFalse(altered.isBundledSpot, key)
        }
        let wrongVersion: StoryPageArt = try changed(pin) { $0["bindingPolicyVersion"] = 5 }
        XCTAssertFalse(wrongVersion.isBundledSpot)
        let wrongSource: StoryPageArt = try changed(pin) { $0["variantIDs"] = ["legacy-line"] }
        XCTAssertFalse(wrongSource.isBundledSpot)
    }

    func testLegacyVersionsDoNotReceiveV4Art() throws {
        let policy = try policy()
        for version in ["v1", "v2", "v3"] {
            let file = root.appendingPathComponent("Content/Pilots/five-friends-56-runtime-\(version)/payload.json")
            let data = try Data(contentsOf: file)
            let package = try P56PackageLoader.load(payload: data, expectedSHA256: P56StoryArtPolicy.digest(data))
            let composed = try P56StoryComposer(package: package).compose(.init(childID: "legacy", name: "Deniz", age: 5, seed: 1, mode: .learning))
            XCTAssertTrue(P56StoryArtBinder.bind(bare(composed), composed: composed, policy: policy).pages.allSatisfy { $0.art == nil })
        }
    }
}
