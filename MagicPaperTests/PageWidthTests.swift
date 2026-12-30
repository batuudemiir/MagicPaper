import XCTest
@testable import MagicPaper

/// Düzen cihaz adına değil, eldeki genişliğe göre seçilir (30 Aralık 2026).
final class PageWidthTests: XCTestCase {

    /// SE, 18 Pro, 18 Pro Max, kapalı iPhone Duo; açık Duo'nun dikeyi, iPad mini;
    /// açık Duo'nun yatayı, iPad Pro'nun dikeyi ve yatayı.
    private let phones: [CGFloat] = [375, 402, 440, 466]
    private let middles: [CGFloat] = [669, 744]
    private let wides: [CGFloat] = [951, 1032, 1376]

    private func shelf(_ page: CGFloat, large: Bool = false) -> Int {
        PageWidth.coverColumns(content: page - 2 * PageWidth.gutter(page, column: PageWidth.shelfColumn), largeText: large)
    }

    func testShelfTakesMoreCoversAsThePageWidens() {
        XCTAssertEqual(phones.map { shelf($0) }, [3, 3, 3, 3])
        XCTAssertEqual(middles.map { shelf($0) }, [4, 4])
        XCTAssertEqual(wides.map { shelf($0) }, [6, 6, 6])
    }

    func testLargestTextHalvesTheColumns() {
        XCTAssertEqual(shelf(402, large: true), 2)
        XCTAssertEqual(shelf(669, large: true), 2)
        XCTAssertEqual(shelf(1032, large: true), 3)
    }

    func testPhonesKeepTheirGutter() {
        for width in phones {
            XCTAssertEqual(PageWidth.gutter(width), MPSpacing.screenH, "\(width)")
        }
    }

    func testTextStaysInACentredColumnOnWideScreens() {
        for width in middles + wides {
            XCTAssertEqual(width - 2 * PageWidth.gutter(width), PageWidth.textColumn, accuracy: 0.001, "\(width)")
        }
    }

    func testBookCoversKeepAHandySizeOnEveryScreen() {
        for column in [PageWidth.textColumn, PageWidth.shelfColumn] {
            for width in phones + middles + wides {
                let cover = PageWidth.coverWidth(page: width, column: column, gap: MPSpacing.md, largeText: false)
                XCTAssertGreaterThanOrEqual(cover, 100, "\(width)")
                XCTAssertLessThanOrEqual(cover, 170, "\(width)")
            }
        }
    }

    /// Kitaplık'ın büyük kapakları: telefonda iki, geniş ekranda büyümez, çoğalır.
    func testBigCoversMultiplyInsteadOfGrowing() {
        for column in [PageWidth.textColumn, PageWidth.shelfColumn] {
            for width in phones + middles + wides {
                let cover = PageWidth.coverWidth(page: width, column: column, gap: MPSpacing.md, largeText: false, big: true)
                XCTAssertGreaterThanOrEqual(cover, 150, "\(width)")
                XCTAssertLessThanOrEqual(cover, 215, "\(width)")
            }
        }
        XCTAssertEqual(PageWidth.coverColumns(content: 362, largeText: false, big: true), 2)
    }

    func testTodaysPhonesDrawTheSkyAsBefore() {
        for size in [CGSize(width: 375, height: 667), CGSize(width: 402, height: 874),
                     CGSize(width: 440, height: 956), CGSize(width: 402, height: 300)] {
            XCTAssertEqual(PageWidth.worldUnit(size), size.width / 282, accuracy: 0.001, "\(size)")
        }
    }

    /// Tam ekranda köşenin kendi küçük payı (22 nokta kadar) düğme sayılmaz: başlık kaymaz.
    func testTheRoundedCornerIsNotAWindowButton() {
        XCTAssertEqual(PageWidth.windowRoom(buttons: 22.5, after: 20), 0)
    }

    /// Alçak bantta (giriş sayfası) en yüksek bulut da bandın içinde kalır; tam ekranda yerleri değişmez.
    func testCloudsComeDownInALowBand() {
        for (room, unit) in [(213.0, 1.39), (189, 1.2), (169, 1.2), (145, 1.2)] as [(CGFloat, CGFloat)] {
            let lift = PageWidth.cloudLift(room: room, unit: unit)
            XCTAssertGreaterThan(lift, 0.2)
            XCTAssertLessThanOrEqual((285 * lift + 26) * unit, room + 0.001, "\(room)")
        }
        XCTAssertEqual(PageWidth.cloudLift(room: 900, unit: 1.4), 1)
    }

    /// Yaş sorusundaki kitap balonun altına sığar; telefonlarda boyu değişmez.
    func testTheOnboardingBookFitsUnderTheBubble() {
        for size in [CGSize(width: 375, height: 667), CGSize(width: 402, height: 874), CGSize(width: 440, height: 956)] {
            XCTAssertEqual(PageWidth.onboardingBook(size), size.width * 64 / 282, accuracy: 0.001, "\(size)")
        }
        for size in [CGSize(width: 1133, height: 744), CGSize(width: 744, height: 1133), CGSize(width: 1376, height: 1032),
                     CGSize(width: 1032, height: 1376), CGSize(width: 951, height: 669)] {
            XCTAssertLessThanOrEqual(PageWidth.onboardingBook(size) * 1.32, size.height * 0.153 + size.width * 0.0172 + 8, "\(size)")
        }
    }

    /// Yana kayan sırada büyük yazının kapağı telefonda sayfanın 0,6'sı; iPad'de telefondakini aşmaz.
    func testRowCoversStayPhoneSizedWithLargeText() {
        XCTAssertEqual(PageWidth.rowCover(112, page: 1376, largeText: false), 112)
        XCTAssertEqual(PageWidth.rowCover(112, page: 390, largeText: true), 234)
        XCTAssertEqual(PageWidth.rowCover(112, page: 440, largeText: true), 264)
        XCTAssertEqual(PageWidth.rowCover(112, page: 1376, largeText: true), 264)
    }

    /// Raf, arama ve "Daha çok masal": telefonda iki sütun, en büyük yazıda tek.
    func testShelfPagesKeepTwoBooksOnPhonesAndAddMoreOnWideScreens() {
        for page in phones {
            XCTAssertEqual(PageWidth.bookColumns(content: page - 40, largeText: false), 2, "\(page)")
            XCTAssertEqual(PageWidth.bookColumns(content: page - 40, largeText: true), 1, "\(page)")
        }
        XCTAssertEqual(PageWidth.bookColumns(content: 629, largeText: false), 3)
        XCTAssertEqual(PageWidth.bookColumns(content: 704, largeText: false), 4)
        XCTAssertEqual(PageWidth.bookColumns(content: 920, largeText: false), 5)
        XCTAssertEqual(PageWidth.bookColumns(content: 920, largeText: true), 3)
    }

    /// Tepenin 285 birim üstündeki en yüksek bulut da ekranda kalır.
    func testCloudsStayOnScreenWhenTheScreenIsWide() {
        for size in [CGSize(width: 466, height: 678), CGSize(width: 669, height: 951), CGSize(width: 951, height: 669),
                     CGSize(width: 744, height: 1133), CGSize(width: 1133, height: 744),
                     CGSize(width: 1032, height: 1376), CGSize(width: 1376, height: 1032)] {
            XCTAssertLessThan(285 * PageWidth.worldUnit(size), size.height / 2 + 10, "\(size)")
        }
    }

    func testHeadersStepAsideForTheWindowButtons() {
        // Pencere düğmesi yok: hiçbir şey kaymaz.
        XCTAssertEqual(PageWidth.windowRoom(buttons: 0, after: 20), 0)
        // Düğmeler 90 noktalık yer tutar; satır onların 8 nokta sağından başlar.
        XCTAssertEqual(PageWidth.windowRoom(buttons: 90, after: 20), 78)
        // Sütunun kenar boşluğu zaten yetiyor.
        XCTAssertEqual(PageWidth.windowRoom(buttons: 90, after: 175), 0)
    }
}
