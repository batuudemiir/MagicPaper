import XCTest
@testable import MagicPaper

final class IntroCopyTests: XCTestCase {
    func testIntroCopyAvoidsSpeedClaimsAndCharacterNames() {
        let copy = IntroPage.allCases.flatMap { page in
            [IntroCopy.title(page), IntroCopy.body(page) ?? ""]
        }.joined(separator: " ").lowercased(with: Locale(identifier: "tr"))
        for term in ["yapay zeka", "yapay zekâ", "anında", "böğürtlen"] {
            XCTAssertFalse(copy.contains(term))
        }
    }
}
