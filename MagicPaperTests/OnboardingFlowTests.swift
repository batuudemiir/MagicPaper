import XCTest
import CryptoKit
import StoryEngine
@testable import MagicPaper

/// Onboarding v2 (23 Aralık 2026): sorular, ilk masalın arkadaşı ve tepe hesabı.
@MainActor
final class OnboardingFlowTests: XCTestCase {
    private static let fixture: Result<P56Package, Error> = Result {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let bytes = try Data(contentsOf: root.appendingPathComponent("Content/Pilots/\(P56PinnedSource.packageVersion)/payload.json"))
        let digest = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
        return try P56PackageLoader.load(payload: bytes, expectedSHA256: digest)
    }

    private func source(enabled: Bool = true) async throws -> FiveFriendsChoiceSource {
        let package = try Self.fixture.get()
        let router = StoryRuntimeRouter(isEnabled: enabled, loadSource: {
            P56VerifiedSource((package.sourceReference, package))
        }, archive: nil)
        let source = FiveFriendsChoiceSource(base: OfflineStoryService.shared, router: router, safety: { nil })
        await source.waitUntilReady()
        return source
    }

    // MARK: Sıra

    func testStepsFollowTheAnswers() {
        let full = OnboardingStep.flow(storyFirst: true, asksFriend: true)
        XCTAssertEqual(full, [.greeting, .name, .age, .friend])
        XCTAssertEqual(OnboardingStep.age.next(in: full), .friend)
        XCTAssertNil(OnboardingStep.friend.next(in: full))
        XCTAssertEqual(OnboardingStep.friend.previous(in: full), .age)
        XCTAssertNil(OnboardingStep.greeting.previous(in: full))

        // Arkadaş sorusu yoksa yaştan sonra masal yazılır.
        let short = OnboardingStep.flow(storyFirst: true, asksFriend: false)
        XCTAssertNil(OnboardingStep.age.next(in: short))
        // "Önce masal" kapalı: yalnız karşılama.
        XCTAssertEqual(OnboardingStep.flow(storyFirst: false, asksFriend: true), [.greeting])
    }

    func testProgressLeavesTheLastQuarterToTheStory() {
        XCTAssertEqual(OnboardingStep.allCases.map(\.progress), [0, 0.25, 0.5, 0.75])
    }

    // MARK: Arkadaş

    /// Her yaşta "Masal yaz"daki liste; bayrak kapalıyken de asıl motorun yazdıkları.
    func testEveryAgeIsAskedForAWritableFriend() async throws {
        let source = try await source()
        let disabled = try await self.source(enabled: false)
        for choices in [source, disabled] {
            for age in [4, 6, 8, 10] {
                let friends = FirstStoryFriends.offered(age: age, source: choices)
                XCTAssertGreaterThan(friends.count, 1, "\(age) yaş")
                XCTAssertEqual(Set(friends.map(\.companionID)), Set(choices.worldFriends(age: age).map(\.id)), "\(age) yaş")
            }
        }
    }

    /// "Kestane gelsin" bir sözdür: plan o arkadaşı ve onunla yazılabilen bir modu taşır.
    func testPlanKeepsTheChosenFriend() async throws {
        let source = try await source()
        for age in [4, 6, 8, 10] {
            for friend in FirstStoryFriends.offered(age: age, source: source) {
                let plan = try FirstStoryFriends.plan(companionID: friend.companionID, age: age, recent: [], source: source)
                XCTAssertEqual(plan.companionID, friend.companionID, "\(age) \(friend.name)")
                XCTAssertTrue(source.worldModes(forCompanionID: friend.companionID, age: age).contains(plan.mode), "\(age) \(friend.name)")
            }
        }
        let surprise = try FirstStoryFriends.plan(companionID: nil, age: 6, recent: [], source: source)
        XCTAssertNil(surprise.companionID)
    }

    func testWheelWrapsBothWaysAndStartsAtKestane() {
        var wheel = FriendWheel(friends: WorldFriend.allCases)
        XCTAssertEqual(wheel.chosen, .kestane)
        XCTAssertEqual(wheel.angle, 0)
        wheel.index += 2
        XCTAssertEqual(wheel.chosen, .tarcin)
        wheel.index -= 7
        XCTAssertEqual(wheel.chosen, .kestane)
        XCTAssertTrue(FriendWheel().visible.isEmpty)
    }

    func testEveryFriendHasItsArtAndIntroduction() {
        for friend in WorldFriend.allCases {
            XCTAssertNotNil(UIImage(named: friend.assetName), friend.name)
            XCTAssertEqual(CompanionPortraitCatalog.assetName(for: friend.companionID), friend.assetName)
            XCTAssertEqual(WorldFriend(companionID: friend.companionID), friend)
            XCTAssertTrue(LittleCreationCopy.intro(for: friend.companionID, name: friend.name).text.contains(friend.name))
        }
    }

    // MARK: Hareket

    func testFriendsLandWhereTheyStarted() {
        for friend in WorldFriend.allCases {
            XCTAssertEqual(FriendMotion.move(friend, z: 0), FriendPose())
            XCTAssertEqual(FriendMotion.move(friend, z: FriendMotion.length), FriendPose())
            let end = FriendMotion.move(friend, z: FriendMotion.length - 0.01)
            XCTAssertEqual(end.lift, 0, accuracy: 0.001, friend.name)
            XCTAssertEqual(end.stretch, 0, accuracy: 0.01, friend.name)
            XCTAssertEqual(sin(end.spin), 0, accuracy: 0.001, friend.name)
        }
    }

    func testHillRimIsHighestInTheMiddle() {
        let geometry = HillGeometry(size: CGSize(width: 402, height: 874))
        XCTAssertEqual(geometry.rimY(x: 201, top: 300), 300, accuracy: 0.001)
        XCTAssertGreaterThan(geometry.rimY(x: 0, top: 300), 300)
        let point = geometry.rimPoint(angle: 0.1, top: 300)
        XCTAssertEqual(point.y, geometry.rimY(x: point.x, top: 300), accuracy: 0.01)
        XCTAssertEqual(HillGeometry.wrap(5 * HillGeometry.step), 0, accuracy: 0.0001)
    }
}
