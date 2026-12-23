import XCTest
import StoryEngine
@testable import MagicPaper

/// Masal ailem kuklaları (23 Aralık 2026, Batuhan).
@MainActor
final class FamilyDollTests: XCTestCase {

    /// Hareket başladığı duruşta biter: tepede sıçrama olmaz.
    func testMovesEndWhereTheyStarted() {
        for kind in FamilyDoll.Kind.allCases {
            XCTAssertEqual(DollMotion.move(kind, z: 0), DollPose(), "\(kind)")
            let end = DollMotion.move(kind, z: DollMotion.length - 0.001)
            XCTAssertEqual(end.body.lift, 0, accuracy: 0.01, "\(kind)")
            XCTAssertEqual(end.body.spin.truncatingRemainder(dividingBy: 2 * .pi), 0, accuracy: 0.01, "\(kind)")
            for value in [end.body.stretch, end.body.lean, end.body.tail, end.armLeft, end.armRight, 1 - end.alpha] {
                XCTAssertEqual(value, 0, accuracy: 0.03, "\(kind)")
            }
        }
    }

    /// Her kuklanın kendi hareketi var.
    func testEveryKindMoves() {
        for kind in FamilyDoll.Kind.allCases {
            XCTAssertNotEqual(DollMotion.move(kind, z: 0.4), DollPose(), "\(kind)")
        }
    }

    /// Aynı kişi hep aynı görünür.
    func testLookComesFromTheIdentity() throws {
        let id = try XCTUnwrap(UUID(uuidString: "00000000-0000-0000-0000-000000000006"))
        XCTAssertEqual(FamilyDoll.look(of: id), 2)
        XCTAssertEqual(FamilyDoll(kind: .cat, look: -1).look, 3)
    }

    /// Katalogdaki her evcil hayvanın ayrı kuklası var.
    func testEveryCatalogAnimalHasItsOwnDoll() {
        let ids = OfflineStoryService.shared.familyAnimalKindChoices().map(\.id)
        XCTAssertFalse(ids.isEmpty)
        XCTAssertEqual(Set(ids.map { FamilyDoll.animal(kindID: $0) }).count, ids.count)
    }

    /// Beş arkadaş, bütün aile ve Sürpriz: sıra bozulmaz, kimse dışarıda kalmaz.
    func testFamilyStandsBetweenTheFriendsAndTheSurprise() {
        let child = UUID()
        let family = (0..<FamilyCharacter.maxPerChild).map {
            FamilyCharacter(childID: child, name: "Kişi \($0)", relation: .sibling)
        }
        let friends = StoryCreationSteps.littleFriendOrder.map { CompanionChoice(id: $0, name: $0, kind: "", personality: "") }
        let seats = CreationSeat.seats(friends: friends, family: family)
        XCTAssertEqual(seats.count, 14)
        XCTAssertEqual(seats.last, .surprise)
        let rows = StoryCreationSteps.faceRows(count: seats.count)
        XCTAssertEqual(rows, [0..<5, 5..<10, 10..<14])
        XCTAssertEqual(StoryCreationSteps.faceRows(count: 7), [0..<7])
        guard case .family = seats[5].actor else { return XCTFail("kukla bekleniyordu") }
    }

    func testFamilyLinesAreShort() {
        for relation in FamilyRelationKind.allCases {
            let line = LittleCreationCopy.familyIntro(name: "Ela", relation: relation)
            XCTAssertLessThanOrEqual(line.text.split(separator: " ").count, LittleCreationCopy.maxWords)
            XCTAssertTrue(line.text.hasPrefix("Ela"))
            XCTAssertTrue(MPVoiceClips.isValidKey(line.key))
        }
    }
}
