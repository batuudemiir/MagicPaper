import XCTest
import StoryEngine
@testable import MagicPaper

/// Profili düzenle ekranlarının hareket hesapları ve seçim kuralları.
final class ProfileEditMotionTests: XCTestCase {
    private let b = MP.M.ProfileBeat.self

    func testTheHouseGrowsToTheNewAgeAndStaysThere() {
        let change = ProfileEditMotion.Change(from: 1, to: 1).next(from: 1, to: 3)
        XCTAssertEqual(change.run, 1)
        XCTAssertEqual(ProfileEditMotion.level(change, at: 0), 1, accuracy: 0.001)
        XCTAssertEqual(ProfileEditMotion.level(change, at: b.grow), 3)
    }

    func testPaintReachesTheGroundInEveryDrip() {
        XCTAssertEqual(ProfileEditMotion.paint(at: 0), 0)
        let done = ProfileEditMotion.paint(at: b.paint)
        XCTAssertEqual(done, 1, accuracy: 0.001)
        for i in 0..<6 { XCTAssertEqual(ProfileEditMotion.drip(i, paint: done), 1, accuracy: 0.001) }
    }

    func testTheCanvasShowsTheOldPictureFirstAndEndsFlat() {
        XCTAssertFalse(ProfileEditMotion.flip(at: 0).showsNew)
        XCTAssertTrue(ProfileEditMotion.flip(at: b.flip).showsNew)
        XCTAssertEqual(ProfileEditMotion.flip(at: b.flipTotal), ProfileEditMotion.Flip())
    }

    func testTheFlightStartsAtTheEaselAndLandsOnTheCard() {
        XCTAssertEqual(ProfileEditMotion.flight(at: 0).way, 0)
        XCTAssertEqual(ProfileEditMotion.flight(at: b.land).way, 1, accuracy: 0.001)
        XCTAssertEqual(ProfileEditMotion.flight(at: b.land).arc, 0, accuracy: 0.001)
        XCTAssertEqual(ProfileEditMotion.flight(at: b.flightTotal), ProfileEditMotion.Flight())
    }

    func testALongNameShrinksOnTheSign() {
        XCTAssertEqual(ProfileEditMotion.signScale(letters: 0), 1)
        XCTAssertEqual(ProfileEditMotion.signScale(letters: 4), 1)
        XCTAssertEqual(ProfileEditMotion.signScale(letters: 20), 0.5)
    }

    func testALongNameWithASpaceTakesTwoLines() {
        XCTAssertEqual(ProfileEditMotion.signLines("Elif Nur"), ["Elif Nur"])
        XCTAssertEqual(ProfileEditMotion.signLines("Muhammed Abdurrahman"), ["Muhammed", "Abdurrahman"])
        XCTAssertEqual(ProfileEditMotion.signLines("Ayşe Su Karahanlıoğu"), ["Ayşe Su", "Karahanlıoğu"])
        XCTAssertEqual(ProfileEditMotion.signLines("Abdurrahmanoğulları"), ["Abdurrahmanoğulları"])
    }

    func testEveryFriendHasFourPicturesToChoose() {
        for friend in WorldFriend.allCases {
            XCTAssertEqual(ProfileAvatar.all.filter { $0.character.rawValue == friend.rawValue }.count, 4, friend.name)
        }
    }

    /// Masalı yazılmamış yaştaki çocuğun bandı düzenlerken kaybolmaz.
    func testTheChildsOwnAgeStaysOffered() {
        let bands = [MPAgeRange.r34.band, MPAgeRange.r56.band]
        XCTAssertEqual(MPAgeRange.offered(bands, keeping: .r910), [.r34, .r56, .r910])
        XCTAssertEqual(MPAgeRange.offered(bands, keeping: .r56), [.r34, .r56])
    }
}
