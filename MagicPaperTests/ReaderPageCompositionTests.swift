import XCTest
@testable import MagicPaper

final class ReaderPageCompositionTests: XCTestCase {
    func testSceneLeavesMoreRoomForLargeText() {
        let regular = ReaderPageLayout.sceneHeight(width: 393, height: 760, readPoints: 19, accessibility: false)
        let large = ReaderPageLayout.sceneHeight(width: 393, height: 760, readPoints: 26, accessibility: false)
        let accessible = ReaderPageLayout.sceneHeight(width: 393, height: 760, readPoints: 26, accessibility: true)
        XCTAssertLessThan(large, regular)
        XCTAssertLessThan(accessible, large)
        XCTAssertLessThanOrEqual(regular, 760 * 0.4)
    }

    func testCompactLandscapeCannotBeMostlyArtwork() {
        let height = ReaderPageLayout.sceneHeight(width: 760, height: 300, readPoints: 19, accessibility: false)
        XCTAssertLessThanOrEqual(height, 300 * 0.26)
    }

    func testSpotIsOmittedWhenTextNeedsTheViewport() {
        XCTAssertEqual(ReaderPageLayout.spotSize(width: 320, height: 300, accessibility: true).height, 0)
        XCTAssertEqual(ReaderPageLayout.spotSize(width: 320, height: 180, accessibility: false).height, 0)
    }

    func testPortraitSpotUsesPageHeightWhileProtectingTextBudget() {
        let usable = 760 - ReaderPageLayout.topChromeClearance
            - ReaderPageLayout.bottomChromeClearance()
        let size = ReaderPageLayout.spotHeaderSize(width: 393, pageHeight: 760,
                                                    contentHeight: usable, accessibility: false)
        XCTAssertEqual(size.height, min(760 * 0.28, usable * 0.45), accuracy: 0.01)
        XCTAssertGreaterThan(size.height, 160)
        XCTAssertGreaterThan(size.width, 240)
        XCTAssertLessThanOrEqual(size.width, 393)
    }

    func testSpotReducesInLandscapeAndDisappearsWhenTight() {
        let landscape = ReaderPageLayout.spotSize(width: 760, height: 360, accessibility: false)
        XCTAssertLessThanOrEqual(landscape.height, 360 * 0.20)
        XCTAssertEqual(ReaderPageLayout.spotSize(width: 760, height: 300, accessibility: false), .zero)
    }

    func testScrollingSpotRemainsVisibleWithAccessibilityAndCompactChrome() {
        for (width, height, accessibility, compact) in [
            (CGFloat(320), CGFloat(568), true, false),
            (CGFloat(760), CGFloat(300), false, true),
            (CGFloat(760), CGFloat(300), true, true)
        ] {
            let size = ReaderPageLayout.scrollingSpotSize(width: width, pageHeight: height)
            XCTAssertGreaterThan(size.width, 0)
            XCTAssertGreaterThan(size.height, 0)
            XCTAssertLessThanOrEqual(size.width, width)
            let viewport = height - ReaderPageLayout.topChromeClearance
                - ReaderPageLayout.bottomChromeClearance(compactHeight: compact)
            let remainder = ReaderPageLayout.spotNarrativeMinimumHeight(viewportHeight: viewport,
                                                                       artHeight: size.height)
            XCTAssertGreaterThanOrEqual(remainder, 0)
            if viewport >= size.height + MP.S.x6 {
                XCTAssertEqual(size.height + MP.S.x6 + remainder, viewport, accuracy: 0.01)
            }
        }
        XCTAssertEqual(ReaderPageLayout.spotNarrativeMinimumHeight(viewportHeight: 10, artHeight: 80), 0)
        XCTAssertEqual(ReaderPageLayout.scrollingSpotSize(width: 0, pageHeight: 300), .zero)
    }

    func testInvalidSpotGeometryNeverReservesSpace() {
        XCTAssertEqual(ReaderPageLayout.spotSize(width: -1, height: 700, accessibility: false), .zero)
        XCTAssertEqual(ReaderPageLayout.spotSize(width: 393, height: -1, accessibility: false), .zero)
    }

    /// Tepenin payında yazı yok, bu yüzden en büyük yazıda da büyümez.
    func testHillLeavesRoomForTheFriendAndTheNextButton() {
        let normal = ReaderPageLayout.bottomChromeClearance()
        XCTAssertGreaterThanOrEqual(normal, MPSize.minTouchHero + 36)
        XCTAssertLessThanOrEqual(normal, 110)
        XCTAssertLessThan(ReaderPageLayout.bottomChromeClearance(compactHeight: true), normal)
    }

    func testTextOnlyPagesDropTheShortTextTowardsTheHill() {
        XCTAssertEqual(ReaderPageLayout.liftShare(composition: .text, layout: .breath), 0.4)
        XCTAssertEqual(ReaderPageLayout.liftShare(composition: .text, layout: .paragraphs), 0.12)
        XCTAssertEqual(ReaderPageLayout.liftShare(composition: .spot, layout: .breath), 0.28)
    }

    func testFullScreenLeafAddsTheMissingBottomInset() {
        func missing(_ bottom: CGFloat) -> CGFloat {
            ReaderPageLayout.missingBottomInset(readerSafeTop: 59, readerSafeHeight: 759, readerSafeBottom: 34, pageBottom: bottom)
        }
        XCTAssertEqual(missing(852), 34)
        XCTAssertEqual(missing(818), 0)
        XCTAssertEqual(ReaderPageLayout.missingBottomInset(readerSafeTop: 0, readerSafeHeight: 0, readerSafeBottom: 0, pageBottom: 852), 0)
    }

    func testLandscapeTextClearsTheCameraCutout() {
        let safe = ReaderSides(leading: 62, trailing: 62, width: 750)
        // Yaprak tam ekran: kesik ve biraz nefes. Güvenli alandaysa yalnızca kenar boşluğu.
        let full = ReaderPageLayout.sideInsets(safe: safe, pageWidth: 874, gutter: 28)
        XCTAssertGreaterThan(full.leading, 62)
        XCTAssertGreaterThan(full.trailing, 62)
        XCTAssertEqual(ReaderPageLayout.sideInsets(safe: safe, pageWidth: 750, gutter: 28).leading, 28)
        let portrait = ReaderPageLayout.sideInsets(safe: ReaderSides(width: 402), pageWidth: 402, gutter: 28)
        XCTAssertEqual(portrait, ReaderSides(leading: 28, trailing: 28, width: 402))
    }

    func testTextStartsBelowCloseButtonEvenWithoutPageSafeArea() {
        XCTAssertGreaterThan(ReaderPageLayout.topChromeClearance, MP.S.tapMin)
        // Yaprak güvenli alanı aldıysa eksik yok; almadıysa okuyucununki eklenir.
        XCTAssertEqual(ReaderPageLayout.missingTopInset(readerSafeTop: 59, pageTop: 59), 0)
        XCTAssertEqual(ReaderPageLayout.missingTopInset(readerSafeTop: 59, pageTop: 0), 59)
        XCTAssertEqual(ReaderPageLayout.missingTopInset(readerSafeTop: 0, pageTop: 20), 0)
    }
    func testSeekThumbTracksFirstAndLastPageRatherThanCompletionFraction() {
        XCTAssertEqual(ReaderPageLayout.seekFraction(page: 0, count: 8), 0)
        XCTAssertEqual(ReaderPageLayout.seekFraction(page: 7, count: 8), 1)
        XCTAssertEqual(ReaderPageLayout.seekFraction(page: 1, count: 3), 0.5)
        XCTAssertEqual(ReaderPageLayout.seekFraction(page: -1, count: 8), 0)
        XCTAssertEqual(ReaderPageLayout.seekFraction(page: 9, count: 8), 1)
        XCTAssertEqual(ReaderPageLayout.seekFraction(page: 0, count: 1), 0)
        XCTAssertEqual(ReaderPageLayout.seekFraction(page: 0, count: 0), 0)
    }

    func testAccessibilityTextKeepsReadableLinesInCompactLandscape() {
        let compact = ReaderPageLayout.bottomChromeClearance(compactHeight: true)
        XCTAssertGreaterThanOrEqual(375 - 21 - 80 - compact, 96)
    }

}
