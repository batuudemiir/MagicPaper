import XCTest
@testable import MagicPaper

/// Kitaplıktan ya da ana sayfadan açılan masalın kapağı.
final class OpeningCoverTests: XCTestCase {

    /// Kapak yaprağından başlayan masal: sayfa çevrilince üstte kapak kalmaz
    /// (23 Aralık 2026, simülatörde görüldü: okuyucu kapağın altında kalıyordu).
    func testAStoryStartingOnItsCoverNeverGetsAFrozenCover() {
        XCTAssertFalse(OpeningCover.waiting.shows(wanted: true, onCoverLeaf: true))
        let opened = OpeningCover.waiting.opened(wanted: true, onCoverLeaf: true)
        XCTAssertFalse(opened.shows(wanted: true, onCoverLeaf: true))
        XCTAssertFalse(opened.shows(wanted: true, onCoverLeaf: false))
    }

    /// Kaldığı sayfadan açılan masalda kapak ilk karede durur, döner, biter.
    func testAStoryStartingOnAPageOpensItsCoverOnce() {
        XCTAssertTrue(OpeningCover.waiting.shows(wanted: true, onCoverLeaf: false))
        let opened = OpeningCover.waiting.opened(wanted: true, onCoverLeaf: false)
        XCTAssertEqual(opened, .running)
        XCTAssertTrue(opened.shows(wanted: true, onCoverLeaf: false))
        XCTAssertEqual(OpeningCover.done.opened(wanted: true, onCoverLeaf: false), .done)
        XCTAssertFalse(OpeningCover.done.shows(wanted: true, onCoverLeaf: false))
    }

    /// Hareketi Azalt ya da kapaksız açılış: hiç kapak yok, sonradan da gelmez.
    func testNoCoverWhenItIsNotWanted() {
        XCTAssertFalse(OpeningCover.waiting.shows(wanted: false, onCoverLeaf: false))
        XCTAssertEqual(OpeningCover.waiting.opened(wanted: false, onCoverLeaf: false), .done)
    }
}
