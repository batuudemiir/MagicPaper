import XCTest
import StoryEngine
@testable import MagicPaper

/// "Bana sürpriz yap" çocuğa göre (1 Aralık 2026).
final class SurpriseModeTests: XCTestCase {
    private let all: [StoryMode] = [.bedtime, .learning, .adventure]

    func testBedtimeHoursGiveABedtimeStory() {
        XCTAssertEqual(StoryCreationSteps.surpriseMode(resolved: .adventure, available: all, recent: [.bedtime],
                                                       isBedtime: true, scores: [:]), .bedtime)
        XCTAssertEqual(StoryCreationSteps.surpriseMode(resolved: .adventure, available: [.learning, .adventure],
                                                       recent: [], isBedtime: true, scores: [:]), .adventure,
                       "uyku modu yoksa motorun kararı")
    }

    /// En az görülen modlar arasında çocuğun sonuna kadar okuduğu öne geçer.
    func testAmongFreshModesTheOneTheChildFinishesWins() {
        let mode = StoryCreationSteps.surpriseMode(resolved: .bedtime, available: all, recent: [.learning],
                                                   isBedtime: false, scores: [.adventure: 3, .bedtime: 1])
        XCTAssertEqual(mode, .adventure)
    }

    /// Sevilen mod az önce okunduysa yine öne geçmez: tekrar önleme önce gelir.
    func testFavoriteModeJustReadDoesNotComeBackAtOnce() {
        let mode = StoryCreationSteps.surpriseMode(resolved: .bedtime, available: all, recent: [.adventure],
                                                   isBedtime: false, scores: [.adventure: 5])
        XCTAssertNotEqual(mode, .adventure)
        XCTAssertEqual(mode, .bedtime)
    }

    func testTieKeepsTheEnginesChoice() {
        XCTAssertEqual(StoryCreationSteps.surpriseMode(resolved: .learning, available: all, recent: [],
                                                       isBedtime: false, scores: [:]), .learning)
        XCTAssertEqual(StoryCreationSteps.surpriseMode(resolved: .learning, available: all, recent: [],
                                                       isBedtime: false, scores: [.bedtime: 2, .adventure: 2]),
                       .learning)
    }
}
