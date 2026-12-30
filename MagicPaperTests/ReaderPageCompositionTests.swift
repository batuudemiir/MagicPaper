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

    // MARK: Açık kitap (30 Aralık 2026)

    private func opens(_ composition: ReaderPageComposition, _ width: CGFloat, _ height: CGFloat,
                       regular: Bool = true, accessibility: Bool = false) -> Bool {
        ReaderPageLayout.opensAsBook(composition, width: width, height: height, regular: regular, accessibility: accessibility)
    }

    func testEveryPageOpensAsABookOnAWideScreen() {
        // Açık iPhone Duo yatay, iPad mini yatay, iPad Pro yatay.
        for (width, height) in [(951, 669), (1133, 744), (1376, 1032)] as [(CGFloat, CGFloat)] {
            for composition in [ReaderPageComposition.scene, .spot, .text, .picture] {
                XCTAssertTrue(opens(composition, width, height), "\(composition) \(width)")
                XCTAssertTrue(opens(composition, width, height, regular: false), "\(composition) \(width)")
            }
        }
    }

    func testUprightPagesAndLargestTextNeverOpenAsABook() {
        for composition in [ReaderPageComposition.scene, .spot, .text, .picture] {
            XCTAssertFalse(opens(composition, 669, 951))
            XCTAssertFalse(opens(composition, 402, 874, regular: false))
            XCTAssertFalse(opens(composition, 1376, 1032, accessibility: true))
        }
    }

    func testAPhoneOnItsSideKeepsItsPages() {
        XCTAssertTrue(opens(.picture, 874, 402, regular: false))
        XCTAssertFalse(opens(.scene, 874, 402, regular: false))
        XCTAssertTrue(opens(.scene, 956, 440))
        XCTAssertFalse(opens(.spot, 956, 440))
        XCTAssertFalse(opens(.text, 956, 440))
    }

    func testTextGrowsOnlyInARoomyColumn() {
        // Dik iPhone Duo (açık), iPad mini, iPad Pro; yatay iPad Pro'nun sağ sayfası.
        for (column, height) in [(605, 951), (680, 1133), (968, 1376), (592, 1032)] as [(CGFloat, CGFloat)] {
            XCTAssertEqual(ReaderPageLayout.readingScale(column: column, pageHeight: height), 1.3, "\(column)")
        }
        // Telefon dik ve yatay, yatay Duo'nun sağ sayfası.
        for (column, height) in [(338, 874), (376, 956), (402, 678), (810, 402), (376, 669)] as [(CGFloat, CGFloat)] {
            XCTAssertEqual(ReaderPageLayout.readingScale(column: column, pageHeight: height), 1, "\(column)")
        }
    }

    func testLeftPageArtStaysInsideItsPage() {
        for (half, room) in [(475.5, 480), (688, 840), (300, 200)] as [(CGFloat, CGFloat)] {
            let side = ReaderPageLayout.leftPageArtSide(half: half, room: room)
            XCTAssertLessThanOrEqual(side, half - 2 * MP.S.x7)
            XCTAssertLessThanOrEqual(side, room)
            XCTAssertGreaterThanOrEqual(side, 200)
        }
        XCTAssertEqual(ReaderPageLayout.leftPageArtSide(half: 40, room: 300), 0)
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

    // MARK: - Tam sayfa resim (27 Aralık 2026)

    func testPictureFillsOnlyAnUprightPageAtOrdinaryTextSizes() {
        XCTAssertTrue(ReaderPageLayout.pictureFills(width: 393, height: 852, accessibility: false))
        XCTAssertFalse(ReaderPageLayout.pictureFills(width: 852, height: 393, accessibility: false))
        XCTAssertFalse(ReaderPageLayout.pictureFills(width: 393, height: 852, accessibility: true))
    }

    func testPictureTextStaysBetweenTheControlsAndTheArt() {
        let phone = CGSize(width: 400, height: 800)
        let top = ReaderPageLayout.pictureTextArea(.init(ink: .light, text: .top, textEdge: 0.4), page: phone, top: 120, bottom: 140)
        XCTAssertEqual(top.lowerBound, 120)
        XCTAssertEqual(top.upperBound, 320, accuracy: 0.01)
        let bottom = ReaderPageLayout.pictureTextArea(.init(ink: .dark, text: .bottom, textEdge: 0.45), page: phone, top: 120, bottom: 140)
        XCTAssertEqual(bottom.lowerBound, 360, accuracy: 0.01)
        XCTAssertEqual(bottom.upperBound, 660)
        // iPad'de resmin üstü kesilir, yazının sınırı da yukarı kayar.
        let pad = ReaderPageLayout.pictureTextArea(.init(ink: .light, text: .top, textEdge: 0.4),
                                                   page: CGSize(width: 800, height: 1100), top: 90, bottom: 120)
        XCTAssertEqual(pad.upperBound, 430, accuracy: 0.01)
        // Kısa ekranda alan ters dönmez.
        let tiny = ReaderPageLayout.pictureTextArea(.init(ink: .light, text: .top, textEdge: 0.1), page: phone, top: 120, bottom: 140)
        XCTAssertEqual(tiny.lowerBound, tiny.upperBound)
    }

    func testPictureTextTriesSmallerSizesNeverLarger() {
        XCTAssertEqual(ReaderPageLayout.pictureTextSizes(chosen: 22, wide: false), [22, 19, 17])
        XCTAssertEqual(ReaderPageLayout.pictureTextSizes(chosen: 17, wide: false), [17])
    }

    func testPictureFocusChoosesWhichSideIsCut() {
        let image = CGSize(width: 1000, height: 1500), page = CGSize(width: 400, height: 900)
        XCTAssertEqual(ReaderPageLayout.pictureOffset(image: image, page: page, focusX: 0), 100, accuracy: 0.01)
        XCTAssertEqual(ReaderPageLayout.pictureOffset(image: image, page: page, focusX: 0.5), 0, accuracy: 0.01)
        XCTAssertEqual(ReaderPageLayout.pictureOffset(image: image, page: page, focusX: 1), -100, accuracy: 0.01)
    }

    func testUprightPictureGetsATallerStripAtTheLargestText() {
        XCTAssertEqual(ReaderPageLayout.sceneHeight(width: 400, height: 800, readPoints: 22, accessibility: true, upright: true), 256, accuracy: 0.01)
        XCTAssertEqual(ReaderPageLayout.sceneHeight(width: 400, height: 800, readPoints: 22, accessibility: true), 160, accuracy: 0.01)
    }

    func testStripOfAnUprightPictureShowsTheArtNotTheEmptySky() {
        let image = CGSize(width: 1000, height: 1500), strip = CGSize(width: 400, height: 300)
        XCTAssertEqual(ReaderPageLayout.pictureLift(image: image, page: strip, picture: .init(ink: .light, text: .top, textEdge: 0.4)), -120, accuracy: 0.01)
        XCTAssertEqual(ReaderPageLayout.pictureLift(image: image, page: strip, picture: .init(ink: .dark, text: .bottom, textEdge: 0.4)), 150, accuracy: 0.01)
        XCTAssertEqual(ReaderPageLayout.pictureLift(image: image, page: strip, picture: nil), 0)
    }
}
